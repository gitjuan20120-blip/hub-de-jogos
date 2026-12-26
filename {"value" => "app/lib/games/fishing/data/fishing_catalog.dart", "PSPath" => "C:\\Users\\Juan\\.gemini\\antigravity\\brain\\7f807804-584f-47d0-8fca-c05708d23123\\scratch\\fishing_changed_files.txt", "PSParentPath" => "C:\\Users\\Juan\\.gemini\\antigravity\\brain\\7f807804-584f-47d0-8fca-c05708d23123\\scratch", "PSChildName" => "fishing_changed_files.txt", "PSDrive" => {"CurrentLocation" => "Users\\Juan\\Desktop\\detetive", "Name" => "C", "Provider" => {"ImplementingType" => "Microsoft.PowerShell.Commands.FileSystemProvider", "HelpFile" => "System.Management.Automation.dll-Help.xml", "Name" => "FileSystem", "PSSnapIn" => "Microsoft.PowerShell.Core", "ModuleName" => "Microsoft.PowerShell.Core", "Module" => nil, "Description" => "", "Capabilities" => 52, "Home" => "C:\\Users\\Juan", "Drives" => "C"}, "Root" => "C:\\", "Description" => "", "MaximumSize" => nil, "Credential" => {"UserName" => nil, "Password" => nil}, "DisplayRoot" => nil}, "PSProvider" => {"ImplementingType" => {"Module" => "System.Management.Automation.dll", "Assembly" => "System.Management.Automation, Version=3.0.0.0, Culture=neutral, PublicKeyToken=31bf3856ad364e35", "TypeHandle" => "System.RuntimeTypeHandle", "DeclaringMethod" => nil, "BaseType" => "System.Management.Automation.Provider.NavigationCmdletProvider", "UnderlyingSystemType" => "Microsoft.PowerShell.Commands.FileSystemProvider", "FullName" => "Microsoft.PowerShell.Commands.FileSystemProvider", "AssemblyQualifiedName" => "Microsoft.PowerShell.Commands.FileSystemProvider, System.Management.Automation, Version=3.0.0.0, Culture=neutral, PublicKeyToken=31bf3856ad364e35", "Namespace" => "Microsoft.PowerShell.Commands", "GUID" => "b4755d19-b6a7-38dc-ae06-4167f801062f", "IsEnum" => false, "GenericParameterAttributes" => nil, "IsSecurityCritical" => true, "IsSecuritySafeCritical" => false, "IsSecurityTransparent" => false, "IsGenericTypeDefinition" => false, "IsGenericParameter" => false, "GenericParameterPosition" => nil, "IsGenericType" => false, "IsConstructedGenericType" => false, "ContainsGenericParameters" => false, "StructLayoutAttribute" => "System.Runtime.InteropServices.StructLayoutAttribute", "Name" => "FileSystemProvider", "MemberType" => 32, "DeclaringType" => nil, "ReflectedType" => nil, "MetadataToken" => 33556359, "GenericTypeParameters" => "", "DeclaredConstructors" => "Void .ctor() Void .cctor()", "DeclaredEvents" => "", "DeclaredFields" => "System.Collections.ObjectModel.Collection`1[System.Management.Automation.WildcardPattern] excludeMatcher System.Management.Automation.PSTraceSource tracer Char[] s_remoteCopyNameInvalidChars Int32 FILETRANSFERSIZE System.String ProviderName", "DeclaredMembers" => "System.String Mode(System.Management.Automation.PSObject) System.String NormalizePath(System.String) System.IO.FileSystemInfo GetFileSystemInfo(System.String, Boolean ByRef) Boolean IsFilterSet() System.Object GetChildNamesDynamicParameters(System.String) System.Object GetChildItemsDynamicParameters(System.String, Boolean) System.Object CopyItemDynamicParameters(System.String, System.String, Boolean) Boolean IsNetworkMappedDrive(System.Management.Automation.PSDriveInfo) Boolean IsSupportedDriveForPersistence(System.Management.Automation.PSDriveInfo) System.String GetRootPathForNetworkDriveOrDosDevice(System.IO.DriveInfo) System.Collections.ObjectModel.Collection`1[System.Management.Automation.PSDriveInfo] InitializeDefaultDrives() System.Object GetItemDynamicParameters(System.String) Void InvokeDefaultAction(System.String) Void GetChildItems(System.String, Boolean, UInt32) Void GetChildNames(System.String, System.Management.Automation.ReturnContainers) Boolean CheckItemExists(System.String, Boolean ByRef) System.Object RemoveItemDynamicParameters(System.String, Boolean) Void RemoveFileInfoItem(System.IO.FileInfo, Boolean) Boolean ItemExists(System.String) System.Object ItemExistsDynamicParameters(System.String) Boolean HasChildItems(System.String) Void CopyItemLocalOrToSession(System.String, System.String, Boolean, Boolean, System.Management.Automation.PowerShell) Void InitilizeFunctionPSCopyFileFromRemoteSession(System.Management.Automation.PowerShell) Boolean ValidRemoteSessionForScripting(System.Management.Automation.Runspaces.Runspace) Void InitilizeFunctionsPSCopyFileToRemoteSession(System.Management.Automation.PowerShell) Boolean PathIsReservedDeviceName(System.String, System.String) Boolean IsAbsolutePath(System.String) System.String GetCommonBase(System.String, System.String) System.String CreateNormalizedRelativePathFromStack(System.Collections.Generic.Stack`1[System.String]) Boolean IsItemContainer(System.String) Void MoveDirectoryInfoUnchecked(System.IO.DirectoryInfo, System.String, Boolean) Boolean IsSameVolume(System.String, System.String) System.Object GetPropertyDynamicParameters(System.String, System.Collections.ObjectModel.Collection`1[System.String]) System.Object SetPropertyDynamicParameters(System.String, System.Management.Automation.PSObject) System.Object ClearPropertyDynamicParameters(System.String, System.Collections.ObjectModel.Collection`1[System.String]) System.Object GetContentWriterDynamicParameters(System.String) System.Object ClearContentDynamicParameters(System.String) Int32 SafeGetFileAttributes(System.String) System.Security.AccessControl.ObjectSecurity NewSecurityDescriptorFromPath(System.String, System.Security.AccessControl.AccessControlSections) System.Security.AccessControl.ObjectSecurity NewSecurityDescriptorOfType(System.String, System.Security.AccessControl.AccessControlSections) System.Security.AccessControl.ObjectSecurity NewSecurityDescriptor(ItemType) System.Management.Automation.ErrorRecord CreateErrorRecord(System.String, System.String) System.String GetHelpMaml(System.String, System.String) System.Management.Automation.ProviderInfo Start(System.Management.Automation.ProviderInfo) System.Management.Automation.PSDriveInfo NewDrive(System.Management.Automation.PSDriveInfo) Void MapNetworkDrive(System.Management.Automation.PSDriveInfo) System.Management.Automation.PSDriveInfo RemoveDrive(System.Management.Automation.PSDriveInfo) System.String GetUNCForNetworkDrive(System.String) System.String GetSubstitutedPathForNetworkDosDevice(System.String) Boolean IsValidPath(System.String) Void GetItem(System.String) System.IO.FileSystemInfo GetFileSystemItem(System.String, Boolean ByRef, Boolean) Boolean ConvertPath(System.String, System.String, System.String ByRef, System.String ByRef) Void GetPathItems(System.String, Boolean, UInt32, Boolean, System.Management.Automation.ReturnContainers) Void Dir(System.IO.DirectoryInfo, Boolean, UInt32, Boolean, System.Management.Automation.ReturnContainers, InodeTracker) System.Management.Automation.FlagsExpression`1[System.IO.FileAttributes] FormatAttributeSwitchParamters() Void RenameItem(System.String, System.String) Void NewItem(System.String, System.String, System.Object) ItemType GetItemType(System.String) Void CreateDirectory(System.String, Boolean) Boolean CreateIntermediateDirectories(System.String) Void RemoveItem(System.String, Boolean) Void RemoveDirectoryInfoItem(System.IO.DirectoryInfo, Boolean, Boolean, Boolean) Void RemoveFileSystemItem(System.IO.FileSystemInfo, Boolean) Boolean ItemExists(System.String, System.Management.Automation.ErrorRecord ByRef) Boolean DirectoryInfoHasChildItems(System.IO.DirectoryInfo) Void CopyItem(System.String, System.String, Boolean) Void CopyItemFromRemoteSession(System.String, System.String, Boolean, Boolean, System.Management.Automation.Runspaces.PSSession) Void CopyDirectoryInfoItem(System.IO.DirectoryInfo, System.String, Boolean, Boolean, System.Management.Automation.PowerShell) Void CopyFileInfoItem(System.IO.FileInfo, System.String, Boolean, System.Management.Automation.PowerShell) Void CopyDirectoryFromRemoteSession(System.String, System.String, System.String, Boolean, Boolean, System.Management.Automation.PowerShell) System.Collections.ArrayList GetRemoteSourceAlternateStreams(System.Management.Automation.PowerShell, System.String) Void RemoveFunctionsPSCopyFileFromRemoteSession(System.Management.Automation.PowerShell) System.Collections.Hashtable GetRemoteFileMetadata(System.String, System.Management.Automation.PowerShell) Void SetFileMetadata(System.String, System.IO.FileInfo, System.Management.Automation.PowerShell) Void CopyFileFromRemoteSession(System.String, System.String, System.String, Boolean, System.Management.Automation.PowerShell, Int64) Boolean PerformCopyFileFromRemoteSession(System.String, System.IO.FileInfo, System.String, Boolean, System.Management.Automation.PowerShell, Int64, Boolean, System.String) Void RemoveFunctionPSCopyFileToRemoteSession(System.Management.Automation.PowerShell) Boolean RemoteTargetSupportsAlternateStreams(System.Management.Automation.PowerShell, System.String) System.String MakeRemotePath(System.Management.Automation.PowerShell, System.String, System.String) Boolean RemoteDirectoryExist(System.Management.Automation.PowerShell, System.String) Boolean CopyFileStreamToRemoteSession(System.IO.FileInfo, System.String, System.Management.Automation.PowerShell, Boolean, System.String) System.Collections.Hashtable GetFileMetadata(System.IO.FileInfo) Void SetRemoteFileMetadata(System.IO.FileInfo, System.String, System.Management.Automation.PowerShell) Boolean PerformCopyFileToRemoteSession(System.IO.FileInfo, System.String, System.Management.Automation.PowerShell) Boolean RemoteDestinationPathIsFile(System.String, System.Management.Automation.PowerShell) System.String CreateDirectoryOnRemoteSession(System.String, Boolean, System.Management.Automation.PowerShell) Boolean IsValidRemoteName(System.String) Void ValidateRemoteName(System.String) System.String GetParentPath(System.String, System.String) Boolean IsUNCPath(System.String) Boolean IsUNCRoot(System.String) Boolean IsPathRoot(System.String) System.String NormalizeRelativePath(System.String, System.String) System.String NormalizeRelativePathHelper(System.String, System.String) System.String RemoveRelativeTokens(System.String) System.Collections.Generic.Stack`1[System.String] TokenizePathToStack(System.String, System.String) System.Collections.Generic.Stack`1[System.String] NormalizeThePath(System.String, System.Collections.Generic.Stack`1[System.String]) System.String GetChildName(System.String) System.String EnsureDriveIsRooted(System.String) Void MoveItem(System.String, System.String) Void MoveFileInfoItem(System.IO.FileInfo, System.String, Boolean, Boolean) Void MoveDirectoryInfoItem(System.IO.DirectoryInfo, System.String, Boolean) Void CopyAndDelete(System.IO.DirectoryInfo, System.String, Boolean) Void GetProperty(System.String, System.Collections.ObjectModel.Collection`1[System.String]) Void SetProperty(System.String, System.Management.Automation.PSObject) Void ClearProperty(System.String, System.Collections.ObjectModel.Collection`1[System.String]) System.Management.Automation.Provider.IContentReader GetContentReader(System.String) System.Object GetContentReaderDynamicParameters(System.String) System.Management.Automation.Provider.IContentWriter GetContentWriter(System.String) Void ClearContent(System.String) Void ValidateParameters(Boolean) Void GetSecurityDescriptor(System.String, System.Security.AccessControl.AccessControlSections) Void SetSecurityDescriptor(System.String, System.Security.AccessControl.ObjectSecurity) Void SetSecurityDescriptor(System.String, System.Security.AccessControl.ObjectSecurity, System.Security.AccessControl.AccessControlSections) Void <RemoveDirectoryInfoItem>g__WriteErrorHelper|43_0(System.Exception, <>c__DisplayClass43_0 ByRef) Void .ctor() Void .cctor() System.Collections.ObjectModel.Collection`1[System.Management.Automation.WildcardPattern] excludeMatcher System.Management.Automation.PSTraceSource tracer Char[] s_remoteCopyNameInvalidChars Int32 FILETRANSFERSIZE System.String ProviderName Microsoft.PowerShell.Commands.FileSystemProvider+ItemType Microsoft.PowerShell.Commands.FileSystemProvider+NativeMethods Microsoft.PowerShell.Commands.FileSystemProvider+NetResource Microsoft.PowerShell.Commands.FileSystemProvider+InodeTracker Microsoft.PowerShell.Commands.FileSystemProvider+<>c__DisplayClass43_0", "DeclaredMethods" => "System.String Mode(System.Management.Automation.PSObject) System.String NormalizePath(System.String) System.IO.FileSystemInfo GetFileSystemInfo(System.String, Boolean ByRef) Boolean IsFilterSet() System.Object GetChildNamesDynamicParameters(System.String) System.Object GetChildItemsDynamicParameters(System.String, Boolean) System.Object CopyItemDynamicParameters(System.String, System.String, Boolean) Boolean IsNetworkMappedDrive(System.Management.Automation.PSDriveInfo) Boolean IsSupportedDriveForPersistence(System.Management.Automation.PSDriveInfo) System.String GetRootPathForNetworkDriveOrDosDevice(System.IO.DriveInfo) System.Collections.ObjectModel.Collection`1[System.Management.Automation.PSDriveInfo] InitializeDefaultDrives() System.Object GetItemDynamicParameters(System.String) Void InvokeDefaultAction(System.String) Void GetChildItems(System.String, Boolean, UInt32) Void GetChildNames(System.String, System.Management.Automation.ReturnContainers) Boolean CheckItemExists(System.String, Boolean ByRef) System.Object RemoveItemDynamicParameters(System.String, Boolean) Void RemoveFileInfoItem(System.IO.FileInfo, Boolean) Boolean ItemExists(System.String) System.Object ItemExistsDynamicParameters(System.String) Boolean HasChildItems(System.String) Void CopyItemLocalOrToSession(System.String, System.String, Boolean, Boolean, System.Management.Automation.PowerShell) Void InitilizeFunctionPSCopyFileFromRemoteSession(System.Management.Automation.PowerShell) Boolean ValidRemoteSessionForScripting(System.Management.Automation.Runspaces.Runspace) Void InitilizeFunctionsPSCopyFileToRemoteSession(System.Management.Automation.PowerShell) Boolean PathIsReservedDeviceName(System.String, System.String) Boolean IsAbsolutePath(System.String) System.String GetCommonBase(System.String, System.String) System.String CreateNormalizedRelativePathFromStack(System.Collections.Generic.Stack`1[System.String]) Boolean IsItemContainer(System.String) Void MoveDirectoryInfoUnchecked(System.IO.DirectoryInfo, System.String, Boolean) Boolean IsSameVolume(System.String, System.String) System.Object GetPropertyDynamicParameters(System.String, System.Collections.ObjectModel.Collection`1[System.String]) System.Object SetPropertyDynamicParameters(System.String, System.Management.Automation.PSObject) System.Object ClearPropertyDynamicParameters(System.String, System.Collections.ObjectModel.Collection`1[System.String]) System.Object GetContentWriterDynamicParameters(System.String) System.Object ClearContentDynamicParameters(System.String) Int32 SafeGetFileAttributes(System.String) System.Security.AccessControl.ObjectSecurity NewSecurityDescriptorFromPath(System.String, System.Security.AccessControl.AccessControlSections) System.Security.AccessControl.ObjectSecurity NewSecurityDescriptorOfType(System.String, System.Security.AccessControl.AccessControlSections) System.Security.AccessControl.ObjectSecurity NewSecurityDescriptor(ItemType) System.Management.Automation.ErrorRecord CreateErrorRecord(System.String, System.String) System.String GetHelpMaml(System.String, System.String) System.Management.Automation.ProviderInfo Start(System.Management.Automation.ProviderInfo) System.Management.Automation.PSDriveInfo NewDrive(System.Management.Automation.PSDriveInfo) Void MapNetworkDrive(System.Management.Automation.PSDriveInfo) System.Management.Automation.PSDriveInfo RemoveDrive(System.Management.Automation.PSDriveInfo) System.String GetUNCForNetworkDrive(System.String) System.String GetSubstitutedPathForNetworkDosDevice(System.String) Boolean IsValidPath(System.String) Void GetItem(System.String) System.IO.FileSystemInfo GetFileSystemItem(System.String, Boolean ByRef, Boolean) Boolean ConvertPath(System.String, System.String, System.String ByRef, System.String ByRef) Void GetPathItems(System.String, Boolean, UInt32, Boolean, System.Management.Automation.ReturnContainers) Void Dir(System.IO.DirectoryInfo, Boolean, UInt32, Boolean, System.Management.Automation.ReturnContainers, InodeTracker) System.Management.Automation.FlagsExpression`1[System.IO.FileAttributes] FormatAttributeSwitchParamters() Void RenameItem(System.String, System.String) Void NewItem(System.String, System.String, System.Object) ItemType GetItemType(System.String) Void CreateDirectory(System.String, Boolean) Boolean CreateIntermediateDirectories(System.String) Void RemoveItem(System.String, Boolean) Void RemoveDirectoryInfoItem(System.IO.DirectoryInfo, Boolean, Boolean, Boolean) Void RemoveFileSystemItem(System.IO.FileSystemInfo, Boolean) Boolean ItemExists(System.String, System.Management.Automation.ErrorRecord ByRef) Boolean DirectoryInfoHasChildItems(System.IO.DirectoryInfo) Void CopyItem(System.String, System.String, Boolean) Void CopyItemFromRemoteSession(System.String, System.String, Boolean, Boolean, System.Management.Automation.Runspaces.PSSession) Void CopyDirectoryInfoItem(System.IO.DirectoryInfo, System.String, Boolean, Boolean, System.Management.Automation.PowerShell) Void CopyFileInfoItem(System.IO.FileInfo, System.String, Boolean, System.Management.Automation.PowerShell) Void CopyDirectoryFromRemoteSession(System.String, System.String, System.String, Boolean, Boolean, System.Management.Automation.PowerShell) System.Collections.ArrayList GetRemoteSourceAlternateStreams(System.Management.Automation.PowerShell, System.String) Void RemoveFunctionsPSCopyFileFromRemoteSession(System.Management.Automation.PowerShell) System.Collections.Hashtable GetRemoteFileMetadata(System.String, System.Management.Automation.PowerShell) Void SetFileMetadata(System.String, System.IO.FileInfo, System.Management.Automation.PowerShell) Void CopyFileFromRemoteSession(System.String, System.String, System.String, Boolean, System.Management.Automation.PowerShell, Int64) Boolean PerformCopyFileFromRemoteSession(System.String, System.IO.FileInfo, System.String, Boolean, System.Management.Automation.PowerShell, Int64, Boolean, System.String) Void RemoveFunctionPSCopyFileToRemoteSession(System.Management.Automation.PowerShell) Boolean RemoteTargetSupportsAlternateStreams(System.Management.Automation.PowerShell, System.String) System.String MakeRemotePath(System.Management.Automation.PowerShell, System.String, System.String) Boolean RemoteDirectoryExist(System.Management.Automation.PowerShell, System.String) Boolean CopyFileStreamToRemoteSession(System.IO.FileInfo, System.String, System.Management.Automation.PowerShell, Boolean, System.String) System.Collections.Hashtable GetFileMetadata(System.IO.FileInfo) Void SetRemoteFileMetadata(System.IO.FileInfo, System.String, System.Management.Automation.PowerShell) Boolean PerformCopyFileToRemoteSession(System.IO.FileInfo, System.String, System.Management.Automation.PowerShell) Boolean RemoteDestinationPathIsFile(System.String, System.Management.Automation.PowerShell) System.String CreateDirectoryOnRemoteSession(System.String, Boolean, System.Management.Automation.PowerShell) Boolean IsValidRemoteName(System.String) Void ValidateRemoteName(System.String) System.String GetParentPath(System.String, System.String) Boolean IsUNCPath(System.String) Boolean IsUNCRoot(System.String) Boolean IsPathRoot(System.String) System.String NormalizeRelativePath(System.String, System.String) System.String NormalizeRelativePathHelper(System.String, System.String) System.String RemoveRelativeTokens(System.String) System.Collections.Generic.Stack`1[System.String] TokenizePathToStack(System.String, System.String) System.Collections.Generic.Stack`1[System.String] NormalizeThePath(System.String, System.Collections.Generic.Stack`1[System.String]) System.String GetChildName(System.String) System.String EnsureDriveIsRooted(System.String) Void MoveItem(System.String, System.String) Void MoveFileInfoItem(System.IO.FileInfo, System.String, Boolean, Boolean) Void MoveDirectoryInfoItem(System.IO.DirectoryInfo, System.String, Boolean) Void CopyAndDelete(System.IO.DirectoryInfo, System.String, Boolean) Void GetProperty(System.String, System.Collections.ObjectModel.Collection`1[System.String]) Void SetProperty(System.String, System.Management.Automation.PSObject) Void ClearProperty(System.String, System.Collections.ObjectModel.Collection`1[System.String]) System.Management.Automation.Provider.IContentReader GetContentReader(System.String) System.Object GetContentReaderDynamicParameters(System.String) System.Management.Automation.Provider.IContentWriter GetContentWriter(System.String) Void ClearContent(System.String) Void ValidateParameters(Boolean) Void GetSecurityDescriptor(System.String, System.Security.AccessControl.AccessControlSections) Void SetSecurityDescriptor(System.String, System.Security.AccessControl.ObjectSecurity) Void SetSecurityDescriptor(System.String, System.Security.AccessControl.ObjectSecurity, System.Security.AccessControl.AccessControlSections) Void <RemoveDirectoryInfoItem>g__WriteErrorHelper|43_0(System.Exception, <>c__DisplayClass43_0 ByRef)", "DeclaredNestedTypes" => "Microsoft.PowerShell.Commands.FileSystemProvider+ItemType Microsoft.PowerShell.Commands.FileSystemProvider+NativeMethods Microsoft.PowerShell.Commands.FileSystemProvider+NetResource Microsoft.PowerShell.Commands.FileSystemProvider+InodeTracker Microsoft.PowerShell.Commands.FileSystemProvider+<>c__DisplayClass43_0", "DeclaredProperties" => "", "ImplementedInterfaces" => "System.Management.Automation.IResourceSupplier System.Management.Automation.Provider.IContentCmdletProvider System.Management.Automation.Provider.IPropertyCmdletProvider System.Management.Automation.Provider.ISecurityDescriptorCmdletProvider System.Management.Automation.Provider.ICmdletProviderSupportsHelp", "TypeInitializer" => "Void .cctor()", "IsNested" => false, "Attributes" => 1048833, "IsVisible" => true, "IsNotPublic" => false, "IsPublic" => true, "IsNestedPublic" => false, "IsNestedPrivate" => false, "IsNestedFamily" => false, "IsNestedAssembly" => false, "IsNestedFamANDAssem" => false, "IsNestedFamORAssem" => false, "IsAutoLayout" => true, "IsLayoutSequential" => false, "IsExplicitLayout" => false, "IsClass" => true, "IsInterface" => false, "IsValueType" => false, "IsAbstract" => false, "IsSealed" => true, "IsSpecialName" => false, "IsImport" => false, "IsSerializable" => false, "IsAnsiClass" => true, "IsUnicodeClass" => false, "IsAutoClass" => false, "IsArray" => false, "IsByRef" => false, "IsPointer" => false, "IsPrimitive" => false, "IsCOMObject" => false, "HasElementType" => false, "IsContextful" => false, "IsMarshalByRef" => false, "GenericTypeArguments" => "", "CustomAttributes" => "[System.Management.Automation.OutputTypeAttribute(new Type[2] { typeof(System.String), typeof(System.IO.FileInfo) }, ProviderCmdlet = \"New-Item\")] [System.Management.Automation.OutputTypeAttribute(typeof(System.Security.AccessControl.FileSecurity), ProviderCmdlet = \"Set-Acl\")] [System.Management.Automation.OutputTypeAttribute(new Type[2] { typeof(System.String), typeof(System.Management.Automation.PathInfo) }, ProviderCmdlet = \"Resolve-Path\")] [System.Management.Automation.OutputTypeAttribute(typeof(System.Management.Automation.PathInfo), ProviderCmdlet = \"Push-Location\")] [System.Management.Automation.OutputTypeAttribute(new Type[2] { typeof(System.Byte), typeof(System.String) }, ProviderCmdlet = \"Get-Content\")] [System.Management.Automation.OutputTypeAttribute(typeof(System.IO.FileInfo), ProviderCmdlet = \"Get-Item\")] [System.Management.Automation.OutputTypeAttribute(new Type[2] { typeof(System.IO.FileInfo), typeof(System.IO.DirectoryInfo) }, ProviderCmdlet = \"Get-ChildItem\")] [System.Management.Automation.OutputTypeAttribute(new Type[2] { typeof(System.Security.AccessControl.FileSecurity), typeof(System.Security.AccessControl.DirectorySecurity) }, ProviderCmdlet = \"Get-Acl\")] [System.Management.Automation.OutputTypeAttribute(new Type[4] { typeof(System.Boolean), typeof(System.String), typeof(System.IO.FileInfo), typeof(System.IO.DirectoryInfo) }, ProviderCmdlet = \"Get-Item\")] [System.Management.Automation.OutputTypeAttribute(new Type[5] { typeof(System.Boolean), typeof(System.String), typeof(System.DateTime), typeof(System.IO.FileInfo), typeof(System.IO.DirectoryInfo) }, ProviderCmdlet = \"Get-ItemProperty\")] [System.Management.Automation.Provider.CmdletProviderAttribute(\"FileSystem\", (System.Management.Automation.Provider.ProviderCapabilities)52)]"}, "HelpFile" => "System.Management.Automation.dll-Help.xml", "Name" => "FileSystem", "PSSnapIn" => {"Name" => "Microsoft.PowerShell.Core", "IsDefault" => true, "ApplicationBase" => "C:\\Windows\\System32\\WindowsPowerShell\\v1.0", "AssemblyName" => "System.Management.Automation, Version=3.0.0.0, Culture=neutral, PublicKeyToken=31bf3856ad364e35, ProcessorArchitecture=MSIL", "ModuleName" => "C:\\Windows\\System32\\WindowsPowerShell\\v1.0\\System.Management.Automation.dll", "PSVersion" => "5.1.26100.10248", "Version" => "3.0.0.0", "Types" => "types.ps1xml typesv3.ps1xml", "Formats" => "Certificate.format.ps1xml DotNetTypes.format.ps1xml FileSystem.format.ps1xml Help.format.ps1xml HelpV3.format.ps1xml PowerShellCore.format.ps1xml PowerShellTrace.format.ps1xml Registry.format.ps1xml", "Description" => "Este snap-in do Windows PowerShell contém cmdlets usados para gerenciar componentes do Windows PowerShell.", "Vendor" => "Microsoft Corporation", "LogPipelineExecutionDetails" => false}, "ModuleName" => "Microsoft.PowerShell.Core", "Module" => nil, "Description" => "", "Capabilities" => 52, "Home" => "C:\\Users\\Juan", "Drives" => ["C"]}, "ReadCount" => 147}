import 'dart:math';

import '../models/fishing_models.dart';

class FishingRuleSheet {
  final String title;
  final String assetPath;

  const FishingRuleSheet({required this.title, required this.assetPath});
}

class FishingCatalog {
  static const String hubIconPath = 'assets/hub/icone_fishing.png';
  static const String boatAssetPath = 'assets/games/fishing/barco.png';
  static const String fisherAssetPath = 'assets/games/fishing/pescador.png';
  static const String oceanDeckAssetPath =
      'assets/games/fishing/compra_de_cartas.png';
  static const String scoreSheetAssetPath = 'assets/games/fishing/pontos.png';

  static String referenceCardAsset(int playerCount) {
    final clamped = playerCount.clamp(3, 5);
    return 'assets/games/fishing/referencia_${clamped}_jogadores.png';
  }

  static const List<FishingRuleSheet> officialRuleSheets = [
    FishingRuleSheet(
        title: 'Regras Oficiais • Página 1 (Visão Geral)',
        assetPath: 'assets/games/fishing/regras1.png'),
    FishingRuleSheet(
        title: 'Regras Oficiais • Página 2 (Preparação)',
        assetPath: 'assets/games/fishing/regras2.png'),
    FishingRuleSheet(
        title: 'Regras Oficiais • Página 3 (Vazas e Fim da 1ª Rodada)',
        assetPath: 'assets/games/fishing/regras3.png'),
    FishingRuleSheet(
        title: 'Regras Oficiais • Página 4 (Rodadas 2 a 8)',
        assetPath: 'assets/games/fishing/regras4.png'),
    FishingRuleSheet(
        title: 'Regras Oficiais • Página 5 (Baralho do Oceano e Efeitos)',
        assetPath: 'assets/games/fishing/regras5.png'),
    FishingRuleSheet(
        title: 'Regras Oficiais • Página 6 (Próxima Vaza e Fim de Jogo)',
        assetPath: 'assets/games/fishing/regras6.png'),
    FishingRuleSheet(
        title: 'Folha de Resumo dos Ícones',
        assetPath: 'assets/games/fishing/regras7.png'),
    FishingRuleSheet(
        title: 'Tabela de Rodadas • 3 Jogadores',
        assetPath: 'assets/games/fishing/referencia_3_jogadores.png'),
    FishingRuleSheet(
        title: 'Tabela de Rodadas • 4 Jogadores',
        assetPath: 'assets/games/fishing/referencia_4_jogadores.png'),
    FishingRuleSheet(
        title: 'Tabela de Rodadas • 5 Jogadores',
        assetPath: 'assets/games/fishing/referencia_5_jogadores.png'),
  ];

  static String _pad2(int n) => n.toString().padLeft(2, '0');

  /// Estrelas oficiais exatas impressas em cada uma das 100 cartas físicas do Fishing.
  static int starsForCard(FishingSuit suit, int value) {
    if (suit.isBaseColor) {
      if (value >= 1 && value <= 10) return 0;
      if (value == 0 || value == 11) return 1;
      if (value == 12) {
        // Verificado diretamente nos scans físicos: cavalo_marinho_12 possui 1★, os demais 12 possuem 2★.
        return suit == FishingSuit.cavaloMarinho ? 1 : 2;
      }
      if (value == 13) return 2;
      if (value == 14) return 3;
      if (value == 15 || value == 16) return 4;
      return 5; // 17 e 18
    }
    if (suit == FishingSuit.peixe) {
      if (value == 0) return 3;
      if (value <= 3) return 1; // 1, 2, 3
      if (value == 4) return 2; // 4
      if (value <= 7) return 3; // 5, 6, 7
      if (value <= 10) return 4; // 8, 9, 10
      return 5; // 11..16
    }
    return 0;
  }

  /// Gera todas as 100 cartas oficiais do Fishing (40 iniciais + 60 do Oceano).
  static List<FishingCard> buildAll100Cards() {
    final cards = <FishingCard>[];

    // 4 cores (0..18 = 19 cartas cada = 76 cartas)
    for (final suit in FishingSuitX.baseColors) {
      for (int v = 0; v <= 18; v++) {
        final padded = _pad2(v);
        cards.add(FishingCard(
          id: '${suit.filePrefix}_$padded',
          suit: suit,
          value: v,
          stars: starsForCard(suit, v),
          assetPath: 'assets/games/fishing/${suit.filePrefix}_$padded.png',
        ));
      }
    }

    // Trunfo Verde Peixe (0..16 = 17 cartas)
    for (int v = 0; v <= 16; v++) {
      final padded = _pad2(v);
      cards.add(FishingCard(
        id: 'peixe_$padded',
        suit: FishingSuit.peixe,
        value: v,
        stars: starsForCard(FishingSuit.peixe, v),
        assetPath: 'assets/games/fishing/peixe_$padded.png',
      ));
    }

    // 7 Cartas de Boia oficiais
    cards.addAll(const [
      FishingCard(
        id: 'boia_pass_left',
        suit: FishingSuit.boia,
        value: null,
        stars: 2,
        buoyEffect: FishingBuoyEffect.passCardLeft,
        assetPath: 'assets/games/fishing/boia_2_estrelas_seta_carta.png',
      ),
      FishingCard(
        id: 'boia_play_first',
        suit: FishingSuit.boia,
        value: null,
        stars: 3,
        buoyEffect: FishingBuoyEffect.playFirstNext,
        assetPath: 'assets/games/fishing/boia_3_estrelas_carta_1.png',
      ),
      FishingCard(
        id: 'boia_call_color',
        suit: FishingSuit.boia,
        value: null,
        stars: 3,
        buoyEffect: FishingBuoyEffect.callColorNext,
        assetPath: 'assets/games/fishing/boia_3_estrelas_interrogacao_naipes.png',
      ),
      FishingCard(
        id: 'boia_minus_3_a',
        suit: FishingSuit.boia,
        value: null,
        stars: 3,
        buoyEffect: FishingBuoyEffect.minusThree,
        assetPath: 'assets/games/fishing/boia_3_estrelas_menos_3.png',
      ),
      FishingCard(
        id: 'boia_minus_3_b',
        suit: FishingSuit.boia,
        value: null,
        stars: 3,
        buoyEffect: FishingBuoyEffect.minusThree,
        assetPath: 'assets/games/fishing/boia_3_estrelas_menos_3_duplicada.png',
      ),
      FishingCard(
        id: 'boia_lowest_wins',
        suit: FishingSuit.boia,
        value: null,
        stars: 4,
        buoyEffect: FishingBuoyEffect.lowestWinsNext,
        assetPath: 'assets/games/fishing/boia_4_estrelas_carta_0.png',
      ),
      FishingCard(
        id: 'boia_catch_all',
        suit: FishingSuit.boia,
        value: null,
        stars: 5,
        buoyEffect: FishingBuoyEffect.catchAllOther,
        assetPath: 'assets/games/fishing/boia_5_estrelas_troca_peixe.png',
      ),
    ]);

    return cards;
  }

  /// Filtra as cartas iniciais (0★) exatamente conforme o número de jogadores (3, 4 ou 5).
  static List<FishingCard> buildStartingDeck(int playerCount) {
    final allZeroStars = buildAll100Cards().where((c) => c.stars == 0).toList();
    if (playerCount == 3) {
      return allZeroStars.where((c) {
        if (c.value == 1 || c.value == 2) return false;
        if (c.value == 3 &&
            (c.suit == FishingSuit.caranguejo || c.suit == FishingSuit.polvo)) {
          return false;
        }
        return true;
      }).toList();
    }
    if (playerCount == 4) {
      return allZeroStars.where((c) => c.value != 1).toList();
    }
    return allZeroStars; // 5 jogadores: todas as 40 cartas
  }

  /// Constrói o Baralho do Oceano empilhado por estrelas:
  /// 1★ no topo (comprado primeiro), seguido de 2★, 3★, 4★ e 5★ na base (cada nível embaralhado separadamente).
  static List<FishingCard> buildTieredOceanStack(Random rng) {
    final oceanCards = buildAll100Cards().where((c) => c.stars >= 1).toList();
    final stacked = <FishingCard>[];
    for (int tier = 1; tier <= 5; tier++) {
      final bucket = oceanCards.where((c) => c.stars == tier).toList()
        ..shuffle(rng);
      stacked.addAll(bucket);
    }
    return stacked;
  }

  static List<String> allAssetPaths() {
    final paths = <String>{
      hubIconPath,
      boatAssetPath,
      fisherAssetPath,
      oceanDeckAssetPath,
      scoreSheetAssetPath,
      ...officialRuleSheets.map((r) => r.assetPath),
      ...buildAll100Cards().map((c) => c.assetPath),
    };
    return paths.toList(growable: false);
  }
}
