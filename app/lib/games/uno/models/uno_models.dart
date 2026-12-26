import '../../../core/models/common_network_models.dart';

export '../../../core/models/common_network_models.dart';

enum UnoColor {
  vermelho,
  azul,
  verde,
  amarelo,
  coringa,
}

extension UnoColorX on UnoColor {
  String get id => name;

  String get displayName {
    switch (this) {
      case UnoColor.vermelho:
        return 'Vermelho';
      case UnoColor.azul:
        return 'Azul';
      case UnoColor.verde:
        return 'Verde';
      case UnoColor.amarelo:
        return 'Amarelo';
      case UnoColor.coringa:
        return 'Coringa';
    }
  }

  static const List<UnoColor> playableColors = [
    UnoColor.vermelho,
    UnoColor.azul,
    UnoColor.verde,
    UnoColor.amarelo,
  ];

  static UnoColor fromId(String id) {
    return UnoColor.values.firstWhere(
      (c) => c.name == id,
      orElse: () => UnoColor.vermelho,
    );
  }
}

enum UnoValue {
  n0,
  n1,
  n2,
  n3,
  n4,
  n5,
  n6,
  n7,
  n8,
  n9,
  bloqueio,
  reverter,
  mais2,
  coringa,
  coringaMais4,
}

extension UnoValueX on UnoValue {
  String get id => name;

  String get fileSuffix {
    switch (this) {
      case UnoValue.n0:
        return '0';
      case UnoValue.n1:
        return '1';
      case UnoValue.n2:
        return '2';
      case UnoValue.n3:
        return '3';
      case UnoValue.n4:
        return '4';
      case UnoValue.n5:
        return '5';
      case UnoValue.n6:
        return '6';
      case UnoValue.n7:
        return '7';
      case UnoValue.n8:
        return '8';
      case UnoValue.n9:
        return '9';
      case UnoValue.bloqueio:
        return 'bloqueio';
      case UnoValue.reverter:
        return 'reverter';
      case UnoValue.mais2:
        return 'mais_2';
      case UnoValue.coringa:
        return 'coringa';
      case UnoValue.coringaMais4:
        return 'coringa_mais_4';
    }
  }

  String get label {
    switch (this) {
      case UnoValue.n0:
        return '0';
      case UnoValue.n1:
        return '1';
      case UnoValue.n2:
        return '2';
      case UnoValue.n3:
        return '3';
      case UnoValue.n4:
        return '4';
      case UnoValue.n5:
        return '5';
      case UnoValue.n6:
        return '6';
      case UnoValue.n7:
        return '7';
      case UnoValue.n8:
        return '8';
      case UnoValue.n9:
        return '9';
      case UnoValue.bloqueio:
        return 'Bloqueio';
      case UnoValue.reverter:
        return 'Reverter';
      case UnoValue.mais2:
        return '+2';
      case UnoValue.coringa:
        return 'Coringa';
      case UnoValue.coringaMais4:
        return 'Coringa +4';
    }
  }

  bool get isWild => this == UnoValue.coringa || this == UnoValue.coringaMais4;

  bool get isNumber => index <= UnoValue.n9.index;

  static UnoValue fromId(String id) {
    return UnoValue.values.firstWhere(
      (v) => v.name == id,
      orElse: () => UnoValue.n0,
    );
  }
}

class UnoCard {
  final String id;
  final UnoColor color;
  final UnoValue value;

  const UnoCard({
    required this.id,
    required this.color,
    required this.value,
  });

  String get assetPath {
    if (value == UnoValue.coringa) return 'assets/games/uno/coringa.png';
    if (value == UnoValue.coringaMais4) {
      return 'assets/games/uno/coringa_mais_4.png';
    }
    return 'assets/games/uno/${color.name}_${value.fileSuffix}.png';
  }

  String get displayName {
    if (value.isWild) return value.label;
    return '${value.label} ${color.displayName}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'color': color.id,
        'value': value.id,
      };

  factory UnoCard.fromJson(Map<String, dynamic> json) => UnoCard(
        id: json['id'] as String,
        color: UnoColorX.fromId(json['color'] as String),
        value: UnoValueX.fromId(json['value'] as String),
      );
}

enum UnoPhase {
  lobby,
  playing,
  gameOver,
}

class UnoPlayer {
  final String id;
  final String name;
  final bool isHost;
  final bool isBot;
  final bool isConnected;
  final bool isMuted;
  final List<UnoCard> hand; // Para outros jogadores, enviado vazio no filtro; usa handCount
  final int handCount;
  final bool calledUno;

  const UnoPlayer({
    required this.id,
    required this.name,
    this.isHost = false,
    this.isBot = false,
    this.isConnected = true,
    this.isMuted = false,
    this.hand = const [],
    this.handCount = 0,
    this.calledUno = false,
  });

  int get cardCount => hand.isNotEmpty ? hand.length : handCount;

  UnoPlayer copyWith({
    String? id,
    String? name,
    bool? isHost,
    bool? isBot,
    bool? isConnected,
    bool? isMuted,
    List<UnoCard>? hand,
    int? handCount,
    bool? calledUno,
  }) {
    final nextHand = hand ?? this.hand;
    return UnoPlayer(
      id: id ?? this.id,
      name: name ?? this.name,
      isHost: isHost ?? this.isHost,
      isBot: isBot ?? this.isBot,
      isConnected: isConnected ?? this.isConnected,
      isMuted: isMuted ?? this.isMuted,
      hand: nextHand,
      handCount: handCount ?? nextHand.length,
      calledUno: calledUno ?? this.calledUno,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isHost': isHost,
        'isBot': isBot,
        'isConnected': isConnected,
        'isMuted': isMuted,
        'hand': hand.map((c) => c.toJson()).toList(),
        'handCount': cardCount,
        'calledUno': calledUno,
      };

  factory UnoPlayer.fromJson(Map<String, dynamic> json) {
    final handList = (json['hand'] as List<dynamic>? ?? const [])
        .map((e) => UnoCard.fromJson(e as Map<String, dynamic>))
        .toList();
    return UnoPlayer(
      id: json['id'] as String,
      name: json['name'] as String,
      isHost: json['isHost'] as bool? ?? false,
      isBot: json['isBot'] as bool? ?? false,
      isConnected: json['isConnected'] as bool? ?? true,
      isMuted: json['isMuted'] as bool? ?? false,
      hand: handList,
      handCount: (json['handCount'] as num?)?.toInt() ?? handList.length,
      calledUno: json['calledUno'] as bool? ?? false,
    );
  }
}

class UnoLogEntry {
  final String id;
  final String text;
  final int timestampMs;

  const UnoLogEntry({
    required this.id,
    required this.text,
    required this.timestampMs,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'timestampMs': timestampMs,
      };

  factory UnoLogEntry.fromJson(Map<String, dynamic> json) => UnoLogEntry(
        id: json['id'] as String,
        text: json['text'] as String,
        timestampMs: (json['timestampMs'] as num).toInt(),
      );
}

class UnoState {
  final String roomCode;
  final String roomName;
  final String hostIp;
  final int hostPort;
  final NetworkConnectionType connectionType;
  final int targetPlayerCount;
  final bool allowStacking;
  final UnoPhase phase;

  final List<UnoPlayer> players;
  final int currentTurnIndex;

  /// +1 = sentido horário, -1 = sentido anti-horário.
  final int direction;

  final UnoColor activeColor;
  final UnoCard? topDiscardCard;
  final List<UnoCard> discardPile; // Completo apenas no servidor
  final List<UnoCard> drawPile; // Completo apenas no servidor
  final int drawPileCount;

  /// Quando `allowStacking == true` e há +2/+4 acumulado aguardando defesa ou compra.
  final int pendingDrawCount;

  /// Se o jogador da vez comprou 1 carta jogável e pode decidir jogá-la agora ou passar a vez.
  final String? pendingDrawnCardId;

  /// Jogador que ficou com 1 carta sem ter gritado "UNO!" (pode ser penalizado com +2).
  final String? vulnerableUnoPlayerId;

  final String? lastWinnerId;
  final String? winnerId;
  final String? lastAnnouncement;
  final List<UnoLogEntry> logs;

  const UnoState({
    required this.roomCode,
    required this.roomName,
    required this.hostIp,
    required this.hostPort,
    required this.connectionType,
    required this.targetPlayerCount,
    this.allowStacking = false,
    this.phase = UnoPhase.lobby,
    this.players = const [],
    this.currentTurnIndex = 0,
    this.direction = 1,
    this.activeColor = UnoColor.vermelho,
    this.topDiscardCard,
    this.discardPile = const [],
    this.drawPile = const [],
    this.drawPileCount = 0,
    this.pendingDrawCount = 0,
    this.pendingDrawnCardId,
    this.vulnerableUnoPlayerId,
    this.lastWinnerId,
    this.winnerId,
    this.lastAnnouncement,
    this.logs = const [],
  });

  UnoPlayer? get currentTurnPlayer {
    if (players.isEmpty ||
        currentTurnIndex < 0 ||
        currentTurnIndex >= players.length) {
      return null;
    }
    return players[currentTurnIndex];
  }

  UnoPlayer? playerById(String? id) {
    if (id == null) return null;
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  UnoState copyWith({
    String? roomCode,
    String? roomName,
    String? hostIp,
    int? hostPort,
    NetworkConnectionType? connectionType,
    int? targetPlayerCount,
    bool? allowStacking,
    UnoPhase? phase,
    List<UnoPlayer>? players,
    int? currentTurnIndex,
    int? direction,
    UnoColor? activeColor,
    UnoCard? topDiscardCard,
    bool clearTopDiscard = false,
    List<UnoCard>? discardPile,
    List<UnoCard>? drawPile,
    int? drawPileCount,
    int? pendingDrawCount,
    String? pendingDrawnCardId,
    bool clearPendingDrawnCard = false,
    String? vulnerableUnoPlayerId,
    bool clearVulnerableUno = false,
    String? lastWinnerId,
    String? winnerId,
    bool clearWinnerId = false,
    String? lastAnnouncement,
    List<UnoLogEntry>? logs,
  }) {
    return UnoState(
      roomCode: roomCode ?? this.roomCode,
      roomName: roomName ?? this.roomName,
      hostIp: hostIp ?? this.hostIp,
      hostPort: hostPort ?? this.hostPort,
      connectionType: connectionType ?? this.connectionType,
      targetPlayerCount: targetPlayerCount ?? this.targetPlayerCount,
      allowStacking: allowStacking ?? this.allowStacking,
      phase: phase ?? this.phase,
      players: players ?? this.players,
      currentTurnIndex: currentTurnIndex ?? this.currentTurnIndex,
      direction: direction ?? this.direction,
      activeColor: activeColor ?? this.activeColor,
      topDiscardCard:
          clearTopDiscard ? null : (topDiscardCard ?? this.topDiscardCard),
      discardPile: discardPile ?? this.discardPile,
      drawPile: drawPile ?? this.drawPile,
      drawPileCount: drawPileCount ?? this.drawPileCount,
      pendingDrawCount: pendingDrawCount ?? this.pendingDrawCount,
      pendingDrawnCardId: clearPendingDrawnCard
          ? null
          : (pendingDrawnCardId ?? this.pendingDrawnCardId),
      vulnerableUnoPlayerId: clearVulnerableUno
          ? null
          : (vulnerableUnoPlayerId ?? this.vulnerableUnoPlayerId),
      lastWinnerId: lastWinnerId ?? this.lastWinnerId,
      winnerId: clearWinnerId ? null : (winnerId ?? this.winnerId),
      lastAnnouncement: lastAnnouncement ?? this.lastAnnouncement,
      logs: logs ?? this.logs,
    );
  }

  /// Filtra as cartas fechadas das mãos dos outros jogadores (anti-vazamento).
  UnoState forPlayer(String viewerId) {
    final revealAll = phase == UnoPhase.gameOver;
    final filteredPlayers = players.map((p) {
      if (revealAll || p.id == viewerId) return p;
      return UnoPlayer(
        id: p.id,
        name: p.name,
        isHost: p.isHost,
        isBot: p.isBot,
        isConnected: p.isConnected,
        isMuted: p.isMuted,
        hand: const [],
        handCount: p.cardCount,
        calledUno: p.calledUno,
      );
    }).toList();

    final isMyTurn = currentTurnPlayer?.id == viewerId;

    return UnoState(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: targetPlayerCount,
      allowStacking: allowStacking,
      phase: phase,
      players: filteredPlayers,
      currentTurnIndex: currentTurnIndex,
      direction: direction,
      activeColor: activeColor,
      topDiscardCard:
          discardPile.isNotEmpty ? discardPile.last : topDiscardCard,
      discardPile: const [],
      drawPile: const [],
      drawPileCount: drawPile.isNotEmpty ? drawPile.length : drawPileCount,
      pendingDrawCount: pendingDrawCount,
      pendingDrawnCardId: isMyTurn ? pendingDrawnCardId : null,
      vulnerableUnoPlayerId: vulnerableUnoPlayerId,
      lastWinnerId: lastWinnerId,
      winnerId: winnerId,
      lastAnnouncement: lastAnnouncement,
      logs: logs,
    );
  }

  Map<String, dynamic> toJson() => {
        'roomCode': roomCode,
        'roomName': roomName,
        'hostIp': hostIp,
        'hostPort': hostPort,
        'connectionType': connectionType.name,
        'targetPlayerCount': targetPlayerCount,
        'allowStacking': allowStacking,
        'phase': phase.name,
        'players': players.map((p) => p.toJson()).toList(),
        'currentTurnIndex': currentTurnIndex,
        'direction': direction,
        'activeColor': activeColor.id,
        'topDiscardCard': topDiscardCard?.toJson(),
        'drawPileCount': drawPileCount,
        'pendingDrawCount': pendingDrawCount,
        'pendingDrawnCardId': pendingDrawnCardId,
        'vulnerableUnoPlayerId': vulnerableUnoPlayerId,
        'lastWinnerId': lastWinnerId,
        'winnerId': winnerId,
        'lastAnnouncement': lastAnnouncement,
        'logs': logs.map((l) => l.toJson()).toList(),
      };

  factory UnoState.fromJson(Map<String, dynamic> json) => UnoState(
        roomCode: json['roomCode'] as String? ?? '----',
        roomName: json['roomName'] as String? ?? 'Mesa UNO',
        hostIp: json['hostIp'] as String? ?? '127.0.0.1',
        hostPort: (json['hostPort'] as num?)?.toInt() ?? 4548,
        connectionType: NetworkConnectionType.values.firstWhere(
          (e) => e.name == json['connectionType'],
          orElse: () => NetworkConnectionType.wifi,
        ),
        targetPlayerCount: (json['targetPlayerCount'] as num?)?.toInt() ?? 4,
        allowStacking: json['allowStacking'] as bool? ?? false,
        phase: UnoPhase.values.firstWhere(
          (e) => e.name == json['phase'],
          orElse: () => UnoPhase.lobby,
        ),
        players: (json['players'] as List<dynamic>? ?? const [])
            .map((e) => UnoPlayer.fromJson(e as Map<String, dynamic>))
            .toList(),
        currentTurnIndex: (json['currentTurnIndex'] as num?)?.toInt() ?? 0,
        direction: (json['direction'] as num?)?.toInt() ?? 1,
        activeColor:
            UnoColorX.fromId(json['activeColor'] as String? ?? 'vermelho'),
        topDiscardCard: json['topDiscardCard'] != null
            ? UnoCard.fromJson(json['topDiscardCard'] as Map<String, dynamic>)
            : null,
        drawPileCount: (json['drawPileCount'] as num?)?.toInt() ?? 0,
        pendingDrawCount: (json['pendingDrawCount'] as num?)?.toInt() ?? 0,
        pendingDrawnCardId: json['pendingDrawnCardId'] as String?,
        vulnerableUnoPlayerId: json['vulnerableUnoPlayerId'] as String?,
        lastWinnerId: json['lastWinnerId'] as String?,
        winnerId: json['winnerId'] as String?,
        lastAnnouncement: json['lastAnnouncement'] as String?,
        logs: (json['logs'] as List<dynamic>? ?? const [])
            .map((e) => UnoLogEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
