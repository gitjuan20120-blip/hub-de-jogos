import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'network/game_session_controller.dart';
import 'ui/screens/home_screen.dart';
import 'ui/theme/noir_theme.dart';

Future<void> _enterImmersiveMode() async {
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _enterImmersiveMode();
  runApp(const DetetiveForenseApp());
}

class DetetiveForenseApp extends StatefulWidget {
  const DetetiveForenseApp({super.key});

  @override
  State<DetetiveForenseApp> createState() => _DetetiveForenseAppState();
}

class _DetetiveForenseAppState extends State<DetetiveForenseApp>
    with WidgetsBindingObserver {
  final GameSessionController _controller = GameSessionController();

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
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Detetive Forense',
      debugShowCheckedModeBanner: false,
      theme: NoirTheme.buildTheme(),
      home: HomeScreen(controller: _controller),
    );
  }
}
