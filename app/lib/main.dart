import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/noir_theme.dart';
import 'hub/hub_screen.dart';

class _HubScrollBehavior extends MaterialScrollBehavior {
  const _HubScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
        PointerDeviceKind.trackpad,
      };
}

Future<void> _enterImmersiveMode() async {
  if (kIsWeb) return;
  try {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.edgeToEdge,
        overlays: [SystemUiOverlay.top],
      );
      SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
      ));
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  } catch (_) {}
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _enterImmersiveMode();
  runApp(const MesaHubApp());
}

class MesaHubApp extends StatefulWidget {
  const MesaHubApp({super.key});

  @override
  State<MesaHubApp> createState() => _MesaHubAppState();
}

class _MesaHubAppState extends State<MesaHubApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enterImmersiveMode();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _enterImmersiveMode();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hub de Jogos',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _HubScrollBehavior(),
      theme: NoirTheme.buildTheme(),
      home: const HubScreen(),
    );
  }
}
