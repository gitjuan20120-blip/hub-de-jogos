import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/card_clear_delay.dart';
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
  final CardClearHoldController<UnoCard> _finalCardHold =
      CardClearHoldController<UnoCard>();
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _monteKey = GlobalKey();
  final GlobalKey _discardKey = GlobalKey();
  final GlobalKey _handKey = GlobalKey();
  final Map<String, GlobalKey> _seatKeys = {};
  final Map<String, int> _lastOpponentCardCounts = {};
  int? _lastSelfHandCount;
  String? _lastTopDiscardId;
  String? _lastPlayedActorName;
  UnoPhase? _lastPhase;

  GlobalKey _seatKeyFor(String playerId) {
    if (playerId == widget.controller.selfId) return _handKey;
    return _seatKeys.putIfAbsent(playerId, () => GlobalKey());
  }

  String? _resolvePlayerIdByName(UnoState state, String? name) {
    if (name == null) return null;
    for (final p in state.players) {
      if (p.name == name) return p.id;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    final s = widget.controller.state;
    _lastSelfHandCount = widget.controller.selfPlayer?.hand.length;
    _lastTopDiscardId = s?.topDiscardCard?.id;
    _lastPhase = s?.phase;
    if (s != null) {
      for (final p in s.players) {
        if (p.id != widget.controller.selfId) {
          _lastOpponentCardCounts[p.id] = p.cardCount;
        }
      }
    }
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _handScrollController.dispose();
    _opponentsScrollController.dispose();
    _drawAnim.dispose();
    _finalCardHold.dispose();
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

    // Segura a carta final vencedora visível sobre o feltro por 2,3s antes de mostrar a tela de Fim de Jogo
    final prevPhase = _lastPhase;
    _lastPhase = state?.phase;
    if (state != null &&
        prevPhase == UnoPhase.playing &&
        state.phase == UnoPhase.gameOver &&
        state.topDiscardCard != null) {
      final winnerName = state.playerById(state.winnerId)?.name ?? 'Vencedor';
      _finalCardHold.hold(
        state.topDiscardCard!,
        caption:
            '🏆 $winnerName bateu com ${state.topDiscardCard!.displayName}!',
        duration: const Duration(milliseconds: 2300),
      );
    }

    // Dispara animação de carta saindo EXATAMENTE do jogador que jogou até o MONTE CENTRAL!
    final topCard = state?.topDiscardCard;
    if (state != null &&
        (state.phase == UnoPhase.playing ||
            (prevPhase == UnoPhase.playing &&
                state.phase == UnoPhase.gameOver)) &&
        topCard != null &&
        topCard.id != _lastTopDiscardId) {
      final wasInit = _lastTopDiscardId != null;
      _lastTopDiscardId = topCard.id;
      if (wasInit) {
        final selfName = widget.controller.selfPlayer?.name;
        final actorName = _extractLastUnoActor(state);
        final actorId = _resolvePlayerIdByName(state, actorName);
        _lastPlayedActorName = actorName;
        final playedBySelf =
            actorId == widget.controller.selfId || (actorName != null && actorName == selfName);
        final originKey = actorId != null
            ? _seatKeyFor(actorId)
            : (playedBySelf ? _handKey : null);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _drawAnim.triggerFlight(
            fromKey: originKey,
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
    } else if (state?.phase != UnoPhase.playing &&
        state?.phase != UnoPhase.gameOver) {
      _lastTopDiscardId = null;
      _lastPlayedActorName = null;
    }

    // Dispara animação de cartas voando do Monte direto para o assento do oponente quando ele compra!
    if (state != null && state.phase == UnoPhase.playing) {
      for (final p in state.players) {
        if (p.id == widget.controller.selfId) continue;
        final prevCnt = _lastOpponentCardCounts[p.id];
        _lastOpponentCardCounts[p.id] = p.cardCount;
        if (prevCnt != null && p.cardCount > prevCnt) {
          final delta = (p.cardCount - prevCnt).clamp(1, 4);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _drawAnim.triggerFlight(
              fromKey: _monteKey,
              toKey: _seatKeyFor(p.id),
              stackKey: _stackKey,
              cardBackAsset: UnoCatalog.cardBackPath,
              accentColor: const Color(0xFF4ADE80),
              count: delta,
              fallbackStartFraction: const Offset(0.38, 0.45),
              fallbackEndFraction: const Offset(0.5, 0.16),
            );
          });
        }
      }
    } else {
      _lastOpponentCardCounts.clear();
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
      listenable: Listenable.merge([widget.controller, _finalCardHold]),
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

        return GameThemeScope(
          identity: GameVisualIdentity.uno,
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
                    const Text('UNO'),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: activeUiColor.withValues(alpha: 0.24),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: activeUiColor, width: 1.4),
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
              body: GameEnvironmentBackdrop(
                identity: GameVisualIdentity.uno,
                dynamicGlowColor: activeUiColor,
                scrimOverride: 0.22,
                child: Stack(
                  key: _stackKey,
                  children: [
                    Column(
                      children: [
                        SharedVoiceBar(session: widget.controller),

                        // Jogadores sentados ao redor da cabeceira da mesa de UNO
                        _buildSeatedTableOpponents(state, others, activeUiColor),

                        // Área central da mesa oval de madeira e feltro
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                            child: Column(
                              children: [
                                if (state.lastAnnouncement != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: ThemedAtmosphereBox(
                                      identity: GameVisualIdentity.uno,
                                      tag: 'MESA UNO • ${state.activeColor.displayName.toUpperCase()}',
                                      text: state.lastAnnouncement!,
                                      highlightColor: activeUiColor,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 8),
                                    ),
                                  ),

                                if (state.phase == UnoPhase.gameOver &&
                                    !_finalCardHold.isHolding)
                                  _buildGameOverCard(state)
                                else
                                  _buildCenterTable(
                                    context,
                                    state,
                                    isMyTurn: isMyTurn &&
                                        !_finalCardHold.isHolding,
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
                                          backgroundColor:
                                              const Color(0xFFE53935),
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: widget.controller.callUno,
                                        icon:
                                            const Icon(Icons.campaign_rounded),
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
                                        icon:
                                            const Icon(Icons.skip_next_rounded),
                                        label: const Text(
                                            'GUARDAR CARTA E PASSAR A VEZ'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Caixa personalizada da mão do jogador (madeira nogueira com detalhes dourados)
                        if (state.phase == UnoPhase.playing)
                          ThemedPlayerHandTray(
                            key: _handKey,
                            identity: GameVisualIdentity.uno,
                            isActiveTurn: isMyTurn,
                            highlightColor: const Color(0xFF4ADE80),
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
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
                                              : const Color(0xFFDCC7A8),
                                        ),
                                      ),
                                    ),
                                    if (self.calledUno)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE53935),
                                          borderRadius:
                                              BorderRadius.circular(999),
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
                                        behavior:
                                            ScrollConfiguration.of(context)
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
                                          dragStartBehavior:
                                              DragStartBehavior.down,
                                          physics: const BouncingScrollPhysics(
                                            parent:
                                                AlwaysScrollableScrollPhysics(),
                                          ),
                                          padding: const EdgeInsets.fromLTRB(
                                              2, 10, 2, 18),
                                          itemCount: sortedHand.length,
                                          separatorBuilder: (_, __) =>
                                              const SizedBox(width: 8),
                                          itemBuilder: (ctx, i) {
                                            final card = sortedHand[i];
                                            final canPlayThis = isMyTurn &&
                                                widget.controller
                                                    .canPlayCard(card);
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
                                                dimmed:
                                                    isMyTurn && !canPlayThis,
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
            ),
          ),
        );
      },
    );
  }

  Widget _buildSeatedTableOpponents(
    UnoState state,
    List<UnoPlayer> others,
    Color activeUiColor,
  ) {
    if (others.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF1A100A).withValues(alpha: 0.72),
            Colors.transparent,
          ],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final fitInArc = others.length <= 4 && constraints.maxWidth >= 340;
          if (fitInArc) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (int i = 0; i < others.length; i++)
                  Flexible(
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: 4,
                        right: 4,
                        // Leve arco semicircular simulando cadeiras ao redor da mesa oval
                        top: _seatArcDrop(i, others.length),
                      ),
                      child: _buildOpponentSeat(state, others[i], activeUiColor),
                    ),
                  ),
              ],
            );
          }
          return SizedBox(
            height: 102,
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
                itemBuilder: (_, i) => SizedBox(
                  width: 138,
                  child: _buildOpponentSeat(state, others[i], activeUiColor),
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
    final dist = (index - mid).abs();
    return (dist * 9.0).clamp(0.0, 14.0);
  }

  Widget _buildCenterTable(
    BuildContext context,
    UnoState state, {
    required bool isMyTurn,
    required Color activeUiColor,
  }) {
    final top = state.topDiscardCard;
    final canDraw = isMyTurn && state.pendingDrawnCardId == null;

    // Cartas centrais (Monte e Descarte) apoiadas DIRETAMENTE sobre o feltro da mesa oval (sem caixa extra)
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Column(
        children: [
          // Faixa flutuante de direção da mesa (Sentido Horário / Anti-horário)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: activeUiColor.withValues(alpha: 0.72),
              ),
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
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    '${state.direction == 1 ? "HORÁRIO" : "ANTI-HORÁRIO"} • COR ${state.activeColor.displayName.toUpperCase()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                      color: activeUiColor,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (state.pendingDrawCount > 0)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE53935).withValues(alpha: 0.34),
                borderRadius: BorderRadius.circular(12),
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
              // Monte de compra empilhado diretamente sobre o feltro
              TabletopCardShadow(
                glowColor: canDraw ? const Color(0xFF4ADE80) : null,
                child: StackedDrawDeckWidget(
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
              ),
              const SizedBox(width: 28),

              // Pilha de descarte (topo) diretamente sobre o feltro — destino da animação de jogada
              Column(
                key: _discardKey,
                children: [
                  TabletopCardShadow(
                    glowColor: activeUiColor,
                    child: SizedBox(
                      width: 112,
                      child: UnoCardWidget(
                        card: top,
                        highlighted: true,
                        onZoomTap: top == null
                            ? null
                            : () => UnoZoomModal.show(context, top),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.48),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      top?.displayName ?? 'Descarte',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: activeUiColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (top != null && _lastPlayedActorName != null) ...[
            const SizedBox(height: 12),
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
    );
  }

  Widget _buildOpponentSeat(
    UnoState state,
    UnoPlayer player,
    Color activeUiColor,
  ) {
    final isTurn = state.phase == UnoPhase.playing &&
        state.currentTurnPlayer?.id == player.id;
    final visibleMiniCards = player.cardCount.clamp(0, 6);
    final seatAccent = isTurn ? activeUiColor : const Color(0xFF7B4F2C);

    return AnimatedContainer(
      key: _seatKeyFor(player.id),
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isTurn
              ? [
                  activeUiColor.withValues(alpha: 0.24),
                  const Color(0xFF152E28).withValues(alpha: 0.94),
                ]
              : [
                  const Color(0xFF281910).withValues(alpha: 0.90),
                  const Color(0xFF160E09).withValues(alpha: 0.92),
                ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: seatAccent,
          width: isTurn ? 2.0 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isTurn ? activeUiColor : Colors.black)
                .withValues(alpha: isTurn ? 0.32 : 0.45),
            blurRadius: isTurn ? 14 : 8,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: isTurn
                    ? activeUiColor.withValues(alpha: 0.28)
                    : const Color(0xFF3A2416),
                child: Icon(
                  player.isBot ? Icons.smart_toy_rounded : Icons.person_rounded,
                  size: 15,
                  color: isTurn ? activeUiColor : const Color(0xFFE6C896),
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                    color: isTurn ? Colors.white : const Color(0xFFEFE4D4),
                  ),
                ),
              ),
              const SizedBox(width: 3),
              AnimatedMicIcon(
                isMuted: player.isMuted,
                audioLevel: widget.controller.voiceLevelForPlayer(player.id),
                size: 14,
              ),
            ],
          ),
          const SizedBox(height: 5),
          // Leque visual de mini-cartas na mão do jogador sentado à mesa
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (visibleMiniCards > 0)
                SizedBox(
                  width: 16.0 + (visibleMiniCards - 1) * 7.5,
                  height: 24,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (int i = 0; i < visibleMiniCards; i++)
                        Positioned(
                          left: i * 7.5,
                          top: 1,
                          child: Transform.rotate(
                            angle: (i - (visibleMiniCards - 1) / 2.0) * 0.11,
                            child: Container(
                              width: 15,
                              height: 21,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                border: Border.all(
                                    color: Colors.white54, width: 0.6),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.5),
                                    blurRadius: 2,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(2.5),
                                child: Image.asset(
                                  UnoCatalog.cardBackPath,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFFF4C430).withValues(alpha: 0.6),
                  ),
                ),
                child: Text(
                  '${player.cardCount}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFF4C430),
                  ),
                ),
              ),
              if (player.cardCount == 1) ...[
                const SizedBox(width: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: player.calledUno
                        ? const Color(0xFFE53935)
                        : const Color(0xFFF4C430),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    player.calledUno ? 'UNO!' : 'SEM UNO',
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      color: player.calledUno ? Colors.white : Colors.black,
                    ),
                  ),
                ),
              ],
            ],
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
      backgroundColor: GameVisualIdentity.uno.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: Color(0xFF3E6B5B), width: 1.4),
      ),
      builder: (ctx) => SizedBox(
        height: 400,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
              child: Row(
                children: [
                  const Icon(Icons.history_rounded, color: Color(0xFFF4C430)),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Histórico da Mesa UNO',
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
            const Divider(color: Color(0xFF3E6B5B), height: 1),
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
                        color: GameVisualIdentity.uno.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFF3E6B5B).withValues(alpha: 0.6),
                        ),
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
