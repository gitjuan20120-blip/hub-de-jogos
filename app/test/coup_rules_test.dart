import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:detetive_forense/games/coup/data/coup_catalog.dart';
import 'package:detetive_forense/games/coup/engine/coup_engine.dart';
import 'package:detetive_forense/games/coup/models/coup_models.dart';
import 'package:detetive_forense/games/coup/network/coup_host_server.dart';
import 'package:flutter_test/flutter_test.dart';

CoupState _createCoupGame(
  CoupEngine engine,
  int playerCount, {
  CoupDeckMode deckMode = CoupDeckMode.allSix,
  int? forceStartIndex,
}) {
  var state = engine.createLobby(
    roomCode: 'COUP',
    roomName: 'Corte Teste',
    hostIp: '192.168.0.10',
    hostPort: 4547,
    connectionType: NetworkConnectionType.wifi,
    targetPlayerCount: playerCount,
    deckMode: deckMode,
    hostId: 'p1',
    hostName: 'Jogador 1',
  );
  for (int i = 2; i <= playerCount; i++) {
    state = engine.addPlayer(state, playerId: 'p$i', name: 'Jogador $i').state;
  }
  return engine.startGame(state, forceStartIndex: forceStartIndex).state;
}

void main() {
  group('Coup • Integridade dos Assets e Baralho da Corte', () {
    test('Todos os ícones do Hub, 6 personagens, moedas e 4 regras existem no disco', () {
      expect(File('assets/hub/icone_coup.png').existsSync(), isTrue);
      expect(File('assets/hub/icone_detetive.png').existsSync(), isTrue);
      expect(File(CoupCatalog.coinsAssetPath).existsSync(), isTrue);

      for (final ch in CoupCatalog.allCharacters) {
        expect(File(ch.assetPath).existsSync(), isTrue, reason: ch.assetPath);
      }
      for (final sheet in CoupCatalog.ruleSheets) {
        expect(File(sheet.assetPath).existsSync(), isTrue,
            reason: sheet.assetPath);
      }
    });

    test('Quantidade de cópias por personagem segue cartas oficiais (3-6, 7-8, 9-10)', () {
      expect(CoupCatalog.copiesPerCharacter(3), 3);
      expect(CoupCatalog.copiesPerCharacter(6), 3);
      expect(CoupCatalog.copiesPerCharacter(7), 4);
      expect(CoupCatalog.copiesPerCharacter(8), 4);
      expect(CoupCatalog.copiesPerCharacter(9), 5);
      expect(CoupCatalog.copiesPerCharacter(10), 5);

      final engine = CoupEngine(random: Random(1));
      final s6 = _createCoupGame(engine, 6,
          deckMode: CoupDeckMode.classicAmbassador);
      // 15 cartas - (6 * 2) = 3 cartas restantes no baralho da Corte
      expect(s6.courtDeck.length, 3);
      for (final p in s6.players) {
        expect(p.coins, 2);
        expect(p.cards.length, 2);
      }
    });
  });

  group('Coup • Regra Customizada de Golpe de Estado & 10+ Moedas', () {
    test('Golpe de Estado (7 moedas): acertar carta elimina a carta; errar só perde as 7 moedas', () {
      final engine = CoupEngine(random: Random(2));
      var s = _createCoupGame(engine, 3, forceStartIndex: 0);

      // Dá 14 moedas ao Jogador 1 (p1) e define cartas conhecidas para p2
      s = s.copyWith(
        players: s.players.map((p) {
          if (p.id == 'p1') return p.copyWith(coins: 14);
          if (p.id == 'p2') {
            return p.copyWith(cards: const [
              CoupInfluenceCard(id: 'c1', character: CoupCharacter.duque),
              CoupInfluenceCard(id: 'c2', character: CoupCharacter.condessa),
            ]);
          }
          return p;
        }).toList(),
      );

      // Regra 10+ moedas: tentar Renda deve ser bloqueado!
      final blockedIncome = engine.declareAction(
        s,
        playerId: 'p1',
        action: CoupActionType.income,
      );
      expect(blockedIncome.isOk, isFalse);

      // 1) p1 tenta Golpe de Estado em p2 chutando ERRADO (Capitão):
      // p2 NÃO perde nenhuma carta; p1 perde as 7 moedas (fica com 7); turno passa no sentido horário para p2!
      final missRes = engine.declareAction(
        s,
        playerId: 'p1',
        action: CoupActionType.coup,
        targetPlayerId: 'p2',
        guessedCharacter: CoupCharacter.capitao,
      );
      expect(missRes.isOk, isTrue);
      s = missRes.state;
      expect(s.playerById('p1')!.coins, 7);
      expect(s.playerById('p2')!.aliveInfluenceCount, 2);
      expect(s.currentTurnPlayer!.id, 'p2'); // sentido horário!

      // p2 e p3 pegam Renda -> volta no sentido horário para p1
      s = engine
          .declareAction(s, playerId: 'p2', action: CoupActionType.income)
          .state;
      expect(s.currentTurnPlayer!.id, 'p3');
      s = engine
          .declareAction(s, playerId: 'p3', action: CoupActionType.income)
          .state;
      expect(s.currentTurnPlayer!.id, 'p1');

      // 2) p1 dá Golpe de Estado em p2 ACERTANDO Duque:
      // p1 perde 7 moedas (fica com 0) e p2 perde a carta Duque!
      final hitRes = engine.declareAction(
        s,
        playerId: 'p1',
        action: CoupActionType.coup,
        targetPlayerId: 'p2',
        guessedCharacter: CoupCharacter.duque,
      );
      expect(hitRes.isOk, isTrue);
      s = hitRes.state;
      expect(s.playerById('p1')!.coins, 0);
      expect(s.playerById('p2')!.aliveInfluenceCount, 1);
      expect(
        s.playerById('p2')!.cards.firstWhere((c) => c.id == 'c1').isRevealed,
        isTrue,
      );
    });
  });

  group('Coup • Todos os 6 Personagens, Contestações, Bloqueios e Vencedor Inicia Próxima', () {
    test('Duque (Taxas + bloqueio de Ajuda Externa) e contestação de blefe', () {
      final engine = CoupEngine(random: Random(5));
      var s = _createCoupGame(engine, 3, forceStartIndex: 0);

      // Força p1 a NÃO ter Duque (blefando Taxas)
      s = s.copyWith(
        players: s.players.map((p) {
          if (p.id == 'p1') {
            return p.copyWith(cards: const [
              CoupInfluenceCard(id: 'a1', character: CoupCharacter.assassino),
              CoupInfluenceCard(id: 'a2', character: CoupCharacter.condessa),
            ]);
          }
          return p;
        }).toList(),
      );

      s = engine
          .declareAction(s, playerId: 'p1', action: CoupActionType.tax)
          .state;
      expect(s.phase, CoupPhase.awaitingActionResponse);

      // p2 contesta -> p1 estava blefando, então p1 deve perder 1 influência e não ganha 3 moedas!
      s = engine.challengeAction(s, 'p2').state;
      expect(s.phase, CoupPhase.awaitingInfluenceLoss);
      expect(s.pendingAction!.influenceLossPlayerId, 'p1');

      s = engine
          .chooseInfluenceToLose(s, playerId: 'p1', cardId: 'a1')
          .state;
      expect(s.playerById('p1')!.coins, 2); // não ganhou +3
      expect(s.playerById('p1')!.aliveInfluenceCount, 1);
      expect(s.currentTurnPlayer!.id, 'p2');
    });

    test('Capitão (Extorquir) bloqueado pelo Embaixador e Assassino bloqueado pela Condessa', () {
      final engine = CoupEngine(random: Random(9));
      var s = _createCoupGame(engine, 3, forceStartIndex: 0);

      // p1 usa Capitão contra p2
      s = engine
          .declareAction(s,
              playerId: 'p1',
              action: CoupActionType.steal,
              targetPlayerId: 'p2')
          .state;
      // p2 bloqueia com Embaixador
      s = engine
          .blockAction(s, blockerId: 'p2', character: CoupCharacter.embaixador)
          .state;
      expect(s.phase, CoupPhase.awaitingBlockResponse);

      // p1 e p3 aceitam bloqueio -> ação impedida, moedas intactas, vez de p2
      s = engine.passOnBlock(s, 'p1').state;
      s = engine.passOnBlock(s, 'p3').state;
      expect(s.playerById('p1')!.coins, 2);
      expect(s.playerById('p2')!.coins, 2);
      expect(s.currentTurnPlayer!.id, 'p2');

      // p2 com 3 moedas tenta Assassinar p3 -> p3 bloqueia com Condessa -> aceito
      s = s.copyWith(
        players: s.players
            .map((p) => p.id == 'p2' ? p.copyWith(coins: 3) : p)
            .toList(),
      );
      s = engine
          .declareAction(s,
              playerId: 'p2',
              action: CoupActionType.assassinate,
              targetPlayerId: 'p3')
          .state;
      s = engine
          .blockAction(s, blockerId: 'p3', character: CoupCharacter.condessa)
          .state;
      s = engine.passOnBlock(s, 'p1').state;
      s = engine.passOnBlock(s, 'p2').state;
      expect(s.playerById('p3')!.aliveInfluenceCount, 2);
      expect(s.playerById('p2')!.coins, 0); // gastou 3 moedas
      expect(s.currentTurnPlayer!.id, 'p3');
    });

    test('Embaixador Trocar (2 cartas) e Inquisidor Trocar (1 carta) + Investigar (forçar troca)', () {
      final engine = CoupEngine(random: Random(12));
      var s = _createCoupGame(engine, 3, forceStartIndex: 0);

      // Embaixador troca 2 cartas -> pausa em awaitingCourtDraw exigindo clique no Baralho da Corte!
      s = engine
          .declareAction(s,
              playerId: 'p1', action: CoupActionType.exchangeAmbassador)
          .state;
      s = engine.passOnAction(s, 'p2').state;
      s = engine.passOnAction(s, 'p3').state;
      expect(s.phase, CoupPhase.awaitingCourtDraw);
      expect(s.pendingAction!.drawPlayerId, 'p1');
      expect(s.pendingAction!.drawCount, 2);

      // p1 clica no Baralho da Corte para comprar as 2 cartas!
      s = engine.drawFromCourtDeck(s, 'p1').state;
      expect(s.phase, CoupPhase.awaitingExchange);
      expect(s.pendingAction!.exchangePoolCards.length, 4);
      expect(s.pendingAction!.exchangeReturnCount, 2);

      // Outros jogadores NÃO veem o pool de troca do Embaixador
      expect(s.forPlayer('p2').pendingAction!.exchangePoolCards, isEmpty);

      final toReturn = [
        s.pendingAction!.exchangePoolCards[0].id,
        s.pendingAction!.exchangePoolCards[1].id,
      ];
      s = engine
          .confirmExchangeReturn(s, playerId: 'p1', returnCardIds: toReturn)
          .state;
      expect(s.playerById('p1')!.aliveInfluenceCount, 2);
      expect(s.currentTurnPlayer!.id, 'p2');

      // Inquisidor Investigar: p2 investiga p3 e força troca -> p3 deve clicar no Baralho da Corte!
      s = engine
          .declareAction(s,
              playerId: 'p2',
              action: CoupActionType.examineInquisitor,
              targetPlayerId: 'p3')
          .state;
      s = engine.passOnAction(s, 'p1').state;
      s = engine.passOnAction(s, 'p3').state;
      expect(s.phase, CoupPhase.awaitingExamineTargetPick);

      final p3Card = s.playerById('p3')!.cards.first;
      s = engine
          .targetChooseCardToExamine(s, playerId: 'p3', cardId: p3Card.id)
          .state;
      expect(s.phase, CoupPhase.awaitingExamineDecision);
      // p2 (Inquisidor) vê a carta; p1 NÃO vê!
      expect(s.forPlayer('p2').pendingAction!.examinedCardCharacter, isNotNull);
      expect(s.forPlayer('p1').pendingAction!.examinedCardCharacter, isNull);

      s = engine
          .inquisitorDecideExamine(s, playerId: 'p2', forceSwap: true)
          .state;
      expect(s.phase, CoupPhase.awaitingCourtDraw);
      expect(s.pendingAction!.drawPlayerId, 'p3');
      expect(s.pendingAction!.drawCount, 1);

      // p3 clica no Baralho da Corte para comprar sua carta nova!
      s = engine.drawFromCourtDeck(s, 'p3').state;
      expect(s.phase, CoupPhase.awaitingAction);
      expect(s.currentTurnPlayer!.id, 'p3');
    });

    test('Vencedor da última partida começa automaticamente a próxima partida no sentido horário', () {
      final engine = CoupEngine(random: Random(99));
      var s = _createCoupGame(engine, 3, forceStartIndex: 0);

      // Deixa apenas p3 vivo com 1 carta para p2 eliminar p1 e p3 vencer? Mais direto:
      // p1 com 7 moedas elimina p2 (que só tem 1 carta Duque), e p3 já está eliminado -> p1 vence!
      s = s.copyWith(
        players: [
          s.players[0].copyWith(coins: 7),
          s.players[1].copyWith(cards: const [
            CoupInfluenceCard(
                id: 'x1', character: CoupCharacter.duque, isRevealed: false),
            CoupInfluenceCard(
                id: 'x2', character: CoupCharacter.capitao, isRevealed: true),
          ]),
          s.players[2].copyWith(cards: const [
            CoupInfluenceCard(
                id: 'y1', character: CoupCharacter.condessa, isRevealed: true),
            CoupInfluenceCard(
                id: 'y2', character: CoupCharacter.duque, isRevealed: true),
          ]),
        ],
      );

      s = engine
          .declareAction(
            s,
            playerId: 'p1',
            action: CoupActionType.coup,
            targetPlayerId: 'p2',
            guessedCharacter: CoupCharacter.duque,
          )
          .state;
      expect(s.phase, CoupPhase.gameOver);
      expect(s.winnerId, 'p1');
      expect(s.lastWinnerId, 'p1');

      // Volta ao lobby e inicia nova partida SEM forceStartIndex: p1 DEVE começar!
      final lobby = engine.resetToLobby(s);
      expect(lobby.lastWinnerId, 'p1');

      final nextGame = engine.startGame(lobby).state;
      expect(nextGame.currentTurnPlayer!.id, 'p1');
    });
  });

  group('Coup • Servidor Wi-Fi Embarcado (WebSocket + Zero Eco de Voz)', () {
    test('Conecta 3 jogadores, protege cartas ocultas e bloqueia eco WebRTC para si mesmo', () async {
      final server = CoupHostServer();
      final info = await server.start(
        roomName: 'Corte Wi-Fi',
        hostId: 'h1',
        hostName: 'Anfitrião',
        targetPlayerCount: 4,
        deckMode: CoupDeckMode.allSix,
        port: 0,
      );

      final states = <String, CoupState>{};
      final receivedSelfEcho = <String>[];
      final sockets = <String, WebSocket>{};

      Future<void> join(String id, String name) async {
        final ws = await WebSocket.connect('ws://127.0.0.1:${info.port}/ws');
        sockets[id] = ws;
        ws.listen((raw) {
          final msg = jsonDecode(raw as String) as Map<String, dynamic>;
          if (msg['type'] == 'state') {
            states[id] =
                CoupState.fromJson(msg['state'] as Map<String, dynamic>);
          } else if (msg['type'] == 'rtc_offer' && msg['from'] == id) {
            receivedSelfEcho.add(id);
          }
        });
        ws.add(jsonEncode({'type': 'join', 'playerId': id, 'name': name}));
      }

      await join('h1', 'Anfitrião');
      await join('p2', 'Maria');
      await join('p3', 'João');
      await Future<void>.delayed(const Duration(milliseconds: 220));

      expect(states['h1']?.players.length, 3);

      // Tenta enviar um rtc_offer para si mesmo -> servidor DEVE ignorar (zero retorno!)
      sockets['h1']!.add(jsonEncode({'type': 'rtc_offer', 'to': 'h1', 'sdp': 'x'}));
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(receivedSelfEcho, isEmpty);

      // Inicia partida e garante que p2 não vê as cartas fechadas de p3
      sockets['h1']!.add(jsonEncode({'type': 'start_game'}));
      await Future<void>.delayed(const Duration(milliseconds: 220));

      final p2View = states['p2']!;
      expect(p2View.phase, CoupPhase.awaitingAction);
      expect(p2View.playerById('p2')!.cards.every((c) => c.character != null),
          isTrue);
      expect(p2View.playerById('p3')!.cards.every((c) => c.character == null),
          isTrue);

      for (final ws in sockets.values) {
        await ws.close();
      }
      await server.stop();
    });

    test('Bots jogam uma partida completa de Coup até haver um vencedor', () {
      final engine = CoupEngine(random: Random(77));
      var state = engine.createLobby(
        roomCode: 'BOTS',
        roomName: 'Corte Bots',
        hostIp: '127.0.0.1',
        hostPort: 4547,
        connectionType: NetworkConnectionType.wifi,
        targetPlayerCount: 4,
        deckMode: CoupDeckMode.allSix,
        hostId: 'b1',
        hostName: 'Bot 1',
      );
      state = state.copyWith(
        players: [state.players.first.copyWith(isBot: true)],
      );
      for (int i = 2; i <= 4; i++) {
        state = engine
            .addPlayer(state, playerId: 'b$i', name: 'Bot $i', isBot: true)
            .state;
      }
      state = engine.startGame(state).state;

      int steps = 0;
      while (state.phase != CoupPhase.gameOver && steps < 400) {
        final next = engine.stepBotIfNeeded(state);
        expect(next, isNotNull,
            reason: 'Bot travou na fase ${state.phase} no passo $steps');
        state = next!;
        steps++;
      }

      expect(state.phase, CoupPhase.gameOver);
      expect(state.winnerId, isNotNull);
      expect(state.lastWinnerId, state.winnerId);
    });
  });
}
