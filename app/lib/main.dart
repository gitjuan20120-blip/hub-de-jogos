import 'package:flutter/material.dart';

import 'network/game_session_controller.dart';
import 'ui/screens/home_screen.dart';
import 'ui/theme/noir_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DetetiveForenseApp());
}

class DetetiveForenseApp extends StatefulWidget {
  const DetetiveForenseApp({super.key});

  @override
  State<DetetiveForenseApp> createState() => _DetetiveForenseAppState();
}

class _DetetiveForenseAppState extends State<DetetiveForenseApp> {
  final GameSessionController _controller = GameSessionController();

  @override
  void dispose() {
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
