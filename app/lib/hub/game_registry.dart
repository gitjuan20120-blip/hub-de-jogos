import 'package:flutter/material.dart';

import '../core/theme/noir_theme.dart';
import '../games/command_nature/data/cn_catalog.dart';
import '../games/command_nature/ui/screens/cn_home_screen.dart';
import '../games/coup/data/coup_catalog.dart';
import '../games/coup/ui/screens/coup_home_screen.dart';
import '../games/detetive_forense/network/game_session_controller.dart';
import '../games/detetive_forense/ui/screens/home_screen.dart';
import '../games/fishing/data/fishing_catalog.dart';
import '../games/fishing/ui/screens/fishing_home_screen.dart';
import '../games/flip7/data/flip7_catalog.dart';
import '../games/flip7/ui/screens/flip7_home_screen.dart';
import '../games/scout/data/scout_catalog.dart';
import '../games/scout/ui/screens/scout_home_screen.dart';
import '../games/the_mind/data/the_mind_catalog.dart';
import '../games/the_mind/ui/screens/the_mind_home_screen.dart';
import '../games/uno/data/uno_catalog.dart';
import '../games/uno/ui/screens/uno_home_screen.dart';
import '../games/unstable_unicorns/data/uu_catalog.dart';
import '../games/unstable_unicorns/ui/screens/uu_home_screen.dart';

/// Definição modular de um jogo na Biblioteca do Hub.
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
      title: 'Deception',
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
    HubGameEntry(
      id: 'uno',
      title: 'UNO',
      subtitle: 'Clássico de 108 cartas com Bloqueio, Reverter, +2 e +4',
      playersLabel: '2 a 10 jogadores • Wi-Fi',
      iconAssetPath: UnoCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFFE53935),
      screenBuilder: (_) => const UnoHomeScreen(),
    ),
    HubGameEntry(
      id: 'fishing',
      title: 'Fishing',
      subtitle:
          'Vazas, Baralho do Oceano (1★–5★), Boias e construção de baralho',
      playersLabel: '3 a 5 jogadores • Wi-Fi',
      iconAssetPath: FishingCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFF1995AD),
      screenBuilder: (_) => const FishingHomeScreen(),
    ),
    HubGameEntry(
      id: 'flip7',
      title: 'Flip 7',
      subtitle: 'Force a sorte até 200 pts com Freeze, Flip Three e 2ª Chance',
      playersLabel: '3 a 18 jogadores • Wi-Fi',
      iconAssetPath: Flip7Catalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFFF5B700),
      screenBuilder: (_) => const Flip7HomeScreen(),
    ),
    HubGameEntry(
      id: 'scout',
      title: 'Scout',
      subtitle: 'Mão fixa de cartas duplas, Show, Scout e Scout & Show',
      playersLabel: '2 a 5 jogadores • Wi-Fi',
      iconAssetPath: ScoutCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFFF97316),
      screenBuilder: (_) => const ScoutHomeScreen(),
    ),
    HubGameEntry(
      id: 'the_mind',
      title: 'The Mind',
      subtitle:
          'Cooperativo em tempo real (1 a 100), silêncio mental e Estrela Ninja',
      playersLabel: '2 a 12 jogadores • Wi-Fi',
      iconAssetPath: TheMindCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFFFF7A18),
      screenBuilder: (_) => const TheMindHomeScreen(),
    ),
    HubGameEntry(
      id: 'unstable_unicorns',
      title: 'Unstable Unicorns',
      subtitle:
          'Monte seu Estábulo de Unicórnios, use Mágicas, Upgrades, Downgrades e Neigh!',
      playersLabel: '2 a 8 jogadores • Wi-Fi',
      iconAssetPath: UuCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFFE040FB),
      screenBuilder: (_) => const UuHomeScreen(),
    ),
    HubGameEntry(
      id: 'command_nature',
      title: 'Command of Nature',
      subtitle:
          'Deck-building tático de 4 Facções Elementais em Formação Triangular (1x1 ou 2x2)',
      playersLabel: '2 ou 4 jogadores • Wi-Fi',
      iconAssetPath: CnCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFF10B981),
      screenBuilder: (_) => const CnHomeScreen(),
    ),
  ];
}
