import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../../core/network/lan_discovery_service.dart';
import '../../../core/network/network_info_service.dart';
import '../engine/game_engine.dart';
import '../models/game_models.dart';
import 'local_host_server.dart';

LocalHostServer createLocalHostServer() => _IoLocalHostServer();

class _IoLocalHostServer implements LocalHostServer {
  final GameEngine _engine = GameEngine();
  final Map<String, WebSocket> _socketsByPlayerId = {};
  final Map<String, double> _voiceLevelsByPlayerId = {};

  HttpServer? _httpServer;
  RawDatagramSocket? _udpSocket;
  Timer? _beaconTimer;
  Timer? _botTimer;

  GameState? _state;

  @override
  bool get isRunning => _httpServer != null;

  @override
  GameState? get authoritativeState => _state;

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    return List.generate(4, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  @override
  Future<StartedHostInfo> start({
    required String roomName,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    required NetworkConnectionType preferredConnection,
    int port = LocalHostServer.defaultPort,
  }) async {
    await stop();

    final primaryAddr = await NetworkInfoService.pickPrimaryAddress(
      preferred: preferredConnection,
    );

    HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    } catch (_) {
      server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    }
    _httpServer = server;

    final roomCode = _generateRoomCode();
    _state = _engine.createLobby(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: primaryAddr.ip,
      hostPort: server.port,
      connectionType: primaryAddr.type,
      targetPlayerCount: targetPlayerCount,
      hostId: hostId,
      hostName: hostName,
    );

    server.listen(_handleHttpRequest, onError: (_) {});
    await _startUdpBeacon();

    _botTimer = Timer.periodic(
      const Duration(milliseconds: 1200),
      (_) => _tickBots(),
    );

    return StartedHostInfo(
      roomCode: roomCode,
      hostIp: primaryAddr.ip,
      port: server.port,
      connectionType: primaryAddr.type,
    );
  }

  Future<void> _startUdpBeacon() async {
    try {
      _udpSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        LanDiscoveryService.discoveryPort,
        reuseAddress: true,
      );
      _udpSocket!.broadcastEnabled = true;
      _udpSocket!.listen((event) {
        if (event != RawSocketEvent.read) return;
        final dg = _udpSocket?.receive();
        if (dg == null) return;
        try {
          final msg = utf8.decode(dg.data);
          if (msg == LanDiscoveryService.probePayload) {
            _sendBeaconTo(dg.address, dg.port);
          }
        } catch (_) {}
      }, onError: (_) {});
    } catch (_) {
      try {
        _udpSocket = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4,
          0,
          reuseAddress: true,
        );
        _udpSocket!.broadcastEnabled = true;
      } catch (_) {}
    }

    _broadcastBeacon();
    _beaconTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => _broadcastBeacon(),
    );
  }

  Map<String, dynamic> _beaconMap() {
    final s = _state!;
    final hostPlayer = s.players.firstWhere(
      (p) => p.isHost,
      orElse: () => s.players.first,
    );
    return {
      'type': 'mesa_hub_room_beacon',
      'gameId': 'detetive_forense',
      'roomCode': s.roomCode,
      'roomName': s.roomName,
      'hostName': hostPlayer.name,
      'hostIp': s.hostIp,
      'port': s.hostPort,
      'currentPlayers': s.players.length,
      'maxPlayers': s.targetPlayerCount,
      'connectionType': s.connectionType.name,
      'started': s.phase != GamePhase.lobby,
    };
  }

  void _sendBeaconTo(InternetAddress address, int port) {
    final socket = _udpSocket;
    if (socket == null || _state == null) return;
    try {
      final bytes = utf8.encode(jsonEncode(_beaconMap()));
      socket.send(bytes, address, port);
    } catch (_) {}
  }

  Future<void> _broadcastBeacon() async {
    if (_udpSocket == null || _state == null) return;
    final targets = <InternetAddress>{InternetAddress('255.255.255.255')};
    try {
      final parts = _state!.hostIp.split('.');
      if (parts.length == 4) {
        targets.add(InternetAddress('${parts[0]}.${parts[1]}.${parts[2]}.255'));
      }
    } catch (_) {}
    for (final t in targets) {
      _sendBeaconTo(t, LanDiscoveryService.discoveryPort);
    }
  }

  Future<void> _handleHttpRequest(HttpRequest request) async {
    try {
      request.response.headers
        ..set('Access-Control-Allow-Origin', '*')
        ..set('Access-Control-Allow-Methods', 'GET, OPTIONS');

      if (request.uri.path == '/info') {
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(_beaconMap()));
        await request.response.close();
        return;
      }

      if (request.uri.path == '/ws' &&
          WebSocketTransformer.isUpgradeRequest(request)) {
        final socket = await WebSocketTransformer.upgrade(request);
        _attachClientSocket(socket);
        return;
      }

      request.response.statusCode = HttpStatus.ok;
      request.response.write('Deception Wi-Fi Host');
      await request.response.close();
    } catch (_) {
      try {
        await request.response.close();
      } catch (_) {}
    }
  }

  void _attachClientSocket(WebSocket socket) {
    String? boundPlayerId;

    socket.listen(
      (rawData) {
        try {
          final decoded = jsonDecode(rawData as String);
          if (decoded is! Map<String, dynamic>) return;
          final type = decoded['type'] as String? ?? '';

          if (type == 'join') {
            final incomingGameId = decoded['gameId'] as String?;
            if (incomingGameId != null &&
                incomingGameId.isNotEmpty &&
                incomingGameId != 'detetive_forense') {
              socket.add(jsonEncode({
                'type': 'error',
                'message':
                    'Esta sala é de Deception. Abra Deception no Hub para entrar.',
              }));
              unawaited(socket.close());
              return;
            }
            final pid = decoded['playerId'] as String? ?? '';
            final name = decoded['name'] as String? ?? 'Detetive';
            if (pid.isEmpty || _state == null) return;

            final alreadyExists = _state!.players.any((p) => p.id == pid);
            if (!alreadyExists) {
              final res = _engine.addPlayer(_state!, playerId: pid, name: name);
              if (!res.isOk) {
                socket.add(jsonEncode({'type': 'error', 'message': res.error}));
                return;
              }
              _state = res.state;
            } else {
              // Reconexão do mesmo jogador (inclusive do próprio anfitrião)
              _state = _state!.copyWith(
                players: _state!.players
                    .map((p) =>
                        p.id == pid ? p.copyWith(isConnected: true) : p)
                    .toList(),
              );
            }

            boundPlayerId = pid;
            _socketsByPlayerId[pid] = socket;
            _broadcastState();
            // Informa pares conectados para iniciar handshake de voz WebRTC P2P local
            _notifyVoicePeerJoined(pid);
            return;
          }

          // Cliente confirma que inicializou áudio/microfone -> sincroniza pares de voz
          if (type == 'voice_ready') {
            if (boundPlayerId != null) {
              _notifyVoicePeerJoined(boundPlayerId!);
            }
            return;
          }

          // Sinalização WebRTC P2P na LAN/Wi-Fi (áudio local sem servidor externo e sem retorno!)
          if (type == 'rtc_offer' ||
              type == 'rtc_answer' ||
              type == 'rtc_ice') {
            final toId = decoded['to'] as String?;
            if (toId != null && boundPlayerId != null && toId != boundPlayerId) {
              final targetSocket = _socketsByPlayerId[toId];
              if (targetSocket != null) {
                targetSocket.add(jsonEncode({
                  ...decoded,
                  'from': boundPlayerId,
                }));
              }
            }
            return;
          }

          // Atividade vocal leve em tempo real (para sobreposição estilo Discord)
          if (type == 'voice_activity') {
            if (boundPlayerId != null) {
              final level =
                  ((decoded['level'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0);
              final isSpeaking = decoded['isSpeaking'] as bool? ?? false;
              final player = _state?.playerById(boundPlayerId);
              if (!isSpeaking || (player?.isMuted ?? false) || level <= 0.01) {
                _voiceLevelsByPlayerId.remove(boundPlayerId);
              } else {
                _voiceLevelsByPlayerId[boundPlayerId!] = level;
              }
              _broadcastVoiceLevels();
            }
            return;
          }

          if (boundPlayerId != null) {
            handleActionFromPlayer(boundPlayerId!, decoded);
          }
        } catch (_) {}
      },
      onDone: () {
        if (boundPlayerId != null && _state != null) {
          final pid = boundPlayerId!;
          _socketsByPlayerId.remove(pid);
          _voiceLevelsByPlayerId.remove(pid);
          _state = _engine.removePlayer(_state!, pid).state;
          _broadcastState();
          _broadcastVoiceLevels();
          _notifyVoicePeerLeft(pid);
        }
      },
      onError: (_) {},
    );
  }

  void _notifyVoicePeerJoined(String joinedId) {
    for (final entry in _socketsByPlayerId.entries) {
      if (entry.key == joinedId) continue;
      try {
        entry.value.add(jsonEncode({
          'type': 'rtc_peer_joined',
          'peerId': joinedId,
        }));
      } catch (_) {}
    }
  }

  void _notifyVoicePeerLeft(String leftId) {
    for (final entry in _socketsByPlayerId.entries) {
      try {
        entry.value.add(jsonEncode({
          'type': 'rtc_peer_left',
          'peerId': leftId,
        }));
      } catch (_) {}
    }
  }

  @override
  void handleActionFromPlayer(String playerId, Map<String, dynamic> payload) {
    if (_state == null) return;
    final type = payload['type'] as String? ?? '';
    EngineResult res = EngineResult(_state!);

    switch (type) {
      case 'update_target_count':
        if (_state!.playerById(playerId)?.isHost == true) {
          res = _engine.updateTargetPlayerCount(
            _state!,
            (payload['count'] as num).toInt(),
          );
        }
        break;
      case 'add_bot':
        if (_state!.playerById(playerId)?.isHost == true) {
          final botNum = _state!.players.length + 1;
          res = _engine.addPlayer(
            _state!,
            playerId: 'bot_${DateTime.now().microsecondsSinceEpoch}_$botNum',
            name: 'Detetive Bot $botNum',
            isBot: true,
          );
        }
        break;
      case 'fill_bots':
        if (_state!.playerById(playerId)?.isHost == true) {
          var cur = _state!;
          while (cur.players.length < cur.targetPlayerCount) {
            final botNum = cur.players.length + 1;
            final r = _engine.addPlayer(
              cur,
              playerId: 'bot_${DateTime.now().microsecondsSinceEpoch}_$botNum',
              name: 'Detetive Bot $botNum',
              isBot: true,
            );
            if (!r.isOk) break;
            cur = r.state;
          }
          res = EngineResult(cur);
        }
        break;
      case 'remove_player':
        if (_state!.playerById(playerId)?.isHost == true) {
          res = _engine.removePlayer(_state!, payload['targetId'] as String);
        }
        break;
      case 'start_game':
        if (_state!.playerById(playerId)?.isHost == true) {
          res = _engine.startGame(_state!);
        }
        break;
      case 'reset_to_lobby':
        if (_state!.playerById(playerId)?.isHost == true) {
          res = EngineResult(_engine.resetToLobby(_state!));
        }
        break;
      case 'toggle_mute':
        final muted = payload['isMuted'] as bool? ?? false;
        res = _engine.toggleMute(_state!, playerId, muted);
        if (muted) {
          _voiceLevelsByPlayerId.remove(playerId);
          _broadcastVoiceLevels();
        }
        break;
      case 'chat':
        res = _engine.addChatMessage(
          _state!,
          senderId: playerId,
          text: payload['text'] as String? ?? '',
        );
        break;
      case 'confirm_role_seen':
        res = _engine.confirmRoleSeen(_state!, playerId);
        break;
      case 'accomplice_suggest_crime':
        res = _engine.accompliceSuggestCrime(
          _state!,
          playerId: playerId,
          weaponId: payload['weaponId'] as String,
          clueId: payload['clueId'] as String,
        );
        break;
      case 'murderer_select_crime':
        res = _engine.murdererSelectCrime(
          _state!,
          playerId: playerId,
          weaponId: payload['weaponId'] as String,
          clueId: payload['clueId'] as String,
        );
        break;
      case 'witness_confirm_seen':
        res = _engine.witnessConfirmSeen(_state!, playerId);
        break;
      case 'scientist_setup_round1':
        final rawScenes =
            (payload['sceneOptionIndices'] as Map<String, dynamic>?) ?? {};
        res = _engine.scientistSubmitRound1Setup(
          _state!,
          playerId: playerId,
          causeOptionIndex: (payload['causeOptionIndex'] as num).toInt(),
          selectedLocationTileId: payload['selectedLocationTileId'] as String,
          locationOptionIndex: (payload['locationOptionIndex'] as num).toInt(),
          sceneOptionIndices: rawScenes.map(
            (k, v) => MapEntry(k, (v as num).toInt()),
          ),
        );
        break;
      case 'finish_speaking_turn':
        res = _engine.finishSpeakingTurn(_state!, playerId);
        break;
      case 'scientist_place_next_tile':
        res = _engine.scientistPlaceNextRoundTile(
          _state!,
          playerId: playerId,
          optionIndex: (payload['optionIndex'] as num).toInt(),
        );
        break;
      case 'submit_accusation':
        res = _engine.submitBadgeAccusation(
          _state!,
          accuserId: playerId,
          targetPlayerId: payload['targetPlayerId'] as String,
          weaponId: payload['weaponId'] as String,
          clueId: payload['clueId'] as String,
        );
        break;
      case 'event_countdown':
        final rawOpts =
            (payload['newTileOptionIndices'] as Map<String, dynamic>?) ?? {};
        res = _engine.resolveCountdownEvent(
          _state!,
          playerId: playerId,
          replaceBoardTileIds:
              (payload['replaceBoardTileIds'] as List<dynamic>).cast<String>(),
          newTileOptionIndices: rawOpts.map(
            (k, v) => MapEntry(k, (v as num).toInt()),
          ),
        );
        break;
      case 'event_excluded_evidence':
        res = _engine.resolveExcludedEvidencePick(
          _state!,
          playerId: playerId,
          clueId: payload['clueId'] as String,
        );
        break;
      case 'event_false_clue':
        res = _engine.resolveFalseClueEvent(
          _state!,
          playerId: playerId,
          boardTileId: payload['boardTileId'] as String,
          newOptionIndex: (payload['newOptionIndex'] as num).toInt(),
        );
        break;
      case 'event_valuable_clue':
        res = _engine.resolveValuableClueEvent(
          _state!,
          playerId: playerId,
          chosenNewTileId: payload['chosenNewTileId'] as String,
          replaceBoardTileId: payload['replaceBoardTileId'] as String,
          newOptionIndex: (payload['newOptionIndex'] as num).toInt(),
        );
        break;
      case 'event_secret_testimony_witness':
        res = _engine.resolveSecretTestimonyWitnessPick(
          _state!,
          playerId: playerId,
          boardTileId: payload['boardTileId'] as String,
        );
        break;
      case 'event_secret_testimony_scientist':
        res = _engine.resolveSecretTestimonyScientistMark(
          _state!,
          playerId: playerId,
          optionIndex: (payload['optionIndex'] as num).toInt(),
        );
        break;
      case 'accomplice_suggest_witness':
        res = _engine.accompliceSuggestWitness(
          _state!,
          playerId: playerId,
          suspectedWitnessId: payload['suspectedWitnessId'] as String,
        );
        break;
      case 'murderer_guess_witness':
        res = _engine.murdererGuessWitness(
          _state!,
          playerId: playerId,
          suspectedWitnessId: payload['suspectedWitnessId'] as String,
        );
        break;
    }

    if (!res.isOk) {
      final sock = _socketsByPlayerId[playerId];
      if (sock != null) {
        try {
          sock.add(jsonEncode({'type': 'error', 'message': res.error}));
        } catch (_) {}
      }
      return;
    }

    _state = res.state;
    _broadcastState();
  }

  void _tickBots() {
    if (_state == null) return;
    final stepped = _engine.stepBotIfNeeded(_state!);
    if (stepped != null) {
      _state = stepped;
      _broadcastState();
    }
  }

  void _broadcastVoiceLevels() {
    final msg = jsonEncode({
      'type': 'voice_levels',
      'levels': _voiceLevelsByPlayerId,
    });
    for (final sock in _socketsByPlayerId.values.toList()) {
      try {
        sock.add(msg);
      } catch (_) {}
    }
  }

  void _broadcastState() {
    if (_state == null) return;
    for (final entry in _socketsByPlayerId.entries.toList()) {
      final filtered = _state!.forPlayer(entry.key);
      try {
        entry.value.add(jsonEncode({
          'type': 'state',
          'gameId': 'detetive_forense',
          'state': filtered.toJson(),
        }));
      } catch (_) {}
    }
  }

  @override
  Future<void> stop() async {
    _botTimer?.cancel();
    _botTimer = null;
    _beaconTimer?.cancel();
    _beaconTimer = null;
    try {
      _udpSocket?.close();
    } catch (_) {}
    _udpSocket = null;
    _voiceLevelsByPlayerId.clear();
    final sockets = _socketsByPlayerId.values.toList();
    _socketsByPlayerId.clear();
    for (final sock in sockets) {
      try {
        await sock.close();
      } catch (_) {}
    }
    try {
      await _httpServer?.close(force: true);
    } catch (_) {}
    _httpServer = null;
    _state = null;
  }
}
