import 'package:flutter/material.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/card_clear_delay.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../engine/coup_engine.dart';
import '../../models/coup_models.dart';
import '../../network/coup_session_controller.dart';
import '../widgets/coup_card_widget.dart';
import 'coup_lobby_screen.dart';
import 'coup_rules_screen.dart';

class CoupGameScreen extends StatefulWidget {
  final CoupSessionController controller;

  const CoupGameScreen({super.key, required this.controller});

  @override
  State<CoupGameScreen> createState() => _CoupGameScreenState();
}

class _CoupGameScreenState extends State<CoupGameScreen> {
  bool _returnedToLobby = false;
  final Set<String> _exchangeSelectedIds = {};
  final CardDrawAnimationController _drawAnim = CardDrawAnimationController();
  final CardClearHoldController<CoupCharacter> _revealedCardHold =
      CardClearHoldController<CoupCharacter>();
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _courtDeckKey = GlobalKey();
  final GlobalKey _selfHandKey = GlobalKey();
  String? _lastPendingActionKey;
  CoupCharacter? _lastClaimedChar;
  String? _lastClaimedActor;
  CoupPhase? _lastPhase;
  int _lastLogCount = 0;

  @override
  void initState() {
    super.initState();
    final s = widget.controller.state;
    _lastPhase = s?.phase;
    _lastLogCount = s?.logs.length ?? 0;
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _drawAnim.dispose();
    _revealedCardHold.dispose();
    super.dispose();
  }

  void _onClickCourtDeck(int count) {
    _drawAnim.triggerFlight(
      fromKey: _courtDeckKey,
      toKey: _selfHandKey,
      stackKey: _stackKey,
      cardBackAsset: null,
      accentColor: NoirTheme.badgeGold,
      count: count,
    );
    widget.controller.drawFromCourtDeck();
  }

  void _onChanged() {
    if (!mounted) return;
    final state = widget.controller.state;
    if (state != null && state.phase == CoupPhase.lobby && !_returnedToLobby) {
      _returnedToLobby = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => CoupLobbyScreen(controller: widget.controller),
        ),
      );
    }
    if (state?.phase != CoupPhase.awaitingExchange &&
        _exchangeSelectedIds.isNotEmpty) {
      _exchangeSelectedIds.clear();
    }
    final err = widget.controller.errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      widget.controller.clearError();
    }

    // Anima carta de personagem declarada/bloqueada e retém a última carta revelada/contestada na mesa por 2,4s!
    final prevPhase = _lastPhase;
    _lastPhase = state?.phase;
    final pa = state?.pendingAction;
    if (state != null && pa != null) {
      final claimed = pa.blockerCharacter ?? pa.type.claimedCharacter;
      final actorId = pa.blockerCharacter != null ? pa.blockerId : pa.actorId;
      final sig =
          '${pa.actorId}:${pa.type.name}:${claimed?.name ?? ""}:${pa.blockerId ?? ""}';
      if (claimed != null && sig != _lastPendingActionKey) {
        _lastPendingActionKey = sig;
        final actorName = state.playerById(actorId)?.name ?? 'Jogador';
        _lastClaimedChar = claimed;
        _lastClaimedActor = actorName;
        final isSelf = actorId == widget.controller.selfId;
        final verb = pa.blockerCharacter != null ? 'bloqueou com' : 'usou';
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _drawAnim.triggerFlight(
            fromKey: isSelf ? _selfHandKey : null,
            toKey: _courtDeckKey,
            stackKey: _stackKey,
            cardBackAsset: claimed.assetPath,
            accentColor: NoirTheme.badgeGold,
            actorLabel: '$actorName $verb ${claimed.displayName}!',
            fallbackStartFraction:
                isSelf ? const Offset(0.5, 0.55) : const Offset(0.5, 0.78),
            fallbackEndFraction: const Offset(0.75, 0.28),
          );
        });
      }
    } else {
      if (state != null &&
          _lastPendingActionKey != null &&
          _lastClaimedChar != null &&
          state.logs.length > _lastLogCount) {
        final latestMsg = state.logs.last.text;
        if (latestMsg.contains('contest') ||
            latestMsg.contains('provou') ||
            latestMsg.contains('revelou') ||
            latestMsg.contains('perdeu') ||
            state.phase == CoupPhase.gameOver) {
          _revealedCardHold.hold(
            _lastClaimedChar!,
            caption: latestMsg,
            duration: const Duration(milliseconds: 2400),
          );
        }
      }
      _lastPendingActionKey = null;
    }
    if (state != null) {
      if (prevPhase != null &&
          prevPhase != CoupPhase.gameOver &&
          state.phase == CoupPhase.gameOver &&
          !_revealedCardHold.isHolding &&
          _lastClaimedChar != null) {
        _revealedCardHold.hold(
          _lastClaimedChar!,
          caption: state.lastAnnouncement ??
              '${_lastClaimedActor ?? "Jogador"} encerrou a disputa na Corte!',
          duration: const Duration(milliseconds: 2400),
        );
      }
      _lastLogCount = state.logs.length;
    }
  }

  Future<void> _confirmLeave() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NoirTheme.surface,
        title: const Text('Sair da partida de Coup?'),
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
      listenable: Listenable.merge([widget.controller, _revealedCardHold]),
      builder: (context, _) {
        final state = widget.controller.state;
        final self = widget.controller.selfPlayer;
        if (state == null || self == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final othersClockwise = _othersInClockwiseOrder(state, self.id);

        return GameThemeScope(
          identity: GameVisualIdentity.coup,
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
                  const Text('COUP'),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: NoirTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: NoirTheme.border),
                    ),
                    child: Text(
                      'Corte: ${state.deckRemainingCount}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: NoirTheme.badgeGold,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Histórico da Corte',
                  icon: const Icon(Icons.history_rounded),
                  onPressed: () => _showLogsSheet(context, state),
                ),
                IconButton(
                  tooltip: 'Regras e Personagens',
                  icon: const Icon(Icons.menu_book_rounded),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CoupRulesScreen()),
                  ),
                ),
              ],
            ),
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.coup,
              scrimOverride: 0.38,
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
                                  identity: GameVisualIdentity.coup,
                                  tag: 'DECRETO DA CORTE REAL',
                                  text: state.lastAnnouncement!,
                                  icon: Icons.workspace_premium_rounded,
                                ),
                              ),

                          // Aviso destacado quando você precisa clicar no Baralho da Corte para comprar carta(s)
                          if (state.phase == CoupPhase.awaitingCourtDraw &&
                              state.pendingAction?.drawPlayerId == self.id)
                            DrawCardPromptBanner(
                              title:
                                  'VOCÊ PRECISA COMPRAR ${state.pendingAction!.drawCount} CARTA(S)!',
                              subtitle: _courtDrawPromptSubtitle(
                                  state.pendingAction!),
                              accentColor: NoirTheme.badgeGold,
                            ),

                          // Carta revelada/contestada retida visivelmente sobre a mesa por 2,4s antes de sumir
                          if (_revealedCardHold.isHolding &&
                              _revealedCardHold.heldValue != null) ...[
                            Center(
                              child: Column(
                                children: [
                                  CardClearHoldPill(
                                    identity: GameVisualIdentity.coup,
                                    caption: _revealedCardHold.caption ??
                                        'Carta revelada na Corte',
                                    duration: _revealedCardHold.duration,
                                    holdSeq: _revealedCardHold.holdSeq,
                                    accentColor: NoirTheme.badgeGold,
                                    onDismiss: _revealedCardHold.clearNow,
                                  ),
                                  const SizedBox(height: 8),
                                  TabletopCardShadow(
                                    glowColor: NoirTheme.badgeGold,
                                    child: SizedBox(
                                      width: 92,
                                      child: CoupCardWidget(
                                        card: CoupInfluenceCard(
                                          id: 'held_preview',
                                          character:
                                              _revealedCardHold.heldValue,
                                          isRevealed: false,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Painel interativo da fase atual + Baralho da Corte apoiado direto na mesa
                          _buildPhaseAndCourtDeckRow(context, state, self),
                          const SizedBox(height: 12),

                          // Suas cartas e moedas
                          KeyedSubtree(
                            key: _selfHandKey,
                            child: _buildSelfHandCard(context, state, self),
                          ),
                          const SizedBox(height: 14),

                          // Demais jogadores na ordem horária
                          const Row(
                            children: [
                              Icon(Icons.rotate_right_rounded,
                                  size: 15, color: NoirTheme.textSecondary),
                              SizedBox(width: 6),
                              Text(
                                'JOGADORES NA CORTE (SENTIDO HORÁRIO)',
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
                          ...othersClockwise.map(
                            (p) => _buildOpponentCard(context, state, p),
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

  List<CoupPlayer> _othersInClockwiseOrder(CoupState state, String selfId) {
    final idx = state.players.indexWhere((p) => p.id == selfId);
    if (idx < 0) return state.players;
    final list = <CoupPlayer>[];
    for (int offset = 1; offset < state.players.length; offset++) {
      list.add(state.players[(idx + offset) % state.players.length]);
    }
    return list;
  }

  Widget _buildSelfHandCard(
      BuildContext context, CoupState state, CoupPlayer self) {
    final isMyTurn = state.phase == CoupPhase.awaitingAction &&
        state.currentTurnPlayer?.id == self.id;
    return ThemedPlayerHandTray(
      identity: GameVisualIdentity.coup,
      isActiveTurn: isMyTurn,
      highlightColor: NoirTheme.badgeGold,
      roundedCard: true,
      padding: const EdgeInsets.all(14),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AnimatedMicIcon(
                  isMuted: self.isMuted,
                  audioLevel: widget.controller.voiceLevelForPlayer(self.id),
                  size: 17,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'SUAS INFLUÊNCIAS (${self.name})',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: NoirTheme.badgeGold,
                    ),
                  ),
                ),
                CoupCoinsBadge(coins: self.coins),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int cIdx = 0; cIdx < self.cards.length; cIdx++)
                  Builder(builder: (_) {
                    final card = self.cards[cIdx];
                    final ch = card.character;
                    final visibleChars = self.cards
                        .map((c) => c.character)
                        .whereType<CoupCharacter>()
                        .toList();
                    final vIdx = ch == null ? 0 : visibleChars.indexOf(ch);
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: SizedBox(
                        width: 112,
                        child: Column(
                          children: [
                            CoupCardWidget(
                              card: card,
                              onZoomTap: ch == null
                                  ? null
                                  : () => CoupZoomModal.showSwipeableCharacters(
                                        context,
                                        characters: visibleChars,
                                        initialIndex: vIdx < 0 ? 0 : vIdx,
                                      ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ch?.displayName ?? 'Oculta',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: card.isRevealed
                                    ? NoirTheme.crimsonGlow
                                    : NoirTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ],
        ),
      );
  }

  Widget _buildOpponentCard(
      BuildContext context, CoupState state, CoupPlayer player) {
    final isTurn = state.currentTurnPlayer?.id == player.id &&
        state.phase != CoupPhase.gameOver;
    return Opacity(
      opacity: player.isAlive ? 1.0 : 0.55,
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isTurn ? NoirTheme.weaponCyan : NoirTheme.border,
            width: isTurn ? 1.9 : 1.0,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AnimatedMicIcon(
                          isMuted: player.isMuted,
                          audioLevel:
                              widget.controller.voiceLevelForPlayer(player.id),
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            player.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (isTurn) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color:
                                  NoirTheme.weaponCyan.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: NoirTheme.weaponCyan),
                            ),
                            child: const Text(
                              'TURNO',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                color: NoirTheme.weaponCyan,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        CoupCoinsBadge(coins: player.coins),
                        const SizedBox(width: 8),
                        Text(
                          player.isAlive
                              ? '${player.aliveInfluenceCount} influência(s)'
                              : 'Eliminado',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: player.isAlive
                                ? NoirTheme.textSecondary
                                : NoirTheme.crimsonGlow,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: player.cards.map((card) {
                  final ch = card.character;
                  return Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: SizedBox(
                      width: 58,
                      child: CoupCardWidget(
                        card: card,
                        onZoomTap: ch == null
                            ? null
                            : () => CoupZoomModal.show(
                                  context,
                                  title: '${ch.displayName} (${player.name})',
                                  subtitle: card.isRevealed
                                      ? 'Influência perdida'
                                      : ch.abilitySummary,
                                  assetPath: ch.assetPath,
                                ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _courtDrawPromptSubtitle(CoupPendingAction pending) {
    switch (pending.drawPurpose) {
      case CoupDrawPurpose.exchangeAmbassador:
        return 'Ação do Embaixador aprovada! Clique no Baralho da Corte ao lado para comprar 2 cartas.';
      case CoupDrawPurpose.exchangeInquisitor:
        return 'Ação do Inquisidor aprovada! Clique no Baralho da Corte ao lado para comprar 1 carta.';
      case CoupDrawPurpose.inquisitorForcedSwap:
        return 'O Inquisidor forçou a troca da sua carta! Clique no Baralho da Corte ao lado para comprar 1 nova carta.';
      case CoupDrawPurpose.challengeReplacement:
        return 'Você venceu a contestação! Clique no Baralho da Corte ao lado para comprar 1 nova carta.';
      case null:
        return 'Clique no Baralho da Corte ao lado para comprar.';
    }
  }

  Widget _buildPhaseAndCourtDeckRow(
    BuildContext context,
    CoupState state,
    CoupPlayer self,
  ) {
    final pending = state.pendingAction;
    final canDrawNow = state.phase == CoupPhase.awaitingCourtDraw &&
        pending != null &&
        pending.drawPlayerId == self.id;
    final drawQty = pending?.drawCount ?? 1;

    // Baralho da Corte apoiado diretamente sobre o veludo real da mesa (sem caixa retangular)
    final deckCard = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: TabletopCardShadow(
        glowColor: canDrawNow ? NoirTheme.badgeGold : null,
        child: StackedDrawDeckWidget(
          key: _courtDeckKey,
          title: 'Baralho da Corte',
          cardCount: state.deckRemainingCount,
          accentColor: NoirTheme.badgeGold,
          canDraw: canDrawNow,
          actionLabel: 'COMPRAR +$drawQty',
          width: 82,
          aspectRatio: 0.66,
          onTap: canDrawNow ? () => _onClickCourtDeck(drawQty) : null,
        ),
      ),
    );

    final phasePanel = _buildPhasePanel(context, state, self);

    return LayoutBuilder(
      builder: (ctx, constraints) {
        if (constraints.maxWidth >= 420) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: phasePanel),
              const SizedBox(width: 10),
              SizedBox(width: 118, child: deckCard),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: SizedBox(width: 130, child: deckCard)),
            const SizedBox(height: 10),
            phasePanel,
          ],
        );
      },
    );
  }

  Widget _buildPhasePanel(
      BuildContext context, CoupState state, CoupPlayer self) {
    switch (state.phase) {
      case CoupPhase.awaitingAction:
        return _buildActionPanel(context, state, self);
      case CoupPhase.awaitingActionResponse:
        return _buildActionResponsePanel(state, self);
      case CoupPhase.awaitingBlockResponse:
        return _buildBlockResponsePanel(state, self);
      case CoupPhase.awaitingCourtDraw:
        return _buildCourtDrawPanel(state, self);
      case CoupPhase.awaitingInfluenceLoss:
        return _buildInfluenceLossPanel(state, self);
      case CoupPhase.awaitingExchange:
        return _buildExchangePanel(state, self);
      case CoupPhase.awaitingExamineTargetPick:
        return _buildExamineTargetPickPanel(state, self);
      case CoupPhase.awaitingExamineDecision:
        return _buildExamineDecisionPanel(state, self);
      case CoupPhase.gameOver:
        return _buildGameOverPanel(state);
      case CoupPhase.lobby:
        return const SizedBox.shrink();
    }
  }

  Widget _buildCourtDrawPanel(CoupState state, CoupPlayer self) {
    final pending = state.pendingAction;
    if (pending == null) return const SizedBox.shrink();
    final drawer = state.playerById(pending.drawPlayerId);
    final isMe = pending.drawPlayerId == self.id;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isMe ? NoirTheme.badgeGold : NoirTheme.border,
          width: isMe ? 1.8 : 1.1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              isMe ? Icons.style_rounded : Icons.hourglass_top_rounded,
              color: isMe ? NoirTheme.badgeGold : NoirTheme.weaponCyan,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isMe
                    ? 'Clique no Baralho da Corte ao lado para comprar ${pending.drawCount} carta(s)!'
                    : 'Aguardando ${drawer?.name ?? "..."} comprar ${pending.drawCount} carta(s) no Baralho da Corte...',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: isMe ? NoirTheme.badgeGold : NoirTheme.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionPanel(
      BuildContext context, CoupState state, CoupPlayer self) {
    final actor = state.currentTurnPlayer;
    if (actor == null || actor.id != self.id || !self.isAlive) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Icons.hourglass_top_rounded,
                  color: NoirTheme.weaponCyan),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Aguardando ${actor?.name ?? "..."} escolher a ação do turno...',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final mustCoup = self.coins >= CoupEngine.mandatoryCoupCoins;
    final canCoup = self.coins >= CoupEngine.coupCost;
    final canAssassinate = self.coins >= CoupEngine.assassinateCost;
    final activeChars = state.deckMode.activeCharacters;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.badgeGold, width: 1.6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'SUA VEZ! ESCOLHA UMA AÇÃO',
              style: TextStyle(
                color: NoirTheme.badgeGold,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
            if (mustCoup) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: NoirTheme.crimson.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: NoirTheme.crimsonGlow),
                ),
                child: const Text(
                  'Você possui 10+ moedas! É obrigatório dar um Golpe de Estado.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: NoirTheme.crimsonGlow,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _actionBtn(
                  label: 'Renda (+1)',
                  icon: Icons.monetization_on_outlined,
                  color: NoirTheme.locationGreen,
                  enabled: !mustCoup,
                  onTap: () => widget.controller
                      .declareAction(action: CoupActionType.income),
                ),
                _actionBtn(
                  label: 'Ajuda Externa (+2)',
                  icon: Icons.account_balance_outlined,
                  color: NoirTheme.locationGreen,
                  enabled: !mustCoup,
                  onTap: () => widget.controller
                      .declareAction(action: CoupActionType.foreignAid),
                ),
                _actionBtn(
                  label: 'Golpe de Estado (-7)',
                  icon: Icons.gavel_rounded,
                  color: NoirTheme.crimsonGlow,
                  enabled: canCoup,
                  onTap: () => _openCoupTargetAndGuessDialog(context, state, self),
                ),
                if (activeChars.contains(CoupCharacter.duque))
                  _actionBtn(
                    label: 'Duque • Taxas (+3)',
                    icon: Icons.diamond_outlined,
                    color: NoirTheme.causePurple,
                    enabled: !mustCoup,
                    onTap: () => widget.controller
                        .declareAction(action: CoupActionType.tax),
                  ),
                if (activeChars.contains(CoupCharacter.capitao))
                  _actionBtn(
                    label: 'Capitão • Extorquir (+2)',
                    icon: Icons.sailing_outlined,
                    color: NoirTheme.weaponCyan,
                    enabled: !mustCoup,
                    onTap: () => _openTargetPicker(
                      context,
                      state,
                      self,
                      CoupActionType.steal,
                      'Quem você deseja extorquir?',
                    ),
                  ),
                if (activeChars.contains(CoupCharacter.assassino))
                  _actionBtn(
                    label: 'Assassino • Assassinar (-3)',
                    icon: Icons.dangerous_outlined,
                    color: NoirTheme.crimson,
                    enabled: !mustCoup && canAssassinate,
                    onTap: () => _openTargetPicker(
                      context,
                      state,
                      self,
                      CoupActionType.assassinate,
                      'Quem você deseja assassinar?',
                    ),
                  ),
                if (activeChars.contains(CoupCharacter.embaixador))
                  _actionBtn(
                    label: 'Embaixador • Trocar 2',
                    icon: Icons.swap_horiz_rounded,
                    color: NoirTheme.clueAmber,
                    enabled: !mustCoup,
                    onTap: () => widget.controller.declareAction(
                      action: CoupActionType.exchangeAmbassador,
                    ),
                  ),
                if (activeChars.contains(CoupCharacter.inquisidor)) ...[
                  _actionBtn(
                    label: 'Inquisidor • Trocar 1',
                    icon: Icons.published_with_changes_rounded,
                    color: NoirTheme.badgeGold,
                    enabled: !mustCoup,
                    onTap: () => widget.controller.declareAction(
                      action: CoupActionType.exchangeInquisitor,
                    ),
                  ),
                  _actionBtn(
                    label: 'Inquisidor • Investigar',
                    icon: Icons.search_rounded,
                    color: NoirTheme.badgeGold,
                    enabled: !mustCoup,
                    onTap: () => _openTargetPicker(
                      context,
                      state,
                      self,
                      CoupActionType.examineInquisitor,
                      'Qual jogador o Inquisidor vai investigar?',
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionBtn({
    required String label,
    required IconData icon,
    required Color color,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor:
            enabled ? color.withValues(alpha: 0.22) : NoirTheme.surfaceElevated,
        foregroundColor: enabled ? Colors.white : Colors.white38,
        side: BorderSide(
          color: enabled ? color : NoirTheme.border,
          width: 1.2,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      onPressed: enabled ? onTap : null,
      icon: Icon(icon, size: 17, color: enabled ? color : Colors.white24),
      label: Text(label, style: const TextStyle(fontSize: 12.5)),
    );
  }

  /// Regra customizada do Golpe de Estado (`README_COUP.txt`):
  /// Escolhe o alvo E escolhe qual personagem acha que ele possui!
  Future<void> _openCoupTargetAndGuessDialog(
    BuildContext context,
    CoupState state,
    CoupPlayer self,
  ) async {
    final targets =
        state.alivePlayers.where((p) => p.id != self.id).toList();
    if (targets.isEmpty) return;

    String selectedTargetId = targets.first.id;
    CoupCharacter? guessedChar;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: NoirTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.all(18),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'GOLPE DE ESTADO (7 MOEDAS)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: NoirTheme.crimsonGlow,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Escolha o alvo e acerte qual carta ele possui! Se errar, você perde apenas as 7 moedas.',
                  style:
                      TextStyle(fontSize: 12.5, color: NoirTheme.textSecondary),
                ),
                const SizedBox(height: 14),
                const Text('1) Escolha o jogador alvo:',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: targets.map((p) {
                    return ChoiceChip(
                      label: Text('${p.name} (${p.aliveInfluenceCount} cartas)'),
                      selected: selectedTargetId == p.id,
                      onSelected: (_) =>
                          setModal(() => selectedTargetId = p.id),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                const Text('2) Qual personagem você acha que ele tem?',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: state.deckMode.activeCharacters.map((ch) {
                    final selected = guessedChar == ch;
                    return ChoiceChip(
                      avatar: CircleAvatar(
                        backgroundImage: AssetImage(ch.assetPath),
                      ),
                      label: Text(ch.displayName),
                      selected: selected,
                      selectedColor: NoirTheme.crimson.withValues(alpha: 0.35),
                      onSelected: (_) => setModal(() => guessedChar = ch),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: guessedChar != null
                      ? () {
                          Navigator.pop(ctx);
                          widget.controller.declareAction(
                            action: CoupActionType.coup,
                            targetPlayerId: selectedTargetId,
                            guessedCharacter: guessedChar,
                          );
                        }
                      : null,
                  icon: const Icon(Icons.gavel_rounded),
                  label: const Text('EXECUTAR GOLPE DE ESTADO (-7 MOEDAS)'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openTargetPicker(
    BuildContext context,
    CoupState state,
    CoupPlayer self,
    CoupActionType action,
    String title,
  ) async {
    final targets =
        state.alivePlayers.where((p) => p.id != self.id).toList();
    if (targets.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: NoirTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: NoirTheme.badgeGold)),
            const SizedBox(height: 12),
            ...targets.map((p) => ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(p.name,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(
                      '${p.coins} moedas • ${p.aliveInfluenceCount} influência(s)'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(ctx);
                    widget.controller.declareAction(
                      action: action,
                      targetPlayerId: p.id,
                    );
                  },
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildActionResponsePanel(CoupState state, CoupPlayer self) {
    final pending = state.pendingAction!;
    final actor = state.playerById(pending.actorId);
    final target = state.playerById(pending.targetId);
    final alreadyPassed = pending.passedPlayerIds.contains(self.id);
    final canRespond = self.isAlive && !alreadyPassed && self.id != actor?.id;

    final canBlock = canRespond &&
        pending.type.isBlockable &&
        (pending.type == CoupActionType.foreignAid ||
            self.id == pending.targetId);
    final blockers = pending.type.validBlockers(state.deckMode);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.weaponCyan, width: 1.6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'AÇÃO DECLARADA: ${actor?.name ?? "?"} → ${pending.type.label}${target != null ? " em ${target.name}" : ""}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: NoirTheme.weaponCyan,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 8),
            if (!canRespond)
              Text(
                'Aguardando resposta dos demais jogadores (${pending.passedPlayerIds.length}/${state.alivePlayers.length} aceitaram)...',
                style: const TextStyle(
                    fontSize: 12.5, color: NoirTheme.textSecondary),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: NoirTheme.locationGreen),
                    onPressed: widget.controller.passAction,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('PERMITIR'),
                  ),
                  if (pending.type.isChallengeable)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: NoirTheme.crimson),
                      onPressed: widget.controller.challengeAction,
                      icon: const Icon(Icons.warning_amber_rounded, size: 18),
                      label: Text(
                          'CONTESTAR ${pending.type.claimedCharacter!.displayName.toUpperCase()}'),
                    ),
                  if (canBlock)
                    ...blockers.map((ch) => OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                                color: NoirTheme.badgeGold, width: 1.4),
                            foregroundColor: NoirTheme.badgeGold,
                          ),
                          onPressed: () => widget.controller.blockAction(ch),
                          icon: const Icon(Icons.shield_outlined, size: 18),
                          label: Text('BLOQUEAR (${ch.displayName})'),
                        )),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlockResponsePanel(CoupState state, CoupPlayer self) {
    final pending = state.pendingAction!;
    final blocker = state.playerById(pending.blockerId);
    final alreadyPassed = pending.blockPassedPlayerIds.contains(self.id);
    final canRespond = self.isAlive && !alreadyPassed && self.id != blocker?.id;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.badgeGold, width: 1.6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'BLOQUEIO DECLARADO: ${blocker?.name ?? "?"} bloqueou com ${pending.blockerCharacter?.displayName ?? "?"}!',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: NoirTheme.badgeGold,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 8),
            if (!canRespond)
              Text(
                'Aguardando os demais jogadores aceitarem ou contestarem o bloqueio (${pending.blockPassedPlayerIds.length}/${state.alivePlayers.length})...',
                style: const TextStyle(
                    fontSize: 12.5, color: NoirTheme.textSecondary),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: NoirTheme.locationGreen),
                    onPressed: widget.controller.passBlock,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('ACEITAR BLOQUEIO'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: NoirTheme.crimson),
                    onPressed: widget.controller.challengeBlock,
                    icon: const Icon(Icons.warning_amber_rounded, size: 18),
                    label: Text(
                        'CONTESTAR ${pending.blockerCharacter?.displayName.toUpperCase() ?? ""}'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfluenceLossPanel(CoupState state, CoupPlayer self) {
    final pending = state.pendingAction!;
    final victim = state.playerById(pending.influenceLossPlayerId);
    final isMe = victim?.id == self.id;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.crimsonGlow, width: 1.8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Text(
              isMe
                  ? 'VOCÊ PERDEU 1 INFLUÊNCIA! ESCOLHA QUAL CARTA REVELAR:'
                  : '${victim?.name ?? "?"} está escolhendo qual carta de influência perder...',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: NoirTheme.crimsonGlow,
              ),
            ),
            if (isMe) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: self.cards.where((c) => !c.isRevealed).map((card) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: SizedBox(
                      width: 112,
                      child: CoupCardWidget(
                        card: card,
                        onTap: () =>
                            widget.controller.chooseInfluenceLoss(card.id),
                      ),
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

  Widget _buildExchangePanel(CoupState state, CoupPlayer self) {
    final pending = state.pendingAction!;
    final actor = state.playerById(pending.actorId);
    if (actor?.id != self.id) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(
            '${actor?.name ?? "?"} está realizando a Troca com o Baralho da Corte...',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    final requiredCount = pending.exchangeReturnCount;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.clueAmber, width: 1.6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'TROCA NA CORTE • SELECIONE $requiredCount CARTA(S) PARA DEVOLVER',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: NoirTheme.clueAmber,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: pending.exchangePoolCards.map((card) {
                final selected = _exchangeSelectedIds.contains(card.id);
                return SizedBox(
                  width: 94,
                  child: Column(
                    children: [
                      CoupCardWidget(
                        card: card,
                        isSelected: selected,
                        onTap: () {
                          setState(() {
                            if (selected) {
                              _exchangeSelectedIds.remove(card.id);
                            } else if (_exchangeSelectedIds.length <
                                requiredCount) {
                              _exchangeSelectedIds.add(card.id);
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 4),
                      Text(
                        selected
                            ? 'DEVOLVER'
                            : (card.character?.displayName ?? ''),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: selected
                              ? NoirTheme.crimsonGlow
                              : NoirTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _exchangeSelectedIds.length == requiredCount
                  ? () => widget.controller
                      .confirmExchange(_exchangeSelectedIds.toList())
                  : null,
              child: Text(
                  'CONFIRMAR DEVOLUÇÃO (${_exchangeSelectedIds.length}/$requiredCount)'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExamineTargetPickPanel(CoupState state, CoupPlayer self) {
    final pending = state.pendingAction!;
    final target = state.playerById(pending.targetId);
    final actor = state.playerById(pending.actorId);
    final isMe = target?.id == self.id;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.badgeGold, width: 1.6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Text(
              isMe
                  ? 'INQUISIDOR (${actor?.name}): ESCOLHA 1 CARTA SUA PARA MOSTRAR EM SEGREDO'
                  : '${target?.name ?? "?"} está escolhendo uma carta para mostrar ao Inquisidor (${actor?.name})...',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: NoirTheme.badgeGold,
              ),
            ),
            if (isMe) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: self.cards.where((c) => !c.isRevealed).map((card) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: SizedBox(
                      width: 112,
                      child: CoupCardWidget(
                        card: card,
                        onTap: () =>
                            widget.controller.targetPickExamineCard(card.id),
                      ),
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

  Widget _buildExamineDecisionPanel(CoupState state, CoupPlayer self) {
    final pending = state.pendingAction!;
    final actor = state.playerById(pending.actorId);
    final target = state.playerById(pending.targetId);
    final isInquisitor = actor?.id == self.id;
    final examinedChar = pending.examinedCardCharacter;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: NoirTheme.badgeGold, width: 1.6),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Text(
              isInquisitor
                  ? 'INVESTIGAÇÃO DO INQUISIDOR • CARTA DE ${target?.name.toUpperCase()}'
                  : 'O Inquisidor (${actor?.name}) está observando a carta de ${target?.name}...',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: NoirTheme.badgeGold,
              ),
            ),
            if (isInquisitor && examinedChar != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: 120,
                child: CoupCardWidget(
                  card: CoupInfluenceCard(
                    id: pending.examinedCardId ?? 'ex',
                    character: examinedChar,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${target?.name} mostrou: ${examinedChar.displayName}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () =>
                        widget.controller.inquisitorDecideExamine(false),
                    icon: const Icon(Icons.undo_rounded),
                    label: const Text('DEVOLVER (MANTER)'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () =>
                        widget.controller.inquisitorDecideExamine(true),
                    icon: const Icon(Icons.swap_horiz_rounded),
                    label: const Text('FORÇAR TROCA'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGameOverPanel(CoupState state) {
    final winner = state.playerById(state.winnerId);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: NoirTheme.badgeGold, width: 2.2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.emoji_events_rounded,
                size: 46, color: NoirTheme.badgeGold),
            const SizedBox(height: 8),
            Text(
              'VITÓRIA DE ${winner?.name.toUpperCase() ?? "?"}!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: NoirTheme.badgeGold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${winner?.name ?? "O vencedor"} conquistou a Corte e começará jogando a próxima partida!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13, color: NoirTheme.textSecondary),
            ),
            const SizedBox(height: 16),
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

  Future<void> _showLogsSheet(BuildContext context, CoupState state) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: NoirTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SizedBox(
        height: 420,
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
                      'Histórico da Corte',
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
                      child: Text(
                        entry.text,
                        style: const TextStyle(fontSize: 12.5),
                      ),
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
