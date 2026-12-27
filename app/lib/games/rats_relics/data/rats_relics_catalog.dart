import '../models/rats_relics_models.dart';

class RatsRelicsCatalog {
  static const String hubIconPath = 'assets/hub/icone_rats_relics.png';
  static const String ratBackPath = 'assets/games/rats_relics/verso_rato.png';
  static const String relicBackPath =
      'assets/games/rats_relics/verso_reliquia.png';
  static const String ruleSheet1Path = 'assets/games/rats_relics/regra_p1.jpg';
  static const String ruleSheet2Path = 'assets/games/rats_relics/regra_p2.jpg';

  /// Todas as 30 cartas oficiais de Rato.
  static List<RatCard> buildOfficial30Rats() {
    final list = <RatCard>[];

    void addCopies(
      RatKind kind,
      String prefix,
      int count,
      String namePtBr,
      String playCond,
      String trigger,
    ) {
      for (int i = 1; i <= count; i++) {
        final numStr = i.toString().padLeft(2, '0');
        list.add(RatCard(
          id: 'rat_${prefix}_$numStr',
          kind: kind,
          namePtBr: namePtBr,
          playConditionPtBr: playCond,
          triggerPtBr: trigger,
          assetPath: 'assets/games/rats_relics/rats/${prefix}_$numStr.png',
        ));
      }
    }

    addCopies(
      RatKind.hermit,
      'hermit',
      6,
      'Eremita (Hermit)',
      'Nenhuma',
      'Quando ele morre ou é descartado',
    );
    addCopies(
      RatKind.huntress,
      'huntress',
      6,
      'Caçadora (Huntress)',
      'Nenhuma',
      'Quando ela entra em jogo',
    );
    addCopies(
      RatKind.rogue,
      'rogue',
      6,
      'Ladino (Rogue)',
      'Nenhuma',
      'Quando outro Ladino (aliado ou inimigo) entra em jogo',
    );
    addCopies(
      RatKind.merchant,
      'merchant',
      3,
      'Mercador (Merchant)',
      'Controlar 1 Aliado',
      'Quando outro aliado com Berloque (T) entra em jogo',
    );
    addCopies(
      RatKind.trapper,
      'trapper',
      3,
      'Armadilheiro (Trapper)',
      'Descartar 1 Rato + 1 Relíquia da mão',
      'Quando um rato inimigo morre ou é descartado',
    );
    addCopies(
      RatKind.priest,
      'priest',
      2,
      'Sacerdote (Priest)',
      'Sacrificar 1 Aliado',
      'Quando um oponente compra [Rato+Relíquia]',
    );
    addCopies(
      RatKind.jester,
      'jester',
      2,
      'Bobo da Corte (Jester)',
      'Sacrificar 2 Aliados',
      'No fim do seu turno',
    );
    addCopies(
      RatKind.witch,
      'witch',
      1,
      'Bruxa (Witch)',
      'Controlar 1 Berloque (T) e 1 Arcana (A)',
      'Quando você compra [Rato+Relíquia]',
    );
    addCopies(
      RatKind.king,
      'king',
      1,
      'Rei (King)',
      'Segurar 10 cartas na mão (5+5)',
      'Quando entra em jogo — ativa 2 vezes!',
    );

    return list;
  }

  /// Baralho oficial de 30 Relíquias (2P usa Axe+Crown; 3P substitui por Dagger+Scepter!).
  static List<RelicCard> buildOfficial30Relics({required bool threePlayerMode}) {
    final list = <RelicCard>[];

    void addCopies(
      RelicKind kind,
      RelicType type,
      String folder,
      String prefix,
      int count,
      String namePtBr,
      String effectPtBr,
    ) {
      for (int i = 1; i <= count; i++) {
        final numStr = i.toString().padLeft(2, '0');
        list.add(RelicCard(
          id: 'rel_${prefix}_$numStr',
          kind: kind,
          type: type,
          namePtBr: namePtBr,
          effectPtBr: effectPtBr,
          assetPath: 'assets/games/rats_relics/$folder/${prefix}_$numStr.png',
        ));
      }
    }

    // Trinkets (T)
    addCopies(RelicKind.coin, RelicType.trinket, 'relics', 'coin', 4,
        'Moeda (Coin)', 'Nada acontece.');
    addCopies(RelicKind.key, RelicType.trinket, 'relics', 'key', 3,
        'Chave (Key)', 'Você pode jogar outro par [Rato+Relíquia] da mão.');
    if (threePlayerMode) {
      addCopies(RelicKind.scepter, RelicType.trinket, 'relics_3p', 'scepter', 3,
          'Cetro (Scepter)', 'VITÓRIA (WIN) se você controlar 6 ratos.');
    } else {
      addCopies(RelicKind.crown, RelicType.trinket, 'relics', 'crown', 3,
          'Coroa (Crown)', 'VITÓRIA (WIN) se você controlar 7 ratos.');
    }
    addCopies(RelicKind.amulet, RelicType.trinket, 'relics', 'amulet', 1,
        'Amuleto (Amulet)', 'Coloque um rato em jogo (com relíquia) no topo dos baralhos.');
    addCopies(RelicKind.mirror, RelicType.trinket, 'relics', 'mirror', 1,
        'Espelho (Mirror)', 'DERROTA (LOSE) imediata para quem ativar.');

    // Weapons (W)
    addCopies(RelicKind.bow, RelicType.weapon, 'relics', 'bow', 3,
        'Arco (Bow)', 'Você pode matar 1 rato segurando Berloque (T).');
    addCopies(RelicKind.sword, RelicType.weapon, 'relics', 'sword', 3,
        'Espada (Sword)', 'Você pode matar 1 rato segurando Arma (W).');
    if (threePlayerMode) {
      addCopies(RelicKind.dagger, RelicType.weapon, 'relics_3p', 'dagger', 2,
          'Adaga (Dagger)', 'Mate 1 rato em jogo (obrigatório).');
    } else {
      addCopies(RelicKind.axe, RelicType.weapon, 'relics', 'axe', 2,
          'Machado (Axe)', 'Mate 2 ratos em jogo (obrigatório).');
    }
    addCopies(RelicKind.scythe, RelicType.weapon, 'relics', 'scythe', 2,
        'Foice (Scythe)', 'VITÓRIA (WIN) se você controlar 4 Armas (W).');

    // Arcane (A)
    addCopies(RelicKind.scroll, RelicType.arcane, 'relics', 'scroll', 4,
        'Pergaminho (Scroll)', 'Compre 1 Rato e 1 Relíquia.');
    addCopies(RelicKind.lantern, RelicType.arcane, 'relics', 'lantern', 1,
        'Lanterna (Lantern)', 'VITÓRIA (WIN) se segurar 10 cartas na mão.');
    addCopies(RelicKind.bell, RelicType.arcane, 'relics', 'bell', 1,
        'Sino (Bell)', 'Coloque o topo dos baralhos [Rato+Relíquia] em jogo (ignora condição).');
    addCopies(RelicKind.bone, RelicType.arcane, 'relics', 'bone', 1,
        'Osso (Bone)', 'Coloque o topo dos descartes [Rato+Relíquia] em jogo (ignora condição).');
    addCopies(RelicKind.lute, RelicType.arcane, 'relics', 'lute', 1,
        'Alaúde (Lute)', 'Troque 1 inimigo com 1 aliado (sem acionar entrada em jogo).');

    return list;
  }
}
