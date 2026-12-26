enum RoleType {
  forensicScientist,
  murderer,
  accomplice,
  witness,
  investigator,
}

extension RoleTypeX on RoleType {
  String get id => name;

  String get displayName {
    switch (this) {
      case RoleType.forensicScientist:
        return 'Cientista Forense';
      case RoleType.murderer:
        return 'Assassino';
      case RoleType.accomplice:
        return 'Cúmplice';
      case RoleType.witness:
        return 'Testemunha';
      case RoleType.investigator:
        return 'Investigador';
    }
  }

  String get shortDescription {
    switch (this) {
      case RoleType.forensicScientist:
        return 'Você sabe quem é o Assassino, a Arma e a Pista do crime. Guie os investigadores usando apenas as fichas de cena do crime e o marcador de bala.';
      case RoleType.murderer:
        return 'Escolha 1 Arma do Crime e 1 Pista do Crime dentre suas cartas. Disfarce-se de investigador para não ser descoberto. Se descobrirem, identifique a Testemunha.';
      case RoleType.accomplice:
        return 'Você conhece o Assassino e pode sugerir a Arma e a Pista. Confunda os investigadores para proteger o Assassino e ajude a encontrar a Testemunha.';
      case RoleType.witness:
        return 'Você sabe quem são os dois suspeitos (Assassino e Cúmplice), mas não sabe quem é qual. Ajude os investigadores sem se expor!';
      case RoleType.investigator:
        return 'Analise as pistas do Cientista Forense e use seu Distintivo no momento certo para descobrir a Arma do Crime e a Pista do Crime do Assassino.';
    }
  }

  String get assetPath {
    switch (this) {
      case RoleType.forensicScientist:
        return 'assets/cards/roles/forensic_scientist.jpg';
      case RoleType.murderer:
        return 'assets/cards/roles/murderer.jpg';
      case RoleType.accomplice:
        return 'assets/cards/roles/accomplice.jpg';
      case RoleType.witness:
        return 'assets/cards/roles/witness.jpg';
      case RoleType.investigator:
        return 'assets/cards/roles/investigator.jpg';
    }
  }

  /// Rotação exata para exibir o scan original em pé sem alterar o arquivo de imagem.
  int get quarterTurns {
    switch (this) {
      case RoleType.forensicScientist:
      case RoleType.murderer:
        return 3;
      case RoleType.accomplice:
      case RoleType.witness:
      case RoleType.investigator:
        return 1;
    }
  }

  bool get isEvil => this == RoleType.murderer || this == RoleType.accomplice;

  bool get isGood =>
      this == RoleType.forensicScientist ||
      this == RoleType.witness ||
      this == RoleType.investigator;

  static RoleType fromId(String id) {
    return RoleType.values.firstWhere(
      (e) => e.name == id,
      orElse: () => RoleType.investigator,
    );
  }
}

class WeaponCard {
  final String id;
  final String name;
  final String assetPath;

  const WeaponCard({
    required this.id,
    required this.name,
    required this.assetPath,
  });

  static const String backAssetPath = 'assets/cards/weapons/back.jpg';
  static const int backQuarterTurns = 3;
}

class ClueCard {
  final String id;
  final String name;
  final String assetPath;

  const ClueCard({
    required this.id,
    required this.name,
    required this.assetPath,
  });

  static const String backAssetPath = 'assets/cards/clues/back.jpg';
  static const int backQuarterTurns = 2;
}

enum ScientistTileKind {
  causeOfDeath,
  location,
  scene,
  event,
}

enum EventType {
  countdown,
  excludedEvidence,
  falseClue,
  valuableClue,
  secretTestimony,
}

class ScientistTile {
  final String id;
  final String title;
  final ScientistTileKind kind;
  final String frontAssetPath;
  final List<String> options;
  final EventType? eventType;
  final String? eventDescription;

  const ScientistTile({
    required this.id,
    required this.title,
    required this.kind,
    required this.frontAssetPath,
    this.options = const [],
    this.eventType,
    this.eventDescription,
  });

  String get backAssetPath {
    switch (kind) {
      case ScientistTileKind.causeOfDeath:
        return 'assets/cards/scientist/causa_da_morte_verso.jpeg';
      case ScientistTileKind.location:
        return 'assets/cards/scientist/verso_local_do_crime.jpg';
      case ScientistTileKind.scene:
      case ScientistTileKind.event:
        return 'assets/cards/scientist/verso_pista_marrom.jpg';
    }
  }

  int get backQuarterTurns {
    switch (kind) {
      case ScientistTileKind.causeOfDeath:
        return 0;
      case ScientistTileKind.location:
        return 1;
      case ScientistTileKind.scene:
      case ScientistTileKind.event:
        return 3;
    }
  }

  bool get isEvent => kind == ScientistTileKind.event;
}

class PlacedTile {
  final String tileId;
  final int? selectedOptionIndex;
  final int roundPlaced;

  const PlacedTile({
    required this.tileId,
    this.selectedOptionIndex,
    required this.roundPlaced,
  });

  PlacedTile copyWith({
    String? tileId,
    int? selectedOptionIndex,
    bool clearSelection = false,
    int? roundPlaced,
  }) {
    return PlacedTile(
      tileId: tileId ?? this.tileId,
      selectedOptionIndex:
          clearSelection ? null : (selectedOptionIndex ?? this.selectedOptionIndex),
      roundPlaced: roundPlaced ?? this.roundPlaced,
    );
  }

  Map<String, dynamic> toJson() => {
        'tileId': tileId,
        'selectedOptionIndex': selectedOptionIndex,
        'roundPlaced': roundPlaced,
      };

  factory PlacedTile.fromJson(Map<String, dynamic> json) => PlacedTile(
        tileId: json['tileId'] as String,
        selectedOptionIndex: json['selectedOptionIndex'] as int?,
        roundPlaced: (json['roundPlaced'] as num?)?.toInt() ?? 1,
      );
}

class ItemAssets {
  static const String bulletPath = 'assets/items/bullet.jpg';
  static const String badgePath = 'assets/items/badge.jpg';
  static const String roleBackPath = 'assets/cards/roles/back.jpg';
  static const int roleBackQuarterTurns = 3;
}
