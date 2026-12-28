import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/card_clear_delay.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/flip7_catalog.dart';
import '../../models/flip7_models.dart';
import '../../network/flip7_session_controller.dart';
import '../widgets/flip7_card_widget.dart';
import 'flip7_lobby_screen.dart';
import 'flip7_rules_screen.dart';

class Flip7GameScreen extends StatefulWidget {
  final Flip7SessionController controller;

  const Flip7GameScreen({super.key, required this.controller});

  @override
  State<Flip7GameScreen> createState() => _Flip7GameScreenState();
}

class _Flip7GameScreenState extends State<Flip7GameScreen> {
  bool _returnedToLobby = false;
  final CardDrawAnimationController _drawAnim = CardDrawAnimationController();
  final CardClearHoldController<Flip7State> _roundEndHold =
      CardClearHoldController<Flip7State>();
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _deckKey = GlobalKey();
  final GlobalKey _selfRowKey = GlobalKey();
  int _lastLogCount = 0;
  Flip7Phase? _lastPhase;
  String? _lastActionBannerText;
  String? _lastActionAssetPath;
  String? _lastActionActor;

  @override
  void initState() {
    super.initState();
    _lastLogCount = widget.controller.state?.logs.length ?? 0;
    _lastPhase = widget.controller.state?.phase;
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _drawAnim.dispose();
    _roundEndHold.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    final state = widget.controller.state;
    if (state != null && state.phase == Flip7Phase.lobby && !_returnedToLobby) {
      _returnedToLobby = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => Flip7LobbyScreen(controller: widget.controller),
        ),
      );
    }
    final err = widget.controller.errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      widget.controller.clearError();
    }

    // Segura as cartas finais da rodada visíveis por 2,3s antes de exibir o resumo ou fim de jogo
    final prevPhase = _lastPhase;
    _lastPhase = state?.phase;
    if (state != null &&
        prevPhase != null &&
        prevPhase != Flip7Phase.roundSummary &&
        prevPhase != Flip7Phase.gameOver &&
        (state.phase == Flip7Phase.roundSummary ||
            state.phase == Flip7Phase.gameOver)) {
      _roundEndHold.hold(
        state,
        caption: state.lastAnnouncement ??
            'Rodada ${state.round} concluída! Conferindo cartas finais...',
        duration: const Duration(milliseconds: 2300),
      );
    }

    // Dispara animação direcional quando uma carta de Ação ou Número é virada/aplicada!
    if (state != null && state.logs.length > _lastLogCount) {
      final latestLog = state.logs.last.text;
      _lastLogCount = state.logs.length;
      final pending = state.activePendingAction;
      if (pending != null) {
        final ownerName =
            state.playerById(pending.ownerPlayerId)?.name ?? 'Jogador';
        _lastActionActor = ownerName;
        _lastActionBannerText = pending.card.displayName;
        _lastActionAssetPath = pending.card.assetPath;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _drawAnim.triggerFlight(
            fromKey: _deckKey,
            toKey: pending.ownerPlayerId == widget.controller.selfId
                ? _selfRowKey
                : null,
            stackKey: _stackKey,
            cardBackAsset: pending.card.assetPath,
            accentColor: const Color(0xFF38BDF8),
            actorLabel: '$ownerName tirou ${pending.card.displayName}!',
            fallbackEndFraction: const Offset(0.5, 0.55),
          );
        });
      } else if (latestLog.contains('Freeze') ||
          latestLog.contains('Flip Three') ||
          latestLog.contains('Second Chance') ||
          latestLog.contains('2ª Chance')) {
        _lastActionActor = latestLog.split(' ').first;
        _lastActionBannerText = latestLog;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _drawAnim.triggerFlight(
            fromKey: _deckKey,
            stackKey: _stackKey,
            cardBackAsset: _lastActionAssetPath ?? Flip7Catalog.cardBackPath,
            accentColor: const Color(0xFFF5B700),
            actorLabel: latestLog.length > 28
                ? '${latestLog.substring(0, 28)}...'
                : latestLog,
            fallbackEndFraction: const Offset(0.5, 0.62),
          );
        });
      }
    }
  }

  void _onClickDeck() {
    _drawAnim.triggerFlight(
      fromKey: _deckKey,
      toKey: _selfRowKey,
      stackKey: _stackKey,
      cardBackAsset: Flip7Catalog.cardBackPath,
      accentColor: const Color(0xFFF5B700),
      count: 1,
    );
    widget.controller.clickDeckToDraw();
  }

  Future<void> _confirmLeave() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NoirTheme.surface,
        title: const Text('Sair da partida de Flip 7?'),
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
      listenable: Listenable.merge([widget.controller, _roundEndHold]),
      builder: (context, _) {
        final state = widget.controller.state;
        final self = widget.controller.selfPlayer;
        if (state == null || self == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final mustClickDeck = state.expectedDrawerPlayerId == self.id;
        final isMyTurn = state.phase == Flip7Phase.playerTurn &&
            state.currentPlayer?.id == self.id;
        final isMyAction = state.phase == Flip7Phase.resolveAction &&
            state.activePendingAction?.ownerPlayerId == self.id;
        final others = _othersInOrder(state, self.id);

        return GameThemeScope(
          identity: GameVisualIdentity.flip7,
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
                  const Text('FLIP 7'),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5B700).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFF5B700)),
                        ),
                        child: Text(
                          'RODADA ${state.round} • META ${state.targetScore}',
                          maxLines: 1,
                          softWrap: false,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFF5B700),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Placar Geral',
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
                    MaterialPageRoute(builder: (_) => const Flip7RulesScreen()),
                  ),
                  icon: const Icon(Icons.menu_book_rounded,
                      size: 18, color: Color(0xFF2DD4BF)),
                  label: const Text(
                    'Regras',
                    style: TextStyle(
                      color: Color(0xFF2DD4BF),
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.flip7,
              scrimOverride: 0.36,
              child: Stack(
                key: _stackKey,
                children: [
                  Column(
                    children: [
                      SharedVoiceBar(session: widget.controller),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
                          children: [
                            if (state.lastAnnouncement != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: ThemedAtmosphereBox(
                                  identity: GameVisualIdentity.flip7,
                                  tag: 'SALÃO FLIP 7 • RODADA ${state.round}',
                                  text: state.lastAnnouncement!,
                                ),
                              ),

                          // Aviso pulsante quando o jogador precisa clicar no Baralho!
                          if (mustClickDeck)
                            DrawCardPromptBanner(
                              title: _drawBannerTitle(state, self),
                              subtitle: _drawBannerSubtitle(state, self),
                              accentColor:
                                  state.phase == Flip7Phase.flipThreeDraw
                                      ? const Color(0xFFF5B700)
                                      : const Color(0xFF4ADE80),
                            ),

                          // Painel da fase atual + Baralho Flip 7 empilhado sempre ao lado!
                          _buildPhaseWithSideDeck(
                            context,
                            state,
                            self,
                            mustClickDeck: mustClickDeck,
                            isMyTurn: isMyTurn,
                            isMyAction: isMyAction,
                          ),
                          const SizedBox(height: 12),

                          // Sua fileira de cartas na mesa
                          KeyedSubtree(
                            key: _selfRowKey,
                            child: _buildPlayerTableCard(
                              context,
                              state,
                              self,
                              isSelf: true,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Demais jogadores
                          const Row(
                            children: [
                              Icon(Icons.groups_rounded,
                                  size: 16, color: NoirTheme.textSecondary),
                              SizedBox(width: 6),
                              Text(
                                'DEMAIS JOGADORES NA MESA',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.7,
                                  color: NoirTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...others.map((p) => _buildPlayerTableCard(
                                context,
                                state,
                                p,
                                isSelf: false,
                              )),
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

  String _drawBannerTitle(Flip7State state, Flip7Player self) {
    if (state.phase == Flip7Phase.initialDeal) {
      return 'DISTRIBUIÇÃO INICIAL • VIRE SUA 1ª CARTA!';
    }
    if (state.phase == Flip7Phase.flipThreeDraw) {
      return 'FLIP THREE! FALTAM ${self.flipThreeRemaining} CARTA(S)!';
    }
    return 'SUA VEZ! CLIQUE NO BARALHO PARA VIRAR (HIT)!';
  }

  String _drawBannerSubtitle(Flip7State state, Flip7Player self) {
    if (state.phase == Flip7Phase.initialDeal) {
      return 'Clique no Baralho Flip 7 ao lado para comprar sua carta inicial da Rodada ${state.round}.';
    }
    if (state.phase == Flip7Phase.flipThreeDraw) {
      return 'Clique no Baralho Flip 7 ao lado para virar a próxima carta do Flip Three (uma por vez).';
    }
    return self.hasAnyTableCard
        ? 'Clique no Baralho ao lado para arriscar mais 1 carta, ou toque em PARAR (Stay) para garantir ${self.computeRoundScore()} pts.'
        : 'Você ainda não tem cartas na mesa: clique no Baralho ao lado para virar uma carta!';
  }

  Widget _buildPhaseWithSideDeck(
    BuildContext context,
    Flip7State state,
    Flip7Player self, {
    required bool mustClickDeck,
    required bool isMyTurn,
    required bool isMyAction,
  }) {
    // Baralho Flip 7 apoiado diretamente sobre a mesa Art Déco (sem caixa retangular pesada)
    final deckPanel = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TabletopCardShadow(
            glowColor: mustClickDeck ? const Color(0xFFF5B700) : null,
            child: StackedDrawDeckWidget(
              key: _deckKey,
              title: 'Baralho Flip 7',
              cardCount: state.deckCount,
              cardBackAsset: Flip7Catalog.cardBackPath,
              accentColor: const Color(0xFFF5B700),
              canDraw: mustClickDeck,
              actionLabel: state.phase == Flip7Phase.flipThreeDraw
                  ? 'VIRAR (${self.flipThreeRemaining})'
                  : 'CLIQUE P/ VIRAR',
              width: 84,
              aspectRatio: 0.66,
              onTap: mustClickDeck ? _onClickDeck : null,
            ),
          ),
          if (state.discardCount > 0) ...[
            const SizedBox(height: 6),
            TabletopFloatingLabel(
              text: 'Descarte: ${state.discardCount}',
              color: const Color(0xFFB8C9CE),
            ),
          ],
        ],
      ),
    );

    if (_roundEndHold.isHolding) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: CardClearHoldPill(
            identity: GameVisualIdentity.flip7,
            caption: _roundEndHold.caption ?? 'Conferindo cartas finais...',
            duration: _roundEndHold.duration,
            holdSeq: _roundEndHold.holdSeq,
            accentColor: const Color(0xFFF5B700),
            onDismiss: _roundEndHold.clearNow,
          ),
        ),
      );
    }

    final mainPanel = _buildPhasePanel(
      context,
      state,
      self,
      isMyTurn: isMyTurn,
      isMyAction: isMyAction,
    );

    if (state.phase == Flip7Phase.gameOver ||
        state.phase == Flip7Phase.roundSummary) {
      return mainPanel;
    }

    return LayoutBuilder(
      builder: (ctx, constraints) {
        if (constraints.maxWidth >= 430) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: mainPanel),
              const SizedBox(width: 10),
              SizedBox(width: 122, child: deckPanel),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: SizedBox(width: 132, child: deckPanel)),
            const SizedBox(height: 10),
            mainPanel,
          ],
        );
      },
    );
  }

  Widget _buildPhasePanel(
    BuildContext context,
    Flip7State state,
    Flip7Player self, {
    required bool isMyTurn,
    required bool isMyAction,
  }) {
    switch (state.phase) {
      case Flip7Phase.initialDeal:
        final who = state.playerById(state.expectedDrawerPlayerId);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'DISTRIBUIÇÃO INICIAL • RODADA ${state.round}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: Color(0xFFF5B700),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  who?.id == self.id
                      ? 'Clique no Baralho Flip 7 ao lado para virar sua carta inicial!'
                      : 'Aguardando ${who?.name ?? "..."} virar a carta inicial...',
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        );

      case Flip7Phase.flipThreeDraw:
        final target = state.playerById(state.flipThreeTargetId);
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFF5B700), width: 2.0),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'FLIP THREE EM ANDAMENTO!',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: Color(0xFFF5B700),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  target?.id == self.id
                      ? 'Você precisa virar mais ${self.flipThreeRemaining} carta(s)! Clique no Baralho ao lado uma vez por carta.'
                      : '${target?.name ?? "..."} está virando as cartas do Flip Three (faltam ${target?.flipThreeRemaining ?? 0})...',
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        );

      case Flip7Phase.resolveAction:
        return _buildResolveActionPanel(context, state, self, isMyAction);

      case Flip7Phase.playerTurn:
        if (!isMyTurn) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.hourglass_top_rounded,
                      color: Color(0xFF2DD4BF)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Vez de ${state.currentPlayer?.name ?? "..."} escolher entre Hit (virar carta) ou Stay (parar)...',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final currentPts = self.computeRoundScore();
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFF4ADE80), width: 1.8),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'SUA VEZ • ${self.numberCards.length}/7 NÚMEROS ($currentPts pts na rodada)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: Color(0xFF4ADE80),
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF18A999),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _onClickDeck,
                  icon: const Icon(Icons.style_rounded),
                  label: const Text('PEDIR CARTA (HIT) — OU CLIQUE NO BARALHO'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: self.hasAnyTableCard
                          ? const Color(0xFFF5B700)
                          : Colors.white24,
                      width: 1.5,
                    ),
                    foregroundColor: const Color(0xFFF5B700),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed:
                      self.hasAnyTableCard ? widget.controller.stay : null,
                  icon: const Icon(Icons.lock_rounded, size: 18),
                  label: Text(
                    self.hasAnyTableCard
                        ? 'PARAR (STAY) E GARANTIR +$currentPts PTS'
                        : 'PARAR (precisa de ao menos 1 carta)',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        );

      case Flip7Phase.roundSummary:
        return _buildRoundSummaryCard(state);

      case Flip7Phase.gameOver:
        return _buildGameOverCard(state);

      case Flip7Phase.lobby:
        return const SizedBox.shrink();
    }
  }

  Widget _buildResolveActionPanel(
    BuildContext context,
    Flip7State state,
    Flip7Player self,
    bool isMyAction,
  ) {
    final action = state.activePendingAction;
    if (action == null) return const SizedBox.shrink();
    final owner = state.playerById(action.ownerPlayerId);
    final eligible = widget.controller.eligibleActionTargets;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFF38BDF8), width: 2.0),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 52,
                  child: Flip7CardWidget(card: action.card, highlighted: true),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        action.actionKind.displayName.toUpperCase(),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          color: Color(0xFF38BDF8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isMyAction
                            ? action.actionKind.shortDescription
                            : 'Aguardando ${owner?.name ?? "..."} escolher o alvo...',
                        style: const TextStyle(
                          fontSize: 12,
                          color: NoirTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_lastActionActor != null &&
                _lastActionBannerText != null &&
                state.phase != Flip7Phase.roundSummary &&
                state.phase != Flip7Phase.gameOver) ...[
              const SizedBox(height: 6),
              CardPlayActorPill(
                actorName: _lastActionActor!,
                actionVerb: '•',
                cardName: _lastActionBannerText!,
                cardAssetPath: _lastActionAssetPath,
                accentColor: const Color(0xFF38BDF8),
              ),
            ],
            if (isMyAction) ...[
              const SizedBox(height: 12),
              const Text(
                'ESCOLHA O ALVO:',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFF5B700),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: eligible.map((target) {
                  final isSelfTarget = target.id == self.id;
                  return ElevatedButton.icon(
                    onPressed: () =>
                        widget.controller.resolveActionTarget(target.id),
                    icon: Icon(
                      isSelfTarget ? Icons.person : Icons.track_changes_rounded,
                      size: 16,
                    ),
                    label: Text(
                      '${target.name}${isSelfTarget ? " (Você)" : ""} (${target.computeRoundScore()} pts)',
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerTableCard(
    BuildContext context,
    Flip7State state,
    Flip7Player player, {
    required bool isSelf,
  }) {
    final isTurn = state.expectedDrawerPlayerId == player.id;
    final statusColor = _statusColor(player.status);
    final roundPts = player.computeRoundScore();
    final isDealer = state.dealerPlayer?.id == player.id;

    final cardContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
              children: [
                AnimatedMicIcon(
                  isMuted: player.isMuted,
                  audioLevel: widget.controller.voiceLevelForPlayer(player.id),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${player.name}${isSelf ? " (Você)" : ""}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: isSelf ? 14 : 13,
                            color: isSelf
                                ? const Color(0xFFF5B700)
                                : NoirTheme.textPrimary,
                          ),
                        ),
                      ),
                      if (isDealer) ...[
                        const SizedBox(width: 6),
                        _pill('DEALER', const Color(0xFF2DD4BF)),
                      ],
                      const SizedBox(width: 6),
                      _pill(player.status.label.toUpperCase(), statusColor),
                    ],
                  ),
                ),
                Text(
                  '${player.totalScore}/${state.targetScore} pts',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                    color: NoirTheme.badgeGold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  'Rodada: +$roundPts pts • ${player.numberCards.length}/7 números',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: NoirTheme.textSecondary,
                  ),
                ),
                if (player.hasSecondChance)
                  _pill('🛡 2ª CHANCE ATIVA', const Color(0xFFFB7185)),
                if (player.flipThreeRemaining > 0)
                  _pill('FLIP 3: ${player.flipThreeRemaining}',
                      const Color(0xFFF5B700)),
              ],
            ),
            if (player.modifierCards.isNotEmpty ||
                player.hasSecondChance ||
                player.actionCards.isNotEmpty) ...[
              const SizedBox(height: 8),
              _invisibleHorizontalStrip(
                context,
                height: isSelf ? 74 : 64,
                cards: [
                  ...player.modifierCards,
                  if (player.secondChanceCard != null) player.secondChanceCard!,
                  ...player.actionCards,
                ],
                cardWidth: isSelf ? 48 : 42,
              ),
            ],
            const SizedBox(height: 8),
            if (player.numberCards.isEmpty && player.bustedCard == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  'Nenhuma carta de número ainda.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: NoirTheme.textSecondary,
                  ),
                ),
              )
            else
              _invisibleHorizontalStrip(
                context,
                height: isSelf ? 114 : 90,
                cards: [
                  ...player.numberCards,
                  if (player.bustedCard != null) player.bustedCard!,
                ],
                bustedCardId: player.bustedCard?.id,
                cardWidth: isSelf ? 72 : 58,
              ),
          ],
        );

    if (isSelf) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: ThemedPlayerHandTray(
          identity: GameVisualIdentity.flip7,
          isActiveTurn: isTurn,
          highlightColor: const Color(0xFF4ADE80),
          roundedCard: true,
          padding: const EdgeInsets.all(12),
          child: cardContent,
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isTurn ? const Color(0xFF4ADE80) : const Color(0xFF8F742C),
          width: isTurn ? 2.0 : 1.1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: cardContent,
      ),
    );
  }

  Widget _invisibleHorizontalStrip(
    BuildContext context, {
    required double height,
    required List<Flip7Card> cards,
    required double cardWidth,
    String? bustedCardId,
  }) {
    return SizedBox(
      height: height,
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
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
            scrollDirection: Axis.horizontal,
            dragStartBehavior: DragStartBehavior.down,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            itemCount: cards.length,
            separatorBuilder: (_, __) => const SizedBox(width: 7),
            itemBuilder: (_, i) {
              final c = cards[i];
              return SizedBox(
                width: cardWidth,
                child: Flip7CardWidget(
                  card: c,
                  busted: bustedCardId != null && c.id == bustedCardId,
                  onTap: () => Flip7ZoomModal.showSwipeable(
                    context,
                    cards: cards,
                    initialIndex: i,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildRoundSummaryCard(Flip7State state) {
    final ranked = [...state.players]
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));
    final flip7Winner = state.playerById(state.flip7WinnerPlayerId);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFF5B700), width: 2.0),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              flip7Winner != null
                  ? 'FLIP 7 DE ${flip7Winner.name.toUpperCase()} (+15 BÔNUS)!'
                  : 'FIM DA RODADA ${state.round}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: Color(0xFFF5B700),
              ),
            ),
            const SizedBox(height: 12),
            ...ranked.map((p) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(p.name,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(
                    'Nesta rodada: +${p.lastRoundScore} pts (${p.status.label})',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  trailing: Text(
                    '${p.totalScore}/${state.targetScore}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 14.5,
                      color: NoirTheme.badgeGold,
                    ),
                  ),
                )),
            const SizedBox(height: 12),
            if (widget.controller.isHost)
              ElevatedButton.icon(
                onPressed: widget.controller.startNextRound,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text('INICIAR RODADA ${state.round + 1}'),
              )
            else
              const Text(
                'Aguardando o Anfitrião iniciar a próxima rodada...',
                textAlign: TextAlign.center,
                style: TextStyle(color: NoirTheme.textSecondary),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameOverCard(Flip7State state) {
    final ranked = [...state.players]
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));
    final winnerNames = state.winnerIds
        .map((id) => state.playerById(id)?.name ?? '?')
        .join(' e ');

    return Card(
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
            const SizedBox(height: 12),
            ...ranked.asMap().entries.map((e) {
              final pos = e.key + 1;
              final p = e.value;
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
                  '${p.totalScore} pts',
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
                'Aguardando o Anfitrião iniciar nova partida...',
                textAlign: TextAlign.center,
                style: TextStyle(color: NoirTheme.textSecondary),
              ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(Flip7PlayerStatus status) {
    switch (status) {
      case Flip7PlayerStatus.active:
        return const Color(0xFF4ADE80);
      case Flip7PlayerStatus.stayed:
        return const Color(0xFFF5B700);
      case Flip7PlayerStatus.frozen:
        return const Color(0xFF38BDF8);
      case Flip7PlayerStatus.busted:
        return NoirTheme.crimsonGlow;
    }
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.75)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }

  List<Flip7Player> _othersInOrder(Flip7State state, String selfId) {
    final idx = state.players.indexWhere((p) => p.id == selfId);
    if (idx < 0) return state.players;
    final list = <Flip7Player>[];
    for (int offset = 1; offset < state.players.length; offset++) {
      list.add(state.players[(idx + offset) % state.players.length]);
    }
    return list;
  }

  Future<void> _showScoreboardSheet(
      BuildContext context, Flip7State state) async {
    final ranked = [...state.players]
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));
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
                    'Placar Geral • Meta ${state.targetScore} pts',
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
            ...ranked.map((p) => ListTile(
                  dense: true,
                  title: Text(p.name,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(
                    p.roundScores.isEmpty
                        ? 'Rodada atual: +${p.computeRoundScore()} pts'
                        : 'Rodadas: ${p.roundScores.join(" | ")} (atual: +${p.computeRoundScore()})',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  trailing: Text(
                    '${p.totalScore} pts',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: NoirTheme.badgeGold,
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Future<void> _showLogsSheet(BuildContext context, Flip7State state) async {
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
                      'Histórico do Flip 7',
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
