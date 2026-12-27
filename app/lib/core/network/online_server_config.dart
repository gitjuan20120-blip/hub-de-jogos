import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Deep-link lido da URL do navegador (`/?game=rats_relics&room=ABCD&server=...`).
class OnlineDeepLink {
  final String gameId;
  final String? roomCode;

  const OnlineDeepLink({
    required this.gameId,
    this.roomCode,
  });
}

/// Resumo de uma sala online ativa retornada pelo servidor unificado (`/ws/online`).
class OnlineRoomSummary {
  final String gameId;
  final String roomCode;
  final String roomName;
  final String hostName;
  final int currentPlayers;
  final int maxPlayers;
  final bool started;

  const OnlineRoomSummary({
    required this.gameId,
    required this.roomCode,
    required this.roomName,
    required this.hostName,
    required this.currentPlayers,
    required this.maxPlayers,
    required this.started,
  });

  factory OnlineRoomSummary.fromJson(Map<String, dynamic> json) =>
      OnlineRoomSummary(
        gameId: json['gameId'] as String? ?? '',
        roomCode: json['roomCode'] as String? ?? '----',
        roomName: json['roomName'] as String? ?? 'Sala Online',
        hostName: json['hostName'] as String? ?? 'Anfitrião',
        currentPlayers: (json['currentPlayers'] as num?)?.toInt() ?? 1,
        maxPlayers: (json['maxPlayers'] as num?)?.toInt() ?? 4,
        started: json['started'] as bool? ?? false,
      );
}

/// Configuração global do Servidor Online Multiplayer do Hub de Jogos.
///
/// - No Navegador (`kIsWeb`), detecta automaticamente o próprio host (`Uri.base`)
///   e testa `/ws/online` via handshake `{type: 'ping'}` -> `{type: 'pong'}`.
/// - Também aceita `?server=https://...` na URL, `--dart-define=ONLINE_SERVER_URL=...`
///   ou URL configurada manualmente no Hub (permitindo Cross-Play entre Web, Android e iOS!).
class OnlineServerConfig extends ChangeNotifier {
  static final OnlineServerConfig instance = OnlineServerConfig._();

  static const String _compileTimeServerUrl =
      String.fromEnvironment('ONLINE_SERVER_URL', defaultValue: '');

  OnlineServerConfig._();

  bool _initialized = false;
  bool _probing = false;
  bool _isReachable = false;
  bool _useOnlineMode = kIsWeb;
  String? _serverBaseUrl;
  String? _lastError;
  int _activeRoomsCount = 0;
  OnlineDeepLink? _pendingDeepLink;

  bool get isInitialized => _initialized;
  bool get isProbing => _probing;
  bool get isReachable => _isReachable;
  bool get useOnlineMode => _useOnlineMode && _serverBaseUrl != null;
  String? get serverBaseUrl => _serverBaseUrl;
  String? get lastError => _lastError;
  int get activeRoomsCount => _activeRoomsCount;
  OnlineDeepLink? get pendingDeepLink => _pendingDeepLink;

  /// Retorna `true` quando há servidor online configurado e acessível (ou em uso na Web).
  bool get canUseOnline => _isReachable && _serverBaseUrl != null;

  /// URI WebSocket normalizada (`ws://.../ws/online` ou `wss://.../ws/online`).
  Uri? get webSocketUri => buildWebSocketUri(_serverBaseUrl);

  static Uri? buildWebSocketUri(String? rawBaseUrl) {
    final normalized = normalizeServerUrl(rawBaseUrl);
    if (normalized == null) return null;
    final uri = Uri.tryParse(normalized);
    if (uri == null || uri.host.isEmpty) return null;
    final wsScheme = uri.scheme == 'https' ? 'wss' : 'ws';
    final basePath = uri.path.endsWith('/')
        ? uri.path.substring(0, uri.path.length - 1)
        : uri.path;
    final wsPath = basePath.endsWith('/ws/online')
        ? basePath
        : '$basePath/ws/online';
    return Uri(
      scheme: wsScheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: wsPath,
    );
  }

  /// Normaliza qualquer URL digitada pelo usuário (`hub.onrender.com`, `wss://...`, `http://localhost:8080`).
  static String? normalizeServerUrl(String? raw) {
    if (raw == null) return null;
    var s = raw.trim();
    if (s.isEmpty) return null;
    if (s.startsWith('wss://')) {
      s = 'https://${s.substring(6)}';
    } else if (s.startsWith('ws://')) {
      s = 'http://${s.substring(5)}';
    } else if (!s.startsWith('http://') && !s.startsWith('https://')) {
      final isLocal = s.startsWith('localhost') ||
          s.startsWith('127.') ||
          s.startsWith('192.168.') ||
          s.startsWith('10.');
      s = '${isLocal ? 'http' : 'https'}://$s';
    }
    var uri = Uri.tryParse(s);
    if (uri == null || uri.host.isEmpty) return null;
    var path = uri.path;
    if (path.endsWith('/ws/online')) {
      path = path.substring(0, path.length - '/ws/online'.length);
    }
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: path,
    ).toString();
  }

  /// Inicializa detecção automática de servidor e deep-links da URL.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    String? candidate;

    if (kIsWeb) {
      final base = Uri.base;
      final qp = base.queryParameters;
      final gameParam = qp['game']?.trim();
      final roomParam = qp['room']?.trim().toUpperCase();
      if (gameParam != null && gameParam.isNotEmpty) {
        _pendingDeepLink = OnlineDeepLink(
          gameId: gameParam,
          roomCode: (roomParam != null && roomParam.isNotEmpty)
              ? roomParam
              : null,
        );
      }

      final serverParam = qp['server']?.trim();
      if (serverParam != null && serverParam.isNotEmpty) {
        candidate = normalizeServerUrl(serverParam);
      } else if (_compileTimeServerUrl.isNotEmpty) {
        candidate = normalizeServerUrl(_compileTimeServerUrl);
      } else if (base.scheme == 'http' || base.scheme == 'https') {
        // Mesma origem que serviu a página Web (funciona em 127.0.0.1:8080, Render, Docker, Railway!)
        candidate = Uri(
          scheme: base.scheme,
          host: base.host,
          port: base.hasPort ? base.port : null,
        ).toString();
      }
      _useOnlineMode = true;
    } else if (_compileTimeServerUrl.isNotEmpty) {
      candidate = normalizeServerUrl(_compileTimeServerUrl);
    }

    _serverBaseUrl = candidate;
    notifyListeners();

    if (_serverBaseUrl != null) {
      await probeServer();
    }
  }

  OnlineDeepLink? consumeDeepLink() {
    final link = _pendingDeepLink;
    _pendingDeepLink = null;
    return link;
  }

  /// Define manualmente a URL de um servidor Online (ex.: `https://hub-de-jogos.onrender.com`) e testa.
  Future<bool> configureServer(String rawUrl, {bool enableOnlineMode = true}) async {
    final normalized = normalizeServerUrl(rawUrl);
    if (normalized == null) {
      _lastError = 'Endereço de servidor inválido.';
      _isReachable = false;
      notifyListeners();
      return false;
    }
    _serverBaseUrl = normalized;
    if (enableOnlineMode) _useOnlineMode = true;
    notifyListeners();
    return probeServer();
  }

  void setUseOnlineMode(bool value) {
    _useOnlineMode = value;
    notifyListeners();
  }

  /// Faz ping leve via WebSocket `/ws/online` para validar que o servidor multiplayer está ativo.
  Future<bool> probeServer({Duration timeout = const Duration(seconds: 3)}) async {
    final wsUri = webSocketUri;
    if (wsUri == null) {
      _isReachable = false;
      _lastError = 'Nenhum servidor online configurado.';
      notifyListeners();
      return false;
    }

    _probing = true;
    _lastError = null;
    notifyListeners();

    WebSocketChannel? channel;
    StreamSubscription<dynamic>? sub;
    try {
      channel = WebSocketChannel.connect(wsUri);
      await channel.ready.timeout(timeout);
      final completer = Completer<bool>();
      sub = channel.stream.listen(
        (raw) {
          try {
            final msg = jsonDecode(raw as String);
            if (msg is Map<String, dynamic> && msg['type'] == 'pong') {
              _activeRoomsCount = (msg['rooms'] as num?)?.toInt() ?? 0;
              if (!completer.isCompleted) completer.complete(true);
            }
          } catch (_) {}
        },
        onError: (_) {
          if (!completer.isCompleted) completer.complete(false);
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete(false);
        },
      );
      channel.sink.add(jsonEncode({'type': 'ping'}));
      final ok = await completer.future.timeout(timeout, onTimeout: () => false);
      _isReachable = ok;
      if (!ok) {
        _lastError =
            'Servidor online não respondeu em ${wsUri.host}. Você ainda pode jogar offline com Bots ou informar outro servidor.';
      }
      return ok;
    } catch (_) {
      _isReachable = false;
      _lastError =
          'Servidor online indisponível em ${wsUri.host}. Conecte a um servidor ativo ou use o modo Wi-Fi/Bots.';
      return false;
    } finally {
      await sub?.cancel();
      try {
        await channel?.sink.close();
      } catch (_) {}
      _probing = false;
      notifyListeners();
    }
  }

  /// Consulta as salas online abertas para um determinado `gameId` usando `/ws/online`.
  Future<List<OnlineRoomSummary>> listOnlineRooms(
    String gameId, {
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final wsUri = webSocketUri;
    if (wsUri == null) return const [];

    WebSocketChannel? channel;
    StreamSubscription<dynamic>? sub;
    try {
      channel = WebSocketChannel.connect(wsUri);
      await channel.ready.timeout(timeout);
      final completer = Completer<List<OnlineRoomSummary>>();
      sub = channel.stream.listen(
        (raw) {
          try {
            final msg = jsonDecode(raw as String);
            if (msg is Map<String, dynamic> && msg['type'] == 'rooms_list') {
              final rawRooms = (msg['rooms'] as List<dynamic>?) ?? const [];
              final list = rawRooms
                  .whereType<Map<String, dynamic>>()
                  .map(OnlineRoomSummary.fromJson)
                  .toList();
              _isReachable = true;
              if (!completer.isCompleted) completer.complete(list);
            }
          } catch (_) {}
        },
        onError: (_) {
          if (!completer.isCompleted) completer.complete(const []);
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete(const []);
        },
      );
      channel.sink.add(jsonEncode({
        'type': 'list_rooms',
        'gameId': gameId,
      }));
      return await completer.future
          .timeout(timeout, onTimeout: () => const []);
    } catch (_) {
      return const [];
    } finally {
      await sub?.cancel();
      try {
        await channel?.sink.close();
      } catch (_) {}
    }
  }

  /// Gera o link clicável de convite da sala (ex.: `http://127.0.0.1:8080/?game=rats_relics&room=ABCD`).
  String buildShareLink({
    required String gameId,
    required String roomCode,
  }) {
    final code = roomCode.trim().toUpperCase();
    if (kIsWeb && (Uri.base.scheme == 'http' || Uri.base.scheme == 'https')) {
      final qp = <String, String>{
        'game': gameId,
        'room': code,
      };
      final baseOrigin = Uri(
        scheme: Uri.base.scheme,
        host: Uri.base.host,
        port: Uri.base.hasPort ? Uri.base.port : null,
      ).toString();
      if (_serverBaseUrl != null && _serverBaseUrl != baseOrigin) {
        qp['server'] = _serverBaseUrl!;
      }
      return Uri.base.replace(queryParameters: qp).toString();
    }

    final base = _serverBaseUrl;
    if (base != null) {
      final uri = Uri.tryParse(base);
      if (uri != null) {
        return uri.replace(
          queryParameters: {'game': gameId, 'room': code},
        ).toString();
      }
    }
    return code;
  }
}
