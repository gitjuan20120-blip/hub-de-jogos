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
/// Correções estruturais (áudio confiável + zero retorno da própria voz):
/// - Iniciador determinístico (`selfId.compareTo(peerId) < 0` cria oferta, o outro responde)
///   + rollback educado em caso de glare -> elimina 100% das colisões de `rtc_offer`.
/// - Handshake `voice_ready` + fila de sinais/peers antecipados -> elimina race condition
///   durante pedido de permissão de microfone no Android/iOS.
/// - Fila de candidatos ICE (`_pendingIce`) aplicada imediatamente após `setRemoteDescription`.
/// - Configuração nativa de áudio de comunicação + viva-voz/Bluetooth (`Helper.setSpeakerphoneOn`)
///   e renderers remotos montáveis (Web e nativo) sem NUNCA conectar o stream local (zero eco!).
class VoiceChatService extends ChangeNotifier {
  static const double speakingThreshold = 0.06;

  MediaStream? _localStream;
  final Map<String, RTCPeerConnection> _peers = {};
  final Map<String, Completer<RTCPeerConnection?>> _peerCreating = {};
  final Map<String, RTCVideoRenderer> _audioRenderers = {};
  final Map<String, MediaStream> _remoteStreams = {};
  final Map<String, bool> _remoteDescSet = {};
  final Map<String, List<RTCIceCandidate>> _pendingIce = {};
  final Set<String> _connectedPeerIds = {};
  final Set<String> _knownPeerIds = {};
  final Set<String> _offeredPeerIds = {};

  final Set<String> _bufferedPeerJoins = {};
  final List<Map<String, dynamic>> _bufferedSignals = [];

  Timer? _levelPollTimer;
  bool _pollingStats = false;

  VoiceSignalSender? _signalSender;
  LocalVoiceActivityCallback? _onLocalActivity;
  String? _selfId;
  List<Map<String, dynamic>> _iceServers = const [];

  bool _isInitialized = false;
  bool _isMuted = false;
  bool _speakerphoneOn = true;
  bool _isDisposed = false;
  VoiceStatus _status = VoiceStatus.idle;
  String? _statusMessage;

  double _localAudioLevel = 0.0;
  final Map<String, double> _peerAudioLevels = {};
  int _lastSentActivityMs = 0;
  bool _lastSentSpeaking = false;

  bool get isMuted => _isMuted;
  bool get speakerphoneOn => _speakerphoneOn;
  VoiceStatus get status => _status;
  String? get statusMessage => _statusMessage;
  int get connectedPeersCount =>
      _connectedPeerIds.isNotEmpty ? _connectedPeerIds.length : _peers.length;
  bool get hasMicrophone => _localStream != null;

  /// Renderers de áudio apenas de OUTROS jogadores (nunca inclui o microfone local).
  List<RTCVideoRenderer> get remoteRenderers =>
      List.unmodifiable(_audioRenderers.values);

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

  /// Determina deterministicamente qual dos dois peers deve criar a oferta SDP (evita glare!).
  static bool shouldInitiateOffer(String selfId, String peerId) =>
      selfId.compareTo(peerId) < 0;

  Future<void> initialize({
    required String selfId,
    required VoiceSignalSender signalSender,
    LocalVoiceActivityCallback? onLocalActivity,
    List<Map<String, dynamic>> iceServers = const [],
  }) async {
    await disposeVoice(notify: false, clearBuffers: false);
    if (_isDisposed) return;

    _selfId = selfId;
    _signalSender = signalSender;
    _onLocalActivity = onLocalActivity;
    _iceServers = List<Map<String, dynamic>>.from(iceServers);
    _isInitialized = false;
    _status = VoiceStatus.initializing;
    _statusMessage = 'Ativando microfone e áudio da sala...';
    notifyListeners();

    await _configureNativeAudioOutput();

    bool micOk = false;
    try {
      bool canRequestMic = true;
      if (!kIsWeb && (WebRTC.platformIsAndroid || WebRTC.platformIsIOS)) {
        final perm = await Permission.microphone.request();
        if (!perm.isGranted) {
          canRequestMic = false;
          _status = VoiceStatus.unavailable;
          _statusMessage =
              'Sem microfone (modo escuta ativo — você pode ouvir a sala).';
        }
      }

      if (canRequestMic && !_isDisposed) {
        // Captura APENAS o microfone com AEC/NS/AGC ativos e NUNCA conecta a um renderer local.
        try {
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
        } catch (_) {
          // Fallback simples compatível com drivers de microfone Windows/Desktop
          _localStream = await navigator.mediaDevices.getUserMedia({
            'audio': true,
            'video': false,
          });
        }
        micOk = true;
        _applyMuteState();
        _status = _isMuted ? VoiceStatus.muted : VoiceStatus.active;
        _statusMessage = _isMuted ? 'Microfone mutado' : 'Voz ativa na sala';
      }
    } catch (_) {
      _status = VoiceStatus.unavailable;
      _statusMessage =
          'Microfone indisponível (modo escuta ativo — você pode ouvir a sala).';
    }

    if (_isDisposed) {
      await disposeVoice(notify: false);
      return;
    }

    // Reaplica saída de áudio (viva-voz / Bluetooth) após getUserMedia no Android/iOS
    await _applySpeakerphoneRoute();

    _isInitialized = true;
    _startStatsPolling();
    notifyListeners();

    // Avisa o servidor que o subsistema de voz (microfone ou modo escuta) está pronto!
    _signalSender?.call({'type': 'voice_ready', 'hasMic': micOk});

    // Reprocessa quaisquer peers/sinais que chegaram durante o diálogo de permissão!
    final queuedPeers = _bufferedPeerJoins.toList();
    _bufferedPeerJoins.clear();
    for (final pid in queuedPeers) {
      await onPeerJoined(pid);
    }

    final queuedSignals = List<Map<String, dynamic>>.from(_bufferedSignals);
    _bufferedSignals.clear();
    for (final sig in queuedSignals) {
      await handleSignal(sig);
    }
  }

  Future<void> _configureNativeAudioOutput() async {
    if (kIsWeb) return;
    try {
      if (WebRTC.platformIsAndroid) {
        await Helper.setAndroidAudioConfiguration(
          AndroidAudioConfiguration.communication,
        );
      } else if (WebRTC.platformIsIOS) {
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
      }
    } catch (_) {}
  }

  Future<void> _applySpeakerphoneRoute() async {
    if (kIsWeb || (!WebRTC.platformIsAndroid && !WebRTC.platformIsIOS)) return;
    try {
      if (_speakerphoneOn) {
        await Helper.setSpeakerphoneOnButPreferBluetooth();
      } else {
        await Helper.setSpeakerphoneOn(false);
      }
    } catch (_) {
      try {
        await Helper.setSpeakerphoneOn(_speakerphoneOn);
      } catch (_) {}
    }
  }

  Future<void> toggleSpeakerphone() async {
    _speakerphoneOn = !_speakerphoneOn;
    await _applySpeakerphoneRoute();
    notifyListeners();
  }

  void _startStatsPolling() {
    _levelPollTimer?.cancel();
    _levelPollTimer = Timer.periodic(
      const Duration(milliseconds: 90),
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
          : 'Modo escuta ativo (sem microfone)';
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
    if (_isDisposed || _selfId == null || peerId.isEmpty || peerId == _selfId) {
      return null;
    }

    final existing = _peers[peerId];
    if (existing != null) return existing;

    final inflight = _peerCreating[peerId];
    if (inflight != null) return inflight.future;

    final completer = Completer<RTCPeerConnection?>();
    _peerCreating[peerId] = completer;

    try {
      final config = <String, dynamic>{
        'iceServers': _iceServers,
        'sdpSemantics': 'unified-plan',
        'iceCandidatePoolSize': 2,
      };

      final pc = await createPeerConnection(config);
      if (_isDisposed) {
        await pc.close();
        completer.complete(null);
        return null;
      }

      _peers[peerId] = pc;
      _remoteDescSet[peerId] = false;

      final local = _localStream;
      if (local != null && local.getAudioTracks().isNotEmpty) {
        for (final track in local.getAudioTracks()) {
          await pc.addTrack(track, local);
        }
      } else {
        // Modo somente escuta (ex.: sem microfone): ainda negocia recebimento de áudio!
        try {
          await pc.addTransceiver(
            kind: RTCRtpMediaType.RTCRtpMediaTypeAudio,
            init: RTCRtpTransceiverInit(
              direction: TransceiverDirection.RecvOnly,
            ),
          );
        } catch (_) {}
      }

      pc.onIceCandidate = (RTCIceCandidate candidate) {
        if (candidate.candidate == null || candidate.candidate!.isEmpty) return;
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
        if (_isDisposed || peerId == _selfId) return;
        if (event.track.kind != 'audio') return;

        // Garante que a faixa de áudio recebida esteja habilitada no mixer.
        event.track.enabled = true;

        MediaStream remoteStream;
        if (event.streams.isNotEmpty) {
          remoteStream = event.streams.first;
        } else {
          remoteStream = _remoteStreams[peerId] ??
              await createLocalMediaStream('remote_audio_$peerId');
          await remoteStream.addTrack(event.track);
        }

        if (_localStream != null && remoteStream.id == _localStream!.id) return;
        _remoteStreams[peerId] = remoteStream;

        for (final t in remoteStream.getAudioTracks()) {
          t.enabled = true;
        }

        final renderer = _audioRenderers[peerId] ?? RTCVideoRenderer();
        if (!_audioRenderers.containsKey(peerId)) {
          await renderer.initialize();
          _audioRenderers[peerId] = renderer;
        }
        renderer.srcObject = remoteStream;
        await _applySpeakerphoneRoute();
        notifyListeners();
      };

      void handleConnectionChange(bool connected, bool failed) {
        if (_isDisposed) return;
        if (connected) {
          _connectedPeerIds.add(peerId);
          unawaited(_applySpeakerphoneRoute());
        } else if (failed) {
          _connectedPeerIds.remove(peerId);
          unawaited(_resetAndRetryPeer(peerId));
        }
        notifyListeners();
      }

      pc.onIceConnectionState = (RTCIceConnectionState state) {
        final isConn =
            state == RTCIceConnectionState.RTCIceConnectionStateConnected ||
                state == RTCIceConnectionState.RTCIceConnectionStateCompleted;
        final isFail =
            state == RTCIceConnectionState.RTCIceConnectionStateFailed ||
                state == RTCIceConnectionState.RTCIceConnectionStateClosed;
        handleConnectionChange(isConn, isFail);
      };

      pc.onConnectionState = (RTCPeerConnectionState state) {
        final isConn =
            state == RTCPeerConnectionState.RTCPeerConnectionStateConnected;
        final isFail =
            state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
                state == RTCPeerConnectionState.RTCPeerConnectionStateClosed;
        handleConnectionChange(isConn, isFail);
      };

      completer.complete(pc);
      notifyListeners();
      return pc;
    } catch (_) {
      completer.complete(null);
      return null;
    } finally {
      _peerCreating.remove(peerId);
    }
  }

  Future<void> _resetAndRetryPeer(String peerId) async {
    final shouldReconnect = _knownPeerIds.contains(peerId);
    await removePeer(peerId, forgetKnown: false);
    if (!shouldReconnect || _isDisposed || !_isInitialized || _selfId == null) {
      return;
    }
    if (shouldInitiateOffer(_selfId!, peerId)) {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!_isDisposed && _knownPeerIds.contains(peerId)) {
        await onPeerJoined(peerId);
      }
    }
  }

  Future<void> _flushPendingIce(String peerId, RTCPeerConnection pc) async {
    final queued = _pendingIce.remove(peerId);
    if (queued == null || queued.isEmpty) return;
    for (final c in queued) {
      try {
        await pc.addCandidate(c);
      } catch (_) {}
    }
  }

  Future<void> onPeerJoined(String peerId) async {
    if (_isDisposed || peerId.isEmpty) return;
    if (!_isInitialized || _selfId == null) {
      _bufferedPeerJoins.add(peerId);
      return;
    }
    if (peerId == _selfId) return;

    _knownPeerIds.add(peerId);

    // Regra anti-glare: apenas o peer de ID lexicograficamente menor envia a oferta!
    if (!shouldInitiateOffer(_selfId!, peerId)) {
      // Peer passivo apenas prepara a conexão (se ainda não existir) e aguarda o rtc_offer.
      await _getOrCreatePeer(peerId);
      return;
    }

    // Evita enviar ofertas duplicadas para o mesmo peer já em negociação/conectado.
    if (_offeredPeerIds.contains(peerId) && _peers.containsKey(peerId)) {
      return;
    }
    _offeredPeerIds.add(peerId);

    try {
      final pc = await _getOrCreatePeer(peerId);
      if (pc == null) {
        _offeredPeerIds.remove(peerId);
        return;
      }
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
    } catch (_) {
      _offeredPeerIds.remove(peerId);
    }
  }

  Future<void> handleSignal(Map<String, dynamic> msg) async {
    if (_isDisposed) return;
    final type = msg['type'] as String? ?? '';
    final fromId = msg['from'] as String? ?? '';
    if (fromId.isEmpty) return;

    if (!_isInitialized || _selfId == null) {
      _bufferedSignals.add(Map<String, dynamic>.from(msg));
      return;
    }
    if (fromId == _selfId) return;

    _knownPeerIds.add(fromId);

    try {
      if (type == 'rtc_offer') {
        final pc = await _getOrCreatePeer(fromId);
        if (pc == null) return;

        // Proteção extra (Polite Peer Rollback) caso haja oferta concorrente
        if (pc.signalingState ==
            RTCSignalingState.RTCSignalingStateHaveLocalOffer) {
          if (shouldInitiateOffer(_selfId!, fromId)) {
            // Somos o iniciador determinístico -> ignoramos a oferta concorrente
            return;
          }
          try {
            await pc.setLocalDescription(RTCSessionDescription('', 'rollback'));
          } catch (_) {}
        }

        await pc.setRemoteDescription(
          RTCSessionDescription(
              msg['sdp'] as String?, msg['sdpType'] as String?),
        );
        _remoteDescSet[fromId] = true;
        await _flushPendingIce(fromId, pc);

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
        if (pc != null &&
            pc.signalingState ==
                RTCSignalingState.RTCSignalingStateHaveLocalOffer) {
          await pc.setRemoteDescription(
            RTCSessionDescription(
                msg['sdp'] as String?, msg['sdpType'] as String?),
          );
          _remoteDescSet[fromId] = true;
          await _flushPendingIce(fromId, pc);
        }
      } else if (type == 'rtc_ice') {
        final cand = msg['candidate'] as Map<String, dynamic>?;
        if (cand == null) return;
        final ice = RTCIceCandidate(
          cand['candidate'] as String?,
          cand['sdpMid'] as String?,
          (cand['sdpMLineIndex'] as num?)?.toInt(),
        );
        final pc = _peers[fromId];
        if (pc != null && _remoteDescSet[fromId] == true) {
          await pc.addCandidate(ice);
        } else {
          (_pendingIce[fromId] ??= []).add(ice);
        }
      }
    } catch (_) {}
  }

  Future<void> removePeer(String peerId, {bool forgetKnown = true}) async {
    if (forgetKnown) {
      _knownPeerIds.remove(peerId);
    }
    _connectedPeerIds.remove(peerId);
    _offeredPeerIds.remove(peerId);
    _remoteDescSet.remove(peerId);
    _pendingIce.remove(peerId);
    _peerAudioLevels.remove(peerId);

    final pc = _peers.remove(peerId);
    if (pc != null) {
      try {
        await pc.close();
      } catch (_) {}
    }
    final stream = _remoteStreams.remove(peerId);
    if (stream != null) {
      try {
        await stream.dispose();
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

  Future<void> disposeVoice({bool notify = true, bool clearBuffers = true}) async {
    _isInitialized = false;
    _levelPollTimer?.cancel();
    _levelPollTimer = null;
    if (clearBuffers) {
      _bufferedPeerJoins.clear();
      _bufferedSignals.clear();
    }
    _knownPeerIds.clear();
    _connectedPeerIds.clear();
    _offeredPeerIds.clear();
    _remoteDescSet.clear();
    _pendingIce.clear();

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
