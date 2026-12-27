import 'dart:io';

import 'package:detetive_forense/online/online_hub_server.dart';

Future<void> main(List<String> args) async {
  final portEnv = Platform.environment['PORT'];
  final port = int.tryParse(args.isNotEmpty ? args.first : (portEnv ?? '')) ??
      8080;

  final server = OnlineHubServer();
  final boundPort = await server.start(port: port);

  stdout.writeln(
    '==============================================================\n'
    '  Hub de Jogos — Servidor Online (Desktop PC, Android & iOS)\n'
    '  WS URL  : ws://0.0.0.0:$boundPort/ws/online\n'
    '  Health  : http://0.0.0.0:$boundPort/api/health\n'
    '  Rooms   : http://0.0.0.0:$boundPort/api/rooms\n'
    '==============================================================',
  );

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
