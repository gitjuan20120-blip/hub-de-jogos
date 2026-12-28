import 'package:detetive_forense/core/theme/game_atmosphere.dart';
import 'package:detetive_forense/core/theme/noir_theme.dart';
import 'package:detetive_forense/games/command_nature/data/cn_catalog.dart';
import 'package:detetive_forense/games/command_nature/network/cn_host_server.dart';
import 'package:detetive_forense/games/command_nature/ui/screens/cn_home_screen.dart';
import 'package:detetive_forense/games/coup/data/coup_catalog.dart';
import 'package:detetive_forense/games/coup/network/coup_host_server.dart';
import 'package:detetive_forense/games/coup/ui/screens/coup_home_screen.dart';
import 'package:detetive_forense/games/detetive_forense/network/game_session_controller.dart';
import 'package:detetive_forense/games/detetive_forense/network/local_host_server.dart';
import 'package:detetive_forense/games/detetive_forense/ui/screens/home_screen.dart';
import 'package:detetive_forense/games/fishing/data/fishing_catalog.dart';
import 'package:detetive_forense/games/fishing/network/fishing_host_server.dart';
import 'package:detetive_forense/games/fishing/ui/screens/fishing_home_screen.dart';
import 'package:detetive_forense/games/flip7/data/flip7_catalog.dart';
import 'package:detetive_forense/games/flip7/network/flip7_host_server.dart';
import 'package:detetive_forense/games/flip7/ui/screens/flip7_home_screen.dart';
import 'package:detetive_forense/games/scout/data/scout_catalog.dart';
import 'package:detetive_forense/games/scout/network/scout_host_server.dart';
import 'package:detetive_forense/games/scout/ui/screens/scout_home_screen.dart';
import 'package:detetive_forense/games/the_mind/data/the_mind_catalog.dart';
import 'package:detetive_forense/games/the_mind/network/the_mind_host_server.dart';
import 'package:detetive_forense/games/the_mind/ui/screens/the_mind_home_screen.dart';
import 'package:detetive_forense/games/uno/data/uno_catalog.dart';
import 'package:detetive_forense/games/uno/network/uno_host_server.dart';
import 'package:detetive_forense/games/uno/ui/screens/uno_home_screen.dart';
import 'package:detetive_forense/games/unstable_unicorns/data/uu_catalog.dart';
import 'package:detetive_forense/games/unstable_unicorns/network/uu_host_server.dart';
import 'package:detetive_forense/games/unstable_unicorns/ui/screens/uu_home_screen.dart';
import 'package:flutter/material.dart';

enum PcGameCategory {
  all('Todos'),
  cards('Cartas'),
  deduction('Dedução & Blefe'),
  strategy('Estratégia'),
  coop('Cooperativo');

  final String label;
  const PcGameCategory(this.label);
}

/// Definição de um jogo na edição de computador (`pc_app`).
///
/// Para substituir o layout de um jogo específico por um layout exclusivo de PC
/// no futuro, basta criar o layout em `pc_app/lib/desktop/games/<id>/` e apontar
/// [pcLayoutBuilder] para ele — os motores e controladores de rede continuam
/// 100% compatíveis com o aplicativo mobile (Android e iOS)!
class PcGameDefinition {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final String playersLabel;
  final PcGameCategory category;
  final int wifiPort;
  final String iconAssetPath;
  final Color accentColor;
  final GameVisualIdentity visualIdentity;
  final WidgetBuilder pcLayoutBuilder;

  const PcGameDefinition({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.playersLabel,
    required this.category,
    required this.wifiPort,
    required this.iconAssetPath,
    required this.accentColor,
    required this.visualIdentity,
    required this.pcLayoutBuilder,
  });
}

class _PcDeceptionWrapper extends StatefulWidget {
  const _PcDeceptionWrapper();

  @override
  State<_PcDeceptionWrapper> createState() => _PcDeceptionWrapperState();
}

class _PcDeceptionWrapperState extends State<_PcDeceptionWrapper> {
  final GameSessionController _controller = GameSessionController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HomeScreen(controller: _controller);
}

class PcGameCatalog {
  static final List<PcGameDefinition> games = [
    PcGameDefinition(
      id: 'detetive_forense',
      title: 'Deception',
      subtitle: 'Investigação, dedução e blefe na cena do crime',
      description:
          'Um Cientista Forense guia os Investigadores apenas com fichas de pista enquanto o Assassino tenta enganar toda a mesa. Inclui Cúmplice e Testemunha a partir de 6 jogadores.',
      playersLabel: '4 a 12 jogadores',
      category: PcGameCategory.deduction,
      wifiPort: LocalHostServer.defaultPort,
      iconAssetPath: 'assets/hub/icone_detetive.png',
      accentColor: NoirTheme.crimsonGlow,
      visualIdentity: GameVisualIdentity.deception,
      pcLayoutBuilder: (_) => const _PcDeceptionWrapper(),
    ),
    PcGameDefinition(
      id: 'coup',
      title: 'Coup',
      subtitle: 'Blefe, intriga e Golpe de Estado na Corte',
      description:
          'Acumule moedas, blefe personagens da Corte (Duque, Assassino, Capitão, Condessa, Embaixador e Inquisidor), conteste mentiras e elimine a influência dos rivais.',
      playersLabel: '3 a 10 jogadores',
      category: PcGameCategory.deduction,
      wifiPort: CoupHostServer.defaultPort,
      iconAssetPath: CoupCatalog.hubIconPath,
      accentColor: NoirTheme.badgeGold,
      visualIdentity: GameVisualIdentity.coup,
      pcLayoutBuilder: (_) => const CoupHomeScreen(),
    ),
    PcGameDefinition(
      id: 'uno',
      title: 'UNO',
      subtitle: 'Clássico de 108 cartas com Bloqueio, Reverter, +2 e +4',
      description:
          'Partidas rápidas com todas as 108 cartas clássicas, modo opcional de empilhamento (+2/+4), aviso de UNO e compra animada no baralho.',
      playersLabel: '2 a 10 jogadores',
      category: PcGameCategory.cards,
      wifiPort: UnoHostServer.defaultPort,
      iconAssetPath: UnoCatalog.hubIconPath,
      accentColor: const Color(0xFFE53935),
      visualIdentity: GameVisualIdentity.uno,
      pcLayoutBuilder: (_) => const UnoHomeScreen(),
    ),
    PcGameDefinition(
      id: 'fishing',
      title: 'Fishing',
      subtitle: 'Vazas, Baralho do Oceano (1★–5★) e construção de baralho',
      description:
          '8 rodadas de vazas táticas onde quem ganha menos vazas pesca cartas mais fortes do Baralho do Oceano para virar o jogo nas rodadas seguintes.',
      playersLabel: '3 a 5 jogadores',
      category: PcGameCategory.cards,
      wifiPort: FishingHostServer.defaultPort,
      iconAssetPath: FishingCatalog.hubIconPath,
      accentColor: const Color(0xFF1995AD),
      visualIdentity: GameVisualIdentity.fishing,
      pcLayoutBuilder: (_) => const FishingHomeScreen(),
    ),
    PcGameDefinition(
      id: 'flip7',
      title: 'Flip 7',
      subtitle: 'Force a sorte até 200 pts com Freeze, Flip Three e 2ª Chance',
      description:
          'Compre cartas numeradas sem repetir números para somar pontos e buscar o bônus Flip 7 (+15 pts), usando ações táticas contra adversários.',
      playersLabel: '3 a 18 jogadores',
      category: PcGameCategory.cards,
      wifiPort: Flip7HostServer.defaultPort,
      iconAssetPath: Flip7Catalog.hubIconPath,
      accentColor: const Color(0xFFF5B700),
      visualIdentity: GameVisualIdentity.flip7,
      pcLayoutBuilder: (_) => const Flip7HomeScreen(),
    ),
    PcGameDefinition(
      id: 'scout',
      title: 'Scout',
      subtitle: 'Mão fixa de cartas duplas, Show, Scout e Scout & Show',
      description:
          'Você não pode reorganizar a mão — recrute cartas das pontas da mesa, gire 180° e monte sequências e conjuntos cada vez mais fortes.',
      playersLabel: '2 a 5 jogadores',
      category: PcGameCategory.cards,
      wifiPort: ScoutHostServer.defaultPort,
      iconAssetPath: ScoutCatalog.hubIconPath,
      accentColor: const Color(0xFFF97316),
      visualIdentity: GameVisualIdentity.scout,
      pcLayoutBuilder: (_) => const ScoutHomeScreen(),
    ),
    PcGameDefinition(
      id: 'the_mind',
      title: 'The Mind',
      subtitle: 'Cooperativo em tempo real (1 a 100) e Estrela Ninja',
      description:
          'Sincronize sua mente com a equipe para jogar todas as cartas de 1 a 100 em ordem crescente sem turnos e sem revelar números.',
      playersLabel: '2 a 12 jogadores',
      category: PcGameCategory.coop,
      wifiPort: TheMindHostServer.defaultPort,
      iconAssetPath: TheMindCatalog.hubIconPath,
      accentColor: const Color(0xFFFF7A18),
      visualIdentity: GameVisualIdentity.theMind,
      pcLayoutBuilder: (_) => const TheMindHomeScreen(),
    ),
    PcGameDefinition(
      id: 'unstable_unicorns',
      title: 'Unstable Unicorns',
      subtitle: 'Monte seu Estábulo com Mágicas, Upgrades, Downgrades e Neigh!',
      description:
          'Construa um exército de Unicórnios no seu Estábulo enquanto sabota os oponentes e cancela jogadas em tempo real com a pilha de Neigh.',
      playersLabel: '2 a 8 jogadores',
      category: PcGameCategory.strategy,
      wifiPort: UuHostServer.defaultPort,
      iconAssetPath: UuCatalog.hubIconPath,
      accentColor: const Color(0xFFE040FB),
      visualIdentity: GameVisualIdentity.unstableUnicorns,
      pcLayoutBuilder: (_) => const UuHomeScreen(),
    ),
    PcGameDefinition(
      id: 'command_nature',
      title: 'Command of Nature',
      subtitle: 'Deck-building tático de 4 Facções Elementais (1×1 ou 2×2)',
      description:
          'Escolha seu Sábio (Gota, Folha, Seixo ou Galho), monte sua formação triangular de Elementais, domine os mercados e derrote o Sábio inimigo.',
      playersLabel: '2 ou 4 jogadores',
      category: PcGameCategory.strategy,
      wifiPort: CnHostServer.defaultPort,
      iconAssetPath: CnCatalog.hubIconPath,
      accentColor: const Color(0xFF10B981),
      visualIdentity: GameVisualIdentity.commandNature,
      pcLayoutBuilder: (_) => const CnHomeScreen(),
    ),
  ];

  static PcGameDefinition byId(String id) =>
      games.firstWhere((g) => g.id == id, orElse: () => games.first);
}
