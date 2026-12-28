import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/card_clear_delay.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/uu_catalog.dart';
import '../../models/uu_models.dart';
import '../../network/uu_session_controller.dart';
import '../widgets/uu_card_widget.dart';
import 'uu_rules_screen.dart';

class UuGameScreen extends StatefulWidget {
  final UuSessionController controller;

  const UuGameScreen({super.key, required this.controller});

  @override
  State<UuGameScreen> createState() => _UuGameScreenState();
}

class _UuGameScreenState extends State<UuGameScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _handScrollCtrl = ScrollController();
  final CardDrawAnimationController _flightCtrl = CardDrawAnimationController();
  final CardClearHoldController<List<UuCard>> _resolvedPlayHold =
      CardClearHoldController<List<UuCard>>();
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _discardKey = GlobalKey();
  final GlobalKey _ownStableKey = GlobalKey();
  final GlobalKey _opponentsKey = GlobalKey();
  final GlobalKey _handKey = GlobalKey();
  late final AnimationController _drawAnimCtrl;
  int _lastSeenDrawSeq = 0;
  int _lastDiscardCount = 0;
  String? _lastNeighCardId;
  int _lastNeighLen = 0;
  List<UuCard> _lastNeighStackCards = const [];
  String? _lastPlayedActor;
  String? _lastPlayedVerb;
  UuCard? _lastPlayedCard;
  String? _lastChoiceId;
  final Set<String> _multiSelectedIds = {};

  @override
  void initState() {
    super.initState();
    _drawAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    final s = widget.controller.state;
    _lastSeenDrawSeq = s?.lastDrawSeq ?? 0;
    _lastDiscardCount = s?.discardPile.length ?? 0;
    widget.controller.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onStateChanged);
    _drawAnimCtrl.dispose();
    _flightCtrl.dispose();
    _resolvedPlayHold.dispose();
    _handScrollCtrl.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    final s = widget.controller.state;
    if (s != null && s.lastDrawSeq != _lastSeenDrawSeq) {
      _lastSeenDrawSeq = s.lastDrawSeq;
      _drawAnimCtrl.forward(from: 0);
    }

    // Dispara voo direcional quando uma carta entra na janela de Neigh (jogada!) ou recebe Neigh
    final ns = s?.neighStack;
    if (s != null && ns != null) {
      _lastNeighStackCards = [
        ns.pendingPlay.card,
        ...ns.neighCards.map((e) => e.card),
      ];
      if (ns.pendingPlay.card.id != _lastNeighCardId) {
        _lastNeighCardId = ns.pendingPlay.card.id;
        _lastNeighLen = ns.neighCards.length;
        final caster = s.playerById(ns.pendingPlay.playerId);
        final isSelf = ns.pendingPlay.playerId == widget.controller.selfId;
        final card = ns.pendingPlay.card;
        final targetIsSelf =
            ns.pendingPlay.targetPlayerId == widget.controller.selfId;
        final toKey = card.type == UuCardType.magic
            ? _discardKey
            : (targetIsSelf ? _ownStableKey : _opponentsKey);
        _lastPlayedActor = caster?.name ?? 'Jogador';
        _lastPlayedVerb = 'jogou';
        _lastPlayedCard = card;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _flightCtrl.triggerFlight(
            fromKey: isSelf ? _handKey : _opponentsKey,
            toKey: toKey,
            stackKey: _stackKey,
            cardBackAsset: card.assetPath,
            accentColor: uuTypeColor(card.type),
            actorLabel: '${caster?.name ?? "Jogador"} jogou ${card.name}!',
            fallbackStartFraction:
                isSelf ? const Offset(0.5, 0.85) : const Offset(0.5, 0.16),
            fallbackEndFraction: const Offset(0.5, 0.45),
          );
        });
      } else if (ns.neighCards.length > _lastNeighLen) {
        _lastNeighLen = ns.neighCards.length;
        final neighEntry = ns.neighCards.last;
        final neighCard = neighEntry.card;
        final actor = s.playerById(neighEntry.playerId);
        final isSelf = neighEntry.playerId == widget.controller.selfId;
        _lastPlayedActor = actor?.name ?? 'Jogador';
        _lastPlayedVerb = 'usou';
        _lastPlayedCard = neighCard;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _flightCtrl.triggerFlight(
            fromKey: isSelf ? _handKey : _opponentsKey,
            toKey: _discardKey,
            stackKey: _stackKey,
            cardBackAsset: neighCard.assetPath,
            accentColor: const Color(0xFFEF5350),
            actorLabel: '${actor?.name ?? "Jogador"} usou ${neighCard.name}!',
            fallbackStartFraction:
                isSelf ? const Offset(0.5, 0.85) : const Offset(0.5, 0.16),
            fallbackEndFraction: const Offset(0.5, 0.40),
          );
        });
      }
    } else {
      if (s != null &&
          _lastNeighCardId != null &&
          _lastNeighStackCards.isNotEmpty) {
        final wasCancelled = _lastNeighLen.isOdd;
        final lead = _lastNeighStackCards.first;
        _resolvedPlayHold.hold(
          List<UuCard>.from(_lastNeighStackCards),
          caption: wasCancelled
              ? 'NEIGH! ${lead.name} foi cancelada e foi ao Descarte!'
              : '${_lastPlayedActor ?? "Jogador"} resolveu ${lead.name}!',
          duration: const Duration(milliseconds: 2200),
        );
        _lastNeighStackCards = const [];
      }
      _lastNeighCardId = null;
      _lastNeighLen = 0;
    }

    // Dispara voo para a Pilha de Descarte quando cartas são descartadas/resolvidas
    if (s != null && s.discardPile.length > _lastDiscardCount) {
      final topDisc = s.discardPile.last;
      _lastDiscardCount = s.discardPile.length;
      if (_lastPlayedCard?.id != topDisc.id) {
        final actorName = s.activePlayer?.name ?? 'Jogador';
        final isSelf = s.activePlayer?.id == widget.controller.selfId;
        _lastPlayedActor = actorName;
        _lastPlayedVerb = 'descartou';
        _lastPlayedCard = topDisc;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _flightCtrl.triggerFlight(
            fromKey: isSelf ? _handKey : _opponentsKey,
            toKey: _discardKey,
            stackKey: _stackKey,
            cardBackAsset: topDisc.assetPath,
            accentColor: uuTypeColor(topDisc.type),
            actorLabel: '$actorName → Descarte',
            fallbackStartFraction:
                isSelf ? const Offset(0.5, 0.85) : const Offset(0.5, 0.16),
            fallbackEndFraction: const Offset(0.5, 0.40),
          );
        });
      }
    } else if (s != null) {
      _lastDiscardCount = s.discardPile.length;
    }

    final cid = s?.pendingChoice?.id;
    if (cid != _lastChoiceId) {
      _lastChoiceId = cid;
      _multiSelectedIds.clear();
    }
    final err = widget.controller.errorMessage;
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: NoirTheme.crimson,
        ),
      );
      widget.controller.clearError();
    }
  }

  Future<void> _confirmLeave() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NoirTheme.surface,
        title: const Text('Sair da partida?'),
        content: const Text(
            'Você será desconectado da sala Wi-Fi de Unstable Unicorns e do chat de voz.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Continuar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NoirTheme.crimson),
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

  void _showTurnReference() {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: NoirTheme.surface,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Guia Rápido do Turno',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 420),
                  child: Image.asset(UuCatalog.turnReferencePath,
                      fit: BoxFit.contain),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDiscardPile(List<UuCard> discard) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: NoirTheme.surface,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.65,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pilha de Descarte (${discard.length})',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              if (discard.isEmpty)
                const Expanded(
                  child: Center(
                    child: Text(
                      'Nenhuma carta no Descarte ainda.',
                      style: TextStyle(color: NoirTheme.textSecondary),
                    ),
                  ),
                )
              else
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 130,
                      childAspectRatio: 0.68,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: discard.length,
                    itemBuilder: (_, i) {
                      final ordered = discard.reversed.toList();
                      final card = ordered[i];
                      return UuCardWidget(
                        card: card,
                        onTap: () => showUuSwipeableCardZoom(
                          ctx,
                          cards: ordered,
                          initialIndex: i,
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogSheet(List<String> log) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: NoirTheme.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Histórico da Partida',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
              ),
            ),
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: log.length,
                itemBuilder: (_, i) {
                  final entry = log[log.length - 1 - i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• $entry',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: NoirTheme.textSecondary,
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

  Future<void> _onHandCardTap(
    UuState state,
    List<UuCard> hand,
    int initialIndex,
  ) async {
    final canAct = widget.controller.isMyActionPhase;
    showUuSwipeableCardZoom(
      context,
      cards: hand,
      initialIndex: initialIndex,
      actionLabelFor: (card, _) {
        if (!canAct) return null;
        if (card.type == UuCardType.downgrade) return 'ESCOLHER ALVO';
        final blocked = widget.controller.validatePlayCardForSelf(
          card.id,
          targetPlayerId: widget.controller.selfId,
        );
        return blocked == null ? 'JOGAR CARTA' : null;
      },
      onActionFor: (card, _) {
        if (!canAct) return null;
        if (card.type == UuCardType.downgrade) {
          return () => _pickDowngradeTarget(state, card);
        }
        final blocked = widget.controller.validatePlayCardForSelf(
          card.id,
          targetPlayerId: widget.controller.selfId,
        );
        if (blocked != null) return null;
        return () => widget.controller
            .playCard(card.id, targetPlayerId: widget.controller.selfId);
      },
      blockedReasonFor: (card, _) {
        if (!canAct || card.type == UuCardType.downgrade) return null;
        return widget.controller.validatePlayCardForSelf(
          card.id,
          targetPlayerId: widget.controller.selfId,
        );
      },
    );
  }

  Future<void> _pickDowngradeTarget(UuState state, UuCard card) async {
    final targetId = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NoirTheme.surface,
        title: Text('Jogar ${card.name} em quem?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: state.players.map((p) {
            final isMe = p.id == widget.controller.selfId;
            return ListTile(
              leading: Icon(
                isMe ? Icons.person : Icons.auto_awesome,
                color: isMe ? NoirTheme.textSecondary : uuGold,
              ),
              title: Text('${p.name}${isMe ? " (Você)" : ""}'),
              subtitle: Text(
                '${p.unicornScore}/${state.targetUnicornsToWin} Unicórnios • ${p.downgrades.length} Downgrades',
                style: const TextStyle(fontSize: 12),
              ),
              onTap: () => Navigator.pop(ctx, p.id),
            );
          }).toList(),
        ),
      ),
    );
    if (targetId != null && mounted) {
      widget.controller.playCard(card.id, targetPlayerId: targetId);
    }
  }

  String _phaseLabel(UuPhase phase) {
    switch (phase) {
      case UuPhase.lobby:
        return 'LOBBY';
      case UuPhase.beginningOfTurn:
        return '1 • INÍCIO';
      case UuPhase.drawPhase:
        return '2 • COMPRA';
      case UuPhase.actionPhase:
        return '3 • AÇÃO';
      case UuPhase.neighWindow:
        return 'NEIGH!';
      case UuPhase.waitingChoice:
        return 'ESCOLHA';
      case UuPhase.endOfTurn:
        return '4 • FIM';
      case UuPhase.gameOver:
        return 'FIM DE JOGO';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, _resolvedPlayHold]),
      builder: (context, _) {
        final state = widget.controller.state;
        final me = widget.controller.selfPlayer;
        if (state == null || me == null) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final opponents =
            state.players.where((p) => p.id != me.id).toList();
        final mustDrawNow = widget.controller.isMyDrawPhase;
        final canDrawAsAction = widget.controller.isMyActionPhase;

        return GameThemeScope(
          identity: GameVisualIdentity.unstableUnicorns,
          child: PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _confirmLeave();
            },
            child: Scaffold(
            appBar: AppBar(
              titleSpacing: 6,
              leading: IconButton(
                icon: const Icon(Icons.exit_to_app_rounded),
                onPressed: _confirmLeave,
              ),
              title: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: uuAccent.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: uuAccent),
                    ),
                    child: Text(
                      _phaseLabel(state.phase),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: uuAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Meta: ${state.targetUnicornsToWin} 🦄 • Turno ${state.turnNumber}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Guia do Turno',
                  icon: const Icon(Icons.help_outline_rounded, size: 20),
                  onPressed: _showTurnReference,
                ),
                IconButton(
                  tooltip: 'Histórico',
                  icon: const Icon(Icons.receipt_long_rounded, size: 20),
                  onPressed: () => _showLogSheet(state.log),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const UuRulesScreen()),
                  ),
                  child: const Text(
                    'Regras',
                    style:
                        TextStyle(color: uuGold, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.unstableUnicorns,
              scrimOverride: 0.36,
              child: Stack(
              key: _stackKey,
              children: [
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
                      child: SharedVoiceBar(session: widget.controller),
                    ),

                    // Banner de orientação clara (especialmente para compra no baralho!)
                    _buildPromptBanner(state, mustDrawNow, canDrawAsAction),

                    // Estábulos dos oponentes
                    SizedBox(
                      key: _opponentsKey,
                      height: 126,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        itemCount: opponents.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => _buildOpponentStableCard(
                          state,
                          opponents[i],
                          isActive: state.activePlayer?.id == opponents[i].id,
                        ),
                      ),
                    ),

                    // Centro da Mesa: Baralhos (Principal, Descarte, Berçário) + Overlays
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Baralhos (Principal, Descarte, Berçário) apoiados diretamente sobre o prado encantado (sem caixa pesada)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 8),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  TabletopCardShadow(
                                    glowColor: mustDrawNow ? uuGold : null,
                                    child: UuDeckPileWidget(
                                      key: const Key('uu_draw_deck_pile'),
                                      label: mustDrawNow
                                          ? 'COMPRAR!'
                                          : (canDrawAsAction
                                              ? 'Comprar (Ação)'
                                              : 'Baralho'),
                                      count: state.effectiveDrawDeckCount,
                                      highlightDraw: mustDrawNow,
                                      onTap: (mustDrawNow || canDrawAsAction)
                                          ? widget.controller.drawCard
                                          : null,
                                    ),
                                  ),
                                  TabletopCardShadow(
                                    child: UuDeckPileWidget(
                                      key: _discardKey,
                                      label: 'Descarte',
                                      count: state.discardPile.length,
                                      assetPath: state.discardPile.isNotEmpty
                                          ? state.discardPile.last.assetPath
                                          : UuCatalog.cardBackPath,
                                      onTap: () =>
                                          _showDiscardPile(state.discardPile),
                                    ),
                                  ),
                                  TabletopCardShadow(
                                    child: UuDeckPileWidget(
                                      label: 'Berçário',
                                      count: state.nurseryDeck.length,
                                      assetPath: state.nurseryDeck.isNotEmpty
                                          ? state.nurseryDeck.first.assetPath
                                          : UuCatalog.cardBackPath,
                                      onTap: state.nurseryDeck.isNotEmpty
                                          ? () => showUuSwipeableCardZoom(
                                              context,
                                              cards: state.nurseryDeck)
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Delay de 2,2s para visualizar a pilha de cartas resolvida/cancelada antes de desaparecer
                            if (_resolvedPlayHold.isHolding &&
                                _resolvedPlayHold.heldValue != null &&
                                state.phase != UuPhase.neighWindow) ...[
                              Center(
                                child: Column(
                                  children: [
                                    CardClearHoldPill(
                                      identity:
                                          GameVisualIdentity.unstableUnicorns,
                                      caption: _resolvedPlayHold.caption ??
                                          'Jogada resolvida',
                                      duration: _resolvedPlayHold.duration,
                                      holdSeq: _resolvedPlayHold.holdSeq,
                                      accentColor: uuGold,
                                      onDismiss: _resolvedPlayHold.clearNow,
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 8,
                                      alignment: WrapAlignment.center,
                                      children: _resolvedPlayHold.heldValue!
                                          .map((c) => TabletopCardShadow(
                                                child: UuCardWidget(
                                                  card: c,
                                                  width: 66,
                                                  height: 92,
                                                  onTap: () => showUuCardZoom(
                                                      context, c),
                                                ),
                                              ))
                                          .toList(),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],

                            if (_lastPlayedCard != null &&
                                _lastPlayedActor != null) ...[
                              const SizedBox(height: 6),
                              Center(
                                child: CardPlayActorPill(
                                  actorName: _lastPlayedActor!,
                                  actionVerb: _lastPlayedVerb ?? 'usou',
                                  cardName: _lastPlayedCard!.name,
                                  cardAssetPath: _lastPlayedCard!.assetPath,
                                  accentColor:
                                      uuTypeColor(_lastPlayedCard!.type),
                                  onTap: () => showUuCardZoom(
                                      context, _lastPlayedCard!),
                                ),
                              ),
                            ],

                            // Janela de Neigh (Pilha LIFO)
                            if (state.phase == UuPhase.neighWindow &&
                                state.neighStack != null) ...[
                              const SizedBox(height: 8),
                              _buildNeighPanel(state, state.neighStack!),
                            ],

                            // Escolha pendente do jogador
                            if (state.phase == UuPhase.waitingChoice &&
                                state.pendingChoice != null) ...[
                              const SizedBox(height: 8),
                              _buildPendingChoicePanel(
                                  state, state.pendingChoice!),
                            ],

                            // Game Over
                            if (state.phase == UuPhase.gameOver) ...[
                              const SizedBox(height: 8),
                              _buildGameOverCard(state),
                            ],

                            const SizedBox(height: 8),

                            // Seu Estábulo
                            _buildOwnStablePanel(state, me),
                          ],
                        ),
                      ),
                    ),

                    // Sua Mão com barra de rolagem invisível (arrastar para o lado)
                    _buildOwnHandBar(state, me),
                  ],
                ),

                // Animação de carta voando ao comprar do baralho
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _drawAnimCtrl,
                    builder: (_, __) {
                      if (!_drawAnimCtrl.isAnimating) {
                        return const SizedBox.shrink();
                      }
                      final t = Curves.easeOutCubic.transform(_drawAnimCtrl.value);
                      final opacity = t < 0.8 ? 1.0 : (1.0 - (t - 0.8) / 0.2);
                      return Align(
                        alignment: Alignment(
                          lerpDouble(-0.45, 0.0, t)!,
                          lerpDouble(-0.15, 0.82, t)!,
                        ),
                        child: Opacity(
                          opacity: opacity.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: lerpDouble(0.7, 1.05, t)!,
                            child: Container(
                              width: 72,
                              height: 102,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: uuGold, width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: uuGold.withValues(alpha: 0.6),
                                    blurRadius: 14,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.asset(UuCatalog.cardBackPath,
                                    fit: BoxFit.cover),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                CardDrawFlightOverlay(controller: _flightCtrl),
                SharedDiscordVoiceOverlay(session: widget.controller),
              ],
            ),
            ),
          ),
        ),
        );
      },
    );
  }

  Widget _buildPromptBanner(
      UuState state, bool mustDrawNow, bool canDrawAsAction) {
    Color bg = NoirTheme.surface;
    Color border = NoirTheme.border;
    Color textColor = NoirTheme.textPrimary;
    String text = state.statusBanner;

    if (mustDrawNow) {
      bg = uuGold.withValues(alpha: 0.2);
      border = uuGold;
      textColor = uuGold;
      text =
          'SUA VEZ DE COMPRAR! Clique no Baralho Principal abaixo para comprar 1 carta.';
    } else if (canDrawAsAction) {
      bg = uuAccent.withValues(alpha: 0.16);
      border = uuAccent;
      textColor = Colors.white;
      text = state.actionsRemaining > 1
          ? 'CORDA DUPLA (${state.actionsRemaining} ações)! Jogue 1 carta da mão ou clique no Baralho para comprar.'
          : 'SUA FASE DE AÇÃO! Toque em uma carta da mão para jogar OU clique no Baralho para comprar 1 carta.';
    } else if (widget.controller.canIPlayNeighNow) {
      bg = const Color(0xFFEF5350).withValues(alpha: 0.2);
      border = const Color(0xFFEF5350);
      textColor = const Color(0xFFFF8A80);
      text =
          'JANELA DE NEIGH ABERTA! Você pode jogar Neigh/Super Neigh ou Deixar Passar.';
    } else if (widget.controller.isMyPendingChoice) {
      bg = uuCyan.withValues(alpha: 0.18);
      border = uuCyan;
      textColor = uuCyan;
      text = state.pendingChoice?.prompt ?? state.statusBanner;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildOpponentStableCard(
    UuState state,
    UuPlayer opp, {
    required bool isActive,
  }) {
    final allCards = opp.allStableCards;
    return Container(
      width: 240,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: NoirTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive ? uuAccent : NoirTheme.border,
          width: isActive ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                opp.isBot ? Icons.smart_toy_rounded : Icons.person_rounded,
                size: 14,
                color: isActive ? uuAccent : NoirTheme.textSecondary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  opp.name,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: isActive ? uuAccent : NoirTheme.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: opp.hasPandamonium
                      ? uuGold.withValues(alpha: 0.25)
                      : uuCyan.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  opp.hasPandamonium
                      ? '🐼 0/${state.targetUnicornsToWin}'
                      : '🦄 ${opp.unicornScore}/${state.targetUnicornsToWin}',
                  style: const TextStyle(
                      fontSize: 10.5, fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '🃏${opp.effectiveHandCount}',
                style: const TextStyle(
                    fontSize: 10.5, color: NoirTheme.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (int idx = 0; idx < allCards.length; idx++)
                  Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: UuCardWidget(
                      card: allCards[idx],
                      width: 54,
                      height: 78,
                      onTap: () => showUuSwipeableCardZoom(
                        context,
                        cards: allCards,
                        initialIndex: idx,
                      ),
                    ),
                  ),
                if (opp.hasBabyMonitor && opp.hand.isNotEmpty) ...[
                  Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    color: uuGold,
                  ),
                  ...opp.hand.map((c) => Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: UuCardWidget(
                          card: c,
                          width: 48,
                          height: 72,
                          highlighted: true,
                          onTap: () => showUuCardZoom(context, c),
                        ),
                      )),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNeighPanel(UuState state, UuNeighStack stack) {
    final caster =
        state.playerById(stack.pendingPlay.playerId)?.name ?? 'Jogador';
    final canRespond = widget.controller.canIPlayNeighNow;
    final instants = widget.controller.myInstantCards;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF2B1222),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEF5350), width: 1.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              UuCardWidget(
                card: stack.pendingPlay.card,
                width: 66,
                height: 94,
                onTap: () => showUuCardZoom(context, stack.pendingPlay.card),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$caster está jogando ${stack.pendingPlay.card.name}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 13.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pilha de Neigh: ${stack.neighCards.length} carta(s) • '
                      'Resultado atual: ${stack.wouldCancel ? "CANCELADA (ímpar)" : "EXECUTADA (par)"}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: stack.wouldCancel
                            ? const Color(0xFFFF8A80)
                            : NoirTheme.locationGreen,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stack.pendingPlay.card.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: NoirTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (canRespond) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...instants.take(3).map((inst) => ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: inst.effectId == UuEffectId.superNeigh
                            ? uuGold
                            : const Color(0xFFEF5350),
                        foregroundColor: inst.effectId == UuEffectId.superNeigh
                            ? Colors.black
                            : Colors.white,
                      ),
                      onPressed: () => widget.controller.playNeigh(inst.id),
                      icon: const Icon(Icons.bolt_rounded, size: 17),
                      label: Text(
                        inst.effectId == UuEffectId.superNeigh
                            ? 'SUPER NEIGH!'
                            : 'NEIGH!',
                      ),
                    )),
                OutlinedButton(
                  onPressed: widget.controller.passNeigh,
                  child: const Text('DEIXAR PASSAR'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPendingChoicePanel(UuState state, UuPendingChoice choice) {
    final isMine = choice.chooserPlayerId == widget.controller.selfId;
    final chooserName =
        state.playerById(choice.chooserPlayerId)?.name ?? 'Jogador';

    if (!isMine) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: NoirTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: uuCyan.withValues(alpha: 0.6)),
        ),
        child: Text(
          'Aguardando $chooserName: ${choice.prompt}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: uuCyan,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF142433),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: uuCyan, width: 1.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            choice.prompt,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13.5,
              color: uuCyan,
            ),
          ),
          const SizedBox(height: 10),
          if (choice.kind == UuChoiceKind.chooseBlackKnightSave) ...[
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: uuAccent,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => widget.controller.submitChoice(
                      selectedCardIds: choice.allowedCardIds,
                    ),
                    icon: const Icon(Icons.shield_rounded, size: 17),
                    label: const Text('SACRIFICAR CAVALEIRO'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => widget.controller.submitChoice(skip: true),
                    child: const Text('NÃO SACRIFICAR'),
                  ),
                ),
              ],
            ),
          ] else if (choice.kind == UuChoiceKind.choosePlayer) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: choice.allowedPlayerIds.map((pid) {
                final p = state.playerById(pid);
                if (p == null) return const SizedBox.shrink();
                return ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: uuAccent,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () =>
                      widget.controller.submitChoice(selectedPlayerId: pid),
                  icon: const Icon(Icons.person_rounded, size: 16),
                  label: Text(
                      '${p.name} (🦄${p.unicornScore} • 🃏${p.effectiveHandCount})'),
                );
              }).toList(),
            ),
          ] else if (choice.kind == UuChoiceKind.chooseHandCardsToDiscard) ...[
            SizedBox(
              height: 126,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: choice.selectableCards.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final card = choice.selectableCards[i];
                  final selected = _multiSelectedIds.contains(card.id);
                  return UuCardWidget(
                    card: card,
                    width: 84,
                    height: 118,
                    selected: selected,
                    onTap: () {
                      setState(() {
                        if (selected) {
                          _multiSelectedIds.remove(card.id);
                        } else if (_multiSelectedIds.length <
                            choice.requiredCount) {
                          _multiSelectedIds.add(card.id);
                        } else if (choice.requiredCount == 1) {
                          _multiSelectedIds
                            ..clear()
                            ..add(card.id);
                        }
                      });
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: uuCyan,
                foregroundColor: Colors.black,
              ),
              onPressed: _multiSelectedIds.length == choice.requiredCount
                  ? () => widget.controller.submitChoice(
                        selectedCardIds: _multiSelectedIds.toList(),
                      )
                  : null,
              child: Text(
                'DESCARTAR (${_multiSelectedIds.length}/${choice.requiredCount})',
              ),
            ),
          ] else ...[
            // chooseStableCard, chooseCardFromList, chooseTurnStartTrigger
            SizedBox(
              height: 142,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: choice.selectableCards.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final card = choice.selectableCards[i];
                  String ownerLabel = card.name;
                  if (choice.kind == UuChoiceKind.chooseStableCard) {
                    for (final p in state.players) {
                      if (p.allStableCards.any((c) => c.id == card.id)) {
                        ownerLabel = '${p.name}: ${card.name}';
                        break;
                      }
                    }
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      UuCardWidget(
                        card: card,
                        width: 82,
                        height: 114,
                        highlighted: true,
                        onTap: () => widget.controller.submitChoice(
                          selectedCardIds: [card.id],
                        ),
                      ),
                      const SizedBox(height: 3),
                      SizedBox(
                        width: 86,
                        child: Text(
                          ownerLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
          if (choice.optional &&
              choice.kind != UuChoiceKind.chooseBlackKnightSave) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => widget.controller.submitChoice(skip: true),
              child: const Text('PULAR EFEITO OPCIONAL'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGameOverCard(UuState state) {
    final sorted = [...state.players]
      ..sort((a, b) => b.unicornScore.compareTo(a.unicornScore));
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: uuAccent.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: uuGold, width: 2),
      ),
      child: Column(
        children: [
          const Icon(Icons.emoji_events_rounded, color: uuGold, size: 38),
          const SizedBox(height: 6),
          Text(
            state.winReason ?? 'Fim de Jogo!',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontWeight: FontWeight.w900, fontSize: 15, color: uuGold),
          ),
          const SizedBox(height: 8),
          ...sorted.map((p) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '${p.name}: ${p.unicornScore} Unicórnios (${p.tiebreakerLetterCount} letras)',
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              )),
          const SizedBox(height: 12),
          Row(
            children: [
              if (widget.controller.isHost)
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: uuAccent,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: widget.controller.playAgain,
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('JOGAR NOVAMENTE'),
                  ),
                ),
              if (widget.controller.isHost) const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: _confirmLeave,
                  child: const Text('SAIR'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOwnStablePanel(UuState state, UuPlayer me) {
    final all = me.allStableCards;
    return ThemedPlayerHandTray(
      key: _ownStableKey,
      identity: GameVisualIdentity.unstableUnicorns,
      isActiveTurn: widget.controller.isMyTurn,
      highlightColor: uuAccent,
      roundedCard: true,
      padding: const EdgeInsets.all(11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'SEU ESTÁBULO (${me.name})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: uuAccent,
                ),
              ),
              const Spacer(),
              Text(
                me.hasPandamonium
                    ? '🐼 Pandamônio (0/${state.targetUnicornsToWin})'
                    : '🦄 ${me.unicornScore}/${state.targetUnicornsToWin} • ⬆${me.upgrades.length} • ⬇${me.downgrades.length}',
                style: const TextStyle(
                    fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (all.isEmpty)
            const Text(
              'Seu Estábulo está vazio.',
              style: TextStyle(fontSize: 12, color: NoirTheme.textSecondary),
            )
          else
            SizedBox(
              height: 104,
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  scrollbars: false,
                  dragDevices: const {
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                    PointerDeviceKind.trackpad,
                    PointerDeviceKind.stylus,
                  },
                ),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: all.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) => UuCardWidget(
                    card: all[i],
                    width: 72,
                    height: 100,
                    onTap: () => showUuSwipeableCardZoom(
                      context,
                      cards: all,
                      initialIndex: i,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOwnHandBar(UuState state, UuPlayer me) {
    final canAct = widget.controller.isMyActionPhase;

    return ThemedPlayerHandTray(
      key: _handKey,
      identity: GameVisualIdentity.unstableUnicorns,
      isActiveTurn: canAct,
      highlightColor: uuAccent,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'SUA MÃO (${me.hand.length}/7)',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: NoirTheme.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              if (me.hand.length > 4)
                const Text(
                  '← arraste para ver todas →',
                  style: TextStyle(
                      fontSize: 10.5, color: NoirTheme.textSecondary),
                ),
              const Spacer(),
              if (canAct)
                const Text(
                  'Toque em uma carta para jogar',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: uuAccent,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 124,
            child: me.hand.isEmpty
                ? const Center(
                    child: Text(
                      'Mão vazia',
                      style: TextStyle(color: NoirTheme.textSecondary),
                    ),
                  )
                : ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(
                      scrollbars: false,
                      dragDevices: const {
                        PointerDeviceKind.touch,
                        PointerDeviceKind.mouse,
                        PointerDeviceKind.trackpad,
                        PointerDeviceKind.stylus,
                      },
                    ),
                    child: ListView.separated(
                      key: const Key('uu_hand_scroll_view'),
                      controller: _handScrollCtrl,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      itemCount: me.hand.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final card = me.hand[i];
                        final playable = canAct &&
                            card.type != UuCardType.instant &&
                            (card.type == UuCardType.downgrade ||
                                widget.controller.validatePlayCardForSelf(
                                        card.id,
                                        targetPlayerId: me.id) ==
                                    null);
                        return UuCardWidget(
                          card: card,
                          width: 86,
                          height: 120,
                          highlighted: playable,
                          dimmed: canAct && !playable,
                          onTap: () => _onHandCardTap(state, me.hand, i),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
