import 'dart:io';

import 'package:detetive_forense/online/online_hub_server.dart';

Future<void> main(List<String> args) async {
  final portEnv = Platform.environment['PORT'];
  final port = int.tryParse(args.isNotEmpty ? args.first : (portEnv ?? '')) ??
      8080;

  final webDirArg = args.length >= 2
      ? args[1]
      : (Platform.environment['WEB_DIR'] ?? 'build/web');
  final webDir = Directory(webDirArg);

  final server = OnlineHubServer(
    webRoot: webDir.existsSync() ? webDir : null,
  );
  final boundPort = await server.start(port: port);

  stdout.writeln(
    '==============================================================\n'
    '  Hub de Jogos — Servidor Online Multiplayer (8 Jogos)\n'
    '  Web App : http://0.0.0.0:$boundPort/\n'
    '  WS URL  : ws://0.0.0.0:$boundPort/ws/online\n'
    '  Health  : http://0.0.0.0:$boundPort/api/health\n'
    '  Static  : ${webDir.existsSync() ? webDir.absolute.path : "(API/WS only)"}\n'
    '==============================================================',
  );

  // Encerramento gracioso (Linux/Docker SIGTERM + Ctrl+C SIGINT)
  ProcessSignal.sigint.watch().listen((_) async {
    await server.stop();
    exit(0);
  });
  if (!Platform.isWindows) {
    ProcessSignal.sigterm.watch().listen((_) async {
      await server.stop();
      exit(0);
    });
  }
}
