import '../models/uno_models.dart';

class UnoCatalog {
  static const String hubIconPath = 'assets/hub/icone_uno.png';
  static const String cardBackPath = 'assets/games/uno/verso.png';

  /// Gera o baralho oficial completo de 108 cartas do UNO:
  /// - Para cada uma das 4 cores: 1x zero, 2x (1..9), 2x Bloqueio, 2x Reverter, 2x +2 (25x4 = 100)
  /// - 4x Coringa + 4x Coringa +4 = 8 cartas
  static List<UnoCard> buildOfficial108Deck() {
    final cards = <UnoCard>[];
    int seq = 0;

    UnoCard make(UnoColor color, UnoValue value) {
      seq++;
      return UnoCard(id: 'u_${seq}_${color.name}_${value.name}', color: color, value: value);
    }

    for (final color in UnoColorX.playableColors) {
      // 1x Zero
      cards.add(make(color, UnoValue.n0));

      // 2x de 1..9 e das ações coloridas
      const doubled = [
        UnoValue.n1,
        UnoValue.n2,
        UnoValue.n3,
        UnoValue.n4,
        UnoValue.n5,
        UnoValue.n6,
        UnoValue.n7,
        UnoValue.n8,
        UnoValue.n9,
        UnoValue.bloqueio,
        UnoValue.reverter,
        UnoValue.mais2,
      ];
      for (final val in doubled) {
        cards.add(make(color, val));
        cards.add(make(color, val));
      }
    }

    // 4x Coringa e 4x Coringa +4
    for (int i = 0; i < 4; i++) {
      cards.add(make(UnoColor.coringa, UnoValue.coringa));
      cards.add(make(UnoColor.coringa, UnoValue.coringaMais4));
    }

    return cards;
  }

  static List<String> allAssetPaths() {
    final paths = <String>{
      hubIconPath,
      cardBackPath,
      'assets/games/uno/coringa.png',
      'assets/games/uno/coringa_mais_4.png',
    };
    for (final c in UnoColorX.playableColors) {
      for (final v in UnoValue.values) {
        if (v.isWild) continue;
        paths.add('assets/games/uno/${c.name}_${v.fileSuffix}.png');
      }
    }
    return paths.toList(growable: false);
  }
}
