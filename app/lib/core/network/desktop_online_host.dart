import 'desktop_online_host_stub.dart'
    if (dart.library.io) 'desktop_online_host_io.dart' as impl;

class SavedOnlinePrefs {
  final String? serverUrl;
  final bool useOnlineMode;

  const SavedOnlinePrefs({
    this.serverUrl,
    this.useOnlineMode = false,
  });
}

/// Camada nativa de computador/mobile para:
/// - Salvar e carregar a URL do Servidor Online em disco (`online_config.json`);
/// - Ligar/desligar o Servidor Online Unificado (`OnlineHubServer`) embutido direto no PC;
/// - Consultar o IP Público IPv4 do computador para hospedar partidas pela Internet.
abstract class DesktopOnlineHost {
  bool get isRunning;
  int get port;
  int get activeRoomsCount;

  factory DesktopOnlineHost() => impl.createDesktopOnlineHost();

  Future<SavedOnlinePrefs> loadSavedPrefs();
  Future<void> savePrefs({String? serverUrl, required bool useOnlineMode});

  Future<int> startEmbeddedServer({int port = 8080});
  Future<void> stopEmbeddedServer();

  Future<String?> fetchPublicIpv4();
}
