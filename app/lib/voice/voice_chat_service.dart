import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

typedef VoiceSignalSender = void Function(Map<String, dynamic> signal);

enum VoiceStatus {
  idle,
  initializing,
  active,
  muted,
  unavailable,
}

/// Chat de voz integrado peer-to-peer operando 100% na rede Wi-Fi/LAN local.
/// Não envia áudio nem metadados para nenhum servidor externo (iceServers vazio).
class VoiceChatService extends ChangeNotifier {
  MediaStream? _localStream;
  final Map<String, RTCPeerConnection> _peers = {};
  final Map<String, RTCVideoRenderer> _audioRenderers = {};

  VoiceSignalSender? _signalSender;
  String? _selfId;
  bool _isMuted = false;
  bool _isDisposed = false;
  VoiceStatus _status = VoiceStatus.idle;
  String? _statusMessage;

  @override
  void notifyListeners() {
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  bool get isMuted => _isMuted;
  VoiceStatus get status => _status;
  String? get statusMessage => _statusMessage;
  int get connectedPeersCount => _peers.length;
  bool get hasMicrophone => _localStream != null;

  Future<void> initialize({
    required String selfId,
    required VoiceSignalSender signalSender,
  }) async {
    await disposeVoice();
    _selfId = selfId;
    _signalSender = signalSender;
    _status = VoiceStatus.initializing;
    _statusMessage = 'Ativando microfone para chat de voz...';
    notifyListeners();

    try {
      // Solicita permissão explícita no Android/iOS (apenas microfone, nada extra).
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
    } catch (e) {
      // Caso o dispositivo não tenha microfone ou navegador bloqueie em HTTP local
      _status = VoiceStatus.unavailable;
      _statusMessage = 'Microfone indisponível neste dispositivo (modo somente escuta).';
      notifyListeners();
    }
  }

  void toggleMute() {
    setMuted(!_isMuted);
  }

  void setMuted(bool muted) {
    _isMuted = muted;
    _applyMuteState();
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

  /// Chamado quando um novo jogador entra na sala: o par com ID lexicograficamente menor inicia a oferta.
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
    for (final peerId in _peers.keys.toList()) {
      await removePeer(peerId);
    }
    final stream = _localStream;
    _localStream = null;
    if (stream != null) {
      for (final track in stream.getTracks()) {
        try {
          await track.stop();
        } catch (_) {}
      }
      try {
        await stream.dispose();
      } catch (_) {}
    }
    _signalSender = null;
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
