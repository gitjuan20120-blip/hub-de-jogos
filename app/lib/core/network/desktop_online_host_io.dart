import 'dart:convert';
import 'dart:io';

import '../../online/online_hub_server.dart';
import 'desktop_online_host.dart';

DesktopOnlineHost createDesktopOnlineHost() => _IoDesktopOnlineHost();

class _IoDesktopOnlineHost implements DesktopOnlineHost {
  final OnlineHubServer _server = OnlineHubServer();

  @override
  bool get isRunning => _server.isRunning;

  @override
  int get port => _server.port;

  @override
  int get activeRoomsCount => _server.activeRoomCount;

  File? _configFile() {
    try {
      String? baseDir;
      if (Platform.isWindows) {
        baseDir = Platform.environment['APPDATA'] ??
            Platform.environment['USERPROFILE'];
      } else {
        baseDir = Platform.environment['HOME'];
      }
      if (baseDir == null || baseDir.isEmpty) return null;
      final dirName = Platform.isWindows ? 'HubDeJogos' : '.hub_de_jogos';
      final sep = Platform.pathSeparator;
      return File('$baseDir$sep$dirName${sep}online_config.json');
    } catch (_) {
      return null;
    }
  }

  @override
  Future<SavedOnlinePrefs> loadSavedPrefs() async {
    try {
      final file = _configFile();
      if (file == null || !await file.exists()) {
        return const SavedOnlinePrefs();
      }
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) return const SavedOnlinePrefs();
      return SavedOnlinePrefs(
        serverUrl: decoded['serverUrl'] as String?,
        useOnlineMode: decoded['useOnlineMode'] as bool? ?? false,
      );
    } catch (_) {
      return const SavedOnlinePrefs();
    }
  }

  @override
  Future<void> savePrefs({
    String? serverUrl,
    required bool useOnlineMode,
  }) async {
    try {
      final file = _configFile();
      if (file == null) return;
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode({
        'serverUrl': serverUrl,
        'useOnlineMode': useOnlineMode,
      }));
    } catch (_) {}
  }

  @override
  Future<int> startEmbeddedServer({int port = 8080}) async {
    try {
      return await _server.start(port: port);
    } catch (_) {
      return await _server.start(port: 0);
    }
  }

  @override
  Future<void> stopEmbeddedServer() async {
    await _server.stop();
  }

  @override
  Future<String?> fetchPublicIpv4() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final req =
          await client.getUrl(Uri.parse('https://api.ipify.org?format=text'));
      final resp = await req.close().timeout(const Duration(seconds: 4));
      if (resp.statusCode != 200) return null;
      final body = (await resp.transform(utf8.decoder).join()).trim();
      final ipv4 = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');
      return ipv4.hasMatch(body) ? body : null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
