import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

typedef VoiceSignalSender = void Function(Map<String, dynamic> signal);
typedef LocalVoiceActivityCallback = void Function(
    double level, bool isSpeaking);

enum VoiceStatus {
  idle,
  initializing,
  active,
  muted,
  unavailable,
}

/// Chat de voz integrado peer-to-peer operando 100% na rede Wi-Fi/LAN local.
/// Mede em tempo real o nível de áudio do microfone local e dos pares conectados
/// para animar o ícone do microfone e alimentar a sobreposição de quem está falando.
class VoiceChatService extends ChangeNotifier {
  static const double speakingThreshold = 0.06;

  MediaStream? _localStream;
  final Map<String, RTCPeerConnection> _peers = {};
  final Map<String, RTCVideoRenderer> _audioRenderers = {};

  // Par WebRTC loopback interno (sem saída de áudio -> zero eco) para medir
  // o volume real do microfone via WebRTC media-source stats mesmo no lobby sem pares.
  RTCPeerConnection? _meterSenderPc;
  RTCPeerConnection? _meterReceiverPc;
  Timer? _levelPollTimer;
  bool _pollingStats = false;

  VoiceSignalSender? _signalSender;
  LocalVoiceActivityCallback? _onLocalActivity;
  String? _selfId;

  bool _isMuted = false;
  bool _isDisposed = false;
  VoiceStatus _status = VoiceStatus.idle;
  String? _statusMessage;

  double _localAudioLevel = 0.0;
  final Map<String, double> _peerAudioLevels = {};
  int _lastSentActivityMs = 0;
  bool _lastSentSpeaking = false;

  bool get isMuted => _isMuted;
  VoiceStatus get status => _status;
  String? get statusMessage => _statusMessage;
  int get connectedPeersCount => _peers.length;
  bool get hasMicrophone => _localStream != null;

  /// Nível normalizado de voz do microfone local (0.0 a 1.0).
  double get localAudioLevel => _isMuted ? 0.0 : _localAudioLevel;
  bool get isLocalSpeaking =>
      !_isMuted && _localAudioLevel >= speakingThreshold;

  /// Nível normalizado de voz recebido de cada peer remoto (0.0 a 1.0).
  Map<String, double> get peerAudioLevels =>
      Map.unmodifiable(_peerAudioLevels);

  @override
  void notifyListeners() {
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  Future<void> initialize({
    required String selfId,
    required VoiceSignalSender signalSender,
    LocalVoiceActivityCallback? onLocalActivity,
  }) async {
    await disposeVoice();
    _selfId = selfId;
    _signalSender = signalSender;
    _onLocalActivity = onLocalActivity;
    _status = VoiceStatus.initializing;
    _statusMessage = 'Ativando microfone para chat de voz...';
    notifyListeners();

    try {
      if (!kIsWeb) {
        final perm = await Permission.microphone.request();
        if (!perm.isGranted) {
          _status = VoiceStatus.unavailable;
          _statusMessage =
              'Permissão de microfone negada (você ainda pode ouvir e jogar).';
          notifyListeners();
          return;
        }
      }

      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': false,
      });

      _applyMuteState();
      _status = _isMuted ? VoiceStatus.muted : VoiceStatus.active;
      _statusMessage = _isMuted ? 'Microfone mutado' : 'Voz ativa na sala';
      notifyListeners();

      await _startLocalLevelMeter();
      _startStatsPolling();
    } catch (_) {
      _status = VoiceStatus.unavailable;
      _statusMessage =
          'Microfone indisponível neste dispositivo (modo somente escuta).';
      notifyListeners();
    }
  }

  /// Cria um par WebRTC loopback silencioso (nunca anexado a um renderer de som)
  /// apenas para extrair `audioLevel` real do microfone via `media-source` stats.
  Future<void> _startLocalLevelMeter() async {
    final stream = _localStream;
    if (stream == null) return;
    try {
      final cfg = <String, dynamic>{
        'iceServers': <Map<String, dynamic>>[],
        'sdpSemantics': 'unified-plan',
      };
      final sender = await createPeerConnection(cfg);
      final receiver = await createPeerConnection(cfg);
      _meterSenderPc = sender;
      _meterReceiverPc = receiver;

      for (final track in stream.getAudioTracks()) {
        await sender.addTrack(track, stream);
      }

      sender.onIceCandidate = (c) {
        if (c.candidate != null) {
          receiver.addCandidate(c).catchError((_) {});
        }
      };
      receiver.onIceCandidate = (c) {
        if (c.candidate != null) {
          sender.addCandidate(c).catchError((_) {});
        }
      };

      final offer = await sender.createOffer({
        'offerToReceiveAudio': false,
        'offerToReceiveVideo': false,
      });
      await sender.setLocalDescription(offer);
      await receiver.setRemoteDescription(offer);

      final answer = await receiver.createAnswer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': false,
      });
      await receiver.setLocalDescription(answer);
      await sender.setRemoteDescription(answer);
    } catch (_) {
      // Se loopback falhar em algum ambiente restrito, o polling ainda lê stats dos peers reais.
    }
  }

  void _startStatsPolling() {
    _levelPollTimer?.cancel();
    _levelPollTimer = Timer.periodic(
      const Duration(milliseconds: 70),
      (_) => _pollAudioLevels(),
    );
  }

  Future<void> _pollAudioLevels() async {
    if (_isDisposed || _pollingStats) return;
    _pollingStats = true;
    try {
      bool changed = false;

      // 1) Nível local do microfone (se não estiver mutado)
      double rawLocal = 0.0;
      if (!_isMuted && _localStream != null) {
        final sourcePc = _peers.values.isNotEmpty
            ? _peers.values.first
            : _meterSenderPc;
        if (sourcePc != null) {
          final reports = await sourcePc.getStats();
          rawLocal = _extractLocalAudioLevel(reports);
        }
      }

      final shapedLocal = _shapeAudioLevel(rawLocal);
      final smoothedLocal = _isMuted
          ? 0.0
          : (shapedLocal > _localAudioLevel
              ? _localAudioLevel * 0.35 + shapedLocal * 0.65
              : _localAudioLevel * 0.62 + shapedLocal * 0.38);
      final cleanedLocal = smoothedLocal < 0.015 ? 0.0 : smoothedLocal;

      if ((cleanedLocal - _localAudioLevel).abs() > 0.01) {
        _localAudioLevel = cleanedLocal;
        changed = true;
      }

      // Envia atualização leve de atividade vocal para a sala (throttle ~110ms)
      final speakingNow = isLocalSpeaking;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final shouldNotifyNetwork = (speakingNow != _lastSentSpeaking) ||
          (speakingNow && nowMs - _lastSentActivityMs >= 110);
      if (shouldNotifyNetwork) {
        _lastSentSpeaking = speakingNow;
        _lastSentActivityMs = nowMs;
        _onLocalActivity?.call(
          speakingNow ? _localAudioLevel : 0.0,
          speakingNow,
        );
      }

      // 2) Nível de áudio recebido de cada peer remoto conectado
      for (final entry in _peers.entries.toList()) {
        try {
          final reports = await entry.value.getStats();
          final rawPeer = _extractInboundAudioLevel(reports);
          final shapedPeer = _shapeAudioLevel(rawPeer);
          final prev = _peerAudioLevels[entry.key] ?? 0.0;
          final next = shapedPeer > prev
              ? prev * 0.35 + shapedPeer * 0.65
              : prev * 0.62 + shapedPeer * 0.38;
          final cleaned = next < 0.015 ? 0.0 : next;
          if ((cleaned - prev).abs() > 0.015) {
            _peerAudioLevels[entry.key] = cleaned;
            changed = true;
          }
        } catch (_) {}
      }

      if (changed) {
        notifyListeners();
      }
    } catch (_) {
    } finally {
      _pollingStats = false;
    }
  }

  double _extractLocalAudioLevel(List<StatsReport> reports) {
    double best = 0.0;
    for (final r in reports) {
      final type = r.type.toLowerCase();
      if (type == 'media-source' ||
          type == 'track' ||
          type == 'outbound-rtp' ||
          type == 'ssrc') {
        final values = r.values;
        final kind = (values['kind'] ?? values['mediaType'] ?? '').toString();
        if (kind.isNotEmpty && kind != 'audio') continue;
        // Ignora relatórios marcados explicitamente como remotos
        if (values['remoteSource'] == true) continue;

        final lvl = _parseAudioLevel(values['audioLevel'] ??
            values['audioInputLevel']);
        if (lvl > best) best = lvl;
      }
    }
    return best;
  }

  double _extractInboundAudioLevel(List<StatsReport> reports) {
    double best = 0.0;
    for (final r in reports) {
      final type = r.type.toLowerCase();
      if (type == 'inbound-rtp' || type == 'track' || type == 'ssrc') {
        final values = r.values;
        final kind = (values['kind'] ?? values['mediaType'] ?? '').toString();
        if (kind.isNotEmpty && kind != 'audio') continue;
        if (type == 'track' && values['remoteSource'] != true) continue;

        final lvl = _parseAudioLevel(values['audioLevel'] ??
            values['audioOutputLevel']);
        if (lvl > best) best = lvl;
      }
    }
    return best;
  }

  double _parseAudioLevel(dynamic raw) {
    if (raw == null) return 0.0;
    double? val;
    if (raw is num) {
      val = raw.toDouble();
    } else if (raw is String) {
      val = double.tryParse(raw);
    }
    if (val == null || val.isNaN || val <= 0) return 0.0;
    // Em alguns dispositivos antigos, audioInputLevel vem em escala 0..32767
    if (val > 1.0) {
      val = (val / 32767.0).clamp(0.0, 1.0);
    }
    return val.clamp(0.0, 1.0);
  }

  double _shapeAudioLevel(double raw) {
    if (raw <= 0.004) return 0.0;
    // Amplifica levemente a faixa vocal humana (0.01..0.30) para uma barra fluida
    return math.pow((raw * 3.4).clamp(0.0, 1.0), 0.58).toDouble();
  }

  void toggleMute() {
    setMuted(!_isMuted);
  }

  void setMuted(bool muted) {
    _isMuted = muted;
    _applyMuteState();
    if (_isMuted) {
      _localAudioLevel = 0.0;
      _lastSentSpeaking = false;
      _onLocalActivity?.call(0.0, false);
    }
    if (_localStream != null) {
      _status = _isMuted ? VoiceStatus.muted : VoiceStatus.active;
      _statusMessage = _isMuted ? 'Microfone mutado' : 'Voz ativa na sala';
    } else {
      _statusMessage = _isMuted
          ? 'Microfone mutado'
          : 'Microfone indisponível neste dispositivo';
    }
    notifyListeners();
  }

  void _applyMuteState() {
    final stream = _localStream;
    if (stream == null) return;
    for (final track in stream.getAudioTracks()) {
      track.enabled = !_isMuted;
    }
  }

  Future<RTCPeerConnection> _getOrCreatePeer(String peerId) async {
    final existing = _peers[peerId];
    if (existing != null) return existing;

    // Sem servidores STUN/TURN externos: 100% local via Wi-Fi / LAN!
    final config = <String, dynamic>{
      'iceServers': <Map<String, dynamic>>[],
      'sdpSemantics': 'unified-plan',
    };

    final pc = await createPeerConnection(config);
    _peers[peerId] = pc;

    final local = _localStream;
    if (local != null) {
      for (final track in local.getAudioTracks()) {
        await pc.addTrack(track, local);
      }
    }

    pc.onIceCandidate = (RTCIceCandidate candidate) {
      if (candidate.candidate == null) return;
      _signalSender?.call({
        'type': 'rtc_ice',
        'to': peerId,
        'candidate': {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        },
      });
    };

    pc.onTrack = (RTCTrackEvent event) async {
      if (event.streams.isEmpty) return;
      final renderer = _audioRenderers[peerId] ?? RTCVideoRenderer();
      if (!_audioRenderers.containsKey(peerId)) {
        await renderer.initialize();
        _audioRenderers[peerId] = renderer;
      }
      renderer.srcObject = event.streams.first;
      notifyListeners();
    };

    pc.onConnectionState = (RTCPeerConnectionState state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
          state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
        removePeer(peerId);
      }
      notifyListeners();
    };

    notifyListeners();
    return pc;
  }

  Future<void> onPeerJoined(String peerId) async {
    if (_selfId == null || peerId == _selfId) return;
    try {
      final pc = await _getOrCreatePeer(peerId);
      final offer = await pc.createOffer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': false,
      });
      await pc.setLocalDescription(offer);
      _signalSender?.call({
        'type': 'rtc_offer',
        'to': peerId,
        'sdp': offer.sdp,
        'sdpType': offer.type,
      });
    } catch (_) {}
  }

  Future<void> handleSignal(Map<String, dynamic> msg) async {
    final type = msg['type'] as String? ?? '';
    final fromId = msg['from'] as String? ?? '';
    if (fromId.isEmpty || fromId == _selfId) return;

    try {
      if (type == 'rtc_offer') {
        final pc = await _getOrCreatePeer(fromId);
        await pc.setRemoteDescription(
          RTCSessionDescription(msg['sdp'] as String?, msg['sdpType'] as String?),
        );
        final answer = await pc.createAnswer({
          'offerToReceiveAudio': true,
          'offerToReceiveVideo': false,
        });
        await pc.setLocalDescription(answer);
        _signalSender?.call({
          'type': 'rtc_answer',
          'to': fromId,
          'sdp': answer.sdp,
          'sdpType': answer.type,
        });
      } else if (type == 'rtc_answer') {
        final pc = _peers[fromId];
        if (pc != null) {
          await pc.setRemoteDescription(
            RTCSessionDescription(
                msg['sdp'] as String?, msg['sdpType'] as String?),
          );
        }
      } else if (type == 'rtc_ice') {
        final pc = _peers[fromId];
        final cand = msg['candidate'] as Map<String, dynamic>?;
        if (pc != null && cand != null) {
          await pc.addCandidate(RTCIceCandidate(
            cand['candidate'] as String?,
            cand['sdpMid'] as String?,
            (cand['sdpMLineIndex'] as num?)?.toInt(),
          ));
        }
      }
    } catch (_) {}
  }

  Future<void> removePeer(String peerId) async {
    _peerAudioLevels.remove(peerId);
    final pc = _peers.remove(peerId);
    if (pc != null) {
      try {
        await pc.close();
      } catch (_) {}
    }
    final renderer = _audioRenderers.remove(peerId);
    if (renderer != null) {
      try {
        renderer.srcObject = null;
        await renderer.dispose();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> disposeVoice({bool notify = true}) async {
    _levelPollTimer?.cancel();
    _levelPollTimer = null;
    try {
      await _meterSenderPc?.close();
    } catch (_) {}
    _meterSenderPc = null;
    try {
      await _meterReceiverPc?.close();
    } catch (_) {}
    _meterReceiverPc = null;

    for (final peerId in _peers.keys.toList()) {
      await removePeer(peerId);
    }
    _peerAudioLevels.clear();
    _localAudioLevel = 0.0;
    _lastSentSpeaking = false;

    final stream = _localStream;
    _localStream = null;
    if (stream != null) {
      for (final track in stream.getAudioTracks()) {
        try {
          await track.stop();
        } catch (_) {}
      }
      try {
        await stream.dispose();
      } catch (_) {}
    }
    _signalSender = null;
    _onLocalActivity = null;
    _status = VoiceStatus.idle;
    _statusMessage = null;
    if (notify) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    disposeVoice(notify: false);
    super.dispose();
  }
}
