import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'p2p_mqtt_signaling.dart';

/// Configuração ICE (STUN públicos + TURN opcional para redes 4G/5G com CGNAT estrito).
class P2pIceConfig {
  final String? turnUrl;
  final String? turnUsername;
  final String? turnCredential;

  const P2pIceConfig({
    this.turnUrl,
    this.turnUsername,
    this.turnCredential,
  });

  List<Map<String, dynamic>> toIceServersList() {
    final iceServers = <Map<String, dynamic>>[
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun.cloudflare.com:3478'},
      {'urls': 'stun:global.stun.twilio.com:3478'},
    ];
    final cleanTurn = turnUrl?.trim() ?? '';
    if (cleanTurn.isNotEmpty) {
      iceServers.add({
        'urls': cleanTurn,
        if ((turnUsername ?? '').trim().isNotEmpty)
          'username': turnUsername!.trim(),
        if ((turnCredential ?? '').trim().isNotEmpty)
          'credential': turnCredential!.trim(),
      });
    }
    return iceServers;
  }

  Map<String, dynamic> toRtcConfiguration() {
    return {
      'iceServers': toIceServersList(),
      'sdpSemantics': 'unified-plan',
    };
  }
}

/// Helper que divide e remonta mensagens JSON grandes (> 12 KB) no `RTCDataChannel`
/// para suportar todos os jogos do Hub sem limite de tamanho de pacote SCTP.
class P2pMessageChunker {
  static const int maxChunkChars = 12000;
  final Map<String, Map<int, String>> _buffers = {};
  final Map<String, int> _expectedTotals = {};
  int _chunkSeq = 0;

  List<String> encode(Map<String, dynamic> payload) {
    final raw = jsonEncode(payload);
    if (raw.length <= maxChunkChars) return [raw];
    _chunkSeq++;
    final cid = 'c_${DateTime.now().microsecondsSinceEpoch}_$_chunkSeq';
    final total = (raw.length / maxChunkChars).ceil();
    final parts = <String>[];
    for (int i = 0; i < total; i++) {
      final start = i * maxChunkChars;
      final end = min(start + maxChunkChars, raw.length);
      parts.add(jsonEncode({
        '__p2p_chunk__': true,
        'cid': cid,
        'i': i,
        'n': total,
        'd': raw.substring(start, end),
      }));
    }
    return parts;
  }

  Map<String, dynamic>? feed(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['__p2p_chunk__'] != true) return decoded;

      final cid = decoded['cid'] as String? ?? '';
      final i = decoded['i'] as int? ?? 0;
      final n = decoded['n'] as int? ?? 1;
      final d = decoded['d'] as String? ?? '';
      if (cid.isEmpty || n <= 0) return null;

      final map = _buffers.putIfAbsent(cid, () => <int, String>{});
      _expectedTotals[cid] = n;
      map[i] = d;

      if (map.length < n) return null;

      final sb = StringBuffer();
      for (int idx = 0; idx < n; idx++) {
        sb.write(map[idx] ?? '');
      }
      _buffers.remove(cid);
      _expectedTotals.remove(cid);

      final full = jsonDecode(sb.toString());
      return full is Map<String, dynamic> ? full : null;
    } catch (_) {
      return null;
    }
  }

  void clear() {
    _buffers.clear();
    _expectedTotals.clear();
  }
}

/// Anfitrião P2P Online via WebRTC `RTCDataChannel` + sinalização estilo Trystero (MQTT multi-relay).
///
/// Cada cliente remoto conecta diretamente ao Anfitrião por um `RTCDataChannel` confiável
/// e recebe/envia exatamente o mesmo protocolo JSON usado no WebSocket Wi-Fi local.
class P2pOnlineHost {
  final String gameId;
  final String roomCode;
  final String hostPeerId;
  final String roomName;
  final String hostName;
  final P2pIceConfig iceConfig;
  final void Function(String peerId, Map<String, dynamic> message)
      onPeerMessage;
  final void Function(String peerId) onPeerDisconnected;
  final void Function(String status)? onStatusChanged;

  TrysteroMqttSignalingBus? _signaling;
  StreamSubscription<P2pSignalMessage>? _sigSub;
  final Map<String, RTCPeerConnection> _pcs = {};
  final Map<String, RTCDataChannel> _channels = {};
  final Map<String, bool> _remoteDescSet = {};
  final Map<String, List<RTCIceCandidate>> _pendingIce = {};
  final Map<String, P2pMessageChunker> _chunkers = {};
  final Map<String, Timer> _disconnectTimers = {};

  bool _running = false;
  String _statusText = 'Desconectado';

  P2pOnlineHost({
    required this.gameId,
    required String roomCode,
    required this.hostPeerId,
    required this.roomName,
    required this.hostName,
    required this.onPeerMessage,
    required this.onPeerDisconnected,
    this.onStatusChanged,
    this.iceConfig = const P2pIceConfig(),
  }) : roomCode = roomCode.trim().toUpperCase();

  bool get isRunning => _running;
  String get statusText => _statusText;
  List<String> get connectedRelayNames =>
      _signaling?.connectedRelayNames ?? const [];
  List<String> get connectedPeerIds => _channels.entries
      .where((e) => e.value.state == RTCDataChannelState.RTCDataChannelOpen)
      .map((e) => e.key)
      .toList(growable: false);

  void _setStatus(String s) {
    _statusText = s;
    onStatusChanged?.call(s);
  }

  Future<bool> start() async {
    await stop();
    _setStatus('Conectando aos relays P2P (Trystero/MQTT)...');
    final bus = TrysteroMqttSignalingBus(
      gameId: gameId,
      roomCode: roomCode,
      selfPeerId: hostPeerId,
      onRelaysChanged: () {
        if (!_running) return;
        final names = _signaling?.connectedRelayNames ?? const [];
        if (names.isNotEmpty) {
          _setStatus(
              'Online P2P ativo (Relays: ${names.join(', ')}) • Código $roomCode');
        }
      },
    );
    _signaling = bus;

    final ok = await bus.connect(timeout: const Duration(seconds: 9));
    if (!ok) {
      _setStatus('Sem resposta dos relays públicos. Verifique sua internet.');
      await stop();
      return false;
    }

    _running = true;
    _sigSub = bus.onSignal.listen(_onSignal);
    final relays = bus.connectedRelayNames.join(', ');
    _setStatus('Online P2P ativo (Relays: $relays) • Código $roomCode');
    return true;
  }

  Future<void> _onSignal(P2pSignalMessage msg) async {
    if (!_running) return;
    final from = msg.from;

    if (msg.type == 'p2p_ping') {
      _signaling?.send(
        toPeerId: from,
        type: 'p2p_pong',
        data: {
          'gameId': gameId,
          'roomCode': roomCode,
          'roomName': roomName,
          'hostName': hostName,
          'hostPeerId': hostPeerId,
        },
      );
      return;
    }

    if (msg.type == 'p2p_offer') {
      await _handleOffer(from, msg.data);
      return;
    }

    if (msg.type == 'p2p_ice') {
      final candStr = msg.data['candidate'] as String?;
      if (candStr == null) return;
      final candidate = RTCIceCandidate(
        candStr,
        msg.data['sdpMid'] as String?,
        (msg.data['sdpMLineIndex'] as num?)?.toInt(),
      );
      if (_remoteDescSet[from] == true && _pcs[from] != null) {
        try {
          await _pcs[from]!.addCandidate(candidate);
        } catch (_) {}
      } else {
        _pendingIce.putIfAbsent(from, () => []).add(candidate);
      }
    }
  }

  Future<void> _handleOffer(String clientPeerId, Map<String, dynamic> data) async {
    final sdp = data['sdp'] as String?;
    final type = data['type'] as String? ?? 'offer';
    if (sdp == null) return;

    // Fecha conexão antiga do mesmo peer se reconectar
    await _closePeer(clientPeerId, notifyDisconnect: false);

    try {
      final pc = await createPeerConnection(iceConfig.toRtcConfiguration());
      _pcs[clientPeerId] = pc;
      _remoteDescSet[clientPeerId] = false;
      _chunkers[clientPeerId] = P2pMessageChunker();

      pc.onIceCandidate = (RTCIceCandidate c) {
        if (c.candidate == null || !_running) return;
        _signaling?.send(
          toPeerId: clientPeerId,
          type: 'p2p_ice',
          data: {
            'candidate': c.candidate,
            'sdpMid': c.sdpMid,
            'sdpMLineIndex': c.sdpMLineIndex,
          },
        );
      };

      pc.onConnectionState = (RTCPeerConnectionState state) {
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          _disconnectTimers.remove(clientPeerId)?.cancel();
          return;
        }
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
          _disconnectTimers.remove(clientPeerId)?.cancel();
          unawaited(_closePeer(clientPeerId, notifyDisconnect: true));
          return;
        }
        if (state ==
            RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
          _disconnectTimers[clientPeerId]?.cancel();
          _disconnectTimers[clientPeerId] = Timer(
            const Duration(seconds: 6),
            () {
              final dcState = _channels[clientPeerId]?.state;
              if (dcState != RTCDataChannelState.RTCDataChannelOpen) {
                unawaited(_closePeer(clientPeerId, notifyDisconnect: true));
              }
            },
          );
        }
      };

      pc.onDataChannel = (RTCDataChannel dc) {
        _channels[clientPeerId] = dc;
        dc.onMessage = (RTCDataChannelMessage msg) {
          if (msg.isBinary) return;
          final chunker = _chunkers[clientPeerId];
          final decoded = chunker?.feed(msg.text);
          if (decoded != null) {
            onPeerMessage(clientPeerId, decoded);
          }
        };
        dc.onDataChannelState = (RTCDataChannelState st) {
          if (st == RTCDataChannelState.RTCDataChannelOpen) {
            _disconnectTimers.remove(clientPeerId)?.cancel();
            onStatusChanged?.call(_statusText);
          } else if (st == RTCDataChannelState.RTCDataChannelClosed) {
            unawaited(_closePeer(clientPeerId, notifyDisconnect: true));
          }
        };
      };

      await pc.setRemoteDescription(RTCSessionDescription(sdp, type));
      _remoteDescSet[clientPeerId] = true;

      final queued = _pendingIce.remove(clientPeerId) ?? const [];
      for (final c in queued) {
        try {
          await pc.addCandidate(c);
        } catch (_) {}
      }

      final answer = await pc.createAnswer();
      await pc.setLocalDescription(answer);

      _signaling?.send(
        toPeerId: clientPeerId,
        type: 'p2p_answer',
        data: {
          'sdp': answer.sdp,
          'type': answer.type ?? 'answer',
        },
      );
    } catch (_) {
      await _closePeer(clientPeerId, notifyDisconnect: false);
    }
  }

  void sendToPeer(String peerId, Map<String, dynamic> payload) {
    final dc = _channels[peerId];
    if (dc == null || dc.state != RTCDataChannelState.RTCDataChannelOpen) {
      return;
    }
    final chunker = _chunkers.putIfAbsent(peerId, P2pMessageChunker.new);
    try {
      for (final part in chunker.encode(payload)) {
        dc.send(RTCDataChannelMessage(part));
      }
    } catch (_) {}
  }

  Future<void> _closePeer(String peerId, {required bool notifyDisconnect}) async {
    _disconnectTimers.remove(peerId)?.cancel();
    final existed = _pcs.containsKey(peerId) || _channels.containsKey(peerId);
    final dc = _channels.remove(peerId);
    final pc = _pcs.remove(peerId);
    _remoteDescSet.remove(peerId);
    _pendingIce.remove(peerId);
    _chunkers.remove(peerId)?.clear();
    try {
      await dc?.close();
    } catch (_) {}
    try {
      await pc?.close();
    } catch (_) {}
    if (notifyDisconnect && existed) {
      onPeerDisconnected(peerId);
    }
  }

  Future<void> stop() async {
    _running = false;
    await _sigSub?.cancel();
    _sigSub = null;
    for (final pid in _pcs.keys.toList()) {
      await _closePeer(pid, notifyDisconnect: false);
    }
    await _signaling?.dispose();
    _signaling = null;
    _setStatus('Desconectado');
  }
}

/// Cliente P2P Online que entra numa sala remota usando apenas o Código da Sala (4-6 letras).
class P2pOnlineClient {
  final String gameId;
  final String roomCode;
  final String clientPeerId;
  final P2pIceConfig iceConfig;
  final void Function(Map<String, dynamic> message) onMessage;
  final void Function() onDisconnected;
  final void Function(String status)? onStatusChanged;

  TrysteroMqttSignalingBus? _signaling;
  StreamSubscription<P2pSignalMessage>? _sigSub;
  RTCPeerConnection? _pc;
  RTCDataChannel? _dc;
  final P2pMessageChunker _chunker = P2pMessageChunker();
  final List<RTCIceCandidate> _pendingIce = [];

  bool _remoteDescSet = false;
  bool _connected = false;
  bool _closed = false;
  String? _hostPeerId;
  String _statusText = 'Aguardando';
  String? _lastError;
  List<String> _relaysUsedSnapshot = const [];

  P2pOnlineClient({
    required this.gameId,
    required String roomCode,
    required this.clientPeerId,
    required this.onMessage,
    required this.onDisconnected,
    this.onStatusChanged,
    this.iceConfig = const P2pIceConfig(),
  }) : roomCode = roomCode.trim().toUpperCase();

  bool get isConnected => _connected;
  String get statusText => _statusText;
  String? get lastError => _lastError;
  List<String> get connectedRelayNames {
    final live = _signaling?.connectedRelayNames ?? const [];
    return live.isNotEmpty ? live : _relaysUsedSnapshot;
  }

  void _setStatus(String s) {
    _statusText = s;
    onStatusChanged?.call(s);
  }

  Future<bool> connect({Duration timeout = const Duration(seconds: 18)}) async {
    _closed = false;
    _lastError = null;
    _setStatus('Conectando aos relays P2P (Trystero/MQTT)...');

    final bus = TrysteroMqttSignalingBus(
      gameId: gameId,
      roomCode: roomCode,
      selfPeerId: clientPeerId,
    );
    _signaling = bus;

    final busOk = await bus.connect(timeout: const Duration(seconds: 8));
    if (!busOk) {
      _lastError = 'Não foi possível alcançar os relays P2P. Verifique sua internet.';
      _setStatus(_lastError!);
      await close();
      return false;
    }

    final hostFound = Completer<String?>();
    final channelOpen = Completer<bool>();

    _sigSub = bus.onSignal.listen((msg) async {
      if (_closed) return;
      if (msg.type == 'p2p_pong') {
        final hId = msg.data['hostPeerId'] as String? ?? msg.from;
        if (!hostFound.isCompleted) hostFound.complete(hId);
        return;
      }
      if (msg.type == 'p2p_answer' && msg.from == _hostPeerId) {
        final sdp = msg.data['sdp'] as String?;
        final type = msg.data['type'] as String? ?? 'answer';
        if (sdp != null && _pc != null && !_remoteDescSet) {
          try {
            await _pc!.setRemoteDescription(RTCSessionDescription(sdp, type));
            _remoteDescSet = true;
            for (final c in _pendingIce) {
              try {
                await _pc!.addCandidate(c);
              } catch (_) {}
            }
            _pendingIce.clear();
            _setStatus('Resposta recebida — abrindo túnel direto WebRTC...');
          } catch (_) {}
        }
        return;
      }
      if (msg.type == 'p2p_ice' && msg.from == _hostPeerId) {
        final candStr = msg.data['candidate'] as String?;
        if (candStr == null) return;
        final c = RTCIceCandidate(
          candStr,
          msg.data['sdpMid'] as String?,
          (msg.data['sdpMLineIndex'] as num?)?.toInt(),
        );
        if (_remoteDescSet && _pc != null) {
          try {
            await _pc!.addCandidate(c);
          } catch (_) {}
        } else {
          _pendingIce.add(c);
        }
      }
    });

    // Passo 1: Descobre o Anfitrião da sala pelo código (com 2 tentativas rápidas)
    _setStatus('Procurando sala $roomCode online...');
    bus.send(type: 'p2p_ping', data: {'gameId': gameId});
    final pingRetry = Timer(const Duration(milliseconds: 1700), () {
      if (!hostFound.isCompleted && !_closed) {
        bus.send(type: 'p2p_ping', data: {'gameId': gameId});
      }
    });

    final hostId = await hostFound.future
        .timeout(const Duration(seconds: 6), onTimeout: () => null);
    pingRetry.cancel();

    if (hostId == null || _closed) {
      _lastError =
          'Nenhuma sala P2P encontrada com o código "$roomCode". Confira o código com o Anfitrião.';
      _setStatus(_lastError!);
      await close();
      return false;
    }

    _hostPeerId = hostId;
    _setStatus('Sala encontrada! Negociando WebRTC P2P (STUN/ICE)...');

    try {
      final pc = await createPeerConnection(iceConfig.toRtcConfiguration());
      _pc = pc;

      pc.onIceCandidate = (RTCIceCandidate c) {
        if (c.candidate == null || _closed || _hostPeerId == null) return;
        bus.send(
          toPeerId: _hostPeerId,
          type: 'p2p_ice',
          data: {
            'candidate': c.candidate,
            'sdpMid': c.sdpMid,
            'sdpMLineIndex': c.sdpMLineIndex,
          },
        );
      };

      pc.onConnectionState = (RTCPeerConnectionState state) {
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
          if (!channelOpen.isCompleted) channelOpen.complete(false);
          if (_connected && !_closed) {
            _connected = false;
            onDisconnected();
          }
        }
      };

      final dcInit = RTCDataChannelInit()..ordered = true;
      final dc = await pc.createDataChannel('hub_game_channel', dcInit);
      _dc = dc;

      dc.onDataChannelState = (RTCDataChannelState st) {
        if (st == RTCDataChannelState.RTCDataChannelOpen) {
          _connected = true;
          _setStatus('Túnel P2P direto aberto!');
          if (!channelOpen.isCompleted) channelOpen.complete(true);
        } else if (st == RTCDataChannelState.RTCDataChannelClosed) {
          if (!channelOpen.isCompleted) channelOpen.complete(false);
          if (_connected && !_closed) {
            _connected = false;
            onDisconnected();
          }
        }
      };

      dc.onMessage = (RTCDataChannelMessage msg) {
        if (msg.isBinary) return;
        final decoded = _chunker.feed(msg.text);
        if (decoded != null) {
          onMessage(decoded);
        }
      };

      final offer = await pc.createOffer();
      await pc.setLocalDescription(offer);

      bus.send(
        toPeerId: hostId,
        type: 'p2p_offer',
        data: {
          'sdp': offer.sdp,
          'type': offer.type ?? 'offer',
        },
      );

      final opened = await channelOpen.future
          .timeout(timeout, onTimeout: () => false);
      if (!opened) {
        _lastError =
            'Tempo esgotado ao abrir túnel WebRTC P2P. Em 4G/5G restrito, tente configurar um servidor TURN nas opções avançadas.';
        _setStatus(_lastError!);
        await close();
        return false;
      }

      // Depois que o DataChannel abriu, encerra a sinalização do cliente:
      // 100% do tráfego do jogo agora passa direto peer-to-peer!
      _relaysUsedSnapshot = List<String>.from(bus.connectedRelayNames);
      await _sigSub?.cancel();
      _sigSub = null;
      await _signaling?.dispose();
      _signaling = null;
      return true;
    } catch (e) {
      _lastError = 'Erro ao iniciar túnel WebRTC P2P: $e';
      _setStatus(_lastError!);
      await close();
      return false;
    }
  }

  void send(Map<String, dynamic> payload) {
    final dc = _dc;
    if (dc == null || dc.state != RTCDataChannelState.RTCDataChannelOpen) {
      return;
    }
    try {
      for (final part in _chunker.encode(payload)) {
        dc.send(RTCDataChannelMessage(part));
      }
    } catch (_) {}
  }

  Future<void> close() async {
    _closed = true;
    _connected = false;
    await _sigSub?.cancel();
    _sigSub = null;
    await _signaling?.dispose();
    _signaling = null;
    try {
      await _dc?.close();
    } catch (_) {}
    _dc = null;
    try {
      await _pc?.close();
    } catch (_) {}
    _pc = null;
    _pendingIce.clear();
    _chunker.clear();
  }
}
