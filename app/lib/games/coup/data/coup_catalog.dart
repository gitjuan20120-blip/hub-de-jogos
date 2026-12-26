import '../models/coup_models.dart';

class CoupRuleSheet {
  final String title;
  final String subtitle;
  final String assetPath;

  const CoupRuleSheet({
    required this.title,
    required this.subtitle,
    required this.assetPath,
  });
}

class CoupCatalog {
  static const String hubIconPath = 'assets/hub/icone_coup.png';
  static const String coinsAssetPath = 'assets/games/coup/moedas.png';

  static const List<CoupCharacter> allCharacters = CoupCharacter.values;

  static const List<CoupRuleSheet> ruleSheets = [
    CoupRuleSheet(
      title: 'Resumo de Turno',
      subtitle: 'Renda, Ajuda Externa, Golpe de Estado (customizado) e Ações de Personagem',
      assetPath: 'assets/games/coup/rules/frente_regras.png',
    ),
    CoupRuleSheet(
      title: 'Os Personagens',
      subtitle: 'Habilidades do Duque, Capitão, Assassino, Condessa, Embaixador e Inquisidor',
      assetPath: 'assets/games/coup/rules/verso_regras.png',
    ),
    CoupRuleSheet(
      title: 'A Corte (3–6 Jogadores)',
      subtitle: 'Distribuição do baralho da Corte para 3 a 6 jogadores',
      assetPath: 'assets/games/coup/rules/jogadores.png',
    ),
    CoupRuleSheet(
      title: 'A Corte (7–10 Jogadores)',
      subtitle: 'Distribuição do baralho da Corte para 7 a 10 jogadores',
      assetPath: 'assets/games/coup/rules/jogadores_2.png',
    ),
  ];

  /// Cópias de cada personagem conforme as cartas oficiais `jogadores.png` e `jogadores 2.png`:
  /// - 3 a 6 jogadores: 3 cópias de cada personagem
  /// - 7 a 8 jogadores: 4 cópias de cada personagem
  /// - 9 a 10 jogadores: 5 cópias de cada personagem
  static int copiesPerCharacter(int playerCount) {
    if (playerCount <= 6) return 3;
    if (playerCount <= 8) return 4;
    return 5;
  }
}
