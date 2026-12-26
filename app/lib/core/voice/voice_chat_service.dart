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
///
/// IMPORTANTE (Zero retorno da própria voz):
/// - NUNCA cria loopback de reprodução local (no Android, qualquer track recebida
///   em um RTCPeerConnection local é reproduzida automaticamente pelo mixer nativo).
/// - Nunca aceita oferta/áudio vindo do próprio `selfId`.
/// - Ativa cancelamento de eco por hardware (AEC), supressão de ruído e AGC.
/// - Mede a altura real do microfone local a partir de `media-source` / `outbound-rtp`
///   das conexões reais com os outros jogadores, e o volume dos demais por `inbound-rtp`.
class VoiceChatService extends ChangeNotifier {
  static const double speakingThreshold = 0.06;

  MediaStream? _localStream;
  final Map<String, RTCPeerConnection> _peers = {};
  final Map<String, RTCVideoRenderer> _audioRenderers = {};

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
      bool permissionBlocked = false;
      if (!kIsWeb) {
        try {
          final perm = await Permission.microphone.request();
          if (!perm.isGranted) {
            permissionBlocked = true;
          }
        } catch (_) {
          // Em alguns builds iOS/SwiftPM o permission_handler pode falhar antes
          // do getUserMedia; deixamos o WebRTC tentar solicitar o microfone nativo.
        }
      }

      if (permissionBlocked && defaultTargetPlatform != TargetPlatform.iOS) {
        _status = VoiceStatus.unavailable;
        _statusMessage =
            'Permissão de microfone negada (você ainda pode ouvir e jogar).';
        notifyListeners();
        return;
      }

      // No iOS (ex: iPhone 15 Pro Max), configura a sessão de áudio para sair no
      // alto-falante ou fones Bluetooth (evita áudio preso no auricular baixo).
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        try {
          await Helper.setAppleAudioConfiguration(
            AppleAudioConfiguration(
              appleAudioCategory: AppleAudioCategory.playAndRecord,
              appleAudioCategoryOptions: {
                AppleAudioCategoryOption.allowBluetooth,
                AppleAudioCategoryOption.allowBluetoothA2DP,
                AppleAudioCategoryOption.defaultToSpeaker,
                AppleAudioCategoryOption.mixWithOthers,
              },
              appleAudioMode: AppleAudioMode.voiceChat,
            ),
          );
        } catch (_) {}
      }

      // Captura APENAS o microfone com AEC/NS/AGC ativos e NUNCA conecta a um renderer local.
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'googEchoCancellation': true,
          'googEchoCancellation2': true,
          'noiseSuppression': true,
          'googNoiseSuppression': true,
          'autoGainControl': true,
          'googAutoGainControl': true,
        },
        'video': false,
      });

      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        try {
          await Helper.setSpeakerphoneOnButPreferBluetooth();
        } catch (_) {}
      }

      _applyMuteState();
      _status = _isMuted ? VoiceStatus.muted : VoiceStatus.active;
      _statusMessage = _isMuted ? 'Microfone mutado' : 'Voz ativa na sala';
      notifyListeners();

      _startStatsPolling();
    } catch (_) {
      _status = VoiceStatus.unavailable;
      _statusMessage =
          'Microfone indisponível neste dispositivo (modo somente escuta).';
      notifyListeners();
    }
  }

  void _startStatsPolling() {
    _levelPollTimer?.cancel();
    _levelPollTimer = Timer.periodic(
      const Duration(milliseconds: 75),
      (_) => _pollAudioLevels(),
    );
  }

  Future<void> _pollAudioLevels() async {
    if (_isDisposed || _pollingStats) return;
    _pollingStats = true;
    try {
      bool changed = false;

      // 1) Nível local do microfone medido a partir das conexões reais de saída
      // (zero loopback -> zero retorno da própria voz!).
      double rawLocal = 0.0;
      if (!_isMuted && _localStream != null && _peers.isNotEmpty) {
        for (final pc in _peers.values.toList()) {
          try {
            final reports = await pc.getStats();
            final lvl = _extractLocalAudioLevel(reports);
            if (lvl > rawLocal) rawLocal = lvl;
            if (rawLocal > 0.01) break;
          } catch (_) {}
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

      // 2) Nível de áudio recebido de cada peer remoto (nunca o próprio selfId)
      for (final entry in _peers.entries.toList()) {
        if (entry.key == _selfId) continue;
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
        if (values['remoteSource'] == true) continue;

        final lvl = _parseAudioLevel(
            values['audioLevel'] ?? values['audioInputLevel']);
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

        final lvl = _parseAudioLevel(
            values['audioLevel'] ?? values['audioOutputLevel']);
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
    if (val > 1.0) {
      val = (val / 32767.0).clamp(0.0, 1.0);
    }
    return val.clamp(0.0, 1.0);
  }

  double _shapeAudioLevel(double raw) {
    if (raw <= 0.004) return 0.0;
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

  Future<RTCPeerConnection?> _getOrCreatePeer(String peerId) async {
    // Blindagem absoluta: nunca criar peer consigo mesmo (evita qualquer retorno de voz).
    if (_selfId == null || peerId.isEmpty || peerId == _selfId) return null;

    final existing = _peers[peerId];
    if (existing != null) return existing;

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
      // Apenas reproduz áudio recebido de OUTROS jogadores.
      if (peerId == _selfId || event.streams.isEmpty) return;
      final remoteStream = event.streams.first;
      if (_localStream != null && remoteStream.id == _localStream!.id) return;

      final renderer = _audioRenderers[peerId] ?? RTCVideoRenderer();
      if (!_audioRenderers.containsKey(peerId)) {
        await renderer.initialize();
        _audioRenderers[peerId] = renderer;
      }
      renderer.srcObject = remoteStream;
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
    if (_selfId == null || peerId.isEmpty || peerId == _selfId) return;
    try {
      final pc = await _getOrCreatePeer(peerId);
      if (pc == null) return;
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
        if (pc == null) return;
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
