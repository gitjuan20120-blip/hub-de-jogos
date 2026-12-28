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
  final Map<String, GlobalKey> _seatKeys = {};
  final Map<String, int> _lastPlayerCardCounts = {};
  final ScrollController _opponentsScrollCtrl = ScrollController();
  int _lastLogCount = 0;
  Flip7Phase? _lastPhase;

  GlobalKey _seatKeyFor(String playerId) {
    if (playerId == widget.controller.selfId) return _selfRowKey;
    return _seatKeys.putIfAbsent(playerId, () => GlobalKey());
  }

  @override
  void initState() {
    super.initState();
    final s = widget.controller.state;
    _lastLogCount = s?.logs.length ?? 0;
    _lastPhase = s?.phase;
    if (s != null) {
      for (final p in s.players) {
        _lastPlayerCardCounts[p.id] = _totalCardsOf(p);
      }
    }
    widget.controller.addListener(_onChanged);
  }

  int _totalCardsOf(Flip7Player p) =>
      p.numberCards.length +
      p.modifierCards.length +
      p.actionCards.length +
      (p.secondChanceCard != null ? 1 : 0) +
      (p.bustedCard != null ? 1 : 0);

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _opponentsScrollCtrl.dispose();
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

    // Dispara voo direcional do Baralho Flip 7 direto para o assento do jogador que comprou a carta!
    if (state != null) {
      for (final p in state.players) {
        final curCount = _totalCardsOf(p);
        final prevCount = _lastPlayerCardCounts[p.id] ?? curCount;
        _lastPlayerCardCounts[p.id] = curCount;
        if (curCount > prevCount && p.id != widget.controller.selfId) {
          final latestCard = p.bustedCard ??
              (p.numberCards.isNotEmpty
                  ? p.numberCards.last
                  : (p.modifierCards.isNotEmpty
                      ? p.modifierCards.last
                      : (p.actionCards.isNotEmpty ? p.actionCards.last : null)));
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _drawAnim.triggerFlight(
              fromKey: _deckKey,
              toKey: _seatKeyFor(p.id),
              stackKey: _stackKey,
              cardBackAsset: latestCard?.assetPath ?? Flip7Catalog.cardBackPath,
              accentColor: const Color(0xFFF5B700),
              fallbackStartFraction: const Offset(0.5, 0.45),
              fallbackEndFraction: const Offset(0.5, 0.18),
            );
          });
        }
      }
    }

    if (state != null && state.logs.length > _lastLogCount) {
      _lastLogCount = state.logs.length;
      final pending = state.activePendingAction;
      if (pending != null) {
        final ownerId = pending.ownerPlayerId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _drawAnim.triggerFlight(
            fromKey: _deckKey,
            toKey: _seatKeyFor(ownerId),
            stackKey: _stackKey,
            cardBackAsset: pending.card.assetPath,
            accentColor: const Color(0xFF38BDF8),
            fallbackStartFraction: const Offset(0.5, 0.45),
            fallbackEndFraction: ownerId == widget.controller.selfId
                ? const Offset(0.5, 0.85)
                : const Offset(0.5, 0.18),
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
              title: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('FLIP 7'),
                    const SizedBox(width: 8),
                    Container(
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
                  ],
                ),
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
              scrimOverride: 0.28,
              child: Stack(
                key: _stackKey,
                children: [
                  Column(
                    children: [
                      SharedVoiceBar(session: widget.controller),

                      // Demais jogadores sentados ao redor da mesa Art Déco (cartas direto sobre a mesa, sem caixas!)
                      _buildSeatedFlip7Opponents(context, state, others),

                      // Centro da mesa: apenas o Baralho Flip 7 chamativo no centro (sem banners de notificação!)
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 660),
                              child: _buildCenterArtDecoTable(
                                context,
                                state,
                                self,
                                mustClickDeck: mustClickDeck,
                                isMyTurn: isMyTurn,
                                isMyAction: isMyAction,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Sua bandeja Art Déco personalizada na parte inferior da mesa
                      if (state.phase != Flip7Phase.gameOver ||
                          _roundEndHold.isHolding)
                        KeyedSubtree(
                          key: _selfRowKey,
                          child: _buildSelfArtDecoTray(context, state, self),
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

  /// Jogadores sentados ao redor da mesa Art Déco (cartas direto na mesa, sem caixas!)
  Widget _buildSeatedFlip7Opponents(
    BuildContext context,
    Flip7State state,
    List<Flip7Player> others,
  ) {
    if (others.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
      child: LayoutBuilder(
        builder: (ctx, constraints) {
          final fitInArc = others.length <= 4 && constraints.maxWidth >= 540;
          if (fitInArc) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < others.length; i++)
                  Flexible(
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: 4,
                        right: 4,
                        top: _seatArcDrop(i, others.length),
                      ),
                      child: _buildOpponentSeatOnTable(ctx, state, others[i]),
                    ),
                  ),
              ],
            );
          }
          return SizedBox(
            height: 112,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(ctx).copyWith(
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
                controller: _opponentsScrollCtrl,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                itemCount: others.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) => SizedBox(
                  width: 170,
                  child: _buildOpponentSeatOnTable(ctx, state, others[i]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  double _seatArcDrop(int index, int count) {
    if (count <= 1) return 0;
    final mid = (count - 1) / 2.0;
    return ((index - mid).abs() * 9.0).clamp(0.0, 14.0);
  }

  Widget _buildOpponentSeatOnTable(
      BuildContext context, Flip7State state, Flip7Player player) {
    final isTurn = state.expectedDrawerPlayerId == player.id;
    final statusColor = _statusColor(player.status);
    final isDealer = state.dealerPlayer?.id == player.id;
    final allCards = [
      ...player.numberCards,
      if (player.bustedCard != null) player.bustedCard!,
      ...player.modifierCards,
      if (player.secondChanceCard != null) player.secondChanceCard!,
      ...player.actionCards,
    ];

    return Column(
      key: _seatKeyFor(player.id),
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: isTurn
                ? const Color(0xFF4ADE80).withValues(alpha: 0.22)
                : Colors.black.withValues(alpha: 0.50),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isTurn
                  ? const Color(0xFF4ADE80)
                  : statusColor.withValues(alpha: 0.72),
              width: isTurn ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedMicIcon(
                isMuted: player.isMuted,
                audioLevel: widget.controller.voiceLevelForPlayer(player.id),
                size: 13,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                    color: isTurn ? const Color(0xFF4ADE80) : Colors.white,
                  ),
                ),
              ),
              if (isDealer) ...[
                const SizedBox(width: 4),
                const Text(
                  '★',
                  style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFF2DD4BF),
                      fontWeight: FontWeight.w900),
                ),
              ],
              const SizedBox(width: 5),
              Text(
                '${player.totalScore}p',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFF5B700),
                ),
              ),
              if (player.status != Flip7PlayerStatus.active) ...[
                const SizedBox(width: 4),
                Text(
                  player.status.label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    color: statusColor,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (allCards.isEmpty)
          const SizedBox(height: 58)
        else
          SizedBox(
            height: 70,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < allCards.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: TabletopCardShadow(
                        child: SizedBox(
                          width: 46,
                          child: Flip7CardWidget(
                            card: allCards[i],
                            busted: player.bustedCard != null &&
                                allCards[i].id == player.bustedCard!.id,
                            onTap: () => Flip7ZoomModal.showSwipeable(
                              context,
                              cards: allCards,
                              initialIndex: i,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// Centro da mesa Art Déco: apenas o Baralho Flip 7 chamativo + botão PARAR (quando for sua vez)
  Widget _buildCenterArtDecoTable(
    BuildContext context,
    Flip7State state,
    Flip7Player self, {
    required bool mustClickDeck,
    required bool isMyTurn,
    required bool isMyAction,
  }) {
    if (state.phase == Flip7Phase.gameOver && !_roundEndHold.isHolding) {
      return _buildGameOverCard(state);
    }
    if (state.phase == Flip7Phase.roundSummary && !_roundEndHold.isHolding) {
      return _buildRoundSummaryCard(state);
    }

    final currentPts = self.computeRoundScore();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (state.phase == Flip7Phase.resolveAction && !_roundEndHold.isHolding)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildResolveActionPanel(context, state, self, isMyAction),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            TabletopCardShadow(
              glowColor: mustClickDeck ? const Color(0xFFF5B700) : null,
              child: StackedDrawDeckWidget(
                key: _deckKey,
                title: 'Baralho Flip 7',
                cardCount: state.deckCount,
                cardBackAsset: Flip7Catalog.cardBackPath,
                accentColor: const Color(0xFFF5B700),
                canDraw: mustClickDeck && !_roundEndHold.isHolding,
                actionLabel: state.phase == Flip7Phase.flipThreeDraw
                    ? 'VIRAR (${self.flipThreeRemaining})'
                    : 'VIRAR CARTA',
                width: 96,
                aspectRatio: 0.66,
                onTap: (mustClickDeck && !_roundEndHold.isHolding)
                    ? _onClickDeck
                    : null,
              ),
            ),
            if (isMyTurn && self.hasAnyTableCard && !_roundEndHold.isHolding) ...[
              const SizedBox(width: 20),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.48),
                  side: const BorderSide(color: Color(0xFFF5B700), width: 1.8),
                  foregroundColor: const Color(0xFFF5B700),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                onPressed: widget.controller.stay,
                icon: const Icon(Icons.lock_rounded, size: 18),
                label: Text(
                  'PARAR (+$currentPts pts)',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ],
        ),
        if (state.discardCount > 0) ...[
          const SizedBox(height: 6),
          TabletopFloatingLabel(
            text: 'Descarte: ${state.discardCount}',
            color: const Color(0xFFB8C9CE),
          ),
        ],
      ],
    );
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
        side: const BorderSide(color: Color(0xFF38BDF8), width: 1.8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 50,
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
                          fontSize: 13.5,
                          color: Color(0xFF38BDF8),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isMyAction
                            ? action.actionKind.shortDescription
                            : 'Aguardando ${owner?.name ?? "..."} escolher o alvo...',
                        style: const TextStyle(
                          fontSize: 11.8,
                          color: NoirTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (isMyAction) ...[
              const SizedBox(height: 10),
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

  Widget _buildSelfArtDecoTray(
    BuildContext context,
    Flip7State state,
    Flip7Player player,
  ) {
    final isTurn = state.expectedDrawerPlayerId == player.id;
    final statusColor = _statusColor(player.status);
    final roundPts = player.computeRoundScore();
    final isDealer = state.dealerPlayer?.id == player.id;

    return ThemedPlayerHandTray(
      identity: GameVisualIdentity.flip7,
      isActiveTurn: isTurn,
      highlightColor: const Color(0xFF4ADE80),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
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
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${player.name} (Você)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        color: Color(0xFFF5B700),
                      ),
                    ),
                    if (isDealer) _pill('DEALER', const Color(0xFF2DD4BF)),
                    _pill(player.status.label.toUpperCase(), statusColor),
                    Text(
                      '• +$roundPts pts (${player.numberCards.length}/7)',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB8C9CE),
                      ),
                    ),
                    if (player.hasSecondChance)
                      _pill('🛡 2ª CHANCE', const Color(0xFFFB7185)),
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
          if (player.modifierCards.isNotEmpty ||
              player.hasSecondChance ||
              player.actionCards.isNotEmpty) ...[
            const SizedBox(height: 6),
            _invisibleHorizontalStrip(
              context,
              height: 66,
              cards: [
                ...player.modifierCards,
                if (player.secondChanceCard != null) player.secondChanceCard!,
                ...player.actionCards,
              ],
              cardWidth: 46,
            ),
          ],
          const SizedBox(height: 6),
          if (player.numberCards.isEmpty && player.bustedCard == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Clique no Baralho Flip 7 no centro para virar sua carta.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFFB8C9CE),
                ),
              ),
            )
          else
            _invisibleHorizontalStrip(
              context,
              height: 108,
              cards: [
                ...player.numberCards,
                if (player.bustedCard != null) player.bustedCard!,
              ],
              bustedCardId: player.bustedCard?.id,
              cardWidth: 70,
            ),
        ],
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
