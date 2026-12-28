import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/card_clear_delay.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/fishing_catalog.dart';
import '../../models/fishing_models.dart';
import '../../network/fishing_session_controller.dart';
import '../widgets/fishing_card_widget.dart';
import 'fishing_lobby_screen.dart';
import 'fishing_rules_screen.dart';

class FishingGameScreen extends StatefulWidget {
  final FishingSessionController controller;

  const FishingGameScreen({super.key, required this.controller});

  @override
  State<FishingGameScreen> createState() => _FishingGameScreenState();
}

class _FishingGameScreenState extends State<FishingGameScreen> {
  bool _returnedToLobby = false;
  final ScrollController _handScrollController = ScrollController();
  final ScrollController _opponentsScrollController = ScrollController();
  final CardDrawAnimationController _drawAnim = CardDrawAnimationController();
  final CardClearHoldController<FishingTrick> _trickClearHold =
      CardClearHoldController<FishingTrick>();
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _oceanDeckKey = GlobalKey();
  final GlobalKey _boatDeckKey = GlobalKey();
  final GlobalKey _trickTableKey = GlobalKey();
  final GlobalKey _handKey = GlobalKey();
  int _lastTrickNum = -1;
  int _lastTrickPlayCount = 0;
  int _lastCompletedTrickSeq = 0;

  @override
  void initState() {
    super.initState();
    _lastCompletedTrickSeq = widget.controller.state?.completedTrickSeq ?? 0;
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _handScrollController.dispose();
    _opponentsScrollController.dispose();
    _drawAnim.dispose();
    _trickClearHold.dispose();
    super.dispose();
  }

  void _onClickBoatDeck(int count) {
    _drawAnim.triggerFlight(
      fromKey: _boatDeckKey,
      toKey: _handKey,
      stackKey: _stackKey,
      cardBackAsset: FishingCatalog.boatAssetPath,
      accentColor: const Color(0xFF1995AD),
      count: count,
    );
    widget.controller.drawFromBoat();
  }

  void _onClickOceanDeck(int count) {
    _drawAnim.triggerFlight(
      fromKey: _oceanDeckKey,
      toKey: _handKey,
      stackKey: _stackKey,
      cardBackAsset: FishingCatalog.oceanDeckAssetPath,
      accentColor: const Color(0xFF38BDF8),
      count: count,
    );
    widget.controller.drawFromOcean();
  }

  void _onHandPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent && _handScrollController.hasClients) {
      final delta = event.scrollDelta.dy != 0
          ? event.scrollDelta.dy
          : event.scrollDelta.dx;
      final target = (_handScrollController.offset + delta).clamp(
        0.0,
        _handScrollController.position.maxScrollExtent,
      );
      _handScrollController.jumpTo(target);
    }
  }

  void _onChanged() {
    if (!mounted) return;
    final state = widget.controller.state;
    if (state != null &&
        state.phase == FishingPhase.lobby &&
        !_returnedToLobby) {
      _returnedToLobby = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => FishingLobbyScreen(controller: widget.controller),
        ),
      );
    }
    final err = widget.controller.errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      widget.controller.clearError();
    }

    // Quando uma vaza termina, mantém TODAS as cartas (inclusive a última jogada!) visíveis na mesa por 2,4s antes de limpar
    if (state != null &&
        state.completedTrickSeq > _lastCompletedTrickSeq &&
        state.lastCompletedTrick != null) {
      _lastCompletedTrickSeq = state.completedTrickSeq;
      final completed = state.lastCompletedTrick!;
      final winnerName =
          state.playerById(completed.resolvedWinnerId)?.name ?? 'Vencedor';
      final caption = state.lastCompletedTrickSummary ??
          'Vaza #${completed.trickNumber} concluída • $winnerName levou!';
      _trickClearHold.hold(
        completed,
        caption: caption,
        duration: const Duration(milliseconds: 2400),
      );
      if (completed.plays.isNotEmpty) {
        final lastPlay = completed.plays.last;
        final actorName =
            state.playerById(lastPlay.playerId)?.name ?? 'Jogador';
        final isSelf = lastPlay.playerId == widget.controller.selfId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _drawAnim.triggerFlight(
            fromKey: isSelf ? _handKey : null,
            toKey: _trickTableKey,
            stackKey: _stackKey,
            cardBackAsset: lastPlay.card.assetPath,
            accentColor: fishingSuitColor(lastPlay.card.suit),
            actorLabel: '$actorName fechou a vaza!',
            fallbackStartFraction:
                isSelf ? const Offset(0.5, 0.85) : const Offset(0.5, 0.16),
            fallbackEndFraction: const Offset(0.45, 0.45),
          );
        });
      }
    }

    // Dispara animação de carta jogada voando para o centro da vaza com o nome de quem jogou!
    final trick = state?.currentTrick;
    if (state != null && trick != null) {
      if (trick.trickNumber != _lastTrickNum) {
        _lastTrickNum = trick.trickNumber;
        _lastTrickPlayCount = 0;
      }
      if (trick.plays.length > _lastTrickPlayCount) {
        if (_trickClearHold.isHolding) {
          _trickClearHold.clearNow();
        }
        final latest = trick.plays.last;
        _lastTrickPlayCount = trick.plays.length;
        final actorName = state.playerById(latest.playerId)?.name ?? 'Jogador';
        final isSelf = latest.playerId == widget.controller.selfId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _drawAnim.triggerFlight(
            fromKey: isSelf ? _handKey : null,
            toKey: _trickTableKey,
            stackKey: _stackKey,
            cardBackAsset: latest.card.assetPath,
            accentColor: fishingSuitColor(latest.card.suit),
            actorLabel: '$actorName jogou!',
            fallbackStartFraction:
                isSelf ? const Offset(0.5, 0.85) : const Offset(0.5, 0.16),
            fallbackEndFraction: const Offset(0.45, 0.45),
          );
        });
      }
    }
  }

  Future<void> _confirmLeave() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NoirTheme.surface,
        title: const Text('Sair da partida de Fishing?'),
        content: const Text('Você sairá da sala Wi-Fi e do chat de voz.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Continuar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      await widget.controller.leaveSession();
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, _trickClearHold]),
      builder: (context, _) {
        final state = widget.controller.state;
        final self = widget.controller.selfPlayer;
        if (state == null || self == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final trick = state.currentTrick;
        final isMyTrickTurn = state.phase == FishingPhase.trickPlay &&
            state.currentTurnPlayer?.id == self.id;
        final isMyZeroChoice = state.phase == FishingPhase.waitingZeroChoice &&
            trick?.activeZeroChoicePlay?.playerId == self.id;
        final isMyCallColor = state.phase == FishingPhase.waitingCallColor &&
            trick?.activeCallColorPlayerId == self.id;
        final isMyPassCard = state.phase == FishingPhase.passCardLeft &&
            !(trick?.pendingPassChoices.containsKey(self.id) ?? true);

        final legalIds = isMyTrickTurn
            ? widget.controller.legalCardsForSelf.map((c) => c.id).toSet()
            : <String>{};

        final sortedHand = [...self.hand]..sort((a, b) {
            final s = a.suit.index.compareTo(b.suit.index);
            if (s != 0) return s;
            return (a.value ?? 99).compareTo(b.value ?? 99);
          });

        final others = _othersInOrder(state, self.id);

        return GameThemeScope(
          identity: GameVisualIdentity.fishing,
          child: PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _confirmLeave();
            },
            child: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.exit_to_app_rounded),
                onPressed: _confirmLeave,
              ),
              title: Row(
                children: [
                  const Text('FISHING'),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1995AD).withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF38BDF8)),
                    ),
                    child: Text(
                      'RODADA ${state.round}/${state.maxRounds}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF38BDF8),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Placar das Rodadas',
                  icon: const Icon(Icons.leaderboard_rounded,
                      color: NoirTheme.badgeGold),
                  onPressed: () => _showScoreboardSheet(context, state),
                ),
                IconButton(
                  tooltip: 'Histórico',
                  icon: const Icon(Icons.history_rounded),
                  onPressed: () => _showLogsSheet(context, state),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const FishingRulesScreen()),
                  ),
                  icon: const Icon(Icons.menu_book_rounded,
                      size: 18, color: Color(0xFF38BDF8)),
                  label: const Text(
                    'Regras',
                    style: TextStyle(
                      color: Color(0xFF38BDF8),
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.fishing,
              scrimOverride: 0.34,
              child: Stack(
                key: _stackKey,
                children: [
                  Column(
                    children: [
                      SharedVoiceBar(session: widget.controller),

                      // Oponentes sentados no convés (rolagem invisível mouse/toque)
                      Container(
                        height: 86,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        color: const Color(0xFF071B26).withValues(alpha: 0.72),
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context).copyWith(
                          scrollbars: false,
                          dragDevices: const {
                            PointerDeviceKind.touch,
                            PointerDeviceKind.mouse,
                            PointerDeviceKind.stylus,
                            PointerDeviceKind.invertedStylus,
                            PointerDeviceKind.trackpad,
                          },
                        ),
                        child: ListView.separated(
                          controller: _opponentsScrollController,
                          scrollDirection: Axis.horizontal,
                          dragStartBehavior: DragStartBehavior.down,
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          itemCount: others.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) =>
                              _buildOpponentChip(state, others[i]),
                        ),
                      ),
                    ),

                    // Área central: Anúncio + Oceano/Barco/Pescador + Mesa da Vaza + Escolhas
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Column(
                          children: [
                            if (state.lastAnnouncement != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: ThemedAtmosphereBox(
                                  identity: GameVisualIdentity.fishing,
                                  tag: 'DIÁRIO DE BORDO • RODADA ${state.round}/${state.maxRounds}',
                                  text: state.lastAnnouncement!,
                                ),
                              ),

                            // Aviso destacado quando o jogador precisa clicar no Barco ou no Oceano para comprar cartas
                            if (state.canPlayerDrawFromBoat(self.id))
                              DrawCardPromptBanner(
                                title:
                                    'VOCÊ PRECISA COMPRAR ${state.boatDrawNeededFor(self.id)} CARTA(S) DO SEU BARCO!',
                                subtitle:
                                    'Nova Rodada ${state.round}/${state.maxRounds}: clique no Baralho do Barco ao lado para comprar suas cartas.',
                                accentColor: const Color(0xFF4ADE80),
                              )
                            else if (state.canPlayerDrawFromOcean(self.id))
                              DrawCardPromptBanner(
                                title:
                                    'SUA VEZ DE COMPRAR ${state.oceanDrawNeededFor(self.id)} CARTA(S) DO OCEANO!',
                                subtitle:
                                    'Seu Barco esvaziou! Clique no Baralho do Oceano ao lado para completar sua mão.',
                                accentColor: const Color(0xFF38BDF8),
                              ),

                            // Faixa compacta: Seu Pescador + Seu Placar + Tabela
                            _buildDeckStatusRow(context, state, self),
                            const SizedBox(height: 10),

                            if (state.phase == FishingPhase.gameOver &&
                                !_trickClearHold.isHolding)
                              _buildGameOverCard(state)
                            else
                              _buildTableWithSideDecks(
                                context,
                                state,
                                self,
                                isMyZeroChoice: isMyZeroChoice,
                                isMyCallColor: isMyCallColor,
                              ),
                          ],
                        ),
                      ),
                    ),

                    // Sua mão na parte inferior (caixa personalizada náutica exclusiva das cartas do jogador)
                    if (state.phase != FishingPhase.gameOver)
                      ThemedPlayerHandTray(
                        key: _handKey,
                        identity: GameVisualIdentity.fishing,
                        isActiveTurn:
                            isMyTrickTurn || isMyPassCard || isMyZeroChoice,
                        highlightColor: const Color(0xFF4ADE80),
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    state.canPlayerDrawFromBoat(self.id)
                                        ? 'CLIQUE NO BARALHO DO BARCO ACIMA para comprar ${state.boatDrawNeededFor(self.id)} carta(s)!'
                                        : state.canPlayerDrawFromOcean(self.id)
                                            ? 'CLIQUE NO BARALHO DO OCEANO ACIMA para comprar ${state.oceanDrawNeededFor(self.id)} carta(s)!'
                                            : isMyPassCard
                                                ? 'BOIA DE TROCA! Toque em 1 carta da sua mão para passar à esquerda'
                                                : isMyTrickTurn
                                                    ? 'SUA VEZ! Toque em uma carta destacada (${sortedHand.length} cartas)'
                                                    : isMyZeroChoice
                                                        ? 'CARTA 0! Escolha acima 1 carta da mesa para capturar'
                                                        : 'SUA MÃO (${sortedHand.length} cartas) • Placar: ${self.score} pts',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: (isMyTrickTurn ||
                                              isMyPassCard ||
                                              isMyZeroChoice)
                                          ? const Color(0xFF4ADE80)
                                          : NoirTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              height: 156,
                              child: Listener(
                                onPointerSignal: _onHandPointerSignal,
                                child: MouseRegion(
                                  cursor: SystemMouseCursors.grab,
                                  child: ScrollConfiguration(
                                    behavior: ScrollConfiguration.of(context)
                                        .copyWith(
                                      scrollbars: false,
                                      dragDevices: const {
                                        PointerDeviceKind.touch,
                                        PointerDeviceKind.mouse,
                                        PointerDeviceKind.stylus,
                                        PointerDeviceKind.invertedStylus,
                                        PointerDeviceKind.trackpad,
                                      },
                                    ),
                                    child: ListView.separated(
                                      key: const Key(
                                          'fishing_hand_scroll_view'),
                                      controller: _handScrollController,
                                      scrollDirection: Axis.horizontal,
                                      dragStartBehavior: DragStartBehavior.down,
                                      physics: const BouncingScrollPhysics(
                                        parent: AlwaysScrollableScrollPhysics(),
                                      ),
                                      padding: const EdgeInsets.fromLTRB(
                                          2, 10, 2, 18),
                                      itemCount: sortedHand.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(width: 8),
                                      itemBuilder: (ctx, i) {
                                        final card = sortedHand[i];
                                        final canAct = isMyPassCard ||
                                            (isMyTrickTurn &&
                                                legalIds.contains(card.id));
                                        final dimmed =
                                            isMyTrickTurn && !canAct;
                                        void openHandZoom() {
                                          FishingZoomModal.showSwipeable(
                                            ctx,
                                            cards: sortedHand,
                                            initialIndex: i,
                                            actionLabelFor: (c, _) {
                                              if (isMyPassCard) {
                                                return 'Passar à Esquerda';
                                              }
                                              if (isMyTrickTurn &&
                                                  legalIds.contains(c.id)) {
                                                return 'Jogar na Vaza';
                                              }
                                              return null;
                                            },
                                            onActionFor: (c, _) {
                                              if (isMyPassCard) {
                                                return () => widget.controller
                                                    .submitPassCardLeft(c.id);
                                              }
                                              if (isMyTrickTurn &&
                                                  legalIds.contains(c.id)) {
                                                return () => widget.controller
                                                    .playCard(c.id);
                                              }
                                              return null;
                                            },
                                            blockedReasonFor: (c, _) =>
                                                isMyTrickTurn &&
                                                        !legalIds.contains(c.id)
                                                    ? 'Você precisa seguir o naipe da vaza!'
                                                    : null,
                                          );
                                        }

                                        return SizedBox(
                                          width: 84,
                                          child: FishingCardWidget(
                                            card: card,
                                            playable: canAct,
                                            dimmed: dimmed,
                                            highlighted: isMyPassCard,
                                            onTap: isMyPassCard
                                                ? () => widget.controller
                                                    .submitPassCardLeft(card.id)
                                                : (canAct
                                                    ? () => widget.controller
                                                        .playCard(card.id)
                                                    : openHandZoom),
                                            onZoomTap: openHandZoom,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                SharedDiscordVoiceOverlay(session: widget.controller),
                CardDrawFlightOverlay(controller: _drawAnim),
              ],
            ),
            ),
          ),
        ),
        );
      },
    );
  }

  Widget _buildTableWithSideDecks(
    BuildContext context,
    FishingState state,
    FishingPlayer self, {
    required bool isMyZeroChoice,
    required bool isMyCallColor,
  }) {
    final canDrawBoat = state.canPlayerDrawFromBoat(self.id);
    final canDrawOcean = state.canPlayerDrawFromOcean(self.id);
    final boatQty = state.boatDrawNeededFor(self.id);
    final oceanQty = state.oceanDrawNeededFor(self.id);
    final starBadge = state.nextOceanStarTier != null
        ? '★' * state.nextOceanStarTier!
        : null;

    // Baralhos do Oceano e do Barco apoiados diretamente sobre a mesa (sem caixa retangular em volta)
    final decksPanel = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Wrap(
        spacing: 14,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: [
          TabletopCardShadow(
            glowColor: canDrawOcean ? const Color(0xFF38BDF8) : null,
            child: StackedDrawDeckWidget(
              key: _oceanDeckKey,
              title: 'Oceano',
              cardCount: state.oceanStackCount,
              cardBackAsset: FishingCatalog.oceanDeckAssetPath,
              accentColor: const Color(0xFF38BDF8),
              canDraw: canDrawOcean,
              actionLabel: 'COMPRAR +$oceanQty',
              badgeText: starBadge,
              width: 76,
              aspectRatio: 0.65,
              onTap: canDrawOcean ? () => _onClickOceanDeck(oceanQty) : null,
            ),
          ),
          TabletopCardShadow(
            glowColor: canDrawBoat ? const Color(0xFF4ADE80) : null,
            child: StackedDrawDeckWidget(
              key: _boatDeckKey,
              title: 'Seu Barco',
              cardCount: self.stockCount,
              cardBackAsset: FishingCatalog.boatAssetPath,
              accentColor: const Color(0xFF4ADE80),
              canDraw: canDrawBoat,
              actionLabel: 'COMPRAR +$boatQty',
              width: 76,
              aspectRatio: 0.65,
              onTap: canDrawBoat ? () => _onClickBoatDeck(boatQty) : null,
            ),
          ),
        ],
      ),
    );

    final holdingCompletedTrick = _trickClearHold.heldValue;
    final mainBoard = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (holdingCompletedTrick != null)
          _buildTrickTable(
            context,
            state,
            isMyZeroChoice: false,
            overrideTrick: holdingCompletedTrick,
            isCompletedPreview: true,
          )
        else ...[
          if (isMyCallColor)
            _buildCallColorPicker()
          else if (state.phase == FishingPhase.passCardLeft)
            _buildPassCardBanner(state, self)
          else if (state.phase == FishingPhase.refillHands)
            _buildRefillStatusCard(state, self),
          if (state.phase != FishingPhase.refillHands)
            _buildTrickTable(
              context,
              state,
              isMyZeroChoice: isMyZeroChoice,
            ),
        ],
      ],
    );

    return LayoutBuilder(
      builder: (ctx, constraints) {
        if (constraints.maxWidth >= 520) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: mainBoard),
              const SizedBox(width: 10),
              SizedBox(width: 196, child: decksPanel),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            decksPanel,
            const SizedBox(height: 10),
            mainBoard,
          ],
        );
      },
    );
  }

  Widget _buildRefillStatusCard(FishingState state, FishingPlayer self) {
    final targetHand = state.handSizeForCurrentRound;
    final nextOceanId = state.nextOceanDrawerId;
    final nextOceanName = state.playerById(nextOceanId)?.name;

    return Card(
      key: _trickTableKey,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFF38BDF8), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Text(
              'COMPRA DE CARTAS • RODADA ${state.round}/${state.maxRounds}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13.5,
                color: Color(0xFF38BDF8),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              nextOceanName != null
                  ? 'Cada jogador precisa completar $targetHand cartas. Próximo no Oceano: $nextOceanName.'
                  : 'Cada jogador precisa completar $targetHand cartas clicando no seu Barco.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: NoirTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: state.players.map((p) {
                final bNeed = state.boatDrawNeededFor(p.id);
                final oNeed = state.oceanDrawNeededFor(p.id);
                final done = bNeed == 0 && oNeed == 0;
                final label = done
                    ? '${p.name}: OK'
                    : '${p.name}: ${bNeed > 0 ? "Barco +$bNeed" : ""}${bNeed > 0 && oNeed > 0 ? " • " : ""}${oNeed > 0 ? "Oceano +$oNeed" : ""}';
                return Chip(
                  avatar: Icon(
                    done ? Icons.check_circle : Icons.style_rounded,
                    size: 16,
                    color: done
                        ? NoirTheme.locationGreen
                        : const Color(0xFF38BDF8),
                  ),
                  label: Text(label, style: const TextStyle(fontSize: 11.5)),
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeckStatusRow(
    BuildContext context,
    FishingState state,
    FishingPlayer self,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        _miniStackBadge(
          asset: FishingCatalog.referenceCardAsset(state.players.length),
          label: 'Rodada ${state.round}/8',
          value: '${state.handSizeForCurrentRound} cartas',
          accent: const Color(0xFF38BDF8),
          onTap: () => FishingZoomModal.showImage(
            context,
            title: 'Tabela da Rodada (${state.players.length} Jogadores)',
            assetPath: FishingCatalog.referenceCardAsset(state.players.length),
            subtitle:
                'Rodada atual: ${state.round}/8 (${state.handSizeForCurrentRound} cartas). Oceano restante: ${state.oceanStackCount} cartas.',
          ),
        ),
        _miniStackBadge(
          asset: FishingCatalog.fisherAssetPath,
          label: 'Seu Pescador',
          value: '${self.netCount} (+${self.netCount})',
          accent: const Color(0xFF4ADE80),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: NoirTheme.badgeGold.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: NoirTheme.badgeGold.withValues(alpha: 0.75)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events_rounded,
                  size: 16, color: NoirTheme.badgeGold),
              const SizedBox(width: 5),
              Text(
                '${self.score} pts',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 12.5,
                  color: NoirTheme.badgeGold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _miniStackBadge({
    required String asset,
    required String label,
    required String value,
    required Color accent,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: NoirTheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: accent.withValues(alpha: 0.55)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.asset(asset, width: 22, height: 22, fit: BoxFit.cover),
            ),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: NoirTheme.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrickTable(
    BuildContext context,
    FishingState state, {
    required bool isMyZeroChoice,
    FishingTrick? overrideTrick,
    bool isCompletedPreview = false,
  }) {
    final trick = overrideTrick ?? state.currentTrick;
    if (trick == null) return const SizedBox.shrink();

    final effectiveLed = trick.effectiveLedColor;
    final ledUiColor = effectiveLed != null
        ? fishingSuitColor(effectiveLed)
        : const Color(0xFF38BDF8);
    final activeZero = isCompletedPreview ? null : trick.activeZeroChoicePlay;
    final selectableZeroIds = isMyZeroChoice && activeZero != null
        ? trick.remainingCards
            .where((c) => c.id != activeZero.card.id)
            .map((c) => c.id)
            .toSet()
        : <String>{};

    // Cartas da vaza apoiadas diretamente sobre a mesa oceânica (sem caixa retangular pesada)
    return Padding(
      key: _trickTableKey,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Column(
        children: [
          if (isCompletedPreview && _trickClearHold.caption != null) ...[
            CardClearHoldPill(
              identity: GameVisualIdentity.fishing,
              caption: _trickClearHold.caption!,
              duration: _trickClearHold.duration,
              holdSeq: _trickClearHold.holdSeq,
              accentColor: NoirTheme.badgeGold,
              onDismiss: _trickClearHold.clearNow,
            ),
            const SizedBox(height: 10),
          ] else
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                _tagChip(
                  'Vaza #${trick.trickNumber}',
                  const Color(0xFF38BDF8),
                ),
                if (effectiveLed != null)
                  _tagChip(
                    trick.modifiersForThisTrick.forcedColor != null
                        ? 'Cor Obrigatória: ${effectiveLed.shortColorName}'
                        : 'Naipe: ${effectiveLed.shortColorName}',
                    ledUiColor,
                  )
                else
                  _tagChip('Livre para abrir', const Color(0xFFA7CBD9)),
                if (trick.modifiersForThisTrick.lowestWins)
                  _tagChip('MENOR CARTA VENCE!', NoirTheme.badgeGold),
              ],
            ),
          if (isMyZeroChoice) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: NoirTheme.badgeGold.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: NoirTheme.badgeGold),
              ),
              child: const Text(
                'SUA CARTA 0! Toque em 1 carta destacada abaixo para levá-la ao seu Pescador:',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: NoirTheme.badgeGold,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (trick.plays.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: TabletopFloatingLabel(
                icon: Icons.sailing_rounded,
                text:
                    'Aguardando ${state.playerById(trick.leadPlayerId)?.name ?? "..."} abrir a vaza...',
                color: const Color(0xFFA7CBD9),
              ),
            )
          else
            Wrap(
              spacing: 14,
              runSpacing: 14,
              alignment: WrapAlignment.center,
              children: [
                for (int pIdx = 0; pIdx < trick.plays.length; pIdx++)
                  Builder(builder: (_) {
                    final play = trick.plays[pIdx];
                    final ownerName =
                        state.playerById(play.playerId)?.name ?? '?';
                    final isWinnerCard = isCompletedPreview &&
                        trick.resolvedWinnerId == play.playerId;
                    final stillOnTable = isCompletedPreview ||
                        state.phase == FishingPhase.trickPlay ||
                        trick.remainingCards.any((c) => c.id == play.card.id);
                    final canPickForZero =
                        selectableZeroIds.contains(play.card.id);
                    final tableCards = trick.plays.map((e) => e.card).toList();
                    void openTableZoom() {
                      FishingZoomModal.showSwipeable(
                        context,
                        cards: tableCards,
                        initialIndex: pIdx,
                        actionLabelFor: (c, _) =>
                            selectableZeroIds.contains(c.id)
                                ? 'Capturar para o Pescador'
                                : null,
                        onActionFor: (c, _) =>
                            selectableZeroIds.contains(c.id)
                                ? () =>
                                    widget.controller.chooseZeroCapture(c.id)
                                : null,
                      );
                    }

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isWinnerCard)
                          Container(
                            margin: const EdgeInsets.only(bottom: 4),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: NoirTheme.badgeGold,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              '🏆 VENCEU',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        TabletopCardShadow(
                          glowColor: isWinnerCard ? NoirTheme.badgeGold : null,
                          child: SizedBox(
                            width: 90,
                            child: FishingCardWidget(
                              card: play.card,
                              playable: canPickForZero || isWinnerCard,
                              highlighted: canPickForZero || isWinnerCard,
                              dimmed: !stillOnTable ||
                                  (isMyZeroChoice && !canPickForZero),
                              onTap: canPickForZero
                                  ? () => widget.controller
                                      .chooseZeroCapture(play.card.id)
                                  : openTableZoom,
                              onZoomTap: openTableZoom,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            stillOnTable ? ownerName : '$ownerName (pega)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: isWinnerCard || canPickForZero
                                  ? NoirTheme.badgeGold
                                  : const Color(0xFFE2F1F8),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildCallColorPicker() {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.badgeGold, width: 2.0),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            const Text(
              'BOIA DE COR • Escolha a cor obrigatória da próxima vaza:',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: NoirTheme.badgeGold,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: FishingSuitX.callableColors.map((suit) {
                final c = fishingSuitColor(suit);
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: c,
                    foregroundColor: suit == FishingSuit.cavaloMarinho ||
                            suit == FishingSuit.peixe
                        ? Colors.black
                        : Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                  ),
                  onPressed: () => widget.controller.chooseNextColor(suit),
                  child: Text(
                    suit.shortColorName.toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPassCardBanner(FishingState state, FishingPlayer self) {
    final choices = state.currentTrick?.pendingPassChoices ?? const {};
    final iPicked = choices.containsKey(self.id);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: iPicked ? NoirTheme.locationGreen : NoirTheme.badgeGold,
          width: 1.8,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              iPicked
                  ? 'Carta escolhida! Aguardando os demais jogadores passarem à esquerda...'
                  : 'BOIA 2★ • Toque em 1 carta na sua mão abaixo para passar ao jogador à esquerda!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
                color: iPicked ? NoirTheme.locationGreen : NoirTheme.badgeGold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: state.players.map((p) {
                final done = choices.containsKey(p.id);
                return Chip(
                  avatar: Icon(
                    done ? Icons.check_circle : Icons.hourglass_bottom,
                    size: 16,
                    color: done ? NoirTheme.locationGreen : Colors.white54,
                  ),
                  label: Text(p.name, style: const TextStyle(fontSize: 11.5)),
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOpponentChip(FishingState state, FishingPlayer player) {
    final isTurn = state.phase == FishingPhase.trickPlay &&
        state.currentTurnPlayer?.id == player.id;
    return Container(
      width: 162,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isTurn
            ? const Color(0xFF1995AD).withValues(alpha: 0.22)
            : NoirTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isTurn ? const Color(0xFF38BDF8) : NoirTheme.border,
          width: isTurn ? 1.8 : 1.0,
        ),
      ),
      child: Row(
        children: [
          AnimatedMicIcon(
            isMuted: player.isMuted,
            audioLevel: widget.controller.voiceLevelForPlayer(player.id),
            size: 16,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Text(
                      '${player.score}pt',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: NoirTheme.badgeGold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Mão ${player.cardCount} • Rede ${player.netCount} • Barco ${player.stockCount}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.2,
                    color: NoirTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameOverCard(FishingState state) {
    final ranked = [...state.players]
      ..sort((a, b) => b.score.compareTo(a.score));
    final winnerNames = state.winnerIds
        .map((id) => state.playerById(id)?.name ?? '?')
        .join(' e ');

    return Card(
      key: _trickTableKey,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: NoirTheme.badgeGold, width: 2.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.emoji_events_rounded,
                size: 46, color: NoirTheme.badgeGold),
            const SizedBox(height: 8),
            Text(
              state.winnerIds.length > 1
                  ? 'EMPATE NA VITÓRIA: ${winnerNames.toUpperCase()}!'
                  : 'VITÓRIA DE ${winnerNames.toUpperCase()}!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: NoirTheme.badgeGold,
              ),
            ),
            if (state.overfishingEnded)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Encerrado por Pesca Predatória (Baralho do Oceano insuficiente).',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF38BDF8)),
                ),
              ),
            const SizedBox(height: 14),
            ...ranked.asMap().entries.map((entry) {
              final pos = entry.key + 1;
              final p = entry.value;
              return ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 14,
                  backgroundColor: pos == 1
                      ? NoirTheme.badgeGold
                      : NoirTheme.surfaceElevated,
                  child: Text(
                    '$posº',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: pos == 1 ? Colors.black : Colors.white,
                    ),
                  ),
                ),
                title: Text(p.name,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(
                  p.roundScores.isEmpty
                      ? ''
                      : 'Rodadas: ${p.roundScores.join(" | ")}',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: Text(
                  '${p.score} pts',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: NoirTheme.badgeGold,
                  ),
                ),
              );
            }),
            const SizedBox(height: 14),
            if (widget.controller.isHost)
              ElevatedButton.icon(
                onPressed: widget.controller.resetToLobby,
                icon: const Icon(Icons.replay_rounded),
                label: const Text('JOGAR NOVAMENTE NA MESMA SALA'),
              )
            else
              const Text(
                'Aguardando o Anfitrião iniciar uma nova partida...',
                textAlign: TextAlign.center,
                style: TextStyle(color: NoirTheme.textSecondary),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tagChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.75)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }

  List<FishingPlayer> _othersInOrder(FishingState state, String selfId) {
    final idx = state.players.indexWhere((p) => p.id == selfId);
    if (idx < 0) return state.players;
    final list = <FishingPlayer>[];
    for (int offset = 1; offset < state.players.length; offset++) {
      list.add(state.players[(idx + offset) % state.players.length]);
    }
    return list;
  }

  Future<void> _showScoreboardSheet(
      BuildContext context, FishingState state) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: NoirTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.leaderboard_rounded,
                    color: NoirTheme.badgeGold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Placar • Rodada ${state.round}/${state.maxRounds}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Divider(color: NoirTheme.border),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 14,
                columns: [
                  const DataColumn(label: Text('Pescador')),
                  for (int r = 1; r <= state.maxRounds; r++)
                    DataColumn(label: Text('R$r')),
                  const DataColumn(label: Text('Total')),
                ],
                rows: state.players.map((p) {
                  return DataRow(cells: [
                    DataCell(Text(p.name,
                        style: const TextStyle(fontWeight: FontWeight.w800))),
                    for (int r = 0; r < state.maxRounds; r++)
                      DataCell(Text(
                        r < p.roundScores.length
                            ? '${p.roundScores[r]}'
                            : '-',
                      )),
                    DataCell(Text(
                      '${p.score}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: NoirTheme.badgeGold,
                      ),
                    )),
                  ]);
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showLogsSheet(BuildContext context, FishingState state) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: NoirTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SizedBox(
        height: 400,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
              child: Row(
                children: [
                  const Icon(Icons.history_rounded, color: NoirTheme.badgeGold),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Histórico do Fishing',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(color: NoirTheme.border, height: 1),
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(12),
                itemCount: state.logs.length,
                itemBuilder: (_, i) {
                  final entry = state.logs[state.logs.length - 1 - i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: NoirTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(entry.text,
                          style: const TextStyle(fontSize: 12.5)),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
