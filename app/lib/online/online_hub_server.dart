import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../games/coup/engine/coup_engine.dart';
import '../games/coup/models/coup_models.dart';
import '../games/detetive_forense/engine/game_engine.dart';
import '../games/detetive_forense/models/game_models.dart';
import '../games/fishing/engine/fishing_engine.dart';
import '../games/fishing/models/fishing_models.dart';
import '../games/flip7/engine/flip7_engine.dart';
import '../games/flip7/models/flip7_models.dart';
import '../games/rats_relics/engine/rats_relics_engine.dart';
import '../games/rats_relics/models/rats_relics_models.dart';
import '../games/scout/engine/scout_engine.dart';
import '../games/scout/models/scout_models.dart';
import '../games/the_mind/engine/the_mind_engine.dart';
import '../games/the_mind/models/the_mind_models.dart';
import '../games/uno/engine/uno_engine.dart';
import '../games/uno/models/uno_models.dart';

/// Servidor Online unificado em Dart puro que hospeda:
/// 1) O aplicativo Web compilado (`build/web`) em HTTP;
/// 2) API REST `/api/health` e `/api/rooms`;
/// 3) Salas Multiplayer autoritativas em tempo real (`/ws/online`) para TODOS os 8 jogos do Hub,
///    com códigos de 4 letras, anti-trapaça por jogador, Bots e sinalização WebRTC de chat de voz!
class OnlineHubServer {
  static const List<String> supportedGameIds = [
    'detetive_forense',
    'coup',
    'uno',
    'fishing',
    'flip7',
    'scout',
    'the_mind',
    'rats_relics',
  ];

  final Directory? webRoot;
  final Duration emptyRoomTtl;
  final Random _rng = Random();

  HttpServer? _server;
  Timer? _cleanupTimer;
  final Map<String, _OnlineRoom> _roomsByCode = {};

  OnlineHubServer({
    this.webRoot,
    this.emptyRoomTtl = const Duration(seconds: 90),
  });

  int get port => _server?.port ?? 0;
  bool get isRunning => _server != null;
  int get activeRoomCount => _roomsByCode.length;

  Future<int> start({
    InternetAddress? address,
    int port = 8080,
  }) async {
    await stop();
    final bindAddr = address ?? InternetAddress.anyIPv4;
    _server = await HttpServer.bind(bindAddr, port);
    _server!.listen(_handleHttpRequest);
    _cleanupTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _cleanupEmptyRooms(),
    );
    return _server!.port;
  }

  Future<void> stop() async {
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
    final rooms = _roomsByCode.values.toList();
    _roomsByCode.clear();
    for (final room in rooms) {
      await room.dispose();
    }
    await _server?.close(force: true);
    _server = null;
  }

  String _generateUniqueCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    for (int attempt = 0; attempt < 200; attempt++) {
      final code =
          List.generate(4, (_) => chars[_rng.nextInt(chars.length)]).join();
      if (!_roomsByCode.containsKey(code)) return code;
    }
    return List.generate(6, (_) => chars[_rng.nextInt(chars.length)]).join();
  }

  void _cleanupEmptyRooms() {
    final now = DateTime.now();
    final toRemove = <String>[];
    for (final entry in _roomsByCode.entries) {
      final r = entry.value;
      if (r.humanConnectionCount == 0 &&
          r.emptySince != null &&
          now.difference(r.emptySince!) >= emptyRoomTtl) {
        toRemove.add(entry.key);
      }
    }
    for (final code in toRemove) {
      final r = _roomsByCode.remove(code);
      unawaited(r?.dispose());
    }
  }

  List<Map<String, dynamic>> listRoomsJson({String? gameId}) {
    return _roomsByCode.values
        .where((r) =>
            (gameId == null || gameId.isEmpty || r.gameId == gameId) &&
            r.humanConnectionCount > 0)
        .map((r) => r.summaryJson())
        .toList();
  }

  void _applyCors(HttpResponse res) {
    res.headers.set('Access-Control-Allow-Origin', '*');
    res.headers.set('Access-Control-Allow-Methods', 'GET, OPTIONS');
    res.headers.set('Access-Control-Allow-Headers', 'Content-Type');
  }

  Future<void> _handleHttpRequest(HttpRequest req) async {
    _applyCors(req.response);
    if (req.method == 'OPTIONS') {
      req.response.statusCode = HttpStatus.noContent;
      await req.response.close();
      return;
    }

    final path = req.uri.path;

    if (path == '/ws/online' && WebSocketTransformer.isUpgradeRequest(req)) {
      final ws = await WebSocketTransformer.upgrade(req);
      _attachClientSocket(ws, req.headers.value('host') ?? 'online');
      return;
    }

    if (path == '/api/health') {
      req.response.headers.contentType = ContentType.json;
      req.response.headers.set('Cache-Control', 'no-store');
      req.response.write(jsonEncode({
        'ok': true,
        'games': supportedGameIds,
        'rooms': _roomsByCode.length,
      }));
      await req.response.close();
      return;
    }

    if (path == '/api/rooms') {
      final gameId = req.uri.queryParameters['gameId'];
      req.response.headers.contentType = ContentType.json;
      req.response.headers.set('Cache-Control', 'no-store');
      req.response.write(jsonEncode({
        'rooms': listRoomsJson(gameId: gameId),
      }));
      await req.response.close();
      return;
    }

    await _serveStaticWeb(req);
  }

  Future<void> _serveStaticWeb(HttpRequest req) async {
    final root = webRoot;
    if (root == null || !root.existsSync()) {
      req.response.statusCode = HttpStatus.ok;
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode({
        'service': 'Hub de Jogos Online Server',
        'wsEndpoint': '/ws/online',
        'healthEndpoint': '/api/health',
        'roomsEndpoint': '/api/rooms',
      }));
      await req.response.close();
      return;
    }

    var reqPath = Uri.decodeComponent(req.uri.path);
    if (reqPath.isEmpty || reqPath == '/') {
      reqPath = '/index.html';
    }
    if (reqPath.contains('..')) {
      req.response.statusCode = HttpStatus.forbidden;
      await req.response.close();
      return;
    }

    final rootPath = root.absolute.path;
    final relative = reqPath.startsWith('/') ? reqPath.substring(1) : reqPath;
    var file = File('$rootPath${Platform.pathSeparator}$relative');
    if (!file.existsSync()) {
      // Fallback SPA para deep-links e rotas do Flutter Web
      file = File('$rootPath${Platform.pathSeparator}index.html');
    }

    if (!file.existsSync()) {
      req.response.statusCode = HttpStatus.notFound;
      await req.response.close();
      return;
    }

    final lower = file.path.toLowerCase();
    req.response.headers.set('Content-Type', _contentTypeFor(lower));
    if (lower.endsWith('index.html') ||
        lower.endsWith('flutter_service_worker.js') ||
        lower.endsWith('flutter_bootstrap.js') ||
        lower.endsWith('version.json')) {
      req.response.headers.set('Cache-Control', 'no-cache, no-store');
    } else {
      req.response.headers.set('Cache-Control', 'public, max-age=3600');
    }

    try {
      await file.openRead().pipe(req.response);
    } catch (_) {
      try {
        await req.response.close();
      } catch (_) {}
    }
  }

  String _contentTypeFor(String lowerPath) {
    if (lowerPath.endsWith('.html')) return 'text/html; charset=utf-8';
    if (lowerPath.endsWith('.js') || lowerPath.endsWith('.mjs')) {
      return 'application/javascript; charset=utf-8';
    }
    if (lowerPath.endsWith('.css')) return 'text/css; charset=utf-8';
    if (lowerPath.endsWith('.json') || lowerPath.endsWith('.webmanifest')) {
      return 'application/json; charset=utf-8';
    }
    if (lowerPath.endsWith('.wasm')) return 'application/wasm';
    if (lowerPath.endsWith('.png')) return 'image/png';
    if (lowerPath.endsWith('.jpg') || lowerPath.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    if (lowerPath.endsWith('.webp')) return 'image/webp';
    if (lowerPath.endsWith('.svg')) return 'image/svg+xml';
    if (lowerPath.endsWith('.ico')) return 'image/x-icon';
    if (lowerPath.endsWith('.ttf')) return 'font/ttf';
    if (lowerPath.endsWith('.otf')) return 'font/otf';
    if (lowerPath.endsWith('.woff2')) return 'font/woff2';
    return 'application/octet-stream';
  }

  void _attachClientSocket(WebSocket socket, String requestHost) {
    _OnlineRoom? boundRoom;
    String? boundPlayerId;

    socket.listen(
      (rawData) {
        try {
          final decoded = jsonDecode(rawData as String);
          if (decoded is! Map<String, dynamic>) return;
          final type = decoded['type'] as String? ?? '';

          if (type == 'ping') {
            socket.add(jsonEncode({
              'type': 'pong',
              'games': supportedGameIds.length,
              'rooms': _roomsByCode.values
                  .where((r) => r.humanConnectionCount > 0)
                  .length,
            }));
            return;
          }

          if (type == 'list_rooms') {
            final gameId = decoded['gameId'] as String?;
            socket.add(jsonEncode({
              'type': 'rooms_list',
              'gameId': gameId,
              'rooms': listRoomsJson(gameId: gameId),
            }));
            return;
          }

          if (type == 'create_room') {
            final gameId = decoded['gameId'] as String? ?? '';
            final playerId = decoded['playerId'] as String? ?? '';
            final name = decoded['name'] as String? ?? 'Anfitrião';
            final roomName = decoded['roomName'] as String? ?? '';
            final targetCount =
                (decoded['targetPlayerCount'] as num?)?.toInt() ?? 4;

            if (playerId.isEmpty || !supportedGameIds.contains(gameId)) {
              socket.add(jsonEncode({
                'type': 'error',
                'message': 'Jogo não suportado ou jogador inválido ($gameId).',
              }));
              return;
            }

            final code = _generateUniqueCode();
            final room = _createRoom(
              gameId: gameId,
              roomCode: code,
              roomName: roomName,
              hostDisplay: requestHost,
              port: port,
              hostId: playerId,
              hostName: name,
              targetPlayerCount: targetCount,
              options: decoded,
            );
            _roomsByCode[code] = room;
            boundRoom = room;
            boundPlayerId = playerId;
            room.attachHostSocket(playerId, socket);
            return;
          }

          if (type == 'join') {
            final gameId = decoded['gameId'] as String? ?? '';
            final roomCode =
                (decoded['roomCode'] as String? ?? '').trim().toUpperCase();
            final playerId = decoded['playerId'] as String? ?? '';
            final name = decoded['name'] as String? ?? 'Jogador';

            if (roomCode.isEmpty || playerId.isEmpty) {
              socket.add(jsonEncode({
                'type': 'error',
                'message': 'Informe um código de sala válido.',
              }));
              return;
            }

            final room = _roomsByCode[roomCode];
            if (room == null) {
              socket.add(jsonEncode({
                'type': 'error',
                'message':
                    'Sala "$roomCode" não encontrada. Confira o código de 4 letras.',
              }));
              return;
            }
            if (gameId.isNotEmpty && room.gameId != gameId) {
              socket.add(jsonEncode({
                'type': 'error',
                'message':
                    'A sala $roomCode pertence a outro jogo (${room.gameId}).',
              }));
              return;
            }

            final err = room.joinPlayer(playerId, name, socket);
            if (err != null) {
              socket.add(jsonEncode({'type': 'error', 'message': err}));
              return;
            }
            boundRoom = room;
            boundPlayerId = playerId;
            return;
          }

          if (boundRoom != null && boundPlayerId != null) {
            boundRoom!.handleClientMessage(boundPlayerId!, decoded);
          }
        } catch (_) {}
      },
      onDone: () {
        if (boundRoom != null && boundPlayerId != null) {
          boundRoom!.handleDisconnect(boundPlayerId!);
        }
      },
      onError: (_) {
        if (boundRoom != null && boundPlayerId != null) {
          boundRoom!.handleDisconnect(boundPlayerId!);
        }
      },
    );
  }

  _OnlineRoom _createRoom({
    required String gameId,
    required String roomCode,
    required String roomName,
    required String hostDisplay,
    required int port,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    required Map<String, dynamic> options,
  }) {
    switch (gameId) {
      case 'detetive_forense':
        return _DeceptionOnlineRoom(
          roomCode: roomCode,
          roomName: roomName,
          hostDisplay: hostDisplay,
          port: port,
          hostId: hostId,
          hostName: hostName,
          targetPlayerCount: targetPlayerCount,
        );
      case 'coup':
        final deckModeName = options['deckMode'] as String?;
        final deckMode = CoupDeckMode.values.firstWhere(
          (m) => m.name == deckModeName,
          orElse: () => CoupDeckMode.allSix,
        );
        return _CoupOnlineRoom(
          roomCode: roomCode,
          roomName: roomName,
          hostDisplay: hostDisplay,
          port: port,
          hostId: hostId,
          hostName: hostName,
          targetPlayerCount: targetPlayerCount,
          deckMode: deckMode,
        );
      case 'uno':
        final allowStacking = options['allowStacking'] as bool? ?? true;
        return _UnoOnlineRoom(
          roomCode: roomCode,
          roomName: roomName,
          hostDisplay: hostDisplay,
          port: port,
          hostId: hostId,
          hostName: hostName,
          targetPlayerCount: targetPlayerCount,
          allowStacking: allowStacking,
        );
      case 'fishing':
        return _FishingOnlineRoom(
          roomCode: roomCode,
          roomName: roomName,
          hostDisplay: hostDisplay,
          port: port,
          hostId: hostId,
          hostName: hostName,
          targetPlayerCount: targetPlayerCount,
        );
      case 'flip7':
        return _Flip7OnlineRoom(
          roomCode: roomCode,
          roomName: roomName,
          hostDisplay: hostDisplay,
          port: port,
          hostId: hostId,
          hostName: hostName,
          targetPlayerCount: targetPlayerCount,
        );
      case 'scout':
        return _ScoutOnlineRoom(
          roomCode: roomCode,
          roomName: roomName,
          hostDisplay: hostDisplay,
          port: port,
          hostId: hostId,
          hostName: hostName,
          targetPlayerCount: targetPlayerCount,
        );
      case 'the_mind':
        return _TheMindOnlineRoom(
          roomCode: roomCode,
          roomName: roomName,
          hostDisplay: hostDisplay,
          port: port,
          hostId: hostId,
          hostName: hostName,
          targetPlayerCount: targetPlayerCount,
        );
      case 'rats_relics':
        return _RatsRelicsOnlineRoom(
          roomCode: roomCode,
          roomName: roomName,
          hostDisplay: hostDisplay,
          port: port,
          hostId: hostId,
          hostName: hostName,
          targetPlayerCount: targetPlayerCount,
        );
      default:
        throw ArgumentError('Unsupported gameId: $gameId');
    }
  }
}

// ============================================================================
// BASE DE SALA ONLINE COMPARTILHADA (VOZ WEBRTC + BOTS + BROADCAST)
// ============================================================================

abstract class _OnlineRoom {
  final String gameId;
  final String roomCode;

  final Map<String, WebSocket> socketsByPlayerId = {};
  final Map<String, double> voiceLevelsByPlayerId = {};
  Timer? _botTimer;
  DateTime? emptySince;

  _OnlineRoom({
    required this.gameId,
    required this.roomCode,
    Duration botInterval = const Duration(milliseconds: 850),
  }) {
    _botTimer = Timer.periodic(botInterval, (_) => tickBots());
  }

  int get humanConnectionCount => socketsByPlayerId.length;

  Map<String, dynamic> summaryJson();
  Map<String, dynamic> stateForPlayer(String playerId);
  String? addOrReconnectPlayer(String playerId, String name);
  void onPlayerDisconnected(String playerId);
  String? handleGameAction(String playerId, Map<String, dynamic> payload);
  void tickBots();

  void attachHostSocket(String hostId, WebSocket socket) {
    socketsByPlayerId[hostId] = socket;
    emptySince = null;
    broadcastState();
  }

  String? joinPlayer(String playerId, String name, WebSocket socket) {
    final err = addOrReconnectPlayer(playerId, name);
    if (err != null) return err;
    socketsByPlayerId[playerId] = socket;
    emptySince = null;
    broadcastState();
    notifyVoicePeerJoined(playerId);
    return null;
  }

  void handleClientMessage(String playerId, Map<String, dynamic> decoded) {
    final type = decoded['type'] as String? ?? '';

    if (type == 'voice_ready') {
      notifyVoicePeerJoined(playerId);
      return;
    }

    if (type == 'rtc_offer' || type == 'rtc_answer' || type == 'rtc_ice') {
      final toId = decoded['to'] as String?;
      if (toId != null && toId != playerId) {
        final target = socketsByPlayerId[toId];
        if (target != null) {
          try {
            target.add(jsonEncode({...decoded, 'from': playerId}));
          } catch (_) {}
        }
      }
      return;
    }

    if (type == 'voice_activity') {
      final level =
          ((decoded['level'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0);
      final isSpeaking = decoded['isSpeaking'] as bool? ?? false;
      if (!isSpeaking || level <= 0.01) {
        voiceLevelsByPlayerId.remove(playerId);
      } else {
        voiceLevelsByPlayerId[playerId] = level;
      }
      broadcastVoiceLevels();
      return;
    }

    final err = handleGameAction(playerId, decoded);
    if (err != null) {
      final sock = socketsByPlayerId[playerId];
      if (sock != null) {
        try {
          sock.add(jsonEncode({'type': 'error', 'message': err}));
        } catch (_) {}
      }
      return;
    }
    broadcastState();
  }

  void handleDisconnect(String playerId) {
    socketsByPlayerId.remove(playerId);
    voiceLevelsByPlayerId.remove(playerId);
    if (socketsByPlayerId.isEmpty) {
      emptySince = DateTime.now();
    }
    onPlayerDisconnected(playerId);
    broadcastState();
    broadcastVoiceLevels();
    for (final sock in socketsByPlayerId.values.toList()) {
      try {
        sock.add(jsonEncode({'type': 'rtc_peer_left', 'peerId': playerId}));
      } catch (_) {}
    }
  }

  void notifyVoicePeerJoined(String newPeerId) {
    final newSock = socketsByPlayerId[newPeerId];
    for (final entry in socketsByPlayerId.entries.toList()) {
      if (entry.key == newPeerId) continue;
      try {
        entry.value.add(jsonEncode({
          'type': 'rtc_peer_joined',
          'peerId': newPeerId,
        }));
        newSock?.add(jsonEncode({
          'type': 'rtc_peer_joined',
          'peerId': entry.key,
        }));
      } catch (_) {}
    }
  }

  void broadcastState() {
    for (final entry in socketsByPlayerId.entries.toList()) {
      try {
        final filtered = stateForPlayer(entry.key);
        entry.value.add(jsonEncode({
          'type': 'state',
          'gameId': gameId,
          'state': filtered,
        }));
      } catch (_) {}
    }
  }

  void broadcastVoiceLevels() {
    final msg = jsonEncode({
      'type': 'voice_levels',
      'levels': voiceLevelsByPlayerId,
    });
    for (final sock in socketsByPlayerId.values.toList()) {
      try {
        sock.add(msg);
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    _botTimer?.cancel();
    _botTimer = null;
    final sockets = socketsByPlayerId.values.toList();
    socketsByPlayerId.clear();
    voiceLevelsByPlayerId.clear();
    for (final s in sockets) {
      try {
        await s.close();
      } catch (_) {}
    }
  }
}

// ============================================================================
// 1) DECEPTION (DETETIVE FORENSE)
// ============================================================================

class _DeceptionOnlineRoom extends _OnlineRoom {
  final GameEngine _engine = GameEngine();
  late GameState _state;

  _DeceptionOnlineRoom({
    required super.roomCode,
    required String roomName,
    required String hostDisplay,
    required int port,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
  }) : super(gameId: 'detetive_forense') {
    _state = _engine.createLobby(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostDisplay,
      hostPort: port,
      connectionType: NetworkConnectionType.online,
      targetPlayerCount: targetPlayerCount,
      hostId: hostId,
      hostName: hostName,
    );
  }

  @override
  Map<String, dynamic> summaryJson() {
    final host = _state.players
        .firstWhere((p) => p.isHost, orElse: () => _state.players.first);
    return {
      'gameId': gameId,
      'roomCode': roomCode,
      'roomName': _state.roomName,
      'hostName': host.name,
      'currentPlayers': _state.players.length,
      'maxPlayers': _state.targetPlayerCount,
      'started': _state.phase != GamePhase.lobby,
    };
  }

  @override
  Map<String, dynamic> stateForPlayer(String playerId) =>
      _state.forPlayer(playerId).toJson();

  @override
  String? addOrReconnectPlayer(String playerId, String name) {
    if (_state.players.any((p) => p.id == playerId)) return null;
    final res = _engine.addPlayer(_state, playerId: playerId, name: name);
    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }

  @override
  void onPlayerDisconnected(String playerId) {
    _state = _engine.removePlayer(_state, playerId).state;
  }

  @override
  void tickBots() {
    final stepped = _engine.stepBotIfNeeded(_state);
    if (stepped != null) {
      _state = stepped;
      broadcastState();
    }
  }

  @override
  String? handleGameAction(String playerId, Map<String, dynamic> payload) {
    final type = payload['type'] as String? ?? '';
    final isHost = _state.playerById(playerId)?.isHost == true;
    EngineResult res = EngineResult(_state);

    switch (type) {
      case 'update_target_count':
        if (isHost) {
          res = _engine.updateTargetPlayerCount(
              _state, (payload['count'] as num).toInt());
        }
        break;
      case 'add_bot':
        if (isHost) {
          final n = _state.players.length + 1;
          res = _engine.addPlayer(
            _state,
            playerId: 'bot_${DateTime.now().microsecondsSinceEpoch}_$n',
            name: 'Detetive Bot $n',
            isBot: true,
          );
        }
        break;
      case 'fill_bots':
        if (isHost) {
          var cur = _state;
          while (cur.players.length < cur.targetPlayerCount) {
            final n = cur.players.length + 1;
            final r = _engine.addPlayer(
              cur,
              playerId: 'bot_${DateTime.now().microsecondsSinceEpoch}_$n',
              name: 'Detetive Bot $n',
              isBot: true,
            );
            if (!r.isOk) break;
            cur = r.state;
          }
          res = EngineResult(cur);
        }
        break;
      case 'remove_player':
        if (isHost) {
          res = _engine.removePlayer(_state, payload['targetId'] as String);
        }
        break;
      case 'start_game':
        if (isHost) res = _engine.startGame(_state);
        break;
      case 'reset_to_lobby':
        if (isHost) res = EngineResult(_engine.resetToLobby(_state));
        break;
      case 'toggle_mute':
        final muted = payload['isMuted'] as bool? ?? false;
        res = _engine.toggleMute(_state, playerId, muted);
        if (muted) {
          voiceLevelsByPlayerId.remove(playerId);
          broadcastVoiceLevels();
        }
        break;
      case 'chat':
        res = _engine.addChatMessage(_state,
            senderId: playerId, text: payload['text'] as String? ?? '');
        break;
      case 'confirm_role_seen':
        res = _engine.confirmRoleSeen(_state, playerId);
        break;
      case 'accomplice_suggest_crime':
        res = _engine.accompliceSuggestCrime(
          _state,
          playerId: playerId,
          weaponId: payload['weaponId'] as String,
          clueId: payload['clueId'] as String,
        );
        break;
      case 'murderer_select_crime':
        res = _engine.murdererSelectCrime(
          _state,
          playerId: playerId,
          weaponId: payload['weaponId'] as String,
          clueId: payload['clueId'] as String,
        );
        break;
      case 'witness_confirm_seen':
        res = _engine.witnessConfirmSeen(_state, playerId);
        break;
      case 'scientist_setup_round1':
        final rawScenes =
            (payload['sceneOptionIndices'] as Map<String, dynamic>?) ?? {};
        res = _engine.scientistSubmitRound1Setup(
          _state,
          playerId: playerId,
          causeOptionIndex: (payload['causeOptionIndex'] as num).toInt(),
          selectedLocationTileId: payload['selectedLocationTileId'] as String,
          locationOptionIndex: (payload['locationOptionIndex'] as num).toInt(),
          sceneOptionIndices:
              rawScenes.map((k, v) => MapEntry(k, (v as num).toInt())),
        );
        break;
      case 'finish_speaking_turn':
        res = _engine.finishSpeakingTurn(_state, playerId);
        break;
      case 'scientist_place_next_tile':
        res = _engine.scientistPlaceNextRoundTile(
          _state,
          playerId: playerId,
          optionIndex: (payload['optionIndex'] as num).toInt(),
        );
        break;
      case 'submit_accusation':
        res = _engine.submitBadgeAccusation(
          _state,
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
          _state,
          playerId: playerId,
          replaceBoardTileIds:
              (payload['replaceBoardTileIds'] as List<dynamic>).cast<String>(),
          newTileOptionIndices:
              rawOpts.map((k, v) => MapEntry(k, (v as num).toInt())),
        );
        break;
      case 'event_excluded_evidence':
        res = _engine.resolveExcludedEvidencePick(
          _state,
          playerId: playerId,
          clueId: payload['clueId'] as String,
        );
        break;
      case 'event_false_clue':
        res = _engine.resolveFalseClueEvent(
          _state,
          playerId: playerId,
          boardTileId: payload['boardTileId'] as String,
          newOptionIndex: (payload['newOptionIndex'] as num).toInt(),
        );
        break;
      case 'event_valuable_clue':
        res = _engine.resolveValuableClueEvent(
          _state,
          playerId: playerId,
          chosenNewTileId: payload['chosenNewTileId'] as String,
          replaceBoardTileId: payload['replaceBoardTileId'] as String,
          newOptionIndex: (payload['newOptionIndex'] as num).toInt(),
        );
        break;
      case 'event_secret_testimony_witness':
        res = _engine.resolveSecretTestimonyWitnessPick(
          _state,
          playerId: playerId,
          boardTileId: payload['boardTileId'] as String,
        );
        break;
      case 'event_secret_testimony_scientist':
        res = _engine.resolveSecretTestimonyScientistMark(
          _state,
          playerId: playerId,
          optionIndex: (payload['optionIndex'] as num).toInt(),
        );
        break;
      case 'accomplice_suggest_witness':
        res = _engine.accompliceSuggestWitness(
          _state,
          playerId: playerId,
          suspectedWitnessId: payload['suspectedWitnessId'] as String,
        );
        break;
      case 'murderer_guess_witness':
        res = _engine.murdererGuessWitness(
          _state,
          playerId: playerId,
          suspectedWitnessId: payload['suspectedWitnessId'] as String,
        );
        break;
    }

    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }
}

// ============================================================================
// 2) COUP
// ============================================================================

class _CoupOnlineRoom extends _OnlineRoom {
  final CoupEngine _engine = CoupEngine();
  late CoupState _state;

  _CoupOnlineRoom({
    required super.roomCode,
    required String roomName,
    required String hostDisplay,
    required int port,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    required CoupDeckMode deckMode,
  }) : super(gameId: 'coup') {
    _state = _engine.createLobby(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostDisplay,
      hostPort: port,
      connectionType: NetworkConnectionType.online,
      targetPlayerCount: targetPlayerCount,
      deckMode: deckMode,
      hostId: hostId,
      hostName: hostName,
    );
  }

  @override
  Map<String, dynamic> summaryJson() {
    final host = _state.players
        .firstWhere((p) => p.isHost, orElse: () => _state.players.first);
    return {
      'gameId': gameId,
      'roomCode': roomCode,
      'roomName': _state.roomName,
      'hostName': host.name,
      'currentPlayers': _state.players.length,
      'maxPlayers': _state.targetPlayerCount,
      'started': _state.phase != CoupPhase.lobby,
    };
  }

  @override
  Map<String, dynamic> stateForPlayer(String playerId) =>
      _state.forPlayer(playerId).toJson();

  @override
  String? addOrReconnectPlayer(String playerId, String name) {
    if (_state.players.any((p) => p.id == playerId)) return null;
    final res = _engine.addPlayer(_state, playerId: playerId, name: name);
    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }

  @override
  void onPlayerDisconnected(String playerId) {
    _state = _engine.removePlayer(_state, playerId).state;
  }

  @override
  void tickBots() {
    final stepped = _engine.stepBotIfNeeded(_state);
    if (stepped != null) {
      _state = stepped;
      broadcastState();
    }
  }

  @override
  String? handleGameAction(String playerId, Map<String, dynamic> payload) {
    final type = payload['type'] as String? ?? '';
    final isHost = _state.playerById(playerId)?.isHost == true;
    CoupEngineResult res = CoupEngineResult(_state);

    switch (type) {
      case 'update_settings':
        if (isHost) {
          res = _engine.updateSettings(
            _state,
            targetPlayerCount: (payload['targetPlayerCount'] as num?)?.toInt(),
            deckMode: payload['deckMode'] != null
                ? CoupDeckMode.values.firstWhere(
                    (m) => m.name == payload['deckMode'],
                    orElse: () => _state.deckMode,
                  )
                : null,
          );
        }
        break;
      case 'add_bot':
        if (isHost) {
          final n = _state.players.length + 1;
          res = _engine.addPlayer(
            _state,
            playerId: 'cbot_${DateTime.now().microsecondsSinceEpoch}_$n',
            name: 'Nobre Bot $n',
            isBot: true,
          );
        }
        break;
      case 'fill_bots':
        if (isHost) {
          var cur = _state;
          while (cur.players.length < cur.targetPlayerCount) {
            final n = cur.players.length + 1;
            final r = _engine.addPlayer(
              cur,
              playerId: 'cbot_${DateTime.now().microsecondsSinceEpoch}_$n',
              name: 'Nobre Bot $n',
              isBot: true,
            );
            if (!r.isOk) break;
            cur = r.state;
          }
          res = CoupEngineResult(cur);
        }
        break;
      case 'remove_player':
        if (isHost) {
          res = _engine.removePlayer(_state, payload['targetId'] as String);
        }
        break;
      case 'start_game':
        if (isHost) res = _engine.startGame(_state);
        break;
      case 'reset_to_lobby':
        if (isHost) res = CoupEngineResult(_engine.resetToLobby(_state));
        break;
      case 'toggle_mute':
        final muted = payload['isMuted'] as bool? ?? false;
        res = _engine.toggleMute(_state, playerId, muted);
        if (muted) {
          voiceLevelsByPlayerId.remove(playerId);
          broadcastVoiceLevels();
        }
        break;
      case 'declare_action':
        final action = CoupActionType.values.firstWhere(
          (a) => a.name == payload['action'],
          orElse: () => CoupActionType.income,
        );
        final guessed = payload['guessedCharacter'] != null
            ? CoupCharacterX.fromId(payload['guessedCharacter'] as String)
            : null;
        res = _engine.declareAction(
          _state,
          playerId: playerId,
          action: action,
          targetPlayerId: payload['targetPlayerId'] as String?,
          guessedCharacter: guessed,
        );
        break;
      case 'pass_action':
        res = _engine.passOnAction(_state, playerId);
        break;
      case 'challenge_action':
        res = _engine.challengeAction(_state, playerId);
        break;
      case 'block_action':
        res = _engine.blockAction(
          _state,
          blockerId: playerId,
          character: CoupCharacterX.fromId(payload['character'] as String),
        );
        break;
      case 'pass_block':
        res = _engine.passOnBlock(_state, playerId);
        break;
      case 'challenge_block':
        res = _engine.challengeBlock(_state, playerId);
        break;
      case 'choose_influence_loss':
        res = _engine.chooseInfluenceToLose(
          _state,
          playerId: playerId,
          cardId: payload['cardId'] as String,
        );
        break;
      case 'confirm_exchange':
        res = _engine.confirmExchangeReturn(
          _state,
          playerId: playerId,
          returnCardIds:
              (payload['returnCardIds'] as List<dynamic>).cast<String>(),
        );
        break;
      case 'examine_target_pick':
        res = _engine.targetChooseCardToExamine(
          _state,
          playerId: playerId,
          cardId: payload['cardId'] as String,
        );
        break;
      case 'examine_decide':
        res = _engine.inquisitorDecideExamine(
          _state,
          playerId: playerId,
          forceSwap: payload['forceSwap'] as bool? ?? false,
        );
        break;
      case 'draw_court_deck':
        res = _engine.drawFromCourtDeck(_state, playerId);
        break;
    }

    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }
}

// ============================================================================
// 3) UNO
// ============================================================================

class _UnoOnlineRoom extends _OnlineRoom {
  final UnoEngine _engine = UnoEngine();
  late UnoState _state;

  _UnoOnlineRoom({
    required super.roomCode,
    required String roomName,
    required String hostDisplay,
    required int port,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
    required bool allowStacking,
  }) : super(gameId: 'uno') {
    _state = _engine.createLobby(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostDisplay,
      hostPort: port,
      connectionType: NetworkConnectionType.online,
      targetPlayerCount: targetPlayerCount,
      allowStacking: allowStacking,
      hostId: hostId,
      hostName: hostName,
    );
  }

  @override
  Map<String, dynamic> summaryJson() {
    final host = _state.players
        .firstWhere((p) => p.isHost, orElse: () => _state.players.first);
    return {
      'gameId': gameId,
      'roomCode': roomCode,
      'roomName': _state.roomName,
      'hostName': host.name,
      'currentPlayers': _state.players.length,
      'maxPlayers': _state.targetPlayerCount,
      'started': _state.phase != UnoPhase.lobby,
    };
  }

  @override
  Map<String, dynamic> stateForPlayer(String playerId) =>
      _state.forPlayer(playerId).toJson();

  @override
  String? addOrReconnectPlayer(String playerId, String name) {
    if (_state.players.any((p) => p.id == playerId)) return null;
    final res = _engine.addPlayer(_state, playerId: playerId, name: name);
    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }

  @override
  void onPlayerDisconnected(String playerId) {
    _state = _engine.removePlayer(_state, playerId).state;
  }

  @override
  void tickBots() {
    final stepped = _engine.stepBotIfNeeded(_state);
    if (stepped != null) {
      _state = stepped;
      broadcastState();
    }
  }

  @override
  String? handleGameAction(String playerId, Map<String, dynamic> payload) {
    final type = payload['type'] as String? ?? '';
    final isHost = _state.playerById(playerId)?.isHost == true;
    UnoEngineResult res = UnoEngineResult(_state);

    switch (type) {
      case 'update_settings':
        if (isHost) {
          res = _engine.updateSettings(
            _state,
            targetPlayerCount: (payload['targetPlayerCount'] as num?)?.toInt(),
            allowStacking: payload['allowStacking'] as bool?,
          );
        }
        break;
      case 'add_bot':
        if (isHost) {
          final n = _state.players.length + 1;
          res = _engine.addPlayer(
            _state,
            playerId: 'ubot_${DateTime.now().microsecondsSinceEpoch}_$n',
            name: 'Bot UNO $n',
            isBot: true,
          );
        }
        break;
      case 'fill_bots':
        if (isHost) {
          var cur = _state;
          while (cur.players.length < cur.targetPlayerCount) {
            final n = cur.players.length + 1;
            final r = _engine.addPlayer(
              cur,
              playerId: 'ubot_${DateTime.now().microsecondsSinceEpoch}_$n',
              name: 'Bot UNO $n',
              isBot: true,
            );
            if (!r.isOk) break;
            cur = r.state;
          }
          res = UnoEngineResult(cur);
        }
        break;
      case 'remove_player':
        if (isHost) {
          res = _engine.removePlayer(_state, payload['targetId'] as String);
        }
        break;
      case 'start_game':
        if (isHost) res = _engine.startGame(_state);
        break;
      case 'reset_to_lobby':
        if (isHost) res = UnoEngineResult(_engine.resetToLobby(_state));
        break;
      case 'toggle_mute':
        final muted = payload['isMuted'] as bool? ?? false;
        res = _engine.toggleMute(_state, playerId, muted);
        if (muted) {
          voiceLevelsByPlayerId.remove(playerId);
          broadcastVoiceLevels();
        }
        break;
      case 'play_card':
        res = _engine.playCard(
          _state,
          playerId: playerId,
          cardId: payload['cardId'] as String,
          chosenWildColor: payload['chosenColor'] != null
              ? UnoColorX.fromId(payload['chosenColor'] as String)
              : null,
        );
        break;
      case 'draw_card':
        res = _engine.drawCard(_state, playerId);
        break;
      case 'pass_after_draw':
        res = _engine.passAfterDraw(_state, playerId);
        break;
      case 'call_uno':
        res = _engine.callUno(_state, playerId);
        break;
      case 'catch_uno':
        res = _engine.catchMissedUno(_state, playerId);
        break;
    }

    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }
}

// ============================================================================
// 4) FISHING
// ============================================================================

class _FishingOnlineRoom extends _OnlineRoom {
  final FishingEngine _engine = FishingEngine();
  late FishingState _state;

  _FishingOnlineRoom({
    required super.roomCode,
    required String roomName,
    required String hostDisplay,
    required int port,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
  }) : super(gameId: 'fishing') {
    _state = _engine.createLobby(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostDisplay,
      hostPort: port,
      connectionType: NetworkConnectionType.online,
      targetPlayerCount: targetPlayerCount,
      hostId: hostId,
      hostName: hostName,
    );
  }

  @override
  Map<String, dynamic> summaryJson() {
    final host = _state.players
        .firstWhere((p) => p.isHost, orElse: () => _state.players.first);
    return {
      'gameId': gameId,
      'roomCode': roomCode,
      'roomName': _state.roomName,
      'hostName': host.name,
      'currentPlayers': _state.players.length,
      'maxPlayers': _state.targetPlayerCount,
      'started': _state.phase != FishingPhase.lobby,
    };
  }

  @override
  Map<String, dynamic> stateForPlayer(String playerId) =>
      _state.forPlayer(playerId).toJson();

  @override
  String? addOrReconnectPlayer(String playerId, String name) {
    if (_state.players.any((p) => p.id == playerId)) return null;
    final res = _engine.addPlayer(_state, playerId: playerId, name: name);
    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }

  @override
  void onPlayerDisconnected(String playerId) {
    _state = _engine.removePlayer(_state, playerId).state;
  }

  @override
  void tickBots() {
    final stepped = _engine.stepBotIfNeeded(_state);
    if (stepped != null) {
      _state = stepped;
      broadcastState();
    }
  }

  @override
  String? handleGameAction(String playerId, Map<String, dynamic> payload) {
    final type = payload['type'] as String? ?? '';
    final isHost = _state.playerById(playerId)?.isHost == true;
    FishingEngineResult res = FishingEngineResult(_state);

    switch (type) {
      case 'update_settings':
        if (isHost) {
          res = _engine.updateSettings(
            _state,
            targetPlayerCount: (payload['targetPlayerCount'] as num?)?.toInt(),
          );
        }
        break;
      case 'add_bot':
        if (isHost) {
          final n = _state.players.length + 1;
          res = _engine.addPlayer(
            _state,
            playerId: 'fbot_${DateTime.now().microsecondsSinceEpoch}_$n',
            name: 'Bot Pescador $n',
            isBot: true,
          );
        }
        break;
      case 'fill_bots':
        if (isHost) {
          var cur = _state;
          while (cur.players.length < cur.targetPlayerCount) {
            final n = cur.players.length + 1;
            final r = _engine.addPlayer(
              cur,
              playerId: 'fbot_${DateTime.now().microsecondsSinceEpoch}_$n',
              name: 'Bot Pescador $n',
              isBot: true,
            );
            if (!r.isOk) break;
            cur = r.state;
          }
          res = FishingEngineResult(cur);
        }
        break;
      case 'remove_player':
        if (isHost) {
          res = _engine.removePlayer(_state, payload['targetId'] as String);
        }
        break;
      case 'start_game':
        if (isHost) res = _engine.startGame(_state);
        break;
      case 'reset_to_lobby':
        if (isHost) res = FishingEngineResult(_engine.resetToLobby(_state));
        break;
      case 'toggle_mute':
        final muted = payload['isMuted'] as bool? ?? false;
        res = _engine.toggleMute(_state, playerId, muted);
        if (muted) {
          voiceLevelsByPlayerId.remove(playerId);
          broadcastVoiceLevels();
        }
        break;
      case 'play_card':
        res = _engine.playCard(_state,
            playerId: playerId, cardId: payload['cardId'] as String);
        break;
      case 'choose_zero_capture':
        res = _engine.chooseZeroCapture(_state,
            playerId: playerId, cardId: payload['cardId'] as String);
        break;
      case 'choose_next_color':
        res = _engine.chooseNextTrickColor(
          _state,
          playerId: playerId,
          color: FishingSuitX.fromId(payload['color'] as String),
        );
        break;
      case 'pass_card_left':
        res = _engine.submitPassCardLeft(_state,
            playerId: playerId, cardId: payload['cardId'] as String);
        break;
      case 'draw_from_boat':
        res = _engine.drawFromBoat(_state, playerId);
        break;
      case 'draw_from_ocean':
        res = _engine.drawFromOcean(_state, playerId);
        break;
    }

    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }
}

// ============================================================================
// 5) FLIP 7
// ============================================================================

class _Flip7OnlineRoom extends _OnlineRoom {
  final Flip7Engine _engine = Flip7Engine();
  late Flip7State _state;

  _Flip7OnlineRoom({
    required super.roomCode,
    required String roomName,
    required String hostDisplay,
    required int port,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
  }) : super(gameId: 'flip7') {
    _state = _engine.createLobby(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostDisplay,
      hostPort: port,
      connectionType: NetworkConnectionType.online,
      targetPlayerCount: targetPlayerCount,
      hostId: hostId,
      hostName: hostName,
    );
  }

  @override
  Map<String, dynamic> summaryJson() {
    final host = _state.players
        .firstWhere((p) => p.isHost, orElse: () => _state.players.first);
    return {
      'gameId': gameId,
      'roomCode': roomCode,
      'roomName': _state.roomName,
      'hostName': host.name,
      'currentPlayers': _state.players.length,
      'maxPlayers': _state.targetPlayerCount,
      'started': _state.phase != Flip7Phase.lobby,
    };
  }

  @override
  Map<String, dynamic> stateForPlayer(String playerId) =>
      _state.forPlayer(playerId).toJson();

  @override
  String? addOrReconnectPlayer(String playerId, String name) {
    if (_state.players.any((p) => p.id == playerId)) return null;
    final res = _engine.addPlayer(_state, playerId: playerId, name: name);
    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }

  @override
  void onPlayerDisconnected(String playerId) {
    _state = _engine.removePlayer(_state, playerId).state;
  }

  @override
  void tickBots() {
    final stepped = _engine.stepBotIfNeeded(_state);
    if (stepped != null) {
      _state = stepped;
      broadcastState();
    }
  }

  @override
  String? handleGameAction(String playerId, Map<String, dynamic> payload) {
    final type = payload['type'] as String? ?? '';
    final isHost = _state.playerById(playerId)?.isHost == true;
    Flip7EngineResult res = Flip7EngineResult(_state);

    switch (type) {
      case 'update_settings':
        if (isHost) {
          res = _engine.updateSettings(
            _state,
            targetPlayerCount: (payload['targetPlayerCount'] as num?)?.toInt(),
          );
        }
        break;
      case 'add_bot':
        if (isHost) {
          final n = _state.players.length + 1;
          res = _engine.addPlayer(
            _state,
            playerId: 'f7bot_${DateTime.now().microsecondsSinceEpoch}_$n',
            name: 'Bot Flip $n',
            isBot: true,
          );
        }
        break;
      case 'fill_bots':
        if (isHost) {
          var cur = _state;
          while (cur.players.length < cur.targetPlayerCount) {
            final n = cur.players.length + 1;
            final r = _engine.addPlayer(
              cur,
              playerId: 'f7bot_${DateTime.now().microsecondsSinceEpoch}_$n',
              name: 'Bot Flip $n',
              isBot: true,
            );
            if (!r.isOk) break;
            cur = r.state;
          }
          res = Flip7EngineResult(cur);
        }
        break;
      case 'remove_player':
        if (isHost) {
          res = _engine.removePlayer(_state, payload['targetId'] as String);
        }
        break;
      case 'start_game':
        if (isHost) res = _engine.startGame(_state);
        break;
      case 'start_next_round':
        res = _engine.startNextRound(_state, playerId);
        break;
      case 'reset_to_lobby':
        if (isHost) res = Flip7EngineResult(_engine.resetToLobby(_state));
        break;
      case 'toggle_mute':
        final muted = payload['isMuted'] as bool? ?? false;
        res = _engine.toggleMute(_state, playerId, muted);
        if (muted) {
          voiceLevelsByPlayerId.remove(playerId);
          broadcastVoiceLevels();
        }
        break;
      case 'click_deck':
        res = _engine.clickDeckToDraw(_state, playerId);
        break;
      case 'stay':
        res = _engine.stay(_state, playerId);
        break;
      case 'resolve_action':
        res = _engine.resolveActionTarget(
          _state,
          playerId: playerId,
          targetPlayerId: payload['targetPlayerId'] as String,
        );
        break;
    }

    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }
}

// ============================================================================
// 6) SCOUT
// ============================================================================

class _ScoutOnlineRoom extends _OnlineRoom {
  final ScoutEngine _engine = ScoutEngine();
  late ScoutState _state;

  _ScoutOnlineRoom({
    required super.roomCode,
    required String roomName,
    required String hostDisplay,
    required int port,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
  }) : super(gameId: 'scout') {
    _state = _engine.createLobby(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostDisplay,
      hostPort: port,
      connectionType: NetworkConnectionType.online,
      targetPlayerCount: targetPlayerCount,
      hostId: hostId,
      hostName: hostName,
    );
  }

  @override
  Map<String, dynamic> summaryJson() {
    final host = _state.players
        .firstWhere((p) => p.isHost, orElse: () => _state.players.first);
    return {
      'gameId': gameId,
      'roomCode': roomCode,
      'roomName': _state.roomName,
      'hostName': host.name,
      'currentPlayers': _state.players.length,
      'maxPlayers': _state.targetPlayerCount,
      'started': _state.phase != ScoutPhase.lobby,
    };
  }

  @override
  Map<String, dynamic> stateForPlayer(String playerId) =>
      _state.forViewer(playerId).toJson();

  @override
  String? addOrReconnectPlayer(String playerId, String name) {
    if (_state.players.any((p) => p.id == playerId)) {
      _state = _state.copyWith(
        players: _state.players
            .map((p) => p.id == playerId ? p.copyWith(isConnected: true) : p)
            .toList(),
      );
      return null;
    }
    final res = _engine.addPlayer(_state, playerId: playerId, name: name);
    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }

  @override
  void onPlayerDisconnected(String playerId) {
    if (_state.phase == ScoutPhase.lobby) {
      final target = _state.playerById(playerId);
      if (target != null && !target.isHost) {
        _state = _engine.removePlayer(_state, playerId).state;
      }
    } else {
      _state = _state.copyWith(
        players: _state.players
            .map((p) => p.id == playerId ? p.copyWith(isConnected: false) : p)
            .toList(),
      );
    }
  }

  @override
  void tickBots() {
    final next = _engine.stepBotIfNeeded(_state);
    if (next != null) {
      _state = next;
      broadcastState();
    }
  }

  @override
  String? handleGameAction(String playerId, Map<String, dynamic> payload) {
    final type = payload['type'] as String? ?? '';
    final isHost = _state.playerById(playerId)?.isHost == true;
    ScoutEngineResult res = ScoutEngineResult(_state);

    switch (type) {
      case 'update_target_count':
        if (isHost) {
          res = _engine.updateTargetPlayerCount(
              _state, (payload['count'] as num).toInt());
        }
        break;
      case 'add_bot':
        if (isHost) {
          final n = _state.players.length + 1;
          res = _engine.addPlayer(
            _state,
            playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$n',
            name: 'Artista $n (Bot)',
            isBot: true,
          );
        }
        break;
      case 'fill_bots':
        if (isHost) {
          var cur = _state;
          while (cur.players.length < cur.targetPlayerCount) {
            final n = cur.players.length + 1;
            final r = _engine.addPlayer(
              cur,
              playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$n',
              name: 'Artista $n (Bot)',
              isBot: true,
            );
            if (!r.isOk) break;
            cur = r.state;
          }
          res = ScoutEngineResult(cur);
        }
        break;
      case 'kick_player':
        if (isHost) {
          final tid = payload['targetId'] as String? ?? '';
          res = _engine.removePlayer(_state, tid);
          socketsByPlayerId.remove(tid)?.close();
        }
        break;
      case 'start_game':
        if (isHost) res = _engine.startGame(_state);
        break;
      case 'next_round':
        if (isHost) res = _engine.startNextRound(_state);
        break;
      case 'reset_lobby':
        if (isHost) res = _engine.resetToLobby(_state);
        break;
      case 'toggle_mute':
        final muted = payload['muted'] as bool? ?? false;
        res = _engine.toggleMute(_state, playerId, muted);
        if (muted) {
          voiceLevelsByPlayerId[playerId] = 0.0;
          broadcastVoiceLevels();
        }
        break;
      case 'toggle_initial_flip':
        res = _engine.toggleInitialHandOrientation(_state, playerId);
        break;
      case 'confirm_orientation':
        res = _engine.confirmInitialOrientation(_state, playerId);
        break;
      case 'show':
        final rawIndices = (payload['indices'] as List<dynamic>?) ?? const [];
        final indices = rawIndices.map((e) => (e as num).toInt()).toList();
        res = _engine.performShow(_state, playerId, indices);
        break;
      case 'scout':
        final sideName = payload['side'] as String? ?? 'left';
        final side = sideName == 'right'
            ? ScoutEndSide.right
            : ScoutEndSide.left;
        res = _engine.performScout(
          _state,
          playerId,
          side: side,
          flip: payload['flip'] as bool? ?? false,
          insertIndex: (payload['insertIndex'] as num?)?.toInt() ?? 0,
          useScoutAndShow: payload['useScoutAndShow'] as bool? ?? false,
        );
        break;
    }

    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }
}

// ============================================================================
// 7) THE MIND
// ============================================================================

class _TheMindOnlineRoom extends _OnlineRoom {
  final TheMindEngine _engine = TheMindEngine();
  late TheMindState _state;

  _TheMindOnlineRoom({
    required super.roomCode,
    required String roomName,
    required String hostDisplay,
    required int port,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
  }) : super(
          gameId: 'the_mind',
          botInterval: const Duration(milliseconds: 250),
        ) {
    _state = _engine.createLobby(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostDisplay,
      hostPort: port,
      connectionType: NetworkConnectionType.online,
      targetPlayerCount: targetPlayerCount,
      hostId: hostId,
      hostName: hostName,
    );
  }

  @override
  Map<String, dynamic> summaryJson() {
    final host = _state.players
        .firstWhere((p) => p.isHost, orElse: () => _state.players.first);
    return {
      'gameId': gameId,
      'roomCode': roomCode,
      'roomName': _state.roomName,
      'hostName': host.name,
      'currentPlayers': _state.players.length,
      'maxPlayers': _state.targetPlayerCount,
      'started': _state.phase != TheMindPhase.lobby,
    };
  }

  @override
  Map<String, dynamic> stateForPlayer(String playerId) =>
      _state.forViewer(playerId).toJson();

  @override
  String? addOrReconnectPlayer(String playerId, String name) {
    if (_state.players.any((p) => p.id == playerId)) {
      _state = _state.copyWith(
        players: _state.players
            .map((p) => p.id == playerId ? p.copyWith(isConnected: true) : p)
            .toList(),
      );
      return null;
    }
    final res = _engine.addPlayer(_state, playerId: playerId, name: name);
    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }

  @override
  void onPlayerDisconnected(String playerId) {
    if (_state.phase == TheMindPhase.lobby) {
      final target = _state.playerById(playerId);
      if (target != null && !target.isHost) {
        _state = _engine.removePlayer(_state, playerId).state;
      }
    } else {
      _state = _state.copyWith(
        players: _state.players
            .map((p) => p.id == playerId ? p.copyWith(isConnected: false) : p)
            .toList(),
      );
    }
  }

  @override
  void tickBots() {
    final next = _engine.stepBotIfNeeded(_state);
    if (next != null) {
      _state = next;
      broadcastState();
    }
  }

  @override
  String? handleGameAction(String playerId, Map<String, dynamic> payload) {
    final type = payload['type'] as String? ?? '';
    final isHost = _state.playerById(playerId)?.isHost == true;
    TheMindEngineResult res = TheMindEngineResult(_state);

    switch (type) {
      case 'update_target_count':
        if (isHost) {
          res = _engine.updateTargetPlayerCount(
              _state, (payload['count'] as num).toInt());
        }
        break;
      case 'add_bot':
        if (isHost) {
          final n = _state.players.length + 1;
          res = _engine.addPlayer(
            _state,
            playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$n',
            name: 'Mente $n (Bot)',
            isBot: true,
          );
        }
        break;
      case 'fill_bots':
        if (isHost) {
          var cur = _state;
          while (cur.players.length < cur.targetPlayerCount) {
            final n = cur.players.length + 1;
            final r = _engine.addPlayer(
              cur,
              playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$n',
              name: 'Mente $n (Bot)',
              isBot: true,
            );
            if (!r.isOk) break;
            cur = r.state;
          }
          res = TheMindEngineResult(cur);
        }
        break;
      case 'kick_player':
        if (isHost) {
          final tid = payload['targetId'] as String? ?? '';
          res = _engine.removePlayer(_state, tid);
          socketsByPlayerId.remove(tid)?.close();
        }
        break;
      case 'start_game':
        if (isHost) res = _engine.startGame(_state);
        break;
      case 'next_level':
        if (isHost) res = _engine.advanceToNextLevel(_state);
        break;
      case 'reset_lobby':
        if (isHost) res = _engine.resetToLobby(_state);
        break;
      case 'toggle_mute':
        final muted = payload['muted'] as bool? ?? false;
        res = _engine.toggleMute(_state, playerId, muted);
        if (muted) {
          voiceLevelsByPlayerId[playerId] = 0.0;
          broadcastVoiceLevels();
        }
        break;
      case 'set_ready':
        res = _engine.setReady(_state, playerId,
            ready: payload['ready'] as bool? ?? true);
        break;
      case 'play_lowest':
        res = _engine.playLowestCard(_state, playerId);
        break;
      case 'request_shuriken':
        res = _engine.requestShuriken(_state, playerId);
        break;
      case 'vote_shuriken':
        res = _engine.voteShuriken(_state, playerId,
            payload['agree'] as bool? ?? false);
        break;
    }

    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }
}

// ============================================================================
// 8) RATS & RELICS
// ============================================================================

class _RatsRelicsOnlineRoom extends _OnlineRoom {
  final RatsRelicsEngine _engine = RatsRelicsEngine();
  late RatsRelicsState _state;

  _RatsRelicsOnlineRoom({
    required super.roomCode,
    required String roomName,
    required String hostDisplay,
    required int port,
    required String hostId,
    required String hostName,
    required int targetPlayerCount,
  }) : super(gameId: 'rats_relics') {
    _state = _engine.createLobby(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostDisplay,
      hostPort: port,
      connectionType: NetworkConnectionType.online,
      targetPlayerCount: targetPlayerCount,
      hostId: hostId,
      hostName: hostName,
    );
  }

  @override
  Map<String, dynamic> summaryJson() {
    final host = _state.players
        .firstWhere((p) => p.isHost, orElse: () => _state.players.first);
    return {
      'gameId': gameId,
      'roomCode': roomCode,
      'roomName': _state.roomName,
      'hostName': host.name,
      'currentPlayers': _state.players.length,
      'maxPlayers': _state.targetPlayerCount,
      'started': _state.phase != RatsRelicsPhase.lobby,
    };
  }

  @override
  Map<String, dynamic> stateForPlayer(String playerId) =>
      _state.forViewer(playerId).toJson();

  @override
  String? addOrReconnectPlayer(String playerId, String name) {
    if (_state.players.any((p) => p.id == playerId)) {
      _state = _state.copyWith(
        players: _state.players
            .map((p) => p.id == playerId ? p.copyWith(isConnected: true) : p)
            .toList(),
      );
      return null;
    }
    final res = _engine.addPlayer(_state, playerId: playerId, name: name);
    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }

  @override
  void onPlayerDisconnected(String playerId) {
    if (_state.phase == RatsRelicsPhase.lobby) {
      final target = _state.playerById(playerId);
      if (target != null && !target.isHost) {
        _state = _engine.removePlayer(_state, playerId).state;
      }
    } else {
      _state = _state.copyWith(
        players: _state.players
            .map((p) => p.id == playerId ? p.copyWith(isConnected: false) : p)
            .toList(),
      );
    }
  }

  @override
  void tickBots() {
    final next = _engine.stepBotIfNeeded(_state);
    if (next != null) {
      _state = next;
      broadcastState();
    }
  }

  @override
  String? handleGameAction(String playerId, Map<String, dynamic> payload) {
    final type = payload['type'] as String? ?? '';
    final isHost = _state.playerById(playerId)?.isHost == true;
    RatsRelicsEngineResult res = RatsRelicsEngineResult(_state);

    switch (type) {
      case 'update_target_count':
        if (isHost) {
          res = _engine.updateTargetPlayerCount(
              _state, (payload['count'] as num).toInt());
        }
        break;
      case 'add_bot':
        if (isHost) {
          final n = _state.players.length + 1;
          res = _engine.addPlayer(
            _state,
            playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$n',
            name: 'Clã $n (Bot)',
            isBot: true,
          );
        }
        break;
      case 'fill_bots':
        if (isHost) {
          var cur = _state;
          while (cur.players.length < cur.targetPlayerCount) {
            final n = cur.players.length + 1;
            final r = _engine.addPlayer(
              cur,
              playerId: 'bot_${DateTime.now().millisecondsSinceEpoch}_$n',
              name: 'Clã $n (Bot)',
              isBot: true,
            );
            if (!r.isOk) break;
            cur = r.state;
          }
          res = RatsRelicsEngineResult(cur);
        }
        break;
      case 'kick_player':
        if (isHost) {
          final tid = payload['targetId'] as String? ?? '';
          res = _engine.removePlayer(_state, tid);
          socketsByPlayerId.remove(tid)?.close();
        }
        break;
      case 'start_game':
        if (isHost) res = _engine.startGame(_state);
        break;
      case 'reset_lobby':
        if (isHost) res = _engine.resetToLobby(_state);
        break;
      case 'toggle_mute':
        final muted = payload['muted'] as bool? ?? false;
        res = _engine.toggleMute(_state, playerId, muted);
        if (muted) {
          voiceLevelsByPlayerId[playerId] = 0.0;
          broadcastVoiceLevels();
        }
        break;
      case 'draw_pair':
        res = _engine.drawPairAction(_state, playerId);
        break;
      case 'play_pair':
        res = _engine.playPairAction(
          _state,
          playerId,
          ratId: payload['ratId'] as String? ?? '',
          relicId: payload['relicId'] as String? ?? '',
          sacrificePairIds: ((payload['sacrificePairIds'] as List<dynamic>?) ??
                  const [])
              .map((e) => e.toString())
              .toList(),
          discardRatId: payload['discardRatId'] as String?,
          discardRelicId: payload['discardRelicId'] as String?,
        );
        break;
      case 'resolve_choice':
        res = _engine.resolveChoice(
          _state,
          playerId,
          selectedEffectId: payload['effectId'] as String?,
          selectedPairIds: ((payload['selectedPairIds'] as List<dynamic>?) ??
                  const [])
              .map((e) => e.toString())
              .toList(),
          skip: payload['skip'] as bool? ?? false,
          playRatId: payload['playRatId'] as String?,
          playRelicId: payload['playRelicId'] as String?,
          sacrificePairIds: ((payload['sacrificePairIds'] as List<dynamic>?) ??
                  const [])
              .map((e) => e.toString())
              .toList(),
          discardRatId: payload['discardRatId'] as String?,
          discardRelicId: payload['discardRelicId'] as String?,
        );
        break;
      case 'declare_unplayable_draw':
        res = _engine.declareUnplayableHandDraw(_state, playerId);
        break;
    }

    if (!res.isOk) return res.error;
    _state = res.state;
    return null;
  }
}
