import 'package:flutter/material.dart';

import '../core/theme/noir_theme.dart';
import '../games/coup/data/coup_catalog.dart';
import '../games/coup/ui/screens/coup_home_screen.dart';
import '../games/detetive_forense/network/game_session_controller.dart';
import '../games/detetive_forense/ui/screens/home_screen.dart';

/// Definição modular de um jogo na Biblioteca do Hub.
/// Para adicionar um novo jogo no futuro, basta criar a pasta em `lib/games/<novo_jogo>/`
/// e registrar uma nova entrada nesta lista!
class HubGameEntry {
  final String id;
  final String title;
  final String subtitle;
  final String playersLabel;
  final String iconAssetPath;
  final int iconQuarterTurns;
  final Color accentColor;
  final WidgetBuilder screenBuilder;

  const HubGameEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.playersLabel,
    required this.iconAssetPath,
    this.iconQuarterTurns = 0,
    required this.accentColor,
    required this.screenBuilder,
  });
}

class _DetetiveEntryWrapper extends StatefulWidget {
  const _DetetiveEntryWrapper();

  @override
  State<_DetetiveEntryWrapper> createState() => _DetetiveEntryWrapperState();
}

class _DetetiveEntryWrapperState extends State<_DetetiveEntryWrapper> {
  final GameSessionController _controller = GameSessionController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HomeScreen(controller: _controller);
  }
}

class GameRegistry {
  static final List<HubGameEntry> games = [
    HubGameEntry(
      id: 'detetive_forense',
      title: 'Detetive Forense',
      subtitle: 'Investigação, dedução e blefe na cena do crime',
      playersLabel: '4 a 12 jogadores • Wi-Fi',
      iconAssetPath: 'assets/hub/icone_detetive.png',
      iconQuarterTurns: 0,
      accentColor: NoirTheme.crimsonGlow,
      screenBuilder: (_) => const _DetetiveEntryWrapper(),
    ),
    HubGameEntry(
      id: 'coup',
      title: 'Coup',
      subtitle: 'Blefe, intriga e Golpe de Estado na Corte',
      playersLabel: '3 a 10 jogadores • Wi-Fi',
      iconAssetPath: CoupCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: NoirTheme.badgeGold,
      screenBuilder: (_) => const CoupHomeScreen(),
    ),
  ];
}
