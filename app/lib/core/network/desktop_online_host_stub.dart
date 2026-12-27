import 'desktop_online_host.dart';

DesktopOnlineHost createDesktopOnlineHost() => _StubDesktopOnlineHost();

class _StubDesktopOnlineHost implements DesktopOnlineHost {
  @override
  bool get isRunning => false;

  @override
  int get port => 0;

  @override
  int get activeRoomsCount => 0;

  @override
  Future<SavedOnlinePrefs> loadSavedPrefs() async => const SavedOnlinePrefs();

  @override
  Future<void> savePrefs({String? serverUrl, required bool useOnlineMode}) async {}

  @override
  Future<int> startEmbeddedServer({int port = 8080}) async {
    throw UnsupportedError('Servidor embarcado indisponível nesta plataforma.');
  }

  @override
  Future<void> stopEmbeddedServer() async {}

  @override
  Future<String?> fetchPublicIpv4() async => null;
}
