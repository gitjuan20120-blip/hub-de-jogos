import 'package:flutter/material.dart';

import '../core/theme/noir_theme.dart';
import '../games/coup/data/coup_catalog.dart';
import '../games/coup/ui/screens/coup_home_screen.dart';
import '../games/detetive_forense/network/game_session_controller.dart';
import '../games/detetive_forense/ui/screens/home_screen.dart';
import '../games/detetive_forense/ui/screens/join_room_screen.dart';
import '../games/fishing/data/fishing_catalog.dart';
import '../games/fishing/ui/screens/fishing_home_screen.dart';
import '../games/flip7/data/flip7_catalog.dart';
import '../games/flip7/ui/screens/flip7_home_screen.dart';
import '../games/rats_relics/data/rats_relics_catalog.dart';
import '../games/rats_relics/ui/screens/rats_relics_home_screen.dart';
import '../games/scout/data/scout_catalog.dart';
import '../games/scout/ui/screens/scout_home_screen.dart';
import '../games/the_mind/data/the_mind_catalog.dart';
import '../games/the_mind/ui/screens/the_mind_home_screen.dart';
import '../games/uno/data/uno_catalog.dart';
import '../games/uno/ui/screens/uno_home_screen.dart';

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
  final Widget Function(BuildContext context, String? roomCode)?
      deepLinkScreenBuilder;

  const HubGameEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.playersLabel,
    required this.iconAssetPath,
    this.iconQuarterTurns = 0,
    required this.accentColor,
    required this.screenBuilder,
    this.deepLinkScreenBuilder,
  });

  Widget buildForDeepLink(BuildContext context, String? roomCode) {
    if (deepLinkScreenBuilder != null) {
      return deepLinkScreenBuilder!(context, roomCode);
    }
    return screenBuilder(context);
  }
}

class _DetetiveEntryWrapper extends StatefulWidget {
  final String? initialRoomCode;

  const _DetetiveEntryWrapper({this.initialRoomCode});

  @override
  State<_DetetiveEntryWrapper> createState() => _DetetiveEntryWrapperState();
}

class _DetetiveEntryWrapperState extends State<_DetetiveEntryWrapper> {
  final GameSessionController _controller = GameSessionController();

  @override
  void initState() {
    super.initState();
    if (widget.initialRoomCode != null &&
        widget.initialRoomCode!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => JoinRoomScreen(
              controller: _controller,
              initialRoomCode: widget.initialRoomCode,
            ),
          ),
        );
      });
    }
  }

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
      playersLabel: '4 a 12 jogadores • Online / Wi-Fi',
      iconAssetPath: 'assets/hub/icone_detetive.png',
      iconQuarterTurns: 0,
      accentColor: NoirTheme.crimsonGlow,
      screenBuilder: (_) => const _DetetiveEntryWrapper(),
      deepLinkScreenBuilder: (_, code) =>
          _DetetiveEntryWrapper(initialRoomCode: code),
    ),
    HubGameEntry(
      id: 'coup',
      title: 'Coup',
      subtitle: 'Blefe, intriga e Golpe de Estado na Corte',
      playersLabel: '3 a 10 jogadores • Online / Wi-Fi',
      iconAssetPath: CoupCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: NoirTheme.badgeGold,
      screenBuilder: (_) => const CoupHomeScreen(),
      deepLinkScreenBuilder: (_, code) => CoupHomeScreen(initialRoomCode: code),
    ),
    HubGameEntry(
      id: 'uno',
      title: 'UNO',
      subtitle: 'Clássico de 108 cartas com Bloqueio, Reverter, +2 e +4',
      playersLabel: '2 a 10 jogadores • Online / Wi-Fi',
      iconAssetPath: UnoCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFFE53935),
      screenBuilder: (_) => const UnoHomeScreen(),
      deepLinkScreenBuilder: (_, code) => UnoHomeScreen(initialRoomCode: code),
    ),
    HubGameEntry(
      id: 'fishing',
      title: 'Fishing',
      subtitle:
          'Vazas, Baralho do Oceano (1★–5★), Boias e construção de baralho',
      playersLabel: '3 a 5 jogadores • Online / Wi-Fi',
      iconAssetPath: FishingCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFF1995AD),
      screenBuilder: (_) => const FishingHomeScreen(),
      deepLinkScreenBuilder: (_, code) =>
          FishingHomeScreen(initialRoomCode: code),
    ),
    HubGameEntry(
      id: 'flip7',
      title: 'Flip 7',
      subtitle: 'Force a sorte até 200 pts com Freeze, Flip Three e 2ª Chance',
      playersLabel: '3 a 18 jogadores • Online / Wi-Fi',
      iconAssetPath: Flip7Catalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFFF5B700),
      screenBuilder: (_) => const Flip7HomeScreen(),
      deepLinkScreenBuilder: (_, code) =>
          Flip7HomeScreen(initialRoomCode: code),
    ),
    HubGameEntry(
      id: 'scout',
      title: 'Scout',
      subtitle: 'Mão fixa de cartas duplas, Show, Scout e Scout & Show',
      playersLabel: '2 a 5 jogadores • Online / Wi-Fi',
      iconAssetPath: ScoutCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFFF97316),
      screenBuilder: (_) => const ScoutHomeScreen(),
      deepLinkScreenBuilder: (_, code) =>
          ScoutHomeScreen(initialRoomCode: code),
    ),
    HubGameEntry(
      id: 'the_mind',
      title: 'The Mind',
      subtitle:
          'Cooperativo em tempo real (1 a 100), silêncio mental e Estrela Ninja',
      playersLabel: '2 a 12 jogadores • Online / Wi-Fi',
      iconAssetPath: TheMindCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFFFF7A18),
      screenBuilder: (_) => const TheMindHomeScreen(),
      deepLinkScreenBuilder: (_, code) =>
          TheMindHomeScreen(initialRoomCode: code),
    ),
    HubGameEntry(
      id: 'rats_relics',
      title: 'Rats & Relics',
      subtitle:
          'Combine Ratos e Relíquias em combos táticos (Coroa, Cetro, Foice e Lanterna)',
      playersLabel: '2 a 3 jogadores • Online / Wi-Fi',
      iconAssetPath: RatsRelicsCatalog.hubIconPath,
      iconQuarterTurns: 0,
      accentColor: const Color(0xFFD6A85B),
      screenBuilder: (_) => const RatsRelicsHomeScreen(),
      deepLinkScreenBuilder: (_, code) =>
          RatsRelicsHomeScreen(initialRoomCode: code),
    ),
  ];

  static HubGameEntry? byId(String id) {
    for (final g in games) {
      if (g.id == id) return g;
    }
    return null;
  }
}
