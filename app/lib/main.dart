import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/noir_theme.dart';
import 'hub/hub_screen.dart';

Future<void> _enterImmersiveMode() async {
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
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
      theme: NoirTheme.buildTheme(),
      home: const HubScreen(),
    );
  }
}
