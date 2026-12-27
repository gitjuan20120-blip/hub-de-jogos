import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'desktop_online_host.dart';
import 'network_info_service.dart';

/// Convite universal decodificado (`HUB|<servidor>|<gameId>|<codigoSala>`).
class ParsedOnlineInvite {
  final String serverUrl;
  final String gameId;
  final String roomCode;

  const ParsedOnlineInvite({
    required this.serverUrl,
    required this.gameId,
    required this.roomCode,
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

/// Configuração global do Servidor Online pela Internet para o aplicativo de Computador
/// (Windows, macOS, Linux) e Celular (Android, iOS).
///
/// Suporta:
/// - Conectar a qualquer Servidor Online remoto (Render / VPS / Docker) com salvamento automático;
/// - Ligar um Servidor Online unificado embutido direto no próprio Computador (porta 8080);
/// - Convites universais 1-clique (`HUB|<servidor>|<jogo>|<codigo>`) para entrar pela Internet!
class OnlineServerConfig extends ChangeNotifier {
  static final OnlineServerConfig instance = OnlineServerConfig._();

  static const String _compileTimeServerUrl =
      String.fromEnvironment('ONLINE_SERVER_URL', defaultValue: '');

  final DesktopOnlineHost _embeddedHost = DesktopOnlineHost();

  OnlineServerConfig._();

  bool _initialized = false;
  bool _probing = false;
  bool _isReachable = false;
  bool _useOnlineMode = false;
  String? _serverBaseUrl;
  String? _lastError;
  int _activeRoomsCount = 0;

  String? _localLanIp;
  String? _publicIpv4;
  bool _fetchingPublicIp = false;

  bool get isInitialized => _initialized;
  bool get isProbing => _probing;
  bool get isReachable => _isReachable;
  bool get useOnlineMode => _useOnlineMode && _serverBaseUrl != null;
  String? get serverBaseUrl => _serverBaseUrl;
  String? get lastError => _lastError;
  int get activeRoomsCount => _embeddedHost.isRunning
      ? _embeddedHost.activeRoomsCount
      : _activeRoomsCount;

  bool get isHostingLocalServer => _embeddedHost.isRunning;
  int get hostedServerPort => _embeddedHost.port;
  String? get localLanIp => _localLanIp;
  String? get publicIpv4 => _publicIpv4;
  bool get isFetchingPublicIp => _fetchingPublicIp;

  /// Endereço externo recomendado para enviar a amigos quando hospedando no próprio PC.
  String? get shareableServerAddress {
    if (_embeddedHost.isRunning) {
      if (_publicIpv4 != null && _publicIpv4!.isNotEmpty) {
        return 'http://$_publicIpv4:${_embeddedHost.port}';
      }
      if (_localLanIp != null && _localLanIp!.isNotEmpty) {
        return 'http://$_localLanIp:${_embeddedHost.port}';
      }
    }
    return _serverBaseUrl;
  }

  /// Retorna `true` quando há servidor online configurado e acessível.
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

  /// Normaliza qualquer endereço digitado (`hub.onrender.com`, `203.0.113.5:8080`, `wss://...`).
  static String? normalizeServerUrl(String? raw) {
    if (raw == null) return null;
    var s = raw.trim();
    if (s.isEmpty) return null;
    if (s.startsWith('wss://')) {
      s = 'https://${s.substring(6)}';
    } else if (s.startsWith('ws://')) {
      s = 'http://${s.substring(5)}';
    } else if (!s.startsWith('http://') && !s.startsWith('https://')) {
      final isIpOrLocal = s.startsWith('localhost') ||
          RegExp(r'^\d{1,3}(\.\d{1,3}){3}(:\d+)?').hasMatch(s);
      s = '${isIpOrLocal ? 'http' : 'https'}://$s';
    }
    final uri = Uri.tryParse(s);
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

  /// Gera código de convite universal para enviar pelo Discord / WhatsApp / Steam:
  /// `HUB|<servidor>|<gameId>|<roomCode>`
  String buildInviteCode({
    required String gameId,
    required String roomCode,
  }) {
    final code = roomCode.trim().toUpperCase();
    final srv = shareableServerAddress;
    if (srv == null || srv.isEmpty) return code;
    return 'HUB|$srv|$gameId|$code';
  }

  /// Alias mantido por compatibilidade interna.
  String buildShareLink({
    required String gameId,
    required String roomCode,
  }) =>
      buildInviteCode(gameId: gameId, roomCode: roomCode);

  /// Interpreta um convite universal `HUB|<servidor>|<gameId>|<codigo>` ou URL com `?game=&room=&server=`.
  static ParsedOnlineInvite? parseInviteCode(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.toUpperCase().startsWith('HUB|')) {
      final parts = trimmed.split('|');
      if (parts.length >= 4) {
        final server = normalizeServerUrl(parts[1]);
        final gameId = parts[2].trim();
        final roomCode = parts[3].trim().toUpperCase();
        if (server != null && gameId.isNotEmpty && roomCode.isNotEmpty) {
          return ParsedOnlineInvite(
            serverUrl: server,
            gameId: gameId,
            roomCode: roomCode,
          );
        }
      }
    }

    // Também aceita formato `servidor | CODIGO` ou URL `?game=...&room=...&server=...`
    final uri = Uri.tryParse(trimmed);
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.queryParameters.containsKey('game') &&
        uri.queryParameters.containsKey('room')) {
      final server = normalizeServerUrl(
        uri.queryParameters['server'] ??
            Uri(
              scheme: uri.scheme,
              host: uri.host,
              port: uri.hasPort ? uri.port : null,
            ).toString(),
      );
      final gameId = uri.queryParameters['game']!.trim();
      final roomCode = uri.queryParameters['room']!.trim().toUpperCase();
      if (server != null && gameId.isNotEmpty && roomCode.isNotEmpty) {
        return ParsedOnlineInvite(
          serverUrl: server,
          gameId: gameId,
          roomCode: roomCode,
        );
      }
    }
    return null;
  }

  /// Carrega configuração salva no disco e testa conexão com o servidor online (se configurado).
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    final saved = await _embeddedHost.loadSavedPrefs();
    String? candidate = normalizeServerUrl(saved.serverUrl);
    if (candidate == null && _compileTimeServerUrl.isNotEmpty) {
      candidate = normalizeServerUrl(_compileTimeServerUrl);
    }

    _serverBaseUrl = candidate;
    _useOnlineMode =
        candidate != null && (saved.useOnlineMode || _compileTimeServerUrl.isNotEmpty);
    notifyListeners();

    if (_serverBaseUrl != null) {
      unawaited(probeServer());
    }
  }

  /// Inicia o Servidor Online unificado (8 jogos) diretamente dentro do aplicativo de Computador!
  Future<bool> startLocalInternetServer({int port = 8080}) async {
    try {
      final boundPort = await _embeddedHost.startEmbeddedServer(port: port);
      final primary = await NetworkInfoService.pickPrimaryAddress();
      _localLanIp = primary.ip;
      _serverBaseUrl = 'http://127.0.0.1:$boundPort';
      _useOnlineMode = true;
      _isReachable = true;
      _lastError = null;
      notifyListeners();
      unawaited(refreshPublicIp());
      return true;
    } catch (e) {
      _lastError = 'Não foi possível iniciar o servidor online neste PC: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> stopLocalInternetServer() async {
    await _embeddedHost.stopEmbeddedServer();
    if (_serverBaseUrl != null && _serverBaseUrl!.contains('127.0.0.1')) {
      _isReachable = false;
      _useOnlineMode = false;
    }
    notifyListeners();
  }

  Future<String?> refreshPublicIp() async {
    _fetchingPublicIp = true;
    notifyListeners();
    final ip = await _embeddedHost.fetchPublicIpv4();
    _publicIpv4 = ip;
    _fetchingPublicIp = false;
    notifyListeners();
    return ip;
  }

  /// Define a URL de um servidor Online remoto (ex.: Render / VPS / IP de amigo), salva e testa.
  Future<bool> configureServer(
    String rawUrl, {
    bool enableOnlineMode = true,
  }) async {
    final normalized = normalizeServerUrl(rawUrl);
    if (normalized == null) {
      _lastError = 'Endereço de servidor inválido.';
      _isReachable = false;
      notifyListeners();
      return false;
    }
    _serverBaseUrl = normalized;
    if (enableOnlineMode) _useOnlineMode = true;
    await _embeddedHost.savePrefs(
      serverUrl: _serverBaseUrl,
      useOnlineMode: _useOnlineMode,
    );
    notifyListeners();
    return probeServer();
  }

  Future<void> setUseOnlineMode(bool value) async {
    _useOnlineMode = value;
    await _embeddedHost.savePrefs(
      serverUrl: _serverBaseUrl,
      useOnlineMode: _useOnlineMode,
    );
    notifyListeners();
  }

  /// Faz ping via WebSocket `/ws/online` para validar que o servidor multiplayer está ativo.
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
            'Servidor online não respondeu em ${wsUri.host}. Confira a URL ou ligue o servidor no PC.';
      }
      return ok;
    } catch (_) {
      _isReachable = false;
      _lastError =
          'Servidor online indisponível em ${wsUri.host}. Confira o endereço ou use Wi-Fi local.';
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
}
