import '../../../core/models/common_network_models.dart';

export '../../../core/models/common_network_models.dart';

enum CnFaction {
  droplet,
  leaf,
  pebble,
  twig,
  neutral,
}

extension CnFactionExt on CnFaction {
  String get displayName {
    switch (this) {
      case CnFaction.droplet:
        return 'Gota (Droplet)';
      case CnFaction.leaf:
        return 'Folha (Leaf)';
      case CnFaction.pebble:
        return 'Seixo (Pebble)';
      case CnFaction.twig:
        return 'Galho (Twig)';
      case CnFaction.neutral:
        return 'Neutro';
    }
  }

  String get shortName {
    switch (this) {
      case CnFaction.droplet:
        return 'Gota';
      case CnFaction.leaf:
        return 'Folha';
      case CnFaction.pebble:
        return 'Seixo';
      case CnFaction.twig:
        return 'Galho';
      case CnFaction.neutral:
        return 'Neutro';
    }
  }

  String get sageName {
    switch (this) {
      case CnFaction.droplet:
        return 'Torrent, o Sábio da Gota';
      case CnFaction.leaf:
        return 'Porella, a Sábia da Folha';
      case CnFaction.pebble:
        return 'Gravel, o Sábio do Seixo';
      case CnFaction.twig:
        return 'Cedar, o Sábio dos Galhos';
      case CnFaction.neutral:
        return 'Sábio';
    }
  }

  String get boardAssetPath {
    switch (this) {
      case CnFaction.droplet:
        return 'assets/games/command_nature/boards/board_droplet.jpg';
      case CnFaction.leaf:
        return 'assets/games/command_nature/boards/board_leaf.jpg';
      case CnFaction.pebble:
        return 'assets/games/command_nature/boards/board_pebble.jpg';
      case CnFaction.twig:
        return 'assets/games/command_nature/boards/board_twig.jpg';
      case CnFaction.neutral:
        return 'assets/games/command_nature/boards/board_droplet.jpg';
    }
  }

  String get tokenAssetPath {
    switch (this) {
      case CnFaction.droplet:
        return 'assets/games/command_nature/tokens/ficha_droplet.png';
      case CnFaction.leaf:
        return 'assets/games/command_nature/tokens/ficha_leaf.png';
      case CnFaction.pebble:
        return 'assets/games/command_nature/tokens/ficha_pebble.png';
      case CnFaction.twig:
        return 'assets/games/command_nature/tokens/ficha_twig.png';
      case CnFaction.neutral:
        return 'assets/games/command_nature/tokens/ficha_droplet.png';
    }
  }

  static List<CnFaction> get playable => const [
        CnFaction.droplet,
        CnFaction.leaf,
        CnFaction.pebble,
        CnFaction.twig,
      ];
}

enum CnCardKind {
  sage,
  basicElemental,
  warriorElemental,
  championElemental,
  attackMelee,
  attackRanged,
  utilityCommand,
  instantCommand,
  ritualCommand,
}

extension CnCardKindExt on CnCardKind {
  bool get isElemental =>
      this == CnCardKind.sage ||
      this == CnCardKind.basicElemental ||
      this == CnCardKind.warriorElemental ||
      this == CnCardKind.championElemental;

  bool get isCommand => !isElemental;

  bool get isAttack =>
      this == CnCardKind.attackMelee || this == CnCardKind.attackRanged;

  String get label {
    switch (this) {
      case CnCardKind.sage:
        return 'Sábio Elemental';
      case CnCardKind.basicElemental:
        return 'Elemental Básico';
      case CnCardKind.warriorElemental:
        return 'Guerreiro Elemental';
      case CnCardKind.championElemental:
        return 'Campeão Elemental';
      case CnCardKind.attackMelee:
        return 'Ataque (Corpo a Corpo)';
      case CnCardKind.attackRanged:
        return 'Ataque (À Distância)';
      case CnCardKind.utilityCommand:
        return 'Comando de Utilidade';
      case CnCardKind.instantCommand:
        return 'Comando Instantâneo';
      case CnCardKind.ritualCommand:
        return 'Comando de Ritual';
    }
  }
}

enum CnEffectTiming {
  none,
  daybreak,
  triggered,
}

enum CnEffectId {
  none,
  // Sábios
  sageDaybreak3Gold,

  // Comandos dos Pacotes de Sábio
  closeStrike,
  farStrike,
  naturalRestoration,
  dropletCharm,
  dropletDivination,
  leafCharm,
  leafLullaby,
  pebbleCharm,
  pebbleProtection,
  twigCharm,
  twigTradition,

  // Guerreiros & Campeões — Droplet
  coastalCoyote,
  riverRogue,
  riptideTiger,
  tideTurner,
  kingCrustacean,
  frostfallEmperor,

  // Guerreiros & Campeões — Leaf
  thornFencer,
  petalMage,
  botanicFangs,
  agileAssailant,
  bogBlight,
  komodoKin,

  // Guerreiros & Campeões — Pebble
  geoWeasel,
  graniteRampart,
  onyxBearer,
  jadeTitan,
  boulderhideBrute,
  oxenAvenger,

  // Guerreiros & Campeões — Twig
  acornSquire,
  quillThornback,
  slumberJack,
  vixVanguard,
  hornedHollow,
  calamityLeopard,

  // Mercado de Comandos (39 únicos)
  rangedBarrier,
  staticBarrier,
  piercingLash,
  divineComet,
  naturalDefense,
  divineDelight,
  guardianShot,
  energyElixir,
  elementalIncantation,
  meleeShield,
  astralStars,
  projectileBlast,
  meteorArrow,
  smokingBoom,
  eclipseScythe,
  factionFortitude,
  nullShard,
  farsightFrenzy,
  focusedFury,
  crusaderStrike,
  unityStrike,
  magicEtherStrike,
  distantDoubleStrike,
  primitiveStrike,
  reinforcedImpact,
  naturesWrath,
  grimBlade,
  mysticManuscript,
  obliterate,
  empoweringEye,
  protectivePlush,
  unknownGateway,
  arcaneBolt,
  magicRemedy,
  powerRitual,
  protectionRitual,
  forbiddenTablet,
  exchangeOfNature,
  elementalSwap,

  // Mercado de Elementais (41 guerreiros únicos + 8 básicos)
  terrainTumbler,
  cackleRipclaw,
  hummingHerald,
  splashBasilisk,
  forageThumper,
  bambooBerserker,
  shrubBeetle,
  woodBeak,
  jungleJester,
  coinHunter,
  camouChameleon,
  rockBuck,
  whirlWhipper,
  currentConjurer,
  craneConjurer,
  stoneDefender,
  wickerWeasel,
  currentCrusher,
  twineFeline,
  splinterStinger,
  lumberClaw,
  iguanaGuard,
  gatorGuard,
  pearlKeeper,
  rubyGuardian,
  aquaAcrobat,
  roamingRazor,
  birchHare,
  oakLumbertron,
  terraMiner,
  surgesphereMonk,
  pineSnapper,
  stoneScoundrel,
  redstone,
  runePuma,
  typhoonFist,
  rippleRetreater,
  cobraKing,
  swingingSentinel,
  solemnSwiper,
  mossViper,
}

class CnCard {
  final String id;
  final String templateId;
  final String name;
  final String englishName;
  final CnFaction faction;
  final CnCardKind kind;
  final int cost;
  final bool isSagePack;
  final int str;
  final int hp;
  final int? championLevel;
  final CnEffectTiming timing;
  final List<int> activeRows;
  final int? ritualMinCount;
  final int? rangeDistance;
  final CnEffectId effectId;
  final String description;
  final String assetPath;

  const CnCard({
    required this.id,
    required this.templateId,
    required this.name,
    required this.englishName,
    required this.faction,
    required this.kind,
    this.cost = 0,
    this.isSagePack = false,
    this.str = 0,
    this.hp = 0,
    this.championLevel,
    this.timing = CnEffectTiming.none,
    this.activeRows = const [],
    this.ritualMinCount,
    this.rangeDistance,
    this.effectId = CnEffectId.none,
    required this.description,
    required this.assetPath,
  });

  bool get isElemental => kind.isElemental;
  bool get isCommand => kind.isCommand;
  bool get isSage => kind == CnCardKind.sage;
  bool get isBasic => kind == CnCardKind.basicElemental;

  /// Valor de venda na Fase III: Pacote de Sábio (★) = 1 ouro; Mercado = metade arredondada para cima.
  int get sellValue => isSagePack ? 1 : ((cost + 1) ~/ 2);

  CnCard withInstanceId(String instanceId) => CnCard(
        id: instanceId,
        templateId: templateId,
        name: name,
        englishName: englishName,
        faction: faction,
        kind: kind,
        cost: cost,
        isSagePack: isSagePack,
        str: str,
        hp: hp,
        championLevel: championLevel,
        timing: timing,
        activeRows: activeRows,
        ritualMinCount: ritualMinCount,
        rangeDistance: rangeDistance,
        effectId: effectId,
        description: description,
        assetPath: assetPath,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'templateId': templateId,
        'name': name,
        'englishName': englishName,
        'faction': faction.name,
        'kind': kind.name,
        'cost': cost,
        'isSagePack': isSagePack,
        'str': str,
        'hp': hp,
        'championLevel': championLevel,
        'timing': timing.name,
        'activeRows': activeRows,
        'ritualMinCount': ritualMinCount,
        'rangeDistance': rangeDistance,
        'effectId': effectId.name,
        'description': description,
        'assetPath': assetPath,
      };

  factory CnCard.fromJson(Map<String, dynamic> json) => CnCard(
        id: json['id'] as String,
        templateId: json['templateId'] as String? ?? json['id'] as String,
        name: json['name'] as String,
        englishName: json['englishName'] as String? ?? json['name'] as String,
        faction: CnFaction.values.firstWhere(
          (f) => f.name == json['faction'],
          orElse: () => CnFaction.neutral,
        ),
        kind: CnCardKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => CnCardKind.basicElemental,
        ),
        cost: json['cost'] as int? ?? 0,
        isSagePack: json['isSagePack'] as bool? ?? false,
        str: json['str'] as int? ?? 0,
        hp: json['hp'] as int? ?? 0,
        championLevel: json['championLevel'] as int?,
        timing: CnEffectTiming.values.firstWhere(
          (t) => t.name == json['timing'],
          orElse: () => CnEffectTiming.none,
        ),
        activeRows: (json['activeRows'] as List? ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
        ritualMinCount: json['ritualMinCount'] as int?,
        rangeDistance: json['rangeDistance'] as int?,
        effectId: CnEffectId.values.firstWhere(
          (e) => e.name == json['effectId'],
          orElse: () => CnEffectId.none,
        ),
        description: json['description'] as String? ?? '',
        assetPath: json['assetPath'] as String,
      );
}

class CnSlotCoord {
  final int row; // 1, 2, or 3
  final int col; // 0-indexed

  const CnSlotCoord(this.row, this.col);

  String get key => 'r${row}c$col';

  @override
  bool operator ==(Object other) =>
      other is CnSlotCoord && other.row == row && other.col == col;

  @override
  int get hashCode => row * 31 + col;

  Map<String, dynamic> toJson() => {'row': row, 'col': col};

  factory CnSlotCoord.fromJson(Map<String, dynamic> json) =>
      CnSlotCoord(json['row'] as int, json['col'] as int);
}

class CnBoardUnit {
  final String instanceId;
  final CnCard card;
  final String ownerId;
  final int damage;
  final int boosts;
  final int shields;
  final bool attackedThisTurn;
  final bool performedRitualThisTurn;
  final bool daybreakUsedThisTurn;
  final bool startedTurnOnActiveRow;
  final String? lastUsedCommandName;
  final String? lastUsedCommandAssetPath;
  final String? lastUsedByPlayerName;

  const CnBoardUnit({
    required this.instanceId,
    required this.card,
    required this.ownerId,
    this.damage = 0,
    this.boosts = 0,
    this.shields = 0,
    this.attackedThisTurn = false,
    this.performedRitualThisTurn = false,
    this.daybreakUsedThisTurn = false,
    this.startedTurnOnActiveRow = false,
    this.lastUsedCommandName,
    this.lastUsedCommandAssetPath,
    this.lastUsedByPlayerName,
  });

  int get remainingHp => (card.hp - damage).clamp(0, card.hp);
  bool get isDefeated => damage >= card.hp;
  bool isEffectActiveAtRow(int row) => card.activeRows.contains(row);

  CnBoardUnit copyWith({
    CnCard? card,
    String? ownerId,
    int? damage,
    int? boosts,
    int? shields,
    bool? attackedThisTurn,
    bool? performedRitualThisTurn,
    bool? daybreakUsedThisTurn,
    bool? startedTurnOnActiveRow,
    String? lastUsedCommandName,
    String? lastUsedCommandAssetPath,
    String? lastUsedByPlayerName,
    bool clearLastUsedCommand = false,
  }) =>
      CnBoardUnit(
        instanceId: instanceId,
        card: card ?? this.card,
        ownerId: ownerId ?? this.ownerId,
        damage: damage ?? this.damage,
        boosts: boosts ?? this.boosts,
        shields: shields ?? this.shields,
        attackedThisTurn: attackedThisTurn ?? this.attackedThisTurn,
        performedRitualThisTurn:
            performedRitualThisTurn ?? this.performedRitualThisTurn,
        daybreakUsedThisTurn:
            daybreakUsedThisTurn ?? this.daybreakUsedThisTurn,
        startedTurnOnActiveRow:
            startedTurnOnActiveRow ?? this.startedTurnOnActiveRow,
        lastUsedCommandName: clearLastUsedCommand
            ? null
            : (lastUsedCommandName ?? this.lastUsedCommandName),
        lastUsedCommandAssetPath: clearLastUsedCommand
            ? null
            : (lastUsedCommandAssetPath ?? this.lastUsedCommandAssetPath),
        lastUsedByPlayerName: clearLastUsedCommand
            ? null
            : (lastUsedByPlayerName ?? this.lastUsedByPlayerName),
      );

  Map<String, dynamic> toJson() => {
        'instanceId': instanceId,
        'card': card.toJson(),
        'ownerId': ownerId,
        'damage': damage,
        'boosts': boosts,
        'shields': shields,
        'attackedThisTurn': attackedThisTurn,
        'performedRitualThisTurn': performedRitualThisTurn,
        'daybreakUsedThisTurn': daybreakUsedThisTurn,
        'startedTurnOnActiveRow': startedTurnOnActiveRow,
        'lastUsedCommandName': lastUsedCommandName,
        'lastUsedCommandAssetPath': lastUsedCommandAssetPath,
        'lastUsedByPlayerName': lastUsedByPlayerName,
      };

  factory CnBoardUnit.fromJson(Map<String, dynamic> json) => CnBoardUnit(
        instanceId: json['instanceId'] as String,
        card: CnCard.fromJson(json['card'] as Map<String, dynamic>),
        ownerId: json['ownerId'] as String,
        damage: json['damage'] as int? ?? 0,
        boosts: json['boosts'] as int? ?? 0,
        shields: json['shields'] as int? ?? 0,
        attackedThisTurn: json['attackedThisTurn'] as bool? ?? false,
        performedRitualThisTurn:
            json['performedRitualThisTurn'] as bool? ?? false,
        daybreakUsedThisTurn: json['daybreakUsedThisTurn'] as bool? ?? false,
        startedTurnOnActiveRow:
            json['startedTurnOnActiveRow'] as bool? ?? false,
        lastUsedCommandName: json['lastUsedCommandName'] as String?,
        lastUsedCommandAssetPath: json['lastUsedCommandAssetPath'] as String?,
        lastUsedByPlayerName: json['lastUsedByPlayerName'] as String?,
      );
}

class CnFormation {
  final bool isFourPlayer;
  final List<CnBoardUnit?> row1;
  final List<CnBoardUnit?> row2;
  final List<CnBoardUnit?> row3;

  const CnFormation({
    required this.isFourPlayer,
    required this.row1,
    required this.row2,
    required this.row3,
  });

  factory CnFormation.empty({required bool isFourPlayer}) => CnFormation(
        isFourPlayer: isFourPlayer,
        row1: List<CnBoardUnit?>.filled(isFourPlayer ? 2 : 1, null),
        row2: List<CnBoardUnit?>.filled(isFourPlayer ? 4 : 2, null),
        row3: List<CnBoardUnit?>.filled(isFourPlayer ? 6 : 3, null),
      );

  List<CnBoardUnit?> rowList(int row) {
    if (row == 1) return row1;
    if (row == 2) return row2;
    return row3;
  }

  CnBoardUnit? unitAt(CnSlotCoord c) {
    final list = rowList(c.row);
    if (c.col < 0 || c.col >= list.length) return null;
    return list[c.col];
  }

  List<CnSlotCoord> get allCoords => [
        for (int i = 0; i < row1.length; i++) CnSlotCoord(1, i),
        for (int i = 0; i < row2.length; i++) CnSlotCoord(2, i),
        for (int i = 0; i < row3.length; i++) CnSlotCoord(3, i),
      ];

  List<({CnSlotCoord coord, CnBoardUnit unit})> get occupiedEntries {
    final out = <({CnSlotCoord coord, CnBoardUnit unit})>[];
    for (final c in allCoords) {
      final u = unitAt(c);
      if (u != null) out.add((coord: c, unit: u));
    }
    return out;
  }

  CnSlotCoord? findCoordByInstanceId(String instanceId) {
    for (final entry in occupiedEntries) {
      if (entry.unit.instanceId == instanceId) return entry.coord;
    }
    return null;
  }

  CnSlotCoord? findSageCoord(String ownerId) {
    for (final entry in occupiedEntries) {
      if (entry.unit.card.isSage && entry.unit.ownerId == ownerId) {
        return entry.coord;
      }
    }
    return null;
  }

  int get distinctFactionCount => occupiedEntries
      .map((e) => e.unit.card.faction)
      .where((f) => f != CnFaction.neutral)
      .toSet()
      .length;

  int get basicElementalCount =>
      occupiedEntries.where((e) => e.unit.card.isBasic).length;

  /// Grafo oficial de conectividade da formação triangular (2P e 4P conforme Manual pág. 11 & 15).
  List<CnSlotCoord> connectedCoords(CnSlotCoord c) {
    final out = <CnSlotCoord>[];

    void addIfValid(int r, int col) {
      if (r < 1 || r > 3) return;
      final list = rowList(r);
      if (col < 0 || col >= list.length) return;
      final candidate = CnSlotCoord(r, col);
      if (!out.contains(candidate)) out.add(candidate);
    }

    // Mesma fileira: vizinhos laterais diretos
    addIfValid(c.row, c.col - 1);
    addIfValid(c.row, c.col + 1);

    if (!isFourPlayer) {
      // Triângulo 2P: (1,0) ↔ (2,0..1); (2,k) ↔ (3,k..k+1)
      if (c.row == 1) {
        addIfValid(2, 0);
        addIfValid(2, 1);
      } else if (c.row == 2) {
        addIfValid(1, 0);
        addIfValid(3, c.col);
        addIfValid(3, c.col + 1);
      } else if (c.row == 3) {
        addIfValid(2, c.col - 1);
        addIfValid(2, c.col);
      }
    } else {
      // Formação combinada 4P = dois triângulos lado a lado (metade 0 e metade 1) + conexões horizontais
      final halfSize = c.row; // 1, 2, 3
      final half = c.col ~/ halfSize; // 0 ou 1
      final localCol = c.col % halfSize;
      if (c.row == 1) {
        addIfValid(2, half * 2 + 0);
        addIfValid(2, half * 2 + 1);
      } else if (c.row == 2) {
        addIfValid(1, half);
        addIfValid(3, half * 3 + localCol);
        addIfValid(3, half * 3 + localCol + 1);
      } else if (c.row == 3) {
        if (localCol - 1 >= 0) addIfValid(2, half * 2 + localCol - 1);
        if (localCol < 2) addIfValid(2, half * 2 + localCol);
      }
    }
    return out;
  }

  bool isConnected(CnSlotCoord a, CnSlotCoord b) =>
      connectedCoords(a).contains(b);

  List<({CnSlotCoord coord, CnBoardUnit unit})> connectedUnits(CnSlotCoord c) {
    final out = <({CnSlotCoord coord, CnBoardUnit unit})>[];
    for (final n in connectedCoords(c)) {
      final u = unitAt(n);
      if (u != null) out.add((coord: n, unit: u));
    }
    return out;
  }

  /// Componentes conectados de Elementais da mesma facção (para validar Rituais!).
  List<List<CnSlotCoord>> connectedFactionGroups(int minCount) {
    final visited = <CnSlotCoord>{};
    final groups = <List<CnSlotCoord>>[];

    for (final entry in occupiedEntries) {
      if (visited.contains(entry.coord)) continue;
      final faction = entry.unit.card.faction;
      if (faction == CnFaction.neutral) continue;
      final comp = <CnSlotCoord>[];
      final queue = <CnSlotCoord>[entry.coord];
      visited.add(entry.coord);
      while (queue.isNotEmpty) {
        final cur = queue.removeAt(0);
        comp.add(cur);
        for (final nb in connectedCoords(cur)) {
          if (visited.contains(nb)) continue;
          final u = unitAt(nb);
          if (u != null && u.card.faction == faction) {
            visited.add(nb);
            queue.add(nb);
          }
        }
      }
      if (comp.length >= minCount) {
        groups.add(comp);
      }
    }
    return groups;
  }

  /// Fileira mais à frente com espaço vazio (regra obrigatória de Invocação!).
  int? get frontMostOpenRow {
    if (row1.any((u) => u == null)) return 1;
    if (row2.any((u) => u == null)) return 2;
    if (row3.any((u) => u == null)) return 3;
    return null;
  }

  List<CnSlotCoord> get openSlotsInFrontMostRow {
    final r = frontMostOpenRow;
    if (r == null) return const [];
    final list = rowList(r);
    return [
      for (int i = 0; i < list.length; i++)
        if (list[i] == null) CnSlotCoord(r, i),
    ];
  }

  /// Verifica se é obrigatório avançar algum Elemental (Shift) por haver espaço vazio à frente.
  ({CnSlotCoord emptySlot, int sourceRow, List<CnSlotCoord> candidates})?
      get mandatoryShiftRequirement {
    // 1) Espaço vazio na Fileira I com ao menos 1 Elemental na Fileira II
    final emptyR1Idx = row1.indexWhere((u) => u == null);
    if (emptyR1Idx != -1) {
      final r2Units = [
        for (int i = 0; i < row2.length; i++)
          if (row2[i] != null) CnSlotCoord(2, i),
      ];
      if (r2Units.isNotEmpty) {
        return (
          emptySlot: CnSlotCoord(1, emptyR1Idx),
          sourceRow: 2,
          candidates: r2Units,
        );
      }
    }
    // 2) Espaço vazio na Fileira II com ao menos 1 Elemental na Fileira III
    final emptyR2Idx = row2.indexWhere((u) => u == null);
    if (emptyR2Idx != -1) {
      final r3Units = [
        for (int i = 0; i < row3.length; i++)
          if (row3[i] != null) CnSlotCoord(3, i),
      ];
      if (r3Units.isNotEmpty) {
        return (
          emptySlot: CnSlotCoord(2, emptyR2Idx),
          sourceRow: 3,
          candidates: r3Units,
        );
      }
    }
    return null;
  }

  CnFormation withUnitAt(CnSlotCoord c, CnBoardUnit? unit) {
    final r1 = [...row1];
    final r2 = [...row2];
    final r3 = [...row3];
    if (c.row == 1) r1[c.col] = unit;
    if (c.row == 2) r2[c.col] = unit;
    if (c.row == 3) r3[c.col] = unit;
    return CnFormation(
      isFourPlayer: isFourPlayer,
      row1: r1,
      row2: r2,
      row3: r3,
    );
  }

  CnFormation mapUnits(CnBoardUnit Function(CnSlotCoord coord, CnBoardUnit unit) fn) {
    return CnFormation(
      isFourPlayer: isFourPlayer,
      row1: [
        for (int i = 0; i < row1.length; i++)
          row1[i] == null ? null : fn(CnSlotCoord(1, i), row1[i]!),
      ],
      row2: [
        for (int i = 0; i < row2.length; i++)
          row2[i] == null ? null : fn(CnSlotCoord(2, i), row2[i]!),
      ],
      row3: [
        for (int i = 0; i < row3.length; i++)
          row3[i] == null ? null : fn(CnSlotCoord(3, i), row3[i]!),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
        'isFourPlayer': isFourPlayer,
        'row1': row1.map((u) => u?.toJson()).toList(),
        'row2': row2.map((u) => u?.toJson()).toList(),
        'row3': row3.map((u) => u?.toJson()).toList(),
      };

  factory CnFormation.fromJson(Map<String, dynamic> json) => CnFormation(
        isFourPlayer: json['isFourPlayer'] as bool? ?? false,
        row1: (json['row1'] as List? ?? const [])
            .map((e) =>
                e == null ? null : CnBoardUnit.fromJson(e as Map<String, dynamic>))
            .toList(),
        row2: (json['row2'] as List? ?? const [])
            .map((e) =>
                e == null ? null : CnBoardUnit.fromJson(e as Map<String, dynamic>))
            .toList(),
        row3: (json['row3'] as List? ?? const [])
            .map((e) =>
                e == null ? null : CnBoardUnit.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class CnPlayer {
  final String id;
  final String name;
  final int teamId; // 0 ou 1
  final CnFaction faction;
  final bool isHost;
  final bool isBot;
  final bool isConnected;
  final bool sageDefeated;
  final int level; // 1..8
  final List<CnCard> deck;
  final int deckCount;
  final List<CnCard> hand;
  final int handCount;
  final List<CnCard> discard;
  final Map<int, CnCard> championsOnBoard; // chaves: 4, 6, 8

  const CnPlayer({
    required this.id,
    required this.name,
    required this.teamId,
    required this.faction,
    this.isHost = false,
    this.isBot = false,
    this.isConnected = true,
    this.sageDefeated = false,
    this.level = 1,
    this.deck = const [],
    this.deckCount = 0,
    this.hand = const [],
    this.handCount = 0,
    this.discard = const [],
    this.championsOnBoard = const {},
  });

  int get effectiveDeckCount => deck.isNotEmpty ? deck.length : deckCount;
  int get effectiveHandCount => hand.isNotEmpty ? hand.length : handCount;

  CnPlayer copyWith({
    String? name,
    int? teamId,
    CnFaction? faction,
    bool? isHost,
    bool? isBot,
    bool? isConnected,
    bool? sageDefeated,
    int? level,
    List<CnCard>? deck,
    int? deckCount,
    List<CnCard>? hand,
    int? handCount,
    List<CnCard>? discard,
    Map<int, CnCard>? championsOnBoard,
  }) =>
      CnPlayer(
        id: id,
        name: name ?? this.name,
        teamId: teamId ?? this.teamId,
        faction: faction ?? this.faction,
        isHost: isHost ?? this.isHost,
        isBot: isBot ?? this.isBot,
        isConnected: isConnected ?? this.isConnected,
        sageDefeated: sageDefeated ?? this.sageDefeated,
        level: level ?? this.level,
        deck: deck ?? this.deck,
        deckCount: deckCount ?? (deck != null ? deck.length : this.deckCount),
        hand: hand ?? this.hand,
        handCount: handCount ?? (hand != null ? hand.length : this.handCount),
        discard: discard ?? this.discard,
        championsOnBoard: championsOnBoard ?? this.championsOnBoard,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'teamId': teamId,
        'faction': faction.name,
        'isHost': isHost,
        'isBot': isBot,
        'isConnected': isConnected,
        'sageDefeated': sageDefeated,
        'level': level,
        'deck': deck.map((c) => c.toJson()).toList(),
        'deckCount': effectiveDeckCount,
        'hand': hand.map((c) => c.toJson()).toList(),
        'handCount': effectiveHandCount,
        'discard': discard.map((c) => c.toJson()).toList(),
        'championsOnBoard':
            championsOnBoard.map((k, v) => MapEntry(k.toString(), v.toJson())),
      };

  factory CnPlayer.fromJson(Map<String, dynamic> json) {
    final rawChamps =
        (json['championsOnBoard'] as Map<String, dynamic>?) ?? const {};
    return CnPlayer(
      id: json['id'] as String,
      name: json['name'] as String,
      teamId: json['teamId'] as int? ?? 0,
      faction: CnFaction.values.firstWhere(
        (f) => f.name == json['faction'],
        orElse: () => CnFaction.droplet,
      ),
      isHost: json['isHost'] as bool? ?? false,
      isBot: json['isBot'] as bool? ?? false,
      isConnected: json['isConnected'] as bool? ?? true,
      sageDefeated: json['sageDefeated'] as bool? ?? false,
      level: json['level'] as int? ?? 1,
      deck: (json['deck'] as List? ?? const [])
          .map((e) => CnCard.fromJson(e as Map<String, dynamic>))
          .toList(),
      deckCount: json['deckCount'] as int? ?? 0,
      hand: (json['hand'] as List? ?? const [])
          .map((e) => CnCard.fromJson(e as Map<String, dynamic>))
          .toList(),
      handCount: json['handCount'] as int? ?? 0,
      discard: (json['discard'] as List? ?? const [])
          .map((e) => CnCard.fromJson(e as Map<String, dynamic>))
          .toList(),
      championsOnBoard: rawChamps.map(
        (k, v) => MapEntry(
          int.tryParse(k) ?? 4,
          CnCard.fromJson(v as Map<String, dynamic>),
        ),
      ),
    );
  }
}

enum CnPhase {
  lobby,
  phase1Daybreak,
  phase2Actions,
  instantWindow,
  mandatoryShift,
  waitingChoice,
  phase3Markets,
  phase4Cleanup,
  gameOver,
}

enum CnChoiceKind {
  chooseSlot,
  chooseMultipleSlots,
  chooseHandCards,
  chooseDiscardCard,
  chooseOption,
}

class CnPendingChoice {
  final String id;
  final CnChoiceKind kind;
  final String chooserPlayerId;
  final String prompt;
  final String contextKey;
  final bool optional;
  final int minCount;
  final int maxCount;
  final int? targetTeamId;
  final List<CnSlotCoord> allowedSlots;
  final List<String> allowedCardIds;
  final List<CnCard> selectableCards;
  final List<String> options;
  final Map<String, dynamic> meta;

  const CnPendingChoice({
    required this.id,
    required this.kind,
    required this.chooserPlayerId,
    required this.prompt,
    required this.contextKey,
    this.optional = false,
    this.minCount = 1,
    this.maxCount = 1,
    this.targetTeamId,
    this.allowedSlots = const [],
    this.allowedCardIds = const [],
    this.selectableCards = const [],
    this.options = const [],
    this.meta = const {},
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'chooserPlayerId': chooserPlayerId,
        'prompt': prompt,
        'contextKey': contextKey,
        'optional': optional,
        'minCount': minCount,
        'maxCount': maxCount,
        'targetTeamId': targetTeamId,
        'allowedSlots': allowedSlots.map((s) => s.toJson()).toList(),
        'allowedCardIds': allowedCardIds,
        'selectableCards': selectableCards.map((c) => c.toJson()).toList(),
        'options': options,
        'meta': meta,
      };

  factory CnPendingChoice.fromJson(Map<String, dynamic> json) =>
      CnPendingChoice(
        id: json['id'] as String,
        kind: CnChoiceKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => CnChoiceKind.chooseOption,
        ),
        chooserPlayerId: json['chooserPlayerId'] as String,
        prompt: json['prompt'] as String? ?? '',
        contextKey: json['contextKey'] as String? ?? '',
        optional: json['optional'] as bool? ?? false,
        minCount: json['minCount'] as int? ?? 1,
        maxCount: json['maxCount'] as int? ?? 1,
        targetTeamId: json['targetTeamId'] as int?,
        allowedSlots: (json['allowedSlots'] as List? ?? const [])
            .map((e) => CnSlotCoord.fromJson(e as Map<String, dynamic>))
            .toList(),
        allowedCardIds: (json['allowedCardIds'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        selectableCards: (json['selectableCards'] as List? ?? const [])
            .map((e) => CnCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        options: (json['options'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        meta: Map<String, dynamic>.from(json['meta'] as Map? ?? const {}),
      );
}

class CnPendingCombat {
  final int attackerTeamId;
  final String attackerPlayerId;
  final CnCard commandCard;
  final bool isMelee;
  final CnSlotCoord attackerSlot;
  final List<CnSlotCoord> targetSlots;
  final int baseDamage;
  final int attackerBoosts;
  final int instantReduction;
  final bool damageReducedToZero;
  final List<String> defenderPassedIds;
  final List<String> playedInstantNames;
  final List<String> dropletCharmPlayerIds;
  final bool playedFromDiscard;

  const CnPendingCombat({
    required this.attackerTeamId,
    required this.attackerPlayerId,
    required this.commandCard,
    required this.isMelee,
    required this.attackerSlot,
    required this.targetSlots,
    required this.baseDamage,
    required this.attackerBoosts,
    this.instantReduction = 0,
    this.damageReducedToZero = false,
    this.defenderPassedIds = const [],
    this.playedInstantNames = const [],
    this.dropletCharmPlayerIds = const [],
    this.playedFromDiscard = false,
  });

  int get defenderTeamId => 1 - attackerTeamId;

  int get rawIncomingBeforeShields {
    if (damageReducedToZero) return 0;
    return (baseDamage + attackerBoosts - instantReduction).clamp(0, 99);
  }

  CnPendingCombat copyWith({
    List<CnSlotCoord>? targetSlots,
    int? instantReduction,
    bool? damageReducedToZero,
    List<String>? defenderPassedIds,
    List<String>? playedInstantNames,
    List<String>? dropletCharmPlayerIds,
  }) =>
      CnPendingCombat(
        attackerTeamId: attackerTeamId,
        attackerPlayerId: attackerPlayerId,
        commandCard: commandCard,
        isMelee: isMelee,
        attackerSlot: attackerSlot,
        targetSlots: targetSlots ?? this.targetSlots,
        baseDamage: baseDamage,
        attackerBoosts: attackerBoosts,
        instantReduction: instantReduction ?? this.instantReduction,
        damageReducedToZero: damageReducedToZero ?? this.damageReducedToZero,
        defenderPassedIds: defenderPassedIds ?? this.defenderPassedIds,
        playedInstantNames: playedInstantNames ?? this.playedInstantNames,
        dropletCharmPlayerIds:
            dropletCharmPlayerIds ?? this.dropletCharmPlayerIds,
        playedFromDiscard: playedFromDiscard,
      );

  Map<String, dynamic> toJson() => {
        'attackerTeamId': attackerTeamId,
        'attackerPlayerId': attackerPlayerId,
        'commandCard': commandCard.toJson(),
        'isMelee': isMelee,
        'attackerSlot': attackerSlot.toJson(),
        'targetSlots': targetSlots.map((s) => s.toJson()).toList(),
        'baseDamage': baseDamage,
        'attackerBoosts': attackerBoosts,
        'instantReduction': instantReduction,
        'damageReducedToZero': damageReducedToZero,
        'defenderPassedIds': defenderPassedIds,
        'playedInstantNames': playedInstantNames,
        'dropletCharmPlayerIds': dropletCharmPlayerIds,
        'playedFromDiscard': playedFromDiscard,
      };

  factory CnPendingCombat.fromJson(Map<String, dynamic> json) =>
      CnPendingCombat(
        attackerTeamId: json['attackerTeamId'] as int,
        attackerPlayerId: json['attackerPlayerId'] as String,
        commandCard:
            CnCard.fromJson(json['commandCard'] as Map<String, dynamic>),
        isMelee: json['isMelee'] as bool? ?? true,
        attackerSlot:
            CnSlotCoord.fromJson(json['attackerSlot'] as Map<String, dynamic>),
        targetSlots: (json['targetSlots'] as List? ?? const [])
            .map((e) => CnSlotCoord.fromJson(e as Map<String, dynamic>))
            .toList(),
        baseDamage: json['baseDamage'] as int? ?? 0,
        attackerBoosts: json['attackerBoosts'] as int? ?? 0,
        instantReduction: json['instantReduction'] as int? ?? 0,
        damageReducedToZero: json['damageReducedToZero'] as bool? ?? false,
        defenderPassedIds: (json['defenderPassedIds'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        playedInstantNames: (json['playedInstantNames'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        dropletCharmPlayerIds:
            (json['dropletCharmPlayerIds'] as List? ?? const [])
                .map((e) => e.toString())
                .toList(),
        playedFromDiscard: json['playedFromDiscard'] as bool? ?? false,
      );
}

class CnQueuedTask {
  final String type;
  final String playerId;
  final Map<String, dynamic> data;

  const CnQueuedTask({
    required this.type,
    required this.playerId,
    this.data = const {},
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'playerId': playerId,
        'data': data,
      };

  factory CnQueuedTask.fromJson(Map<String, dynamic> json) => CnQueuedTask(
        type: json['type'] as String,
        playerId: json['playerId'] as String,
        data: Map<String, dynamic>.from(json['data'] as Map? ?? const {}),
      );
}

class CnTurnCardPlay {
  final int seq;
  final String playerId;
  final String playerName;
  final String cardName;
  final String cardAssetPath;
  final String destination; // attack, formation, discard, utility, ritual, instant, buy, sell
  final String? actorUnitName;

  const CnTurnCardPlay({
    required this.seq,
    required this.playerId,
    required this.playerName,
    required this.cardName,
    required this.cardAssetPath,
    required this.destination,
    this.actorUnitName,
  });

  String get verbLabel {
    switch (destination) {
      case 'attack':
        return actorUnitName != null ? 'atacou ($actorUnitName) com' : 'atacou com';
      case 'formation':
        return 'invocou';
      case 'ritual':
        return 'fez ritual';
      case 'instant':
        return 'respondeu com';
      case 'utility':
        return 'usou';
      case 'buy':
        return 'comprou';
      case 'sell':
        return 'vendeu';
      case 'discard':
      default:
        return 'descartou';
    }
  }

  Map<String, dynamic> toJson() => {
        'seq': seq,
        'playerId': playerId,
        'playerName': playerName,
        'cardName': cardName,
        'cardAssetPath': cardAssetPath,
        'destination': destination,
        'actorUnitName': actorUnitName,
      };

  factory CnTurnCardPlay.fromJson(Map<String, dynamic> json) =>
      CnTurnCardPlay(
        seq: json['seq'] as int? ?? 0,
        playerId: json['playerId'] as String? ?? '',
        playerName: json['playerName'] as String? ?? '',
        cardName: json['cardName'] as String? ?? '',
        cardAssetPath: json['cardAssetPath'] as String? ?? '',
        destination: json['destination'] as String? ?? 'discard',
        actorUnitName: json['actorUnitName'] as String?,
      );
}

class CnState {
  final String roomCode;
  final String roomName;
  final String hostIp;
  final int hostPort;
  final NetworkConnectionType connectionType;
  final bool isFourPlayer;

  final CnPhase phase;
  final CnPhase resumePhase;
  final int activeTeamIndex; // 0 ou 1
  final int turnNumber;
  final int maxGold;
  final int apPerTurn;
  final int apRemaining;
  final bool factionActionUsedThisTurn;

  final List<int> teamGold; // [goldTeam0, goldTeam1]
  final List<CnPlayer> players;
  final List<CnFormation> formations; // [formationTeam0, formationTeam1]

  final List<CnCard> elementalMarketDeck;
  final int elementalMarketDeckCount;
  final List<CnCard> elementalMarketOpen;
  final List<CnCard> commandMarketDeck;
  final int commandMarketDeckCount;
  final List<CnCard> commandMarketOpen;

  final CnPendingCombat? pendingCombat;
  final CnPendingChoice? pendingChoice;
  final List<CnQueuedTask> queuedTasks;
  final List<String> cleanupDonePlayerIds;

  final int? winnerTeamId;
  final String? winReason;
  final int lastDrawSeq;
  final String? lastDrawPlayerId;
  final int lastPlaySeq;
  final List<CnTurnCardPlay> turnCardPlays;
  final String statusBanner;
  final List<String> log;

  const CnState({
    required this.roomCode,
    required this.roomName,
    required this.hostIp,
    required this.hostPort,
    required this.connectionType,
    required this.isFourPlayer,
    required this.phase,
    this.resumePhase = CnPhase.phase2Actions,
    this.activeTeamIndex = 0,
    this.turnNumber = 1,
    this.maxGold = 12,
    this.apPerTurn = 4,
    this.apRemaining = 4,
    this.factionActionUsedThisTurn = false,
    this.teamGold = const [0, 3],
    this.players = const [],
    this.formations = const [],
    this.elementalMarketDeck = const [],
    this.elementalMarketDeckCount = 0,
    this.elementalMarketOpen = const [],
    this.commandMarketDeck = const [],
    this.commandMarketDeckCount = 0,
    this.commandMarketOpen = const [],
    this.pendingCombat,
    this.pendingChoice,
    this.queuedTasks = const [],
    this.cleanupDonePlayerIds = const [],
    this.winnerTeamId,
    this.winReason,
    this.lastDrawSeq = 0,
    this.lastDrawPlayerId,
    this.lastPlaySeq = 0,
    this.turnCardPlays = const [],
    this.statusBanner = '',
    this.log = const [],
  });

  int get targetPlayerCount => isFourPlayer ? 4 : 2;
  int get effectiveElementalDeckCount => elementalMarketDeck.isNotEmpty
      ? elementalMarketDeck.length
      : elementalMarketDeckCount;
  int get effectiveCommandDeckCount => commandMarketDeck.isNotEmpty
      ? commandMarketDeck.length
      : commandMarketDeckCount;

  CnPlayer? playerById(String id) {
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<CnPlayer> teamPlayers(int teamId) =>
      players.where((p) => p.teamId == teamId).toList();

  int goldForTeam(int teamId) =>
      teamId >= 0 && teamId < teamGold.length ? teamGold[teamId] : 0;

  CnFormation formationForTeam(int teamId) => formations[teamId];

  /// Estado filtrado para o cliente (oculta baralhos e mãos inimigas, mas permite ver mão do colega em 4P!).
  CnState forPlayer(String viewerId) {
    final viewer = playerById(viewerId);
    final viewerTeam = viewer?.teamId ?? -1;

    final safePlayers = players.map((p) {
      final canSeeHand = p.id == viewerId ||
          (isFourPlayer && p.teamId == viewerTeam) ||
          phase == CnPhase.gameOver;
      return p.copyWith(
        deck: const [],
        deckCount: p.effectiveDeckCount,
        hand: canSeeHand ? p.hand : const [],
        handCount: p.effectiveHandCount,
      );
    }).toList();

    final canSeeChoice = pendingChoice != null &&
        (pendingChoice!.chooserPlayerId == viewerId ||
            (phase == CnPhase.mandatoryShift &&
                pendingChoice!.targetTeamId == viewerTeam));

    final safeChoice = pendingChoice == null
        ? null
        : (canSeeChoice
            ? pendingChoice
            : CnPendingChoice(
                id: pendingChoice!.id,
                kind: pendingChoice!.kind,
                chooserPlayerId: pendingChoice!.chooserPlayerId,
                prompt: pendingChoice!.prompt,
                contextKey: pendingChoice!.contextKey,
                optional: pendingChoice!.optional,
                minCount: pendingChoice!.minCount,
                maxCount: pendingChoice!.maxCount,
              ));

    return copyWith(
      players: safePlayers,
      elementalMarketDeck: const [],
      elementalMarketDeckCount: effectiveElementalDeckCount,
      commandMarketDeck: const [],
      commandMarketDeckCount: effectiveCommandDeckCount,
      pendingChoice: safeChoice,
      clearPendingChoice: safeChoice == null,
      queuedTasks: const [],
    );
  }

  CnState copyWith({
    String? roomCode,
    String? roomName,
    String? hostIp,
    int? hostPort,
    NetworkConnectionType? connectionType,
    bool? isFourPlayer,
    CnPhase? phase,
    CnPhase? resumePhase,
    int? activeTeamIndex,
    int? turnNumber,
    int? maxGold,
    int? apPerTurn,
    int? apRemaining,
    bool? factionActionUsedThisTurn,
    List<int>? teamGold,
    List<CnPlayer>? players,
    List<CnFormation>? formations,
    List<CnCard>? elementalMarketDeck,
    int? elementalMarketDeckCount,
    List<CnCard>? elementalMarketOpen,
    List<CnCard>? commandMarketDeck,
    int? commandMarketDeckCount,
    List<CnCard>? commandMarketOpen,
    CnPendingCombat? pendingCombat,
    bool clearPendingCombat = false,
    CnPendingChoice? pendingChoice,
    bool clearPendingChoice = false,
    List<CnQueuedTask>? queuedTasks,
    List<String>? cleanupDonePlayerIds,
    int? winnerTeamId,
    bool clearWinner = false,
    String? winReason,
    int? lastDrawSeq,
    String? lastDrawPlayerId,
    int? lastPlaySeq,
    List<CnTurnCardPlay>? turnCardPlays,
    String? statusBanner,
    List<String>? log,
  }) =>
      CnState(
        roomCode: roomCode ?? this.roomCode,
        roomName: roomName ?? this.roomName,
        hostIp: hostIp ?? this.hostIp,
        hostPort: hostPort ?? this.hostPort,
        connectionType: connectionType ?? this.connectionType,
        isFourPlayer: isFourPlayer ?? this.isFourPlayer,
        phase: phase ?? this.phase,
        resumePhase: resumePhase ?? this.resumePhase,
        activeTeamIndex: activeTeamIndex ?? this.activeTeamIndex,
        turnNumber: turnNumber ?? this.turnNumber,
        maxGold: maxGold ?? this.maxGold,
        apPerTurn: apPerTurn ?? this.apPerTurn,
        apRemaining: apRemaining ?? this.apRemaining,
        factionActionUsedThisTurn:
            factionActionUsedThisTurn ?? this.factionActionUsedThisTurn,
        teamGold: teamGold ?? this.teamGold,
        players: players ?? this.players,
        formations: formations ?? this.formations,
        elementalMarketDeck: elementalMarketDeck ?? this.elementalMarketDeck,
        elementalMarketDeckCount: elementalMarketDeckCount ??
            (elementalMarketDeck != null
                ? elementalMarketDeck.length
                : this.elementalMarketDeckCount),
        elementalMarketOpen: elementalMarketOpen ?? this.elementalMarketOpen,
        commandMarketDeck: commandMarketDeck ?? this.commandMarketDeck,
        commandMarketDeckCount: commandMarketDeckCount ??
            (commandMarketDeck != null
                ? commandMarketDeck.length
                : this.commandMarketDeckCount),
        commandMarketOpen: commandMarketOpen ?? this.commandMarketOpen,
        pendingCombat:
            clearPendingCombat ? null : (pendingCombat ?? this.pendingCombat),
        pendingChoice:
            clearPendingChoice ? null : (pendingChoice ?? this.pendingChoice),
        queuedTasks: queuedTasks ?? this.queuedTasks,
        cleanupDonePlayerIds: cleanupDonePlayerIds ?? this.cleanupDonePlayerIds,
        winnerTeamId: clearWinner ? null : (winnerTeamId ?? this.winnerTeamId),
        winReason: clearWinner ? null : (winReason ?? this.winReason),
        lastDrawSeq: lastDrawSeq ?? this.lastDrawSeq,
        lastDrawPlayerId: lastDrawPlayerId ?? this.lastDrawPlayerId,
        lastPlaySeq: lastPlaySeq ?? this.lastPlaySeq,
        turnCardPlays: turnCardPlays ?? this.turnCardPlays,
        statusBanner: statusBanner ?? this.statusBanner,
        log: log ?? this.log,
      );

  Map<String, dynamic> toJson() => {
        'roomCode': roomCode,
        'roomName': roomName,
        'hostIp': hostIp,
        'hostPort': hostPort,
        'connectionType': connectionType.name,
        'isFourPlayer': isFourPlayer,
        'phase': phase.name,
        'resumePhase': resumePhase.name,
        'activeTeamIndex': activeTeamIndex,
        'turnNumber': turnNumber,
        'maxGold': maxGold,
        'apPerTurn': apPerTurn,
        'apRemaining': apRemaining,
        'factionActionUsedThisTurn': factionActionUsedThisTurn,
        'teamGold': teamGold,
        'players': players.map((p) => p.toJson()).toList(),
        'formations': formations.map((f) => f.toJson()).toList(),
        'elementalMarketDeck':
            elementalMarketDeck.map((c) => c.toJson()).toList(),
        'elementalMarketDeckCount': effectiveElementalDeckCount,
        'elementalMarketOpen':
            elementalMarketOpen.map((c) => c.toJson()).toList(),
        'commandMarketDeck': commandMarketDeck.map((c) => c.toJson()).toList(),
        'commandMarketDeckCount': effectiveCommandDeckCount,
        'commandMarketOpen': commandMarketOpen.map((c) => c.toJson()).toList(),
        'pendingCombat': pendingCombat?.toJson(),
        'pendingChoice': pendingChoice?.toJson(),
        'queuedTasks': queuedTasks.map((t) => t.toJson()).toList(),
        'cleanupDonePlayerIds': cleanupDonePlayerIds,
        'winnerTeamId': winnerTeamId,
        'winReason': winReason,
        'lastDrawSeq': lastDrawSeq,
        'lastDrawPlayerId': lastDrawPlayerId,
        'lastPlaySeq': lastPlaySeq,
        'turnCardPlays': turnCardPlays.map((p) => p.toJson()).toList(),
        'statusBanner': statusBanner,
        'log': log,
      };

  factory CnState.fromJson(Map<String, dynamic> json) => CnState(
        roomCode: json['roomCode'] as String? ?? '',
        roomName: json['roomName'] as String? ?? 'Mesa Command of Nature',
        hostIp: json['hostIp'] as String? ?? '127.0.0.1',
        hostPort: json['hostPort'] as int? ?? 4554,
        connectionType: NetworkConnectionType.values.firstWhere(
          (c) => c.name == json['connectionType'],
          orElse: () => NetworkConnectionType.wifi,
        ),
        isFourPlayer: json['isFourPlayer'] as bool? ?? false,
        phase: CnPhase.values.firstWhere(
          (p) => p.name == json['phase'],
          orElse: () => CnPhase.lobby,
        ),
        resumePhase: CnPhase.values.firstWhere(
          (p) => p.name == json['resumePhase'],
          orElse: () => CnPhase.phase2Actions,
        ),
        activeTeamIndex: json['activeTeamIndex'] as int? ?? 0,
        turnNumber: json['turnNumber'] as int? ?? 1,
        maxGold: json['maxGold'] as int? ?? 12,
        apPerTurn: json['apPerTurn'] as int? ?? 4,
        apRemaining: json['apRemaining'] as int? ?? 4,
        factionActionUsedThisTurn:
            json['factionActionUsedThisTurn'] as bool? ?? false,
        teamGold: (json['teamGold'] as List? ?? const [0, 3])
            .map((e) => (e as num).toInt())
            .toList(),
        players: (json['players'] as List? ?? const [])
            .map((e) => CnPlayer.fromJson(e as Map<String, dynamic>))
            .toList(),
        formations: (json['formations'] as List? ?? const [])
            .map((e) => CnFormation.fromJson(e as Map<String, dynamic>))
            .toList(),
        elementalMarketDeck: (json['elementalMarketDeck'] as List? ?? const [])
            .map((e) => CnCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        elementalMarketDeckCount: json['elementalMarketDeckCount'] as int? ?? 0,
        elementalMarketOpen: (json['elementalMarketOpen'] as List? ?? const [])
            .map((e) => CnCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        commandMarketDeck: (json['commandMarketDeck'] as List? ?? const [])
            .map((e) => CnCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        commandMarketDeckCount: json['commandMarketDeckCount'] as int? ?? 0,
        commandMarketOpen: (json['commandMarketOpen'] as List? ?? const [])
            .map((e) => CnCard.fromJson(e as Map<String, dynamic>))
            .toList(),
        pendingCombat: json['pendingCombat'] == null
            ? null
            : CnPendingCombat.fromJson(
                json['pendingCombat'] as Map<String, dynamic>),
        pendingChoice: json['pendingChoice'] == null
            ? null
            : CnPendingChoice.fromJson(
                json['pendingChoice'] as Map<String, dynamic>),
        queuedTasks: (json['queuedTasks'] as List? ?? const [])
            .map((e) => CnQueuedTask.fromJson(e as Map<String, dynamic>))
            .toList(),
        cleanupDonePlayerIds:
            (json['cleanupDonePlayerIds'] as List? ?? const [])
                .map((e) => e.toString())
                .toList(),
        winnerTeamId: json['winnerTeamId'] as int?,
        winReason: json['winReason'] as String?,
        lastDrawSeq: json['lastDrawSeq'] as int? ?? 0,
        lastDrawPlayerId: json['lastDrawPlayerId'] as String?,
        lastPlaySeq: json['lastPlaySeq'] as int? ?? 0,
        turnCardPlays: (json['turnCardPlays'] as List? ?? const [])
            .map((e) => CnTurnCardPlay.fromJson(e as Map<String, dynamic>))
            .toList(),
        statusBanner: json['statusBanner'] as String? ?? '',
        log: (json['log'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}
