import 'dart:ui';

import 'package:detetive_forense/core/theme/noir_theme.dart';
import 'package:flutter/material.dart';

import 'desktop/pc_desktop_shell.dart';

class _PcScrollBehavior extends MaterialScrollBehavior {
  const _PcScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.mouse,
        PointerDeviceKind.touch,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
      };
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Blindagem de estabilidade no Desktop: erros assíncronos de rede/áudio
  // nunca encerram o aplicativo de computador inesperadamente.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('[HubDeJogosPC] Erro assíncrono capturado: $error');
    return true;
  };

  runApp(const HubDeJogosPcApp());
}

class HubDeJogosPcApp extends StatelessWidget {
  const HubDeJogosPcApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hub de Jogos PC',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _PcScrollBehavior(),
      theme: NoirTheme.buildTheme(),
      home: const PcDesktopShell(),
    );
  }
}
