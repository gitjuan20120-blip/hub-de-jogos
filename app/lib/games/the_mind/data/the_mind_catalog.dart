class TheMindCatalog {
  static const String hubIconPath = 'assets/hub/icone_the_mind.png';
  static const String cardBackPath = 'assets/games/the_mind/verso.png';
  static const String lifeCardPath = 'assets/games/the_mind/vida.png';
  static const String shurikenCardPath =
      'assets/games/the_mind/estrela_ninja.png';

  static String numberCardPath(int number) {
    final clamped = number.clamp(1, 100);
    final padded = clamped.toString().padLeft(3, '0');
    return 'assets/games/the_mind/$padded.png';
  }

  static String levelCardPath(int level) {
    final clamped = level.clamp(1, 12);
    final padded = clamped.toString().padLeft(2, '0');
    return 'assets/games/the_mind/nivel_$padded.png';
  }

  /// Recompensa oficial concedida ao completar o nível informado.
  static String? rewardDescriptionForLevel(int level) {
    switch (level) {
      case 2:
      case 5:
      case 8:
        return '+1 Estrela Ninja (máx. 3)';
      case 3:
      case 6:
      case 9:
        return '+1 Vida (máx. 5)';
      default:
        return null;
    }
  }
}
