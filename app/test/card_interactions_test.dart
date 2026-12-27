import 'dart:math';

import 'package:detetive_forense/core/widgets/card_draw_widgets.dart';
import 'package:detetive_forense/games/command_nature/data/cn_catalog.dart';
import 'package:detetive_forense/games/command_nature/engine/cn_engine.dart';
import 'package:detetive_forense/games/command_nature/models/cn_models.dart';
import 'package:detetive_forense/games/command_nature/network/cn_host_server.dart';
import 'package:detetive_forense/games/uno/data/uno_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Zoom Arrastável para os Lados, Botão Fechar & Confirmar Jogada', () {
    testWidgets(
        'Arrastar para o lado troca a carta ampliada, atualiza o botão de confirmação e executa a ação da carta atual',
        (tester) async {
      String? playedCard;
      final items = [
        SwipeableZoomCardItem(
          title: 'Carta Um',
          assetPath: UnoCatalog.cardBackPath,
          subtitle: 'Primeira carta da mão',
          actionLabel: 'Jogar Carta Um',
          onAction: () => playedCard = 'carta_1',
        ),
        SwipeableZoomCardItem(
          title: 'Carta Dois',
          assetPath: UnoCatalog.cardBackPath,
          subtitle: 'Segunda carta da mão',
          actionLabel: 'Jogar Carta Dois',
          onAction: () => playedCard = 'carta_2',
        ),
        SwipeableZoomCardItem(
          title: 'Carta Três',
          assetPath: UnoCatalog.cardBackPath,
          subtitle: 'Terceira carta bloqueada',
          blockedReason: 'Não pode jogar agora',
        ),
      ];

      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showSwipeableCardZoom(
                  context,
                  items: items,
                  initialIndex: 0,
                ),
                child: const Text('Abrir Zoom'),
              ),
            ),
          ),
        ),
      ));

      // Abre o modal na Carta 1
      await tester.tap(find.text('Abrir Zoom'));
      await tester.pumpAndSettle();
      expect(find.text('Carta Um'), findsOneWidget);
      expect(find.text('Carta 1 de 3 • Arraste para os lados'), findsOneWidget);
      expect(find.text('Fechar'), findsOneWidget);
      expect(find.text('Jogar Carta Um'), findsOneWidget);

      // Arrasta para a esquerda para mudar para a Carta 2!
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text('Carta Dois'), findsOneWidget);
      expect(find.text('Carta 2 de 3 • Arraste para os lados'), findsOneWidget);
      expect(find.text('Jogar Carta Dois'), findsOneWidget);

      // Arrasta novamente para a Carta 3 (sem ação, com aviso de bloqueio)
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text('Carta Três'), findsOneWidget);
      expect(find.text('Não pode jogar agora'), findsOneWidget);
      expect(find.text('Fechar'), findsOneWidget);

      // Volta para a Carta 2 usando a seta esquerda e confirma a jogada!
      await tester.tap(find.byIcon(Icons.chevron_left_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Carta Dois'), findsOneWidget);

      await tester.tap(find.text('Jogar Carta Dois'));
      await tester.pumpAndSettle();
      expect(playedCard, 'carta_2');
      expect(find.byType(SwipeableCardZoomDialog), findsNothing);

      // Reabre e fecha com o botão Fechar sem acionar jogada
      playedCard = null;
      await tester.tap(find.text('Abrir Zoom'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();
      expect(playedCard, isNull);
      expect(find.byType(SwipeableCardZoomDialog), findsNothing);
    });

    testWidgets(
        'CardDrawFlightOverlay exibe carta voando até o destino com identificação de quem utilizou',
        (tester) async {
      final ctrl = CardDrawAnimationController();
      addTearDown(ctrl.dispose);
      final stackKey = GlobalKey();
      final fromKey = GlobalKey();
      final toKey = GlobalKey();

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Stack(
            key: stackKey,
            children: [
              Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(key: fromKey, width: 60, height: 60),
              ),
              Align(
                alignment: Alignment.topCenter,
                child: SizedBox(key: toKey, width: 60, height: 60),
              ),
              CardDrawFlightOverlay(controller: ctrl),
            ],
          ),
        ),
      ));

      ctrl.triggerFlight(
        fromKey: fromKey,
        toKey: toKey,
        stackKey: stackKey,
        cardBackAsset: UnoCatalog.cardBackPath,
        actorLabel: 'João jogou +4!',
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('João jogou +4!'), findsOneWidget);

      // Ao finalizar o voo, o overlay limpa automaticamente
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('João jogou +4!'), findsNothing);
    });
  });

  group('Command of Nature • Visibilidade de Carta de Ataque no Personagem até o Fim do Turno', () {
    test('Ataque registra qual carta foi usada pelo Elemental e mantém visível até o turno seguinte', () {
      final engine = CnEngine(random: Random(12));
      var state = engine.createLobby(
        roomCode: 'ATK1',
        roomName: 'Teste Ataque Visível',
        hostIp: '127.0.0.1',
        hostPort: CnHostServer.defaultPort,
        connectionType: NetworkConnectionType.wifi,
        isFourPlayer: false,
        hostId: 'p1',
        hostName: 'Torrent',
        hostFaction: CnFaction.droplet,
      );
      state = engine
          .addPlayer(state,
              playerId: 'p2', name: 'Porella', preferredFaction: CnFaction.leaf)
          .state;
      state = engine.startGame(state, forceStartTeam: 0).state;
      state = engine.endPhase1(state, 'p1').state;

      final strike =
          CnCatalog.buildSagePack(CnFaction.droplet, 'vis').commands.first;
      // Coloca um defensor resistente (Sábio) na Fileira I para não gerar Shift e testar direto
      final f1 = state.formationForTeam(1);
      final sageUnit = f1.unitAt(const CnSlotCoord(3, 1))!;
      final basicUnit = f1.unitAt(const CnSlotCoord(1, 0))!;
      state = state.copyWith(
        formations: [
          state.formationForTeam(0),
          f1
              .withUnitAt(const CnSlotCoord(1, 0), sageUnit)
              .withUnitAt(const CnSlotCoord(3, 1), basicUnit),
        ],
        players: state.players.map((p) {
          if (p.id == 'p1') return p.copyWith(hand: [strike]);
          return p.copyWith(hand: const []);
        }).toList(),
      );

      final res = engine.playCommand(
        state,
        playerId: 'p1',
        cardId: strike.id,
        attackerSlot: const CnSlotCoord(1, 0),
        targetSlots: const [CnSlotCoord(1, 0)],
      );
      expect(res.isOk, isTrue);
      state = res.state;

      // Verifica que o personagem atacante mostra exatamente qual carta de ataque usou!
      final attacker =
          state.formationForTeam(0).unitAt(const CnSlotCoord(1, 0))!;
      expect(attacker.lastUsedCommandName, strike.name);
      expect(attacker.lastUsedCommandAssetPath, strike.assetPath);
      expect(attacker.lastUsedByPlayerName, 'Torrent');
      expect(state.turnCardPlays.length, 1);
      expect(state.turnCardPlays.first.destination, 'attack');
      expect(state.turnCardPlays.first.actorUnitName, attacker.card.name);

      // Continua visível na Fase III e Fase IV do mesmo turno!
      state = engine.endPhase2(state, 'p1').state;
      expect(
        state.formationForTeam(0).unitAt(const CnSlotCoord(1, 0))!.lastUsedCommandName,
        strike.name,
      );
      state = engine.endPhase3(state, 'p1').state;
      expect(
        state.formationForTeam(0).unitAt(const CnSlotCoord(1, 0))!.lastUsedCommandName,
        strike.name,
      );

      // Ao concluir o turno (Limpeza -> Turno 2), limpa automaticamente para o próximo turno!
      state = engine.finishCleanup(state, playerId: 'p1').state;
      expect(state.turnNumber, 2);
      expect(
        state.formationForTeam(0).unitAt(const CnSlotCoord(1, 0))!.lastUsedCommandName,
        isNull,
      );
      expect(state.turnCardPlays, isEmpty);
    });
  });
}
