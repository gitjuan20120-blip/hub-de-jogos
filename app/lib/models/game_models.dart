import 'card_models.dart';

enum GamePhase {
  lobby,
  roleReveal,
  nightKillerSelection,
  nightWitnessReveal,
  scientistSetupRound1,
  discussionRound,
  scientistNextRound,
  eventResolution,
  witnessHunt,
  gameOver,
}

enum NetworkConnectionType {
  wifi,
  lan,
  localDemo,
}

extension NetworkConnectionTypeX on NetworkConnectionType {
  String get label {
    switch (this) {
      case NetworkConnectionType.wifi:
        return 'Wi-Fi (Primário)';
      case NetworkConnectionType.lan:
        return 'LAN';
      case NetworkConnectionType.localDemo:
        return 'Modo Local';
    }
  }
}

enum WinnerTeam {
  none,
  investigators,
  murderers,
}

class PlayerState {
  final String id;
  final String name;
  final bool isHost;
  final bool isBot;
  final bool isConnected;
  final bool isMuted;
  final RoleType? role;
  final List<String> weaponIds;
  final List<String> clueIds;
  final List<String> excludedClueIds;
  final bool hasBadge;
  final bool isReady;

  const PlayerState({
    required this.id,
    required this.name,
    this.isHost = false,
    this.isBot = false,
    this.isConnected = true,
    this.isMuted = false,
    this.role,
    this.weaponIds = const [],
    this.clueIds = const [],
    this.excludedClueIds = const [],
    this.hasBadge = false,
    this.isReady = false,
  });

  PlayerState copyWith({
    String? id,
    String? name,
    bool? isHost,
    bool? isBot,
    bool? isConnected,
    bool? isMuted,
    RoleType? role,
    bool clearRole = false,
    List<String>? weaponIds,
    List<String>? clueIds,
    List<String>? excludedClueIds,
    bool? hasBadge,
    bool? isReady,
  }) {
    return PlayerState(
      id: id ?? this.id,
      name: name ?? this.name,
      isHost: isHost ?? this.isHost,
      isBot: isBot ?? this.isBot,
      isConnected: isConnected ?? this.isConnected,
      isMuted: isMuted ?? this.isMuted,
      role: clearRole ? null : (role ?? this.role),
      weaponIds: weaponIds ?? this.weaponIds,
      clueIds: clueIds ?? this.clueIds,
      excludedClueIds: excludedClueIds ?? this.excludedClueIds,
      hasBadge: hasBadge ?? this.hasBadge,
      isReady: isReady ?? this.isReady,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isHost': isHost,
        'isBot': isBot,
        'isConnected': isConnected,
        'isMuted': isMuted,
        'role': role?.id,
        'weaponIds': weaponIds,
        'clueIds': clueIds,
        'excludedClueIds': excludedClueIds,
        'hasBadge': hasBadge,
        'isReady': isReady,
      };

  factory PlayerState.fromJson(Map<String, dynamic> json) => PlayerState(
        id: json['id'] as String,
        name: json['name'] as String,
        isHost: json['isHost'] as bool? ?? false,
        isBot: json['isBot'] as bool? ?? false,
        isConnected: json['isConnected'] as bool? ?? true,
        isMuted: json['isMuted'] as bool? ?? false,
        role: json['role'] != null ? RoleTypeX.fromId(json['role'] as String) : null,
        weaponIds: (json['weaponIds'] as List<dynamic>? ?? const []).cast<String>(),
        clueIds: (json['clueIds'] as List<dynamic>? ?? const []).cast<String>(),
        excludedClueIds:
            (json['excludedClueIds'] as List<dynamic>? ?? const []).cast<String>(),
        hasBadge: json['hasBadge'] as bool? ?? false,
        isReady: json['isReady'] as bool? ?? false,
      );
}

class AccusationRecord {
  final String accuserId;
  final String accuserName;
  final String targetPlayerId;
  final String targetPlayerName;
  final String weaponId;
  final String clueId;
  final bool isCorrect;
  final int round;

  const AccusationRecord({
    required this.accuserId,
    required this.accuserName,
    required this.targetPlayerId,
    required this.targetPlayerName,
    required this.weaponId,
    required this.clueId,
    required this.isCorrect,
    required this.round,
  });

  Map<String, dynamic> toJson() => {
        'accuserId': accuserId,
        'accuserName': accuserName,
        'targetPlayerId': targetPlayerId,
        'targetPlayerName': targetPlayerName,
        'weaponId': weaponId,
        'clueId': clueId,
        'isCorrect': isCorrect,
        'round': round,
      };

  factory AccusationRecord.fromJson(Map<String, dynamic> json) => AccusationRecord(
        accuserId: json['accuserId'] as String,
        accuserName: json['accuserName'] as String,
        targetPlayerId: json['targetPlayerId'] as String,
        targetPlayerName: json['targetPlayerName'] as String,
        weaponId: json['weaponId'] as String,
        clueId: json['clueId'] as String,
        isCorrect: json['isCorrect'] as bool,
        round: (json['round'] as num).toInt(),
      );
}

class ActiveEventState {
  final String eventTileId;
  final EventType eventType;
  final List<String> candidateTileIds;
  final List<String> pendingPlayerIds;
  final String? selectedTileToReplaceId;
  final String? witnessChosenTileId;
  final String? replacementTileId;
  final bool waitingForWitness;

  const ActiveEventState({
    required this.eventTileId,
    required this.eventType,
    this.candidateTileIds = const [],
    this.pendingPlayerIds = const [],
    this.selectedTileToReplaceId,
    this.witnessChosenTileId,
    this.replacementTileId,
    this.waitingForWitness = false,
  });

  ActiveEventState copyWith({
    String? eventTileId,
    EventType? eventType,
    List<String>? candidateTileIds,
    List<String>? pendingPlayerIds,
    String? selectedTileToReplaceId,
    String? witnessChosenTileId,
    String? replacementTileId,
    bool? waitingForWitness,
  }) {
    return ActiveEventState(
      eventTileId: eventTileId ?? this.eventTileId,
      eventType: eventType ?? this.eventType,
      candidateTileIds: candidateTileIds ?? this.candidateTileIds,
      pendingPlayerIds: pendingPlayerIds ?? this.pendingPlayerIds,
      selectedTileToReplaceId:
          selectedTileToReplaceId ?? this.selectedTileToReplaceId,
      witnessChosenTileId: witnessChosenTileId ?? this.witnessChosenTileId,
      replacementTileId: replacementTileId ?? this.replacementTileId,
      waitingForWitness: waitingForWitness ?? this.waitingForWitness,
    );
  }

  Map<String, dynamic> toJson() => {
        'eventTileId': eventTileId,
        'eventType': eventType.name,
        'candidateTileIds': candidateTileIds,
        'pendingPlayerIds': pendingPlayerIds,
        'selectedTileToReplaceId': selectedTileToReplaceId,
        'witnessChosenTileId': witnessChosenTileId,
        'replacementTileId': replacementTileId,
        'waitingForWitness': waitingForWitness,
      };

  factory ActiveEventState.fromJson(Map<String, dynamic> json) => ActiveEventState(
        eventTileId: json['eventTileId'] as String,
        eventType: EventType.values.firstWhere(
          (e) => e.name == json['eventType'],
          orElse: () => EventType.falseClue,
        ),
        candidateTileIds:
            (json['candidateTileIds'] as List<dynamic>? ?? const []).cast<String>(),
        pendingPlayerIds:
            (json['pendingPlayerIds'] as List<dynamic>? ?? const []).cast<String>(),
        selectedTileToReplaceId: json['selectedTileToReplaceId'] as String?,
        witnessChosenTileId: json['witnessChosenTileId'] as String?,
        replacementTileId: json['replacementTileId'] as String?,
        waitingForWitness: json['waitingForWitness'] as bool? ?? false,
      );
}

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final bool isSystem;
  final int timestampMs;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.isSystem = false,
    required this.timestampMs,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'senderId': senderId,
        'senderName': senderName,
        'text': text,
        'isSystem': isSystem,
        'timestampMs': timestampMs,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String,
        senderId: json['senderId'] as String,
        senderName: json['senderName'] as String,
        text: json['text'] as String,
        isSystem: json['isSystem'] as bool? ?? false,
        timestampMs: (json['timestampMs'] as num).toInt(),
      );
}

class DiscoveredRoom {
  final String roomCode;
  final String roomName;
  final String hostName;
  final String hostIp;
  final int port;
  final int currentPlayers;
  final int maxPlayers;
  final NetworkConnectionType connectionType;
  final bool started;
  final int lastSeenMs;

  const DiscoveredRoom({
    required this.roomCode,
    required this.roomName,
    required this.hostName,
    required this.hostIp,
    required this.port,
    required this.currentPlayers,
    required this.maxPlayers,
    required this.connectionType,
    required this.started,
    required this.lastSeenMs,
  });

  Map<String, dynamic> toJson() => {
        'roomCode': roomCode,
        'roomName': roomName,
        'hostName': hostName,
        'hostIp': hostIp,
        'port': port,
        'currentPlayers': currentPlayers,
        'maxPlayers': maxPlayers,
        'connectionType': connectionType.name,
        'started': started,
      };

  factory DiscoveredRoom.fromJson(Map<String, dynamic> json, {int? nowMs}) =>
      DiscoveredRoom(
        roomCode: json['roomCode'] as String? ?? '----',
        roomName: json['roomName'] as String? ?? 'Sala de Investigação',
        hostName: json['hostName'] as String? ?? 'Anfitrião',
        hostIp: json['hostIp'] as String? ?? '127.0.0.1',
        port: (json['port'] as num?)?.toInt() ?? 4545,
        currentPlayers: (json['currentPlayers'] as num?)?.toInt() ?? 1,
        maxPlayers: (json['maxPlayers'] as num?)?.toInt() ?? 6,
        connectionType: NetworkConnectionType.values.firstWhere(
          (e) => e.name == json['connectionType'],
          orElse: () => NetworkConnectionType.wifi,
        ),
        started: json['started'] as bool? ?? false,
        lastSeenMs: nowMs ?? DateTime.now().millisecondsSinceEpoch,
      );
}

class GameState {
  final String roomCode;
  final String roomName;
  final String hostIp;
  final int hostPort;
  final NetworkConnectionType connectionType;
  final int targetPlayerCount;
  final GamePhase phase;
  final int round;
  final int maxRounds;
  final bool countdownEndsAfterRound;

  final List<PlayerState> players;

  /// IDs secretos (filtrados por jogador em `forPlayer`).
  final String? scientistId;
  final String? murdererId;
  final String? accompliceId;
  final String? witnessId;

  /// Para a Testemunha: dois IDs (Assassino e Cúmplice) sem revelar quem é quem.
  final List<String> witnessSuspectIds;

  /// Escolha secreta do Assassino (visível para Assassino, Cúmplice, Cientista e GameOver).
  final String? chosenWeaponId;
  final String? chosenClueId;

  /// Sugestão opcional do Cúmplice durante a noite (Regra 3.2).
  final String? accompliceSuggestedWeaponId;
  final String? accompliceSuggestedClueId;

  /// Sugestão do Cúmplice na caçada à testemunha (Regra 7.1).
  final String? accompliceSuggestedWitnessId;

  /// Cartas disponíveis para o Cientista na preparação da Rodada 1.
  final List<String> scientistSetupLocationIds;
  final List<String> scientistSetupSceneIds;

  /// Nova carta de pista puxada pelo Cientista ao virar a rodada (2 ou 3).
  final String? pendingScientistTileId;

  /// Peças colocadas na mesa pelo Cientista (com marcação da bala).
  final List<PlacedTile> boardTiles;

  /// Baralho restante do cientista (apenas autoritativo no servidor, nunca enviado aos clientes).
  final List<String> scientistDeckIds;

  /// Evento em resolução (quando uma carta de evento é comprada na virada de rodada).
  final ActiveEventState? activeEvent;

  /// Ordem de fala da rodada (a partir do 1º à esquerda do Cientista Forense - Regra 8.1).
  final List<String> speakingOrderIds;
  final int currentSpeakerIndex;

  /// Histórico de palpites com distintivo.
  final List<AccusationRecord> accusations;

  /// Resultado da caçada à testemunha e vencedor.
  final String? murdererWitnessGuessId;
  final WinnerTeam winnerTeam;
  final String? winReason;

  /// Log e chat de texto auxiliar da mesa.
  final List<ChatMessage> messages;

  /// Mensagem de destaque de banner na mesa.
  final String? lastAnnouncement;

  const GameState({
    required this.roomCode,
    required this.roomName,
    required this.hostIp,
    required this.hostPort,
    required this.connectionType,
    required this.targetPlayerCount,
    this.phase = GamePhase.lobby,
    this.round = 0,
    this.maxRounds = 3,
    this.countdownEndsAfterRound = false,
    this.players = const [],
    this.scientistId,
    this.murdererId,
    this.accompliceId,
    this.witnessId,
    this.witnessSuspectIds = const [],
    this.chosenWeaponId,
    this.chosenClueId,
    this.accompliceSuggestedWeaponId,
    this.accompliceSuggestedClueId,
    this.accompliceSuggestedWitnessId,
    this.scientistSetupLocationIds = const [],
    this.scientistSetupSceneIds = const [],
    this.pendingScientistTileId,
    this.boardTiles = const [],
    this.scientistDeckIds = const [],
    this.activeEvent,
    this.speakingOrderIds = const [],
    this.currentSpeakerIndex = 0,
    this.accusations = const [],
    this.murdererWitnessGuessId,
    this.winnerTeam = WinnerTeam.none,
    this.winReason,
    this.messages = const [],
    this.lastAnnouncement,
  });

  String? get currentSpeakerId {
    if (speakingOrderIds.isEmpty) return null;
    if (currentSpeakerIndex < 0 || currentSpeakerIndex >= speakingOrderIds.length) {
      return null;
    }
    return speakingOrderIds[currentSpeakerIndex];
  }

  PlayerState? playerById(String? id) {
    if (id == null) return null;
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  GameState copyWith({
    String? roomCode,
    String? roomName,
    String? hostIp,
    int? hostPort,
    NetworkConnectionType? connectionType,
    int? targetPlayerCount,
    GamePhase? phase,
    int? round,
    int? maxRounds,
    bool? countdownEndsAfterRound,
    List<PlayerState>? players,
    String? scientistId,
    String? murdererId,
    String? accompliceId,
    bool clearAccompliceId = false,
    String? witnessId,
    bool clearWitnessId = false,
    List<String>? witnessSuspectIds,
    String? chosenWeaponId,
    bool clearChosenWeapon = false,
    String? chosenClueId,
    bool clearChosenClue = false,
    String? accompliceSuggestedWeaponId,
    bool clearAccompliceSuggestedWeapon = false,
    String? accompliceSuggestedClueId,
    bool clearAccompliceSuggestedClue = false,
    String? accompliceSuggestedWitnessId,
    bool clearAccompliceSuggestedWitness = false,
    List<String>? scientistSetupLocationIds,
    List<String>? scientistSetupSceneIds,
    String? pendingScientistTileId,
    bool clearPendingScientistTile = false,
    List<PlacedTile>? boardTiles,
    List<String>? scientistDeckIds,
    ActiveEventState? activeEvent,
    bool clearActiveEvent = false,
    List<String>? speakingOrderIds,
    int? currentSpeakerIndex,
    List<AccusationRecord>? accusations,
    String? murdererWitnessGuessId,
    bool clearMurdererWitnessGuess = false,
    WinnerTeam? winnerTeam,
    String? winReason,
    bool clearWinReason = false,
    List<ChatMessage>? messages,
    String? lastAnnouncement,
    bool clearLastAnnouncement = false,
  }) {
    return GameState(
      roomCode: roomCode ?? this.roomCode,
      roomName: roomName ?? this.roomName,
      hostIp: hostIp ?? this.hostIp,
      hostPort: hostPort ?? this.hostPort,
      connectionType: connectionType ?? this.connectionType,
      targetPlayerCount: targetPlayerCount ?? this.targetPlayerCount,
      phase: phase ?? this.phase,
      round: round ?? this.round,
      maxRounds: maxRounds ?? this.maxRounds,
      countdownEndsAfterRound:
          countdownEndsAfterRound ?? this.countdownEndsAfterRound,
      players: players ?? this.players,
      scientistId: scientistId ?? this.scientistId,
      murdererId: murdererId ?? this.murdererId,
      accompliceId:
          clearAccompliceId ? null : (accompliceId ?? this.accompliceId),
      witnessId: clearWitnessId ? null : (witnessId ?? this.witnessId),
      witnessSuspectIds: witnessSuspectIds ?? this.witnessSuspectIds,
      chosenWeaponId:
          clearChosenWeapon ? null : (chosenWeaponId ?? this.chosenWeaponId),
      chosenClueId: clearChosenClue ? null : (chosenClueId ?? this.chosenClueId),
      accompliceSuggestedWeaponId: clearAccompliceSuggestedWeapon
          ? null
          : (accompliceSuggestedWeaponId ?? this.accompliceSuggestedWeaponId),
      accompliceSuggestedClueId: clearAccompliceSuggestedClue
          ? null
          : (accompliceSuggestedClueId ?? this.accompliceSuggestedClueId),
      accompliceSuggestedWitnessId: clearAccompliceSuggestedWitness
          ? null
          : (accompliceSuggestedWitnessId ?? this.accompliceSuggestedWitnessId),
      scientistSetupLocationIds:
          scientistSetupLocationIds ?? this.scientistSetupLocationIds,
      scientistSetupSceneIds:
          scientistSetupSceneIds ?? this.scientistSetupSceneIds,
      pendingScientistTileId: clearPendingScientistTile
          ? null
          : (pendingScientistTileId ?? this.pendingScientistTileId),
      boardTiles: boardTiles ?? this.boardTiles,
      scientistDeckIds: scientistDeckIds ?? this.scientistDeckIds,
      activeEvent: clearActiveEvent ? null : (activeEvent ?? this.activeEvent),
      speakingOrderIds: speakingOrderIds ?? this.speakingOrderIds,
      currentSpeakerIndex: currentSpeakerIndex ?? this.currentSpeakerIndex,
      accusations: accusations ?? this.accusations,
      murdererWitnessGuessId: clearMurdererWitnessGuess
          ? null
          : (murdererWitnessGuessId ?? this.murdererWitnessGuessId),
      winnerTeam: winnerTeam ?? this.winnerTeam,
      winReason: clearWinReason ? null : (winReason ?? this.winReason),
      messages: messages ?? this.messages,
      lastAnnouncement: clearLastAnnouncement
          ? null
          : (lastAnnouncement ?? this.lastAnnouncement),
    );
  }

  /// Filtra todas as informações secretas para que cada jogador receba APENAS
  /// o que as regras do jogo permitem ver (anti-vazamento).
  GameState forPlayer(String viewerId) {
    final viewer = playerById(viewerId);
    final viewerRole = viewer?.role;
    final revealAll = phase == GamePhase.gameOver;

    final isScientist = viewerRole == RoleType.forensicScientist;
    final isMurderer = viewerRole == RoleType.murderer;
    final isAccomplice = viewerRole == RoleType.accomplice;
    final isWitness = viewerRole == RoleType.witness;

    final canSeeCrimeSolution =
        revealAll || isScientist || isMurderer || isAccomplice;
    final canSeeEvilPair =
        revealAll || isScientist || isMurderer || isAccomplice;
    final canSeeWitnessIdentity = revealAll || isScientist || isWitness;
    final canSeeWitnessSuspects = revealAll ||
        (isWitness &&
            phase != GamePhase.lobby &&
            phase != GamePhase.roleReveal &&
            phase != GamePhase.nightKillerSelection);

    final filteredPlayers = players.map((p) {
      if (revealAll || p.id == viewerId) return p;
      // Regra 3.1: Cientista Forense se identifica para todos.
      if (p.role == RoleType.forensicScientist) return p;
      // Cientista conhece todos os papéis relevantes; Assassino e Cúmplice se conhecem.
      if (isScientist) return p;
      if ((isMurderer || isAccomplice) &&
          (p.role == RoleType.murderer || p.role == RoleType.accomplice)) {
        return p;
      }
      return p.copyWith(clearRole: true);
    }).toList();

    // Evita vazar as escolhas privadas de evento do cientista para os demais jogadores.
    ActiveEventState? filteredEvent = activeEvent;
    if (filteredEvent != null && !revealAll) {
      if (!isScientist &&
          (filteredEvent.eventType == EventType.valuableClue ||
              filteredEvent.eventType == EventType.countdown)) {
        filteredEvent = filteredEvent.copyWith(candidateTileIds: const []);
      }
      if (!isScientist && !isWitness) {
        filteredEvent = ActiveEventState(
          eventTileId: filteredEvent.eventTileId,
          eventType: filteredEvent.eventType,
          candidateTileIds: const [],
          pendingPlayerIds: filteredEvent.pendingPlayerIds,
          selectedTileToReplaceId: filteredEvent.selectedTileToReplaceId,
          witnessChosenTileId: null,
          replacementTileId: null,
          waitingForWitness: filteredEvent.waitingForWitness,
        );
      }
    }

    return GameState(
      roomCode: roomCode,
      roomName: roomName,
      hostIp: hostIp,
      hostPort: hostPort,
      connectionType: connectionType,
      targetPlayerCount: targetPlayerCount,
      phase: phase,
      round: round,
      maxRounds: maxRounds,
      countdownEndsAfterRound: countdownEndsAfterRound,
      players: filteredPlayers,
      scientistId: scientistId,
      murdererId: canSeeEvilPair ? murdererId : null,
      accompliceId: canSeeEvilPair ? accompliceId : null,
      witnessId: canSeeWitnessIdentity ? witnessId : null,
      witnessSuspectIds: canSeeWitnessSuspects ? witnessSuspectIds : const [],
      chosenWeaponId: canSeeCrimeSolution ? chosenWeaponId : null,
      chosenClueId: canSeeCrimeSolution ? chosenClueId : null,
      accompliceSuggestedWeaponId:
          canSeeCrimeSolution ? accompliceSuggestedWeaponId : null,
      accompliceSuggestedClueId:
          canSeeCrimeSolution ? accompliceSuggestedClueId : null,
      accompliceSuggestedWitnessId:
          canSeeEvilPair ? accompliceSuggestedWitnessId : null,
      scientistSetupLocationIds:
          (isScientist || revealAll) ? scientistSetupLocationIds : const [],
      scientistSetupSceneIds:
          (isScientist || revealAll) ? scientistSetupSceneIds : const [],
      pendingScientistTileId:
          (isScientist || revealAll) ? pendingScientistTileId : null,
      boardTiles: boardTiles,
      scientistDeckIds: const [], // Baralho fechado nunca sai do servidor.
      activeEvent: filteredEvent,
      speakingOrderIds: speakingOrderIds,
      currentSpeakerIndex: currentSpeakerIndex,
      accusations: accusations,
      murdererWitnessGuessId: murdererWitnessGuessId,
      winnerTeam: winnerTeam,
      winReason: winReason,
      messages: messages,
      lastAnnouncement: lastAnnouncement,
    );
  }

  Map<String, dynamic> toJson() => {
        'roomCode': roomCode,
        'roomName': roomName,
        'hostIp': hostIp,
        'hostPort': hostPort,
        'connectionType': connectionType.name,
        'targetPlayerCount': targetPlayerCount,
        'phase': phase.name,
        'round': round,
        'maxRounds': maxRounds,
        'countdownEndsAfterRound': countdownEndsAfterRound,
        'players': players.map((p) => p.toJson()).toList(),
        'scientistId': scientistId,
        'murdererId': murdererId,
        'accompliceId': accompliceId,
        'witnessId': witnessId,
        'witnessSuspectIds': witnessSuspectIds,
        'chosenWeaponId': chosenWeaponId,
        'chosenClueId': chosenClueId,
        'accompliceSuggestedWeaponId': accompliceSuggestedWeaponId,
        'accompliceSuggestedClueId': accompliceSuggestedClueId,
        'accompliceSuggestedWitnessId': accompliceSuggestedWitnessId,
        'scientistSetupLocationIds': scientistSetupLocationIds,
        'scientistSetupSceneIds': scientistSetupSceneIds,
        'pendingScientistTileId': pendingScientistTileId,
        'boardTiles': boardTiles.map((t) => t.toJson()).toList(),
        'activeEvent': activeEvent?.toJson(),
        'speakingOrderIds': speakingOrderIds,
        'currentSpeakerIndex': currentSpeakerIndex,
        'accusations': accusations.map((a) => a.toJson()).toList(),
        'murdererWitnessGuessId': murdererWitnessGuessId,
        'winnerTeam': winnerTeam.name,
        'winReason': winReason,
        'messages': messages.map((m) => m.toJson()).toList(),
        'lastAnnouncement': lastAnnouncement,
      };

  factory GameState.fromJson(Map<String, dynamic> json) => GameState(
        roomCode: json['roomCode'] as String? ?? '----',
        roomName: json['roomName'] as String? ?? 'Investigação',
        hostIp: json['hostIp'] as String? ?? '127.0.0.1',
        hostPort: (json['hostPort'] as num?)?.toInt() ?? 4545,
        connectionType: NetworkConnectionType.values.firstWhere(
          (e) => e.name == json['connectionType'],
          orElse: () => NetworkConnectionType.wifi,
        ),
        targetPlayerCount: (json['targetPlayerCount'] as num?)?.toInt() ?? 4,
        phase: GamePhase.values.firstWhere(
          (e) => e.name == json['phase'],
          orElse: () => GamePhase.lobby,
        ),
        round: (json['round'] as num?)?.toInt() ?? 0,
        maxRounds: (json['maxRounds'] as num?)?.toInt() ?? 3,
        countdownEndsAfterRound:
            json['countdownEndsAfterRound'] as bool? ?? false,
        players: (json['players'] as List<dynamic>? ?? const [])
            .map((e) => PlayerState.fromJson(e as Map<String, dynamic>))
            .toList(),
        scientistId: json['scientistId'] as String?,
        murdererId: json['murdererId'] as String?,
        accompliceId: json['accompliceId'] as String?,
        witnessId: json['witnessId'] as String?,
        witnessSuspectIds:
            (json['witnessSuspectIds'] as List<dynamic>? ?? const [])
                .cast<String>(),
        chosenWeaponId: json['chosenWeaponId'] as String?,
        chosenClueId: json['chosenClueId'] as String?,
        accompliceSuggestedWeaponId:
            json['accompliceSuggestedWeaponId'] as String?,
        accompliceSuggestedClueId: json['accompliceSuggestedClueId'] as String?,
        accompliceSuggestedWitnessId:
            json['accompliceSuggestedWitnessId'] as String?,
        scientistSetupLocationIds:
            (json['scientistSetupLocationIds'] as List<dynamic>? ?? const [])
                .cast<String>(),
        scientistSetupSceneIds:
            (json['scientistSetupSceneIds'] as List<dynamic>? ?? const [])
                .cast<String>(),
        pendingScientistTileId: json['pendingScientistTileId'] as String?,
        boardTiles: (json['boardTiles'] as List<dynamic>? ?? const [])
            .map((e) => PlacedTile.fromJson(e as Map<String, dynamic>))
            .toList(),
        activeEvent: json['activeEvent'] != null
            ? ActiveEventState.fromJson(
                json['activeEvent'] as Map<String, dynamic>)
            : null,
        speakingOrderIds:
            (json['speakingOrderIds'] as List<dynamic>? ?? const [])
                .cast<String>(),
        currentSpeakerIndex:
            (json['currentSpeakerIndex'] as num?)?.toInt() ?? 0,
        accusations: (json['accusations'] as List<dynamic>? ?? const [])
            .map((e) => AccusationRecord.fromJson(e as Map<String, dynamic>))
            .toList(),
        murdererWitnessGuessId: json['murdererWitnessGuessId'] as String?,
        winnerTeam: WinnerTeam.values.firstWhere(
          (e) => e.name == json['winnerTeam'],
          orElse: () => WinnerTeam.none,
        ),
        winReason: json['winReason'] as String?,
        messages: (json['messages'] as List<dynamic>? ?? const [])
            .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
            .toList(),
        lastAnnouncement: json['lastAnnouncement'] as String?,
      );
}
