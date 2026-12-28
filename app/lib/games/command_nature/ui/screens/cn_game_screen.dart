import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/card_clear_delay.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/cn_catalog.dart';
import '../../models/cn_models.dart';
import '../../network/cn_session_controller.dart';
import '../widgets/cn_card_widget.dart';
import 'cn_rules_screen.dart';

class _InvisibleDragScrollBehavior extends MaterialScrollBehavior {
  const _InvisibleDragScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };

  @override
  Widget buildScrollbar(
      BuildContext context, Widget child, ScrollableDetails details) {
    return child;
  }
}

class CnGameScreen extends StatefulWidget {
  final CnSessionController controller;

  const CnGameScreen({super.key, required this.controller});

  @override
  State<CnGameScreen> createState() => _CnGameScreenState();
}

class _CnGameScreenState extends State<CnGameScreen>
    with SingleTickerProviderStateMixin {
  String? _selectedHandCardId;
  bool _swapMode = false;
  CnSlotCoord? _swapFirstSlot;
  final Set<String> _cleanupDiscardIds = {};
  final Set<CnSlotCoord> _multiSlotPicks = {};
  final Set<String> _multiCardPicks = {};
  String? _lastChoiceId;
  CnPhase? _lastPhase;
  int _lastDrawSeq = 0;
  int _lastPlaySeq = 0;
  List<CnTurnCardPlay> _lastTurnPlays = const [];

  final CardDrawAnimationController _flightCtrl = CardDrawAnimationController();
  final CardClearHoldController<List<CnTurnCardPlay>> _prevTurnPlaysHold =
      CardClearHoldController<List<CnTurnCardPlay>>();
  final CardClearHoldController<bool> _gameOverHold =
      CardClearHoldController<bool>();
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _enemyFormKey = GlobalKey();
  final GlobalKey _ownFormKey = GlobalKey();
  final GlobalKey _centerKey = GlobalKey();
  final GlobalKey _handKey = GlobalKey();
  final GlobalKey _deckKey = GlobalKey();
  final GlobalKey _discardKey = GlobalKey();

  late final AnimationController _drawAnimCtrl;
  bool _showDrawFly = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _drawAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _showDrawFly = false);
        }
      });
    _lastDrawSeq = widget.controller.state?.lastDrawSeq ?? 0;
    _lastPlaySeq = widget.controller.state?.lastPlaySeq ?? 0;
    _lastPhase = widget.controller.state?.phase;
    _lastTurnPlays = List<CnTurnCardPlay>.from(
      widget.controller.state?.turnCardPlays ?? const [],
    );
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _drawAnimCtrl.dispose();
    _flightCtrl.dispose();
    _prevTurnPlaysHold.dispose();
    _gameOverHold.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    final err = widget.controller.errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: NoirTheme.crimsonGlow,
          duration: const Duration(seconds: 3),
        ),
      );
      widget.controller.clearError();
    }

    final s = widget.controller.state;
    if (s == null) return;

    if (s.lastDrawSeq > _lastDrawSeq) {
      _lastDrawSeq = s.lastDrawSeq;
      if (s.lastDrawPlayerId == widget.controller.selfId) {
        setState(() => _showDrawFly = true);
        _drawAnimCtrl.forward(from: 0);
      }
    }

    if (s.lastPlaySeq > _lastPlaySeq) {
      _lastPlaySeq = s.lastPlaySeq;
      if (s.turnCardPlays.isNotEmpty) {
        final play = s.turnCardPlays.last;
        final isSelf = play.playerId == widget.controller.selfId;
        GlobalKey? toKey;
        Color accent = cnPrimary;
        switch (play.destination) {
          case 'attack':
            toKey = isSelf ? _enemyFormKey : _ownFormKey;
            accent = const Color(0xFFF97316);
            break;
          case 'formation':
            toKey = isSelf ? _ownFormKey : _enemyFormKey;
            accent = cnPrimary;
            break;
          case 'discard':
          case 'sell':
          case 'buy':
          case 'utility':
            toKey = isSelf ? _discardKey : _centerKey;
            accent = cnGold;
            break;
          case 'instant':
            toKey = _centerKey;
            accent = const Color(0xFFA855F7);
            break;
          case 'ritual':
          default:
            toKey = _centerKey;
            accent = cnDropletColor;
            break;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _flightCtrl.triggerFlight(
            fromKey: isSelf ? _handKey : _enemyFormKey,
            toKey: toKey,
            stackKey: _stackKey,
            cardBackAsset: play.cardAssetPath,
            accentColor: accent,
            actorLabel: '${play.playerName} ${play.verbLabel}',
            fallbackStartFraction:
                isSelf ? const Offset(0.5, 0.85) : const Offset(0.5, 0.18),
            fallbackEndFraction: const Offset(0.5, 0.45),
          );
        });
      }
    }

    if (s.turnCardPlays.isNotEmpty) {
      _lastTurnPlays = List<CnTurnCardPlay>.from(s.turnCardPlays);
    } else if (_lastTurnPlays.isNotEmpty) {
      // Retém as cartas usadas do turno anterior visíveis por 2,4s antes de sumirem na virada de turno!
      final lastUsed = _lastTurnPlays.last;
      _prevTurnPlaysHold.hold(
        List<CnTurnCardPlay>.from(_lastTurnPlays),
        caption:
            'Último turno: ${lastUsed.playerName} ${lastUsed.verbLabel} ${lastUsed.cardName}',
        duration: const Duration(milliseconds: 2400),
      );
      _lastTurnPlays = const [];
    }

    if (s.phase != _lastPhase) {
      final prevPhase = _lastPhase;
      _lastPhase = s.phase;
      if (prevPhase != null &&
          prevPhase != CnPhase.gameOver &&
          s.phase == CnPhase.gameOver) {
        _gameOverHold.hold(
          true,
          caption: 'Golpe final! Conferindo o campo de batalha...',
          duration: const Duration(milliseconds: 2300),
        );
      }
      setState(() {
        _selectedHandCardId = null;
        _swapMode = false;
        _swapFirstSlot = null;
        _cleanupDiscardIds.clear();
      });
    }

    if (s.pendingChoice?.id != _lastChoiceId) {
      _lastChoiceId = s.pendingChoice?.id;
      setState(() {
        _multiSlotPicks.clear();
        _multiCardPicks.clear();
      });
    }
  }

  Future<void> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da partida?'),
        content: const Text(
          'Você será desconectado desta mesa Wi-Fi de Command of Nature.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Continuar jogando'),
          ),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: NoirTheme.crimsonGlow),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (leave == true) {
      await widget.controller.leaveSession();
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(
          [widget.controller, _prevTurnPlaysHold, _gameOverHold]),
      builder: (context, _) {
        final state = widget.controller.state;
        final me = widget.controller.selfPlayer;
        if (state == null || me == null) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final myTeam = me.teamId;
        final enemyTeam = 1 - myTeam;
        final myForm = state.formationForTeam(myTeam);
        final enemyForm = state.formationForTeam(enemyTeam);
        final isMyTurn = state.activeTeamIndex == myTeam;

        return GameThemeScope(
          identity: GameVisualIdentity.commandNature,
          child: PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _confirmExit();
            },
            child: Scaffold(
              backgroundColor: GameVisualIdentity.commandNature.bgBase,
              body: GameEnvironmentBackdrop(
                identity: GameVisualIdentity.commandNature,
                scrimOverride: 0.36,
                child: SafeArea(
              child: Stack(
                key: _stackKey,
                children: [
                  Column(
                    children: [
                      _buildTopHud(state, me, myTeam, enemyTeam),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        child: SharedVoiceBar(session: widget.controller),
                      ),
                      Expanded(
                        child: (state.phase == CnPhase.gameOver &&
                                !_gameOverHold.isHolding)
                            ? _buildGameOverView(state, myTeam)
                            : SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (_gameOverHold.isHolding &&
                                        _gameOverHold.caption != null)
                                      Center(
                                        child: Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 8),
                                          child: CardClearHoldPill(
                                            identity: GameVisualIdentity
                                                .commandNature,
                                            caption: _gameOverHold.caption!,
                                            duration: _gameOverHold.duration,
                                            holdSeq: _gameOverHold.holdSeq,
                                            accentColor: cnGold,
                                            onDismiss: _gameOverHold.clearNow,
                                          ),
                                        ),
                                      ),
                                    // Formação Inimiga (invertida: F3 -> F2 -> F1)
                                    KeyedSubtree(
                                      key: _enemyFormKey,
                                      child: _buildFormationSection(
                                        state: state,
                                        form: enemyForm,
                                        teamId: enemyTeam,
                                        isOwn: false,
                                        title:
                                            'FORMAÇÃO INIMIGA (Time ${enemyTeam + 1} • ${state.goldForTeam(enemyTeam)}/${state.maxGold} ouro)',
                                      ),
                                    ),
                                    const SizedBox(height: 6),

                                    // Barra central de Fase, Status, Instantâneos, Escolhas e Ações
                                    KeyedSubtree(
                                      key: _centerKey,
                                      child: _buildCenterCommandPanel(
                                          state, me, isMyTurn, myForm),
                                    ),
                                    if (state.turnCardPlays.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      _buildTurnPlaysRibbon(state),
                                    ] else if (_prevTurnPlaysHold.isHolding &&
                                        _prevTurnPlaysHold.heldValue !=
                                            null) ...[
                                      const SizedBox(height: 6),
                                      _buildTurnPlaysRibbon(
                                        state,
                                        overridePlays:
                                            _prevTurnPlaysHold.heldValue,
                                        isHeldFromPrevTurn: true,
                                      ),
                                    ],
                                    const SizedBox(height: 6),

                                    // Sua Formação (F1 -> F2 -> F3)
                                    KeyedSubtree(
                                      key: _ownFormKey,
                                      child: _buildFormationSection(
                                        state: state,
                                        form: myForm,
                                        teamId: myTeam,
                                        isOwn: true,
                                        title:
                                            'SUA FORMAÇÃO (Time ${myTeam + 1} • ${state.goldForTeam(myTeam)}/${state.maxGold} ouro)',
                                      ),
                                    ),

                                    // Mão visível do colega em 4P (regra oficial 2x2)
                                    if (state.isFourPlayer &&
                                        widget.controller.teammate != null) ...[
                                      const SizedBox(height: 6),
                                      _buildTeammateHandStrip(
                                          widget.controller.teammate!),
                                    ],
                                  ],
                                ),
                              ),
                      ),
                      if (state.phase != CnPhase.gameOver)
                        _buildBottomHandDock(state, me, isMyTurn, myForm),
                    ],
                  ),

                  // Animação de carta voando do baralho para a mão ao comprar
                  if (_showDrawFly)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _drawAnimCtrl,
                          builder: (context, _) {
                            final t =
                                Curves.easeOutCubic.transform(_drawAnimCtrl.value);
                            return Align(
                              alignment: Alignment(
                                -0.82 + t * 0.95,
                                0.85 - (1 - (2 * t - 1) * (2 * t - 1)) * 0.18,
                              ),
                              child: Transform.scale(
                                scale: 0.72 + t * 0.3,
                                child: Opacity(
                                  opacity: (1.0 - t * 0.25).clamp(0.0, 1.0),
                                  child: Container(
                                    width: 62,
                                    height: 88,
                                    decoration: BoxDecoration(
                                      color: cnFactionColor(me.faction),
                                      borderRadius: BorderRadius.circular(9),
                                      border:
                                          Border.all(color: cnGold, width: 2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: cnGold.withValues(alpha: 0.6),
                                          blurRadius: 14,
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: Image.asset(
                                        me.faction.tokenAssetPath,
                                        width: 28,
                                        height: 28,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                  // Camada de voo direcional de cartas jogadas/usadas/descartadas com nome de quem usou
                  CardDrawFlightOverlay(controller: _flightCtrl),

                  // Sobreposição discreta estilo Discord na lateral
                  SharedDiscordVoiceOverlay(session: widget.controller),
                ],
              ),
            ),
            ),
          ),
        ),
        );
      },
    );
  }

  Widget _buildTopHud(CnState state, CnPlayer me, int myTeam, int enemyTeam) {
    final phaseLabel = _phaseName(state.phase);
    final isMyTurn = state.activeTeamIndex == myTeam;
    final phaseColor = isMyTurn ? cnPrimary : const Color(0xFFF97316);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: const BoxDecoration(
        color: Color(0xFF101720),
        border: Border(bottom: BorderSide(color: NoirTheme.border)),
      ),
      child: Row(
        children: [
          IconButton(
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            padding: EdgeInsets.zero,
            tooltip: 'Sair',
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
            onPressed: _confirmExit,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 3,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: phaseColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: phaseColor),
                      ),
                      child: Text(
                        'T${state.turnNumber} • $phaseLabel',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: phaseColor,
                        ),
                      ),
                    ),
                    if (state.phase != CnPhase.lobby &&
                        state.phase != CnPhase.gameOver)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: (state.apRemaining > 0
                                  ? cnGold
                                  : NoirTheme.crimsonGlow)
                              .withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: state.apRemaining > 0
                                ? cnGold
                                : NoirTheme.crimsonGlow,
                          ),
                        ),
                        child: Text(
                          '⚡ Ações: ${state.apRemaining}/${state.apPerTurn}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: state.apRemaining > 0
                                ? cnGold
                                : NoirTheme.crimsonGlow,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 8,
                  children: [
                    Text(
                      '${me.faction.shortName} Nv.${me.level}/8',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: cnFactionColor(me.faction),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(CnCatalog.gold1TokenPath,
                            width: 12, height: 12),
                        const SizedBox(width: 2),
                        Text(
                          '${state.goldForTeam(myTeam)}/${state.maxGold}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: cnGold,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Inimigo: ${state.goldForTeam(enemyTeam)} ouro',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: NoirTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            tooltip: 'Tabuleiro do Sábio & Ações de Facção',
            icon: Image.asset(me.faction.tokenAssetPath, width: 20, height: 20),
            onPressed: () => _openSageBoardSheet(state, me),
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            tooltip: 'Mercados (Elementais & Comandos)',
            icon: const Icon(Icons.storefront_rounded, color: cnGold, size: 20),
            onPressed: () => _openMarketsSheet(state, me),
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            tooltip: 'Histórico',
            icon: const Icon(Icons.receipt_long_rounded, size: 19),
            onPressed: () => _openLogSheet(state),
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            tooltip: 'Regras PT-BR',
            icon:
                const Icon(Icons.menu_book_rounded, color: cnPrimary, size: 19),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CnRulesScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormationSection({
    required CnState state,
    required CnFormation form,
    required int teamId,
    required bool isOwn,
    required String title,
  }) {
    final rowsOrder = isOwn ? const [1, 2, 3] : const [3, 2, 1];
    final choice = state.pendingChoice;
    final isChoosingSlotOnThisTeam = ((state.phase == CnPhase.waitingChoice &&
                choice?.chooserPlayerId == widget.controller.selfId) ||
            (state.phase == CnPhase.mandatoryShift &&
                choice?.targetTeamId == widget.controller.myTeamId)) &&
        choice != null &&
        choice.targetTeamId == teamId &&
        (choice.kind == CnChoiceKind.chooseSlot ||
            choice.kind == CnChoiceKind.chooseMultipleSlots);

    final daybreakReadySlots =
        isOwn ? widget.controller.availableDaybreakSlots : const <CnSlotCoord>[];

    // Se estiver invocando um Elemental selecionado da mão na Fase II
    final selectedCard = _findSelectedHandCard(widget.controller.selfPlayer);
    final isSummoningHere = isOwn &&
        state.phase == CnPhase.phase2Actions &&
        widget.controller.isMyTeamTurn &&
        state.apRemaining > 0 &&
        selectedCard != null &&
        selectedCard.isElemental;
    final openSummonSlots =
        isSummoningHere ? form.openSlotsInFrontMostRow : const <CnSlotCoord>[];

    // Se estiver no modo Trocar Conectados
    final swapConnected = (isOwn && _swapMode && _swapFirstSlot != null)
        ? form.connectedCoords(_swapFirstSlot!)
        : const <CnSlotCoord>[];

    final cardW = state.isFourPlayer ? 54.0 : 76.0;
    final cardH = state.isFourPlayer ? 76.0 : 106.0;

    // Formação de Elementais apoiada diretamente na clareira ancestral (sem caixas retangulares opacas)
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Column(
        children: [
          TabletopFloatingLabel(
            text: title,
            color: isOwn ? cnPrimary : const Color(0xFFFCA5A5),
          ),
          const SizedBox(height: 6),
          for (final rowNum in rowsOrder) ...[
            _buildFormationRow(
              rowNum: rowNum,
              units: form.rowList(rowNum),
              cardW: cardW,
              cardH: cardH,
              isOwn: isOwn,
              daybreakReadySlots: daybreakReadySlots,
              openSummonSlots: openSummonSlots,
              isChoosingSlot: isChoosingSlotOnThisTeam,
              allowedChoiceSlots: choice?.allowedSlots ?? const [],
              isMultiChoice: choice?.kind == CnChoiceKind.chooseMultipleSlots,
              swapConnected: swapConnected,
              onSlotTap: (coord, unit) => _handleSlotTap(
                state: state,
                coord: coord,
                unit: unit,
                isOwn: isOwn,
                isChoosingSlot: isChoosingSlotOnThisTeam,
                isSummoningHere: isSummoningHere,
                openSummonSlots: openSummonSlots,
                daybreakReadySlots: daybreakReadySlots,
                selectedCard: selectedCard,
              ),
            ),
            if (rowNum != rowsOrder.last) const SizedBox(height: 5),
          ],
        ],
      ),
    );
  }

  Widget _buildFormationRow({
    required int rowNum,
    required List<CnBoardUnit?> units,
    required double cardW,
    required double cardH,
    required bool isOwn,
    required List<CnSlotCoord> daybreakReadySlots,
    required List<CnSlotCoord> openSummonSlots,
    required bool isChoosingSlot,
    required List<CnSlotCoord> allowedChoiceSlots,
    required bool isMultiChoice,
    required List<CnSlotCoord> swapConnected,
    required void Function(CnSlotCoord coord, CnBoardUnit? unit) onSlotTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 22,
          margin: const EdgeInsets.only(right: 4),
          child: Text(
            'F$rowNum',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              color: NoirTheme.textSecondary,
            ),
          ),
        ),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int col = 0; col < units.length; col++) ...[
                  Builder(builder: (context) {
                    final coord = CnSlotCoord(rowNum, col);
                    final unit = units[col];
                    final isAllowedChoice =
                        isChoosingSlot && allowedChoiceSlots.contains(coord);
                    final isMultiPicked = _multiSlotPicks.contains(coord);
                    final isSummonTarget = openSummonSlots.contains(coord);
                    final isDaybreak = daybreakReadySlots.contains(coord);
                    final isSwapOrigin = isOwn && _swapFirstSlot == coord;
                    final isSwapCand = isOwn &&
                        _swapMode &&
                        _swapFirstSlot != null &&
                        swapConnected.contains(coord) &&
                        unit != null;

                    if (unit == null) {
                      return GestureDetector(
                        onTap: () => onSlotTap(coord, null),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: cardW,
                          height: cardH,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: isSummonTarget
                                ? cnPrimary.withValues(alpha: 0.25)
                                : Colors.white.withValues(alpha: 0.04),
                            border: Border.all(
                              color: isSummonTarget
                                  ? cnPrimary
                                  : Colors.white.withValues(alpha: 0.14),
                              width: isSummonTarget ? 2.4 : 1,
                            ),
                          ),
                          child: Center(
                            child: isSummonTarget
                                ? const Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.add_circle_rounded,
                                          color: cnPrimary, size: 22),
                                      Text(
                                        'INVOCAR',
                                        style: TextStyle(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w900,
                                          color: cnPrimary,
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    'Vazio',
                                    style: TextStyle(
                                      fontSize: 9,
                                      color:
                                          Colors.white.withValues(alpha: 0.28),
                                    ),
                                  ),
                          ),
                        ),
                      );
                    }

                    return CnCardTile(
                      card: unit.card,
                      boardUnit: unit,
                      width: cardW,
                      height: cardH,
                      selected: isSwapOrigin || isMultiPicked,
                      highlighted: isAllowedChoice || isSwapCand,
                      highlightColor: isAllowedChoice
                          ? cnGold
                          : (isSwapCand ? cnDropletColor : null),
                      daybreakReady: isDaybreak,
                      dimmed: unit.attackedThisTurn && isOwn,
                      badgeText: isMultiPicked
                          ? 'SELECIONADO'
                          : (isAllowedChoice ? 'ESCOLHER' : null),
                      onTap: () => onSlotTap(coord, unit),
                    );
                  }),
                  if (col < units.length - 1) const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _handleSlotTap({
    required CnState state,
    required CnSlotCoord coord,
    required CnBoardUnit? unit,
    required bool isOwn,
    required bool isChoosingSlot,
    required bool isSummoningHere,
    required List<CnSlotCoord> openSummonSlots,
    required List<CnSlotCoord> daybreakReadySlots,
    required CnCard? selectedCard,
  }) {
    // 1) Avanço obrigatório ou escolha pendente de espaço
    if (isChoosingSlot) {
      final choice = state.pendingChoice!;
      if (!choice.allowedSlots.contains(coord)) return;
      if (state.phase == CnPhase.mandatoryShift) {
        widget.controller.submitMandatoryShift(coord);
        return;
      }
      if (choice.kind == CnChoiceKind.chooseSlot) {
        widget.controller.submitChoice(selectedSlots: [coord]);
        return;
      }
      if (choice.kind == CnChoiceKind.chooseMultipleSlots) {
        setState(() {
          if (_multiSlotPicks.contains(coord)) {
            _multiSlotPicks.remove(coord);
          } else if (_multiSlotPicks.length < choice.maxCount) {
            _multiSlotPicks.add(coord);
          }
        });
        return;
      }
    }

    // 2) Fase I: Amanhecer
    if (isOwn &&
        state.phase == CnPhase.phase1Daybreak &&
        daybreakReadySlots.contains(coord)) {
      widget.controller.activateDaybreak(coord);
      return;
    }

    // 3) Fase II: Invocar Elemental selecionado da mão
    if (isSummoningHere &&
        unit == null &&
        selectedCard != null &&
        openSummonSlots.contains(coord)) {
      widget.controller.summonElemental(selectedCard.id, coord);
      setState(() => _selectedHandCardId = null);
      return;
    }

    // 4) Fase II: Modo Trocar 2 Conectados (1 AP)
    if (isOwn && _swapMode && unit != null) {
      if (_swapFirstSlot == null) {
        setState(() => _swapFirstSlot = coord);
        return;
      }
      if (_swapFirstSlot == coord) {
        setState(() => _swapFirstSlot = null);
        return;
      }
      widget.controller.swapUnits(_swapFirstSlot!, coord);
      setState(() {
        _swapMode = false;
        _swapFirstSlot = null;
      });
      return;
    }

    // 5) Padrão: abrir zoom arrastável para os lados percorrendo todos os Elementais da formação
    if (unit != null) {
      final form = state.formationForTeam(
          isOwn ? widget.controller.myTeamId : widget.controller.enemyTeamId);
      final occupied = form.occupiedEntries;
      final cards = occupied.map((e) => e.unit.card).toList();
      final unitsByCardId = {
        for (final e in occupied) e.unit.card.id: e.unit,
      };
      final idx = occupied.indexWhere((e) => e.coord == coord);
      showCnSwipeableCardZoom(
        context,
        cards: cards,
        initialIndex: idx < 0 ? 0 : idx,
        unitsByCardId: unitsByCardId,
        actionLabelFor: (c, i) {
          final entry = occupied[i];
          if (isOwn &&
              state.phase == CnPhase.phase1Daybreak &&
              daybreakReadySlots.contains(entry.coord)) {
            return 'Ativar Amanhecer';
          }
          return null;
        },
        onActionFor: (c, i) {
          final entry = occupied[i];
          if (isOwn &&
              state.phase == CnPhase.phase1Daybreak &&
              daybreakReadySlots.contains(entry.coord)) {
            return () => widget.controller.activateDaybreak(entry.coord);
          }
          return null;
        },
      );
    }
  }

  Widget _buildTurnPlaysRibbon(
    CnState state, {
    List<CnTurnCardPlay>? overridePlays,
    bool isHeldFromPrevTurn = false,
  }) {
    final plays = (overridePlays ?? state.turnCardPlays).reversed.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (isHeldFromPrevTurn && _prevTurnPlaysHold.caption != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: CardClearHoldPill(
              identity: GameVisualIdentity.commandNature,
              caption: _prevTurnPlaysHold.caption!,
              duration: _prevTurnPlaysHold.duration,
              holdSeq: _prevTurnPlaysHold.holdSeq,
              accentColor: const Color(0xFFF97316),
              onDismiss: _prevTurnPlaysHold.clearNow,
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: TabletopFloatingLabel(
              text: 'CARTAS UTILIZADAS NESTE TURNO',
              color: Color(0xFFFDBA74),
            ),
          ),
        SizedBox(
          height: 36,
          child: ScrollConfiguration(
            behavior: const _InvisibleDragScrollBehavior(),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: plays.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, i) {
                final p = plays[i];
                final color = p.destination == 'attack'
                    ? const Color(0xFFF97316)
                    : (p.destination == 'instant'
                        ? const Color(0xFFA855F7)
                        : (p.destination == 'formation' ? cnPrimary : cnGold));
                return CardPlayActorPill(
                  actorName: p.playerName,
                  actionVerb: p.verbLabel,
                  cardName: p.cardName,
                  cardAssetPath: p.cardAssetPath,
                  accentColor: color,
                  onTap: () => showSwipeableCardZoom(
                    context,
                    initialIndex: i,
                    items: [
                      for (final x in plays)
                        SwipeableZoomCardItem(
                          title: x.cardName,
                          assetPath: x.cardAssetPath,
                          subtitle:
                              '${x.playerName} ${x.verbLabel} ${x.cardName} neste turno.',
                          accentColor: color,
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCenterCommandPanel(
    CnState state,
    CnPlayer me,
    bool isMyTurn,
    CnFormation myForm,
  ) {
    // A) Janela Instantânea (0 AP)
    if (state.phase == CnPhase.instantWindow && state.pendingCombat != null) {
      final combat = state.pendingCombat!;
      final eligible = widget.controller.myEligibleInstants;
      return _PanelBox(
        borderColor: const Color(0xFFA855F7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '⚡ JANELA INSTANTÂNEA (0 AP) • ${combat.commandCard.name}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12.5,
                color: Color(0xFFD8B4FE),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Dano entrando antes dos escudos: ${combat.rawIncomingBeforeShields} '
              '(Base ${combat.baseDamage} + Impulsos ${combat.attackerBoosts} − Redução ${combat.instantReduction})',
              style: const TextStyle(fontSize: 12),
            ),
            if (eligible.isNotEmpty) ...[
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final card in eligible) ...[
                      CnCardTile(
                        card: card,
                        width: 74,
                        height: 102,
                        highlighted: true,
                        highlightColor: const Color(0xFFA855F7),
                        onTap: () => widget.controller.playInstant(card.id),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: widget.controller.passInstant,
                icon: const Icon(Icons.skip_next_rounded, size: 18),
                label: const Text('Passar (Não jogar Instantâneo)'),
              ),
            ] else
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Aguardando resposta instantânea do time defensor...',
                  style: TextStyle(fontSize: 11.5, color: NoirTheme.textSecondary),
                ),
              ),
          ],
        ),
      );
    }

    // B) Avanço Obrigatório (Shift)
    if (state.phase == CnPhase.mandatoryShift && state.pendingChoice != null) {
      return _PanelBox(
        borderColor: cnGold,
        child: Text(
          '⚠️ ${state.pendingChoice!.prompt}',
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 12.5,
            color: cnGold,
          ),
        ),
      );
    }

    // C) Escolha Pendente (WaitingChoice)
    if (state.phase == CnPhase.waitingChoice && state.pendingChoice != null) {
      final choice = state.pendingChoice!;
      final isMine = choice.chooserPlayerId == widget.controller.selfId;
      return _PanelBox(
        borderColor: cnGold,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              choice.prompt,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12.5,
                color: cnGold,
              ),
            ),
            if (!isMine)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Aguardando a decisão do outro jogador...',
                  style:
                      TextStyle(fontSize: 11.5, color: NoirTheme.textSecondary),
                ),
              )
            else ...[
              const SizedBox(height: 8),
              if (choice.kind == CnChoiceKind.chooseOption)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (int i = 0; i < choice.options.length; i++)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: cnPrimary,
                          foregroundColor: Colors.black,
                        ),
                        onPressed: () => widget.controller
                            .submitChoice(selectedOptionIndex: i),
                        child: Text(
                          choice.options[i],
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ),
                  ],
                ),
              if (choice.kind == CnChoiceKind.chooseHandCards ||
                  choice.kind == CnChoiceKind.chooseDiscardCard) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final card in choice.selectableCards) ...[
                        CnCardTile(
                          card: card,
                          width: 74,
                          height: 102,
                          selected: _multiCardPicks.contains(card.id),
                          highlighted: true,
                          highlightColor: cnGold,
                          badgeText:
                              _multiCardPicks.contains(card.id) ? 'OK' : null,
                          onTap: () {
                            setState(() {
                              if (_multiCardPicks.contains(card.id)) {
                                _multiCardPicks.remove(card.id);
                              } else if (_multiCardPicks.length <
                                  choice.maxCount) {
                                _multiCardPicks.add(card.id);
                              }
                            });
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cnGold,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: _multiCardPicks.length >= choice.minCount
                      ? () => widget.controller.submitChoice(
                          selectedCardIds: _multiCardPicks.toList())
                      : null,
                  child: Text(
                    'Confirmar (${_multiCardPicks.length}/${choice.maxCount})',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
              if (choice.kind == CnChoiceKind.chooseMultipleSlots)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cnGold,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: _multiSlotPicks.length >= choice.minCount
                      ? () => widget.controller.submitChoice(
                          selectedSlots: _multiSlotPicks.toList())
                      : null,
                  child: Text(
                    'Confirmar ${_multiSlotPicks.length} espaço(s) selecionado(s)',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              if (choice.optional)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () =>
                        widget.controller.submitChoice(skip: true),
                    child: const Text('Cancelar / Pular'),
                  ),
                ),
            ],
          ],
        ),
      );
    }

    // D) Barra normal das 4 fases do turno
    final activeTeamNames = state
        .teamPlayers(state.activeTeamIndex)
        .map((p) => p.name)
        .join(' & ');
    final dynamicBanner = state.phase == CnPhase.phase2Actions
        ? (state.apRemaining > 0
            ? 'FASE II • AÇÕES ($activeTeamNames): você ainda pode fazer ${state.apRemaining} ação(ões) (Invocar, Comando, Trocar, Comprar ou Facção).'
            : 'FASE II • AÇÕES ($activeTeamNames): 0 ações restantes! Avance para os Mercados (Fase III).')
        : state.statusBanner;

    return _PanelBox(
      borderColor: isMyTurn ? cnPrimary : NoirTheme.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildRemainingActionsBar(state, isMyTurn, activeTeamNames),
          const SizedBox(height: 6),
          Text(
            dynamicBanner,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
          if (isMyTurn) ...[
            const SizedBox(height: 8),
            if (state.phase == CnPhase.phase1Daybreak)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (widget.controller.availableDaybreakSlots.isNotEmpty)
                    const Chip(
                      avatar: Icon(Icons.wb_sunny_rounded,
                          color: cnGold, size: 16),
                      label: Text(
                        'Toque nos Elementais com Sol dourado para ativar!',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cnPrimary,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: widget.controller.endPhase1,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                    label: const Text(
                      'Avançar para Fase II (Ações)',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            if (state.phase == CnPhase.phase2Actions)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          _swapMode ? cnGold : cnDropletColor,
                      side: BorderSide(
                          color: _swapMode ? cnGold : cnDropletColor),
                    ),
                    onPressed: state.apRemaining > 0
                        ? () => setState(() {
                              _swapMode = !_swapMode;
                              _swapFirstSlot = null;
                              _selectedHandCardId = null;
                            })
                        : null,
                    icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                    label: Text(
                      _swapMode
                          ? (_swapFirstSlot == null
                              ? 'Toque no 1º Elemental'
                              : 'Toque em um conectado')
                          : 'Trocar (1 AP)',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: cnFactionColor(me.faction),
                      side: BorderSide(color: cnFactionColor(me.faction)),
                    ),
                    onPressed: () => _openSageBoardSheet(state, me),
                    icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                    label: Text(
                      'Facção Nv.${me.level}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cnGold,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: widget.controller.endPhase2,
                    icon: const Icon(Icons.storefront_rounded, size: 16),
                    label: const Text(
                      'Ir para Mercados (Fase III)',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            if (state.phase == CnPhase.phase3Markets)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cnGold,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () => _openMarketsSheet(state, me),
                    icon: const Icon(Icons.storefront_rounded, size: 17),
                    label: Text(
                      'Abrir Mercados (${state.goldForTeam(me.teamId)} ouro)',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: widget.controller.endPhase3,
                    icon: const Icon(Icons.cleaning_services_rounded, size: 16),
                    label: const Text('Ir para Limpeza (Fase IV)'),
                  ),
                ],
              ),
            if (state.phase == CnPhase.phase4Cleanup)
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: cnGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: cnGold),
                ),
                child: Text(
                  state.cleanupDonePlayerIds.contains(me.id)
                      ? 'Limpeza concluída! Aguardando colega concluir a limpeza...'
                      : 'LIMPEZA DE MÃO: toque nas cartas abaixo que deseja descartar '
                          '(ficará com ${me.hand.length - _cleanupDiscardIds.length} na mão; máx. 5) '
                          'e CLIQUE NO BARALHO à esquerda para recomprar até 5!',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: cnGold,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildRemainingActionsBar(
    CnState state,
    bool isMyTurn,
    String activeTeamNames,
  ) {
    final rem = state.apRemaining;
    final total = state.apPerTurn;
    final accent = rem > 0
        ? (isMyTurn ? cnGold : const Color(0xFFF97316))
        : NoirTheme.crimsonGlow;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.78), width: 1.3),
      ),
      child: Row(
        children: [
          Icon(Icons.bolt_rounded, size: 17, color: accent),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              'AÇÕES RESTANTES ($activeTeamNames): $rem / $total',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: accent,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < total; i++)
                Container(
                  width: 11,
                  height: 11,
                  margin: const EdgeInsets.only(left: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < rem ? accent : Colors.transparent,
                    border: Border.all(
                      color: i < rem
                          ? accent
                          : Colors.white.withValues(alpha: 0.3),
                      width: 1.4,
                    ),
                    boxShadow: i < rem
                        ? [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.55),
                              blurRadius: 5,
                            ),
                          ]
                        : null,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTeammateHandStrip(CnPlayer mate) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: NoirTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cnFactionColor(mate.faction).withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mão do Colega • ${mate.name} (${mate.faction.shortName} Nv.${mate.level}) — ${mate.hand.length} cartas',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: cnFactionColor(mate.faction),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 76,
            child: ScrollConfiguration(
              behavior: const _InvisibleDragScrollBehavior(),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: mate.hand.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, i) => CnCardTile(
                  card: mate.hand[i],
                  width: 54,
                  height: 74,
                  onTap: () => showCnSwipeableCardZoom(
                    context,
                    cards: mate.hand,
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

  Widget _buildBottomHandDock(
    CnState state,
    CnPlayer me,
    bool isMyTurn,
    CnFormation myForm,
  ) {
    final selectedCard = _findSelectedHandCard(me);
    final mustDrawCleanup = widget.controller.mustDrawOrCleanupNow;
    final canDrawPhase2 =
        isMyTurn && state.phase == CnPhase.phase2Actions && state.apRemaining > 0;

    return ThemedPlayerHandTray(
      identity: GameVisualIdentity.commandNature,
      isActiveTurn: isMyTurn,
      highlightColor: cnPrimary,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Barra rápida de ação para a carta selecionada na mão
          if (selectedCard != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      selectedCard.isElemental &&
                              state.phase == CnPhase.phase2Actions
                          ? 'Invocar ${selectedCard.name}: toque no espaço verde da sua formação (1 AP).'
                          : '${selectedCard.name} • ${selectedCard.kind.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: cnGold,
                      ),
                    ),
                  ),
                  if (isMyTurn &&
                      state.phase == CnPhase.phase2Actions &&
                      selectedCard.isCommand &&
                      selectedCard.kind != CnCardKind.instantCommand)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cnPrimary,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                      ),
                      onPressed: state.apRemaining > 0
                          ? () {
                              widget.controller.playCommand(selectedCard.id);
                              setState(() => _selectedHandCardId = null);
                            }
                          : null,
                      child: const Text(
                        'Jogar (1 AP)',
                        style: TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 11.5),
                      ),
                    ),
                  if (isMyTurn && state.phase == CnPhase.phase3Markets)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cnGold,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                      ),
                      onPressed: () {
                        widget.controller.sellHandCard(selectedCard.id);
                        setState(() => _selectedHandCardId = null);
                      },
                      child: Text(
                        'Vender (+${selectedCard.sellValue} ouro)',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 11.5),
                      ),
                    ),
                  IconButton(
                    constraints:
                        const BoxConstraints(minWidth: 32, minHeight: 32),
                    padding: EdgeInsets.zero,
                    tooltip: 'Ampliar carta',
                    icon: const Icon(Icons.zoom_in_rounded,
                        color: Colors.white70, size: 20),
                    onPressed: () => _openHandSwipeZoom(
                      state: state,
                      me: me,
                      isMyTurn: isMyTurn,
                      myForm: myForm,
                      initialIndex: me.hand
                          .indexWhere((c) => c.id == selectedCard.id)
                          .clamp(0, me.hand.length - 1),
                    ),
                  ),
                ],
              ),
            ),

          SizedBox(
            height: 114,
            child: Row(
              children: [
                // Baralho pessoal clicável + botão Descarte
                Column(
                  key: _deckKey,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: CnDeckPileWidget(
                        deckCount: me.effectiveDeckCount,
                        faction: me.faction,
                        highlightDraw: mustDrawCleanup,
                        label: canDrawPhase2 ? '1 AP' : 'BARALHO',
                        onTap: () {
                          if (mustDrawCleanup) {
                            widget.controller.finishCleanup(
                              discardCardIds: _cleanupDiscardIds.toList(),
                            );
                          } else if (canDrawPhase2) {
                            widget.controller.drawAction();
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Você pode comprar cartas clicando no baralho na Fase II (1 AP) ou na Fase IV (Limpeza).',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 6),
                InkWell(
                  key: _discardKey,
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _openDiscardSheet(me),
                  child: Container(
                    width: 44,
                    height: 102,
                    decoration: BoxDecoration(
                      color: NoirTheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: NoirTheme.border),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.layers_rounded,
                            size: 18, color: NoirTheme.textSecondary),
                        const SizedBox(height: 3),
                        Text(
                          '${me.discard.length}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w900, fontSize: 13),
                        ),
                        const Text(
                          'DESC',
                          style: TextStyle(
                              fontSize: 8, color: NoirTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Mão com rolagem horizontal arrastável e barra invisível!
                Expanded(
                  key: _handKey,
                  child: me.hand.isEmpty
                      ? const Center(
                          child: Text(
                            'Sua mão está vazia.',
                            style: TextStyle(
                              fontSize: 12,
                              color: NoirTheme.textSecondary,
                            ),
                          ),
                        )
                      : ScrollConfiguration(
                          behavior: const _InvisibleDragScrollBehavior(),
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 4),
                            itemCount: me.hand.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, idx) {
                              final card = me.hand[idx];
                              final isCleanupMarked =
                                  _cleanupDiscardIds.contains(card.id);
                              final isSelected =
                                  _selectedHandCardId == card.id ||
                                      isCleanupMarked;
                              return CnCardTile(
                                card: card,
                                width: 78,
                                height: 106,
                                selected: isSelected,
                                highlightColor: isCleanupMarked
                                    ? NoirTheme.crimsonGlow
                                    : null,
                                badgeText: isCleanupMarked
                                    ? 'DESCARTAR'
                                    : (state.phase == CnPhase.phase3Markets &&
                                            isMyTurn
                                        ? '+${card.sellValue}g'
                                        : null),
                                onLongPress: () => _openHandSwipeZoom(
                                  state: state,
                                  me: me,
                                  isMyTurn: isMyTurn,
                                  myForm: myForm,
                                  initialIndex: idx,
                                ),
                                onTap: () {
                                  if (mustDrawCleanup) {
                                    setState(() {
                                      if (_cleanupDiscardIds
                                          .contains(card.id)) {
                                        _cleanupDiscardIds.remove(card.id);
                                      } else {
                                        _cleanupDiscardIds.add(card.id);
                                      }
                                    });
                                    return;
                                  }
                                  if (card.kind == CnCardKind.instantCommand &&
                                      state.phase == CnPhase.phase2Actions) {
                                    _openHandSwipeZoom(
                                      state: state,
                                      me: me,
                                      isMyTurn: isMyTurn,
                                      myForm: myForm,
                                      initialIndex: idx,
                                    );
                                    return;
                                  }
                                  setState(() {
                                    _swapMode = false;
                                    _swapFirstSlot = null;
                                    _selectedHandCardId =
                                        _selectedHandCardId == card.id
                                            ? null
                                            : card.id;
                                  });
                                },
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openHandSwipeZoom({
    required CnState state,
    required CnPlayer me,
    required bool isMyTurn,
    required CnFormation myForm,
    required int initialIndex,
  }) {
    final openSlots = myForm.openSlotsInFrontMostRow;
    showCnSwipeableCardZoom(
      context,
      cards: me.hand,
      initialIndex: initialIndex,
      actionLabelFor: (card, _) {
        if (isMyTurn &&
            state.phase == CnPhase.phase2Actions &&
            state.apRemaining > 0) {
          if (card.isElemental && openSlots.isNotEmpty) {
            return 'Invocar na F${openSlots.first.row} (1 AP)';
          }
          if (card.isCommand && card.kind != CnCardKind.instantCommand) {
            return 'Usar Carta (1 AP)';
          }
        }
        if (isMyTurn && state.phase == CnPhase.phase3Markets) {
          return 'Vender (+${card.sellValue} ouro)';
        }
        if (widget.controller.mustDrawOrCleanupNow) {
          return _cleanupDiscardIds.contains(card.id)
              ? 'Desmarcar Descarte'
              : 'Marcar para Descartar';
        }
        return null;
      },
      onActionFor: (card, _) {
        if (isMyTurn &&
            state.phase == CnPhase.phase2Actions &&
            state.apRemaining > 0) {
          if (card.isElemental && openSlots.isNotEmpty) {
            return () {
              widget.controller.summonElemental(card.id, openSlots.first);
              setState(() => _selectedHandCardId = null);
            };
          }
          if (card.isCommand && card.kind != CnCardKind.instantCommand) {
            return () {
              widget.controller.playCommand(card.id);
              setState(() => _selectedHandCardId = null);
            };
          }
        }
        if (isMyTurn && state.phase == CnPhase.phase3Markets) {
          return () {
            widget.controller.sellHandCard(card.id);
            setState(() => _selectedHandCardId = null);
          };
        }
        if (widget.controller.mustDrawOrCleanupNow) {
          return () {
            setState(() {
              if (_cleanupDiscardIds.contains(card.id)) {
                _cleanupDiscardIds.remove(card.id);
              } else {
                _cleanupDiscardIds.add(card.id);
              }
            });
          };
        }
        return null;
      },
      blockedReasonFor: (card, _) {
        if (card.kind == CnCardKind.instantCommand &&
            state.phase == CnPhase.phase2Actions) {
          return 'Instantâneos (0 AP) são jogados automaticamente quando a Janela Instantânea abrir no turno inimigo.';
        }
        return null;
      },
    );
  }

  Widget _buildGameOverView(CnState state, int myTeam) {
    final won = state.winnerTeamId == myTeam;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                  color: won ? cnGold : NoirTheme.crimsonGlow, width: 2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    won
                        ? Icons.emoji_events_rounded
                        : Icons.shield_outlined,
                    size: 56,
                    color: won ? cnGold : NoirTheme.crimsonGlow,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    won ? 'VITÓRIA ELEMENTAL!' : 'DERROTA NA ARENA',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: won ? cnGold : NoirTheme.crimsonGlow,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.winReason ?? 'Partida encerrada.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 18),
                  if (widget.controller.isHost)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cnPrimary,
                        foregroundColor: Colors.black,
                        minimumSize: const Size.fromHeight(46),
                      ),
                      onPressed: widget.controller.playAgain,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text(
                        'JOGAR NOVAMENTE',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                    ),
                    onPressed: _confirmExit,
                    child: const Text('Voltar ao Hub'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openMarketsSheet(CnState initialState, CnPlayer me) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: NoirTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final state = widget.controller.state ?? initialState;
          final gold = state.goldForTeam(me.teamId);
          final canBuyNow = state.phase == CnPhase.phase3Markets &&
              state.activeTeamIndex == me.teamId;
          final hasOpenSlot = state
              .formationForTeam(me.teamId)
              .openSlotsInFrontMostRow
              .isNotEmpty;

          return DraggableScrollableSheet(
            initialChildSize: 0.78,
            minChildSize: 0.5,
            maxChildSize: 0.94,
            expand: false,
            builder: (_, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Mercados Elementais',
                        style:
                            TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Chip(
                      avatar: Image.asset(CnCatalog.gold1TokenPath,
                          width: 16, height: 16),
                      label: Text(
                        '$gold / ${state.maxGold} ouro',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, color: cnGold),
                      ),
                    ),
                  ],
                ),
                if (!canBuyNow)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Visualização (compras, vendas e atualizações são feitas na Fase III do seu turno).',
                      style: TextStyle(
                          fontSize: 12, color: NoirTheme.textSecondary),
                    ),
                  ),

                // Mercado de Elementais
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Mercado de Elementais (Restam ${state.effectiveElementalDeckCount})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: cnPrimary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: (canBuyNow && gold >= 1)
                          ? () => widget.controller
                              .refreshMarket(isElementalMarket: true)
                          : null,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Atualizar (1g)'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    for (int i = 0; i < state.elementalMarketOpen.length; i++)
                      _MarketCardColumn(
                        card: state.elementalMarketOpen[i],
                        canBuy: canBuyNow &&
                            gold >= state.elementalMarketOpen[i].cost,
                        canDirectSummon: canBuyNow &&
                            hasOpenSlot &&
                            gold >= state.elementalMarketOpen[i].cost + 2,
                        onZoom: () => showCnSwipeableCardZoom(
                          context,
                          cards: state.elementalMarketOpen,
                          initialIndex: i,
                          actionLabelFor: (c, idx) =>
                              (canBuyNow && gold >= c.cost)
                                  ? 'Comprar (${c.cost}g)'
                                  : null,
                          onActionFor: (c, idx) => (canBuyNow && gold >= c.cost)
                              ? () => widget.controller.buyMarketCard(
                                    isElementalMarket: true,
                                    openIndex: idx,
                                  )
                              : null,
                        ),
                        onBuy: () => widget.controller.buyMarketCard(
                          isElementalMarket: true,
                          openIndex: i,
                        ),
                        onDirectSummon: () => widget.controller.buyMarketCard(
                          isElementalMarket: true,
                          openIndex: i,
                          directSummon: true,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),

                // Mercado de Comandos
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Mercado de Comandos (Restam ${state.effectiveCommandDeckCount})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: cnDropletColor,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: (canBuyNow && gold >= 1)
                          ? () => widget.controller
                              .refreshMarket(isElementalMarket: false)
                          : null,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Atualizar (1g)'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    for (int i = 0; i < state.commandMarketOpen.length; i++)
                      _MarketCardColumn(
                        card: state.commandMarketOpen[i],
                        canBuy: canBuyNow &&
                            gold >= state.commandMarketOpen[i].cost,
                        canDirectSummon: false,
                        onZoom: () => showCnSwipeableCardZoom(
                          context,
                          cards: state.commandMarketOpen,
                          initialIndex: i,
                          actionLabelFor: (c, idx) =>
                              (canBuyNow && gold >= c.cost)
                                  ? 'Comprar (${c.cost}g)'
                                  : null,
                          onActionFor: (c, idx) => (canBuyNow && gold >= c.cost)
                              ? () => widget.controller.buyMarketCard(
                                    isElementalMarket: false,
                                    openIndex: idx,
                                  )
                              : null,
                        ),
                        onBuy: () => widget.controller.buyMarketCard(
                          isElementalMarket: false,
                          openIndex: i,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openSageBoardSheet(CnState state, CnPlayer me) {
    final actions = CnCatalog.factionActionsFor(me.faction);
    final canUseNow = state.phase == CnPhase.phase2Actions &&
        state.activeTeamIndex == me.teamId &&
        state.apRemaining > 0 &&
        !state.factionActionUsedThisTurn &&
        !me.sageDefeated;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: NoirTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.45,
        maxChildSize: 0.94,
        expand: false,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Image.asset(me.faction.tokenAssetPath, width: 30, height: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${me.faction.sageName} • Nível ${me.level}/8',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: cnFactionColor(me.faction),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(me.faction.boardAssetPath, fit: BoxFit.cover),
            ),
            const SizedBox(height: 12),
            Text(
              'Ações de Facção (1 AP • máx. 1 por turno${state.factionActionUsedThisTurn ? " — JÁ USADA NESTE TURNO" : ""})',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
            ),
            const SizedBox(height: 8),
            for (final act in actions) ...[
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(
                    act.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: me.level >= act.unlockLevel
                          ? cnFactionColor(me.faction)
                          : NoirTheme.textSecondary,
                    ),
                  ),
                  subtitle: Text(
                    act.description,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cnFactionColor(me.faction),
                      foregroundColor: Colors.black,
                    ),
                    onPressed: (canUseNow && me.level >= act.unlockLevel)
                        ? () {
                            Navigator.of(ctx).pop();
                            widget.controller.useFactionAction(act.unlockLevel);
                          }
                        : null,
                    child: Text(
                        me.level >= act.unlockLevel ? 'Usar' : 'Nv.${act.unlockLevel}'),
                  ),
                ),
              ),
            ],
            if (me.championsOnBoard.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Campeões aguardando desbloqueio no Tabuleiro:',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in me.championsOnBoard.entries)
                    CnCardTile(
                      card: entry.value,
                      width: 82,
                      height: 114,
                      badgeText: 'Nv.${entry.key}',
                      onTap: () => showCnCardZoomDialog(context, entry.value),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openDiscardSheet(CnPlayer me) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: NoirTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Sua Pilha de Descarte (${me.discard.length} cartas)',
              style:
                  const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
            ),
            const SizedBox(height: 10),
            if (me.discard.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text('Descarte vazio.', textAlign: TextAlign.center),
              )
            else
              SizedBox(
                height: 130,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: me.discard.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    // Mostra do topo para o fundo com zoom arrastável para os lados
                    final ordered = me.discard.reversed.toList();
                    final card = ordered[i];
                    return CnCardTile(
                      card: card,
                      width: 84,
                      height: 118,
                      badgeText: i == 0 ? 'TOPO' : null,
                      onTap: () => showCnSwipeableCardZoom(
                        context,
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
    );
  }

  void _openLogSheet(CnState state) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: NoirTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Histórico da Partida',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                reverse: true,
                itemCount: state.log.length,
                itemBuilder: (_, i) {
                  final entry = state.log[state.log.length - 1 - i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Text(
                      '• $entry',
                      style: const TextStyle(
                        fontSize: 12,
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

  CnCard? _findSelectedHandCard(CnPlayer? me) {
    if (me == null || _selectedHandCardId == null) return null;
    for (final c in me.hand) {
      if (c.id == _selectedHandCardId) return c;
    }
    return null;
  }

  String _phaseName(CnPhase phase) {
    switch (phase) {
      case CnPhase.lobby:
        return 'LOBBY';
      case CnPhase.phase1Daybreak:
        return 'AMANHECER';
      case CnPhase.phase2Actions:
        return 'AÇÕES';
      case CnPhase.instantWindow:
        return 'INSTANTÂNEO';
      case CnPhase.mandatoryShift:
        return 'AVANÇO';
      case CnPhase.waitingChoice:
        return 'DECISÃO';
      case CnPhase.phase3Markets:
        return 'MERCADOS';
      case CnPhase.phase4Cleanup:
        return 'LIMPEZA';
      case CnPhase.gameOver:
        return 'FIM';
    }
  }
}

class _PanelBox extends StatelessWidget {
  final Color borderColor;
  final Widget child;

  const _PanelBox({required this.borderColor, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: NoirTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.4),
      ),
      child: child,
    );
  }
}

class _MarketCardColumn extends StatelessWidget {
  final CnCard card;
  final bool canBuy;
  final bool canDirectSummon;
  final VoidCallback onZoom;
  final VoidCallback onBuy;
  final VoidCallback? onDirectSummon;

  const _MarketCardColumn({
    required this.card,
    required this.canBuy,
    required this.canDirectSummon,
    required this.onZoom,
    required this.onBuy,
    this.onDirectSummon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 108,
      child: Column(
        children: [
          CnCardTile(
            card: card,
            width: 104,
            height: 146,
            onTap: onZoom,
          ),
          const SizedBox(height: 5),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: cnPrimary,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 4),
              ),
              onPressed: canBuy ? onBuy : null,
              child: Text(
                'Comprar (${card.cost}g)',
                style:
                    const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900),
              ),
            ),
          ),
          if (card.isElemental && onDirectSummon != null) ...[
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: cnGold,
                  side: const BorderSide(color: cnGold),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                ),
                onPressed: canDirectSummon ? onDirectSummon : null,
                child: Text(
                  'Invocar (${card.cost + 2}g)',
                  style: const TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
