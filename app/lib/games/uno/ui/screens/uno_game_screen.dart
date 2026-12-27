import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/uno_catalog.dart';
import '../../models/uno_models.dart';
import '../../network/uno_session_controller.dart';
import '../widgets/uno_card_widget.dart';
import 'uno_lobby_screen.dart';
import 'uno_rules_screen.dart';

class UnoGameScreen extends StatefulWidget {
  final UnoSessionController controller;

  const UnoGameScreen({super.key, required this.controller});

  @override
  State<UnoGameScreen> createState() => _UnoGameScreenState();
}

class _UnoGameScreenState extends State<UnoGameScreen> {
  bool _returnedToLobby = false;
  final ScrollController _handScrollController = ScrollController();
  final ScrollController _opponentsScrollController = ScrollController();
  final CardDrawAnimationController _drawAnim = CardDrawAnimationController();
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _monteKey = GlobalKey();
  final GlobalKey _discardKey = GlobalKey();
  final GlobalKey _handKey = GlobalKey();
  int? _lastSelfHandCount;
  String? _lastTopDiscardId;
  String? _lastPlayedActorName;

  @override
  void initState() {
    super.initState();
    _lastSelfHandCount = widget.controller.selfPlayer?.hand.length;
    _lastTopDiscardId = widget.controller.state?.topDiscardCard?.id;
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _handScrollController.dispose();
    _opponentsScrollController.dispose();
    _drawAnim.dispose();
    super.dispose();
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
    if (state != null && state.phase == UnoPhase.lobby && !_returnedToLobby) {
      _returnedToLobby = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => UnoLobbyScreen(controller: widget.controller),
        ),
      );
    }
    final err = widget.controller.errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      widget.controller.clearError();
    }

    // Dispara animação de carta voando para o MONTE CENTRAL quando qualquer jogador joga uma carta!
    final topCard = state?.topDiscardCard;
    if (state != null &&
        state.phase == UnoPhase.playing &&
        topCard != null &&
        topCard.id != _lastTopDiscardId) {
      final wasInit = _lastTopDiscardId != null;
      _lastTopDiscardId = topCard.id;
      if (wasInit) {
        final selfName = widget.controller.selfPlayer?.name;
        final actorName = _extractLastUnoActor(state);
        _lastPlayedActorName = actorName;
        final playedBySelf = actorName != null && actorName == selfName;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _drawAnim.triggerFlight(
            fromKey: playedBySelf ? _handKey : null,
            toKey: _discardKey,
            stackKey: _stackKey,
            cardBackAsset: topCard.assetPath,
            accentColor: unoColorToUiColor(state.activeColor),
            actorLabel: actorName != null ? '$actorName jogou!' : 'Jogada!',
            fallbackStartFraction: playedBySelf
                ? const Offset(0.5, 0.85)
                : const Offset(0.5, 0.16),
            fallbackEndFraction: const Offset(0.62, 0.45),
          );
        });
      }
    } else if (state?.phase != UnoPhase.playing) {
      _lastTopDiscardId = null;
      _lastPlayedActorName = null;
    }

    // Dispara animação de carta voando sempre que o jogador recebe cartas compradas (clique no Monte, +2, +4 ou sem UNO)
    final selfHandCount = widget.controller.selfPlayer?.hand.length;
    if (state != null &&
        state.phase == UnoPhase.playing &&
        selfHandCount != null) {
      if (_lastSelfHandCount != null && selfHandCount > _lastSelfHandCount!) {
        final delta = selfHandCount - _lastSelfHandCount!;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _drawAnim.triggerFlight(
            fromKey: _monteKey,
            toKey: _handKey,
            stackKey: _stackKey,
            cardBackAsset: UnoCatalog.cardBackPath,
            accentColor: const Color(0xFF4ADE80),
            count: delta,
          );
        });
      }
      _lastSelfHandCount = selfHandCount;
    } else if (state?.phase != UnoPhase.playing) {
      _lastSelfHandCount = null;
    }
  }

  String? _extractLastUnoActor(UnoState state) {
    for (int i = state.logs.length - 1; i >= 0; i--) {
      final text = state.logs[i].text;
      if (text.contains(' jogou ')) {
        return text.split(' jogou ').first.trim();
      }
    }
    return null;
  }

  Future<void> _confirmLeave() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NoirTheme.surface,
        title: const Text('Sair da partida de UNO?'),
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

  Future<void> _onTapHandCard(UnoCard card) async {
    if (card.value.isWild) {
      final chosen = await _pickWildColor(context);
      if (chosen == null) return;
      widget.controller.playCard(card.id, chosenColor: chosen);
      return;
    }
    widget.controller.playCard(card.id);
  }

  Future<UnoColor?> _pickWildColor(BuildContext context) {
    Widget buildColorBtn(BuildContext ctx, UnoColor color) {
      final uiColor = unoColorToUiColor(color);
      return Expanded(
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: uiColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () => Navigator.pop(ctx, color),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              color.displayName.toUpperCase(),
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13.5,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ),
      );
    }

    return showDialog<UnoColor>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NoirTheme.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Escolha a Cor Ativa',
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.center,
          ),
        ),
        content: SizedBox(
          width: 310,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  buildColorBtn(ctx, UnoColor.vermelho),
                  const SizedBox(width: 10),
                  buildColorBtn(ctx, UnoColor.azul),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  buildColorBtn(ctx, UnoColor.verde),
                  const SizedBox(width: 10),
                  buildColorBtn(ctx, UnoColor.amarelo),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final self = widget.controller.selfPlayer;
        if (state == null || self == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final isMyTurn = state.phase == UnoPhase.playing &&
            state.currentTurnPlayer?.id == self.id;
        final activeUiColor = unoColorToUiColor(state.activeColor);
        final others = _othersInOrder(state, self.id);
        final sortedHand = [...self.hand]..sort((a, b) {
            final c = a.color.index.compareTo(b.color.index);
            if (c != 0) return c;
            return a.value.index.compareTo(b.value.index);
          });

        final canCallUno = state.phase == UnoPhase.playing &&
            !self.calledUno &&
            self.hand.length <= 2 &&
            self.hand.isNotEmpty;
        final canCatchUno = state.phase == UnoPhase.playing &&
            state.vulnerableUnoPlayerId != null &&
            state.vulnerableUnoPlayerId != self.id;

        return PopScope(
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
                  const Text('UNO'),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: activeUiColor.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: activeUiColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              state.direction == 1
                                  ? Icons.rotate_right_rounded
                                  : Icons.rotate_left_rounded,
                              size: 14,
                              color: activeUiColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              state.activeColor.displayName.toUpperCase(),
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: activeUiColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Histórico',
                  icon: const Icon(Icons.history_rounded),
                  onPressed: () => _showLogsSheet(context, state),
                ),
                IconButton(
                  tooltip: 'Regras',
                  icon: const Icon(Icons.menu_book_rounded),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const UnoRulesScreen()),
                  ),
                ),
              ],
            ),
            body: Stack(
              key: _stackKey,
              children: [
                Column(
                  children: [
                    SharedVoiceBar(session: widget.controller),

                    // Oponentes em linha horizontal (rolagem invisível por toque/mouse)
                    Container(
                      height: 82,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      color: const Color(0xFF0E131D),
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

                    // Área central da mesa (Anúncio + Monte + Descarte + Ações UNO!)
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Column(
                          children: [
                            if (state.lastAnnouncement != null)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: NoirTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color:
                                        activeUiColor.withValues(alpha: 0.55),
                                  ),
                                ),
                                child: Text(
                                  state.lastAnnouncement!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),

                            if (state.phase == UnoPhase.gameOver)
                              _buildGameOverCard(state)
                            else
                              _buildCenterTable(
                                context,
                                state,
                                isMyTurn: isMyTurn,
                                activeUiColor: activeUiColor,
                              ),

                            const SizedBox(height: 12),

                            // Botões contextuais: UNO!, Pegar sem UNO, Passar após compra
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                if (canCallUno)
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFE53935),
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: widget.controller.callUno,
                                    icon: const Icon(Icons.campaign_rounded),
                                    label: const Text('GRITAR UNO!'),
                                  ),
                                if (canCatchUno)
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: NoirTheme.badgeGold,
                                      foregroundColor: Colors.black,
                                    ),
                                    onPressed:
                                        widget.controller.catchMissedUno,
                                    icon: const Icon(
                                        Icons.warning_amber_rounded),
                                    label: Text(
                                      'PEGAR ${state.playerById(state.vulnerableUnoPlayerId)?.name.toUpperCase() ?? ""} SEM UNO (+2)!',
                                    ),
                                  ),
                                if (isMyTurn &&
                                    state.pendingDrawnCardId != null)
                                  OutlinedButton.icon(
                                    onPressed:
                                        widget.controller.passAfterDraw,
                                    icon: const Icon(Icons.skip_next_rounded),
                                    label: const Text(
                                        'GUARDAR CARTA E PASSAR A VEZ'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Sua mão de cartas na parte inferior
                    if (state.phase == UnoPhase.playing)
                      Container(
                        key: _handKey,
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E121B),
                          border: Border(
                            top: BorderSide(
                              color: isMyTurn
                                  ? const Color(0xFF4ADE80)
                                  : NoirTheme.border,
                              width: isMyTurn ? 2.0 : 1.0,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    isMyTurn
                                        ? 'SUA VEZ! Toque em uma carta destacada (${sortedHand.length} cartas)'
                                        : 'SUA MÃO (${sortedHand.length} cartas) • Vez de ${state.currentTurnPlayer?.name ?? "..."}',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: isMyTurn
                                          ? const Color(0xFF4ADE80)
                                          : NoirTheme.textSecondary,
                                    ),
                                  ),
                                ),
                                if (self.calledUno)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE53935),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Text(
                                      'UNO!',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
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
                                      key: const Key('uno_hand_scroll_view'),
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
                                        final canPlayThis = isMyTurn &&
                                            widget.controller.canPlayCard(card);
                                        void openHandZoom() {
                                          UnoZoomModal.showSwipeable(
                                            ctx,
                                            cards: sortedHand,
                                            initialIndex: i,
                                            actionLabelFor: (c, _) =>
                                                (isMyTurn &&
                                                        widget.controller
                                                            .canPlayCard(c))
                                                    ? 'Jogar Carta'
                                                    : null,
                                            onActionFor: (c, _) => (isMyTurn &&
                                                    widget.controller
                                                        .canPlayCard(c))
                                                ? () => _onTapHandCard(c)
                                                : null,
                                            blockedReasonFor: (c, _) =>
                                                isMyTurn &&
                                                        !widget.controller
                                                            .canPlayCard(c)
                                                    ? 'Esta carta não combina com a cor ou símbolo atual.'
                                                    : null,
                                          );
                                        }

                                        return SizedBox(
                                          width: 84,
                                          child: UnoCardWidget(
                                            card: card,
                                            playable: canPlayThis,
                                            dimmed: isMyTurn && !canPlayThis,
                                            highlighted:
                                                state.pendingDrawnCardId ==
                                                    card.id,
                                            onTap: canPlayThis
                                                ? () => _onTapHandCard(card)
                                                : openHandZoom,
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
        );
      },
    );
  }

  Widget _buildCenterTable(
    BuildContext context,
    UnoState state, {
    required bool isMyTurn,
    required Color activeUiColor,
  }) {
    final top = state.topDiscardCard;
    final canDraw = isMyTurn && state.pendingDrawnCardId == null;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: activeUiColor.withValues(alpha: 0.7), width: 1.6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          children: [
            if (state.pendingDrawCount > 0)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE53935).withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFF6E6E)),
                ),
                child: Text(
                  '+${state.pendingDrawCount} CARTAS ACUMULADAS! Empilhe ou toque no monte para comprar.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFF8A80),
                  ),
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Monte de compra empilhado com animação de compra
                StackedDrawDeckWidget(
                  key: _monteKey,
                  title: 'Monte',
                  cardCount: state.drawPileCount,
                  cardBackAsset: UnoCatalog.cardBackPath,
                  accentColor: const Color(0xFF4ADE80),
                  canDraw: canDraw,
                  actionLabel: state.pendingDrawCount > 0
                      ? 'COMPRAR +${state.pendingDrawCount}'
                      : 'COMPRAR',
                  width: 96,
                  onTap: canDraw ? widget.controller.drawCard : null,
                ),
                const SizedBox(width: 24),

                // Pilha de descarte (topo) — destino da animação de jogada
                Column(
                  key: _discardKey,
                  children: [
                    SizedBox(
                      width: 108,
                      child: UnoCardWidget(
                        card: top,
                        highlighted: true,
                        onZoomTap: top == null
                            ? null
                            : () => UnoZoomModal.show(context, top),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      top?.displayName ?? 'Descarte',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: activeUiColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (top != null && _lastPlayedActorName != null) ...[
              const SizedBox(height: 10),
              CardPlayActorPill(
                actorName: _lastPlayedActorName!,
                actionVerb: 'jogou',
                cardName: top.displayName,
                cardAssetPath: top.assetPath,
                accentColor: activeUiColor,
                onTap: () => UnoZoomModal.show(context, top),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOpponentChip(UnoState state, UnoPlayer player) {
    final isTurn = state.phase == UnoPhase.playing &&
        state.currentTurnPlayer?.id == player.id;
    return Container(
      width: 148,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isTurn
            ? NoirTheme.weaponCyan.withValues(alpha: 0.16)
            : NoirTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isTurn ? NoirTheme.weaponCyan : NoirTheme.border,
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
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: Image.asset(
                        UnoCatalog.cardBackPath,
                        width: 12,
                        height: 17,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${player.cardCount}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: NoirTheme.badgeGold,
                      ),
                    ),
                    if (player.cardCount == 1) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: player.calledUno
                              ? const Color(0xFFE53935)
                              : NoirTheme.badgeGold,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          player.calledUno ? 'UNO!' : 'SEM UNO',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: player.calledUno
                                ? Colors.white
                                : Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameOverCard(UnoState state) {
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
              '${winner?.name ?? "O vencedor"} zerou a mão no UNO e começará a próxima partida!',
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

  List<UnoPlayer> _othersInOrder(UnoState state, String selfId) {
    final idx = state.players.indexWhere((p) => p.id == selfId);
    if (idx < 0) return state.players;
    final list = <UnoPlayer>[];
    for (int offset = 1; offset < state.players.length; offset++) {
      list.add(state.players[(idx + offset) % state.players.length]);
    }
    return list;
  }

  Future<void> _showLogsSheet(BuildContext context, UnoState state) async {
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
                      'Histórico da Partida',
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
