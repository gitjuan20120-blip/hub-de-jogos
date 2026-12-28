import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/card_clear_delay.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/scout_catalog.dart';
import '../../engine/scout_engine.dart';
import '../../models/scout_models.dart';
import '../../network/scout_session_controller.dart';
import '../widgets/scout_card_widget.dart';
import 'scout_lobby_screen.dart';
import 'scout_rules_screen.dart';

class ScoutGameScreen extends StatefulWidget {
  final ScoutSessionController controller;

  const ScoutGameScreen({super.key, required this.controller});

  @override
  State<ScoutGameScreen> createState() => _ScoutGameScreenState();
}

class _ScoutGameScreenState extends State<ScoutGameScreen> {
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _tableKey = GlobalKey();
  final GlobalKey _handKey = GlobalKey();
  final ScrollController _opponentsScrollCtrl = ScrollController();
  final ScrollController _handScrollCtrl = ScrollController();

  final Set<int> _selectedHandIndices = {};
  bool _scoutMode = false;
  ScoutEndSide _scoutSide = ScoutEndSide.left;
  bool _scoutFlip = false;
  bool _scoutAndShowToggle = false;

  bool _returnedToLobby = false;
  int _lastAnimSeq = 0;
  String _lastActiveSetSig = '';
  List<ScoutCard> _lastNonEmptyActiveSet = const [];
  String? _lastActiveOwnerName;
  ScoutPhase? _lastPhase;
  final CardDrawAnimationController _flightCtrl = CardDrawAnimationController();
  final CardClearHoldController<List<ScoutCard>> _capturedSetHold =
      CardClearHoldController<List<ScoutCard>>();
  final CardClearHoldController<List<ScoutCard>> _roundEndHold =
      CardClearHoldController<List<ScoutCard>>();

  @override
  void initState() {
    super.initState();
    final s = widget.controller.state;
    _lastAnimSeq = s?.scoutAnimSeq ?? 0;
    _lastPhase = s?.phase;
    if (s != null && s.activeSet.isNotEmpty) {
      _lastNonEmptyActiveSet = List<ScoutCard>.from(s.activeSet);
      _lastActiveOwnerName = s.activeSetOwner?.name;
    }
    _lastActiveSetSig =
        '${s?.activeSetOwnerId ?? ""}:${s?.activeSet.map((c) => c.id).join(",") ?? ""}';
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _opponentsScrollCtrl.dispose();
    _handScrollCtrl.dispose();
    _flightCtrl.dispose();
    _capturedSetHold.dispose();
    _roundEndHold.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    final state = widget.controller.state;
    if (state == null) return;

    if (state.phase == ScoutPhase.lobby && !_returnedToLobby) {
      _returnedToLobby = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ScoutLobbyScreen(controller: widget.controller),
        ),
      );
      return;
    }

    // Dispara animação de carta voando da mesa para a mão quando ocorre um Scout
    if (state.scoutAnimSeq > _lastAnimSeq) {
      _lastAnimSeq = state.scoutAnimSeq;
      _triggerScoutFlyingAnimation(state.lastScoutedAssetPath);
    }

    // Dispara animação de SHOW e retém cartas capturadas/finais na mesa por 2,2s antes de sumirem!
    final prevPhase = _lastPhase;
    _lastPhase = state.phase;
    final newSig =
        '${state.activeSetOwnerId ?? ""}:${state.activeSet.map((c) => c.id).join(",")}';
    if (newSig != _lastActiveSetSig) {
      final hadPrev = _lastActiveSetSig.isNotEmpty;
      final prevCards = List<ScoutCard>.from(_lastNonEmptyActiveSet);
      final prevOwnerName = _lastActiveOwnerName;
      _lastActiveSetSig = newSig;
      if (hadPrev &&
          prevCards.isNotEmpty &&
          state.activeSet.isNotEmpty &&
          state.activeSetOwnerId != null &&
          prevOwnerName != null &&
          prevOwnerName != state.activeSetOwner?.name) {
        final newOwner = state.activeSetOwner?.name ?? 'Jogador';
        _capturedSetHold.hold(
          prevCards,
          caption: '$newOwner superou e capturou o Show de $prevOwnerName!',
          duration: const Duration(milliseconds: 2200),
        );
      }
      if (hadPrev && state.activeSet.isNotEmpty) {
        final owner = state.playerById(state.activeSetOwnerId);
        final isSelf = state.activeSetOwnerId == widget.controller.selfId;
        final lead = state.activeSet.first;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _flightCtrl.triggerFlight(
            fromKey: isSelf ? _handKey : null,
            toKey: _tableKey,
            stackKey: _stackKey,
            cardBackAsset: lead.assetPath,
            accentColor: scoutAccent,
            count: state.activeSet.length.clamp(1, 4),
            isFlipped: lead.isFlipped,
            actorLabel: '${owner?.name ?? "Jogador"} fez SHOW!',
            fallbackStartFraction:
                isSelf ? const Offset(0.5, 0.85) : const Offset(0.5, 0.16),
            fallbackEndFraction: const Offset(0.5, 0.45),
          );
        });
      }
    }

    if (state.activeSet.isNotEmpty) {
      _lastNonEmptyActiveSet = List<ScoutCard>.from(state.activeSet);
      _lastActiveOwnerName = state.activeSetOwner?.name;
    }

    if ((prevPhase == ScoutPhase.playerTurn ||
            prevPhase == ScoutPhase.scoutAndShowPendingShow) &&
        (state.phase == ScoutPhase.roundEnd ||
            state.phase == ScoutPhase.gameOver) &&
        _lastNonEmptyActiveSet.isNotEmpty) {
      _roundEndHold.hold(
        List<ScoutCard>.from(_lastNonEmptyActiveSet),
        caption: state.roundEndReason ??
            'Fim da Rodada ${state.round} • Último Show na mesa!',
        duration: const Duration(milliseconds: 2300),
      );
    }

    // Limpa seleções inválidas se a mão mudou ou saiu do turno
    final self = widget.controller.selfPlayer;
    final isMyTurn = state.currentPlayer?.id == widget.controller.selfId;
    if (!isMyTurn || state.phase != ScoutPhase.playerTurn) {
      if (_scoutMode) {
        setState(() {
          _scoutMode = false;
          _scoutFlip = false;
          _scoutAndShowToggle = false;
        });
      }
    }
    if (self != null &&
        _selectedHandIndices.any((i) => i < 0 || i >= self.hand.length)) {
      setState(() => _selectedHandIndices.clear());
    }

    final err = widget.controller.errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      widget.controller.clearError();
    }
  }

  void _triggerScoutFlyingAnimation(String? cardAsset) {
    _flightCtrl.triggerFlight(
      fromKey: _tableKey,
      toKey: _handKey,
      stackKey: _stackKey,
      cardBackAsset: cardAsset ?? ScoutCatalog.scoutChipPath,
      accentColor: scoutAccent,
      count: 1,
    );
  }

  Future<void> _confirmLeave() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NoirTheme.surface,
        title: const Text('Sair da partida de SCOUT?'),
        content: const Text(
          'Você será desconectado da sala Wi-Fi e do chat de voz.',
        ),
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

  void _toggleHandCardSelection(int index) {
    setState(() {
      if (_selectedHandIndices.contains(index)) {
        _selectedHandIndices.remove(index);
      } else {
        _selectedHandIndices.add(index);
      }
    });
  }

  void _enterScoutMode({
    required ScoutEndSide side,
    bool withScoutAndShow = false,
  }) {
    setState(() {
      _selectedHandIndices.clear();
      _scoutMode = true;
      _scoutSide = side;
      _scoutFlip = false;
      _scoutAndShowToggle = withScoutAndShow;
    });
  }

  void _submitScoutAt(int insertIndex) {
    widget.controller.performScout(
      side: _scoutSide,
      flip: _scoutFlip,
      insertIndex: insertIndex,
      useScoutAndShow: _scoutAndShowToggle,
    );
    setState(() {
      _scoutMode = false;
      _scoutFlip = false;
      _scoutAndShowToggle = false;
      _selectedHandIndices.clear();
    });
  }

  void _submitShow() {
    final indices = _selectedHandIndices.toList()..sort();
    widget.controller.performShow(indices);
    setState(() => _selectedHandIndices.clear());
  }

  void _showLogsSheet(BuildContext context, ScoutState state) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: NoirTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'HISTÓRICO DA PARTIDA',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                  color: scoutGold,
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: state.logs.length,
                  separatorBuilder: (_, __) => const Divider(height: 12),
                  itemBuilder: (_, i) {
                    final log = state.logs[state.logs.length - 1 - i];
                    return Text(
                      log,
                      style: const TextStyle(fontSize: 12.5),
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(
          [widget.controller, _capturedSetHold, _roundEndHold]),
      builder: (context, _) {
        final state = widget.controller.state;
        final self = widget.controller.selfPlayer;
        if (state == null || self == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final isMyTurn = state.currentPlayer?.id == self.id;
        final isPendingShow =
            state.phase == ScoutPhase.scoutAndShowPendingShow && isMyTurn;
        final isActiveTurn =
            (state.phase == ScoutPhase.playerTurn && isMyTurn) || isPendingShow;
        final others = state.players.where((p) => p.id != self.id).toList();

        final showEval = ScoutEngine.evaluateHandSelection(
          self.hand,
          _selectedHandIndices.toList(),
          state.activeSet,
        );

        final canScoutNow = state.phase == ScoutPhase.playerTurn &&
            isMyTurn &&
            state.activeSet.isNotEmpty &&
            (!state.isTwoPlayerMode || self.scoutTokens > 0);
        final canScoutAndShowNow = canScoutNow &&
            !state.isTwoPlayerMode &&
            self.hasScoutAndShowToken &&
            ScoutEngine.hasAnyLegalScoutAndShow(self.hand, state.activeSet);

        return GameThemeScope(
          identity: GameVisualIdentity.scout,
          child: PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _confirmLeave();
            },
            child: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.exit_to_app_rounded),
                tooltip: 'Sair da partida',
                onPressed: _confirmLeave,
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      'SCOUT • Rodada ${state.round}/${state.maxRounds}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: scoutAccent.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: scoutAccent),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${self.totalScore} pts',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: scoutGold,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Histórico',
                  icon: const Icon(Icons.history_rounded),
                  onPressed: () => _showLogsSheet(context, state),
                ),
                IconButton(
                  tooltip: 'Livro de Regras (PT-BR)',
                  icon: const Icon(Icons.menu_book_rounded, color: scoutGold),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ScoutRulesScreen(),
                    ),
                  ),
                ),
              ],
            ),
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.scout,
              scrimOverride: 0.44,
              child: Stack(
                key: _stackKey,
                children: [
                  Column(
                    children: [
                      SharedVoiceBar(session: widget.controller),

                      // Faixa horizontal de artistas no picadeiro (rolagem invisível)
                      if (others.isNotEmpty)
                        Container(
                          height: 82,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          color: const Color(0xFF1D1217).withValues(alpha: 0.78),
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
                            controller: _opponentsScrollCtrl,
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            itemCount: others.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, i) =>
                                _buildOpponentChip(state, others[i]),
                          ),
                        ),
                      ),

                    // Área central da mesa (scrollável se necessário)
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        children: [
                          if (state.lastAnnouncement != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: ThemedAtmosphereBox(
                                identity: GameVisualIdentity.scout,
                                tag: 'PICADEIRO SCOUT • RODADA ${state.round}/${state.maxRounds}',
                                text: state.lastAnnouncement!,
                              ),
                            ),

                          if (_roundEndHold.isHolding)
                            _buildActiveTablePanel(
                              state,
                              self,
                              canScoutNow: false,
                              isPendingShow: false,
                              overrideCards: _roundEndHold.heldValue,
                              holdCaption: _roundEndHold.caption,
                              holdDuration: _roundEndHold.duration,
                              holdSeq: _roundEndHold.holdSeq,
                              onDismissHold: _roundEndHold.clearNow,
                            )
                          else if (state.phase ==
                              ScoutPhase.chooseInitialOrientation)
                            _buildInitialOrientationPanel(state, self)
                          else if (state.phase == ScoutPhase.roundEnd ||
                              state.phase == ScoutPhase.gameOver)
                            _buildScoreboardPanel(state)
                          else
                            _buildActiveTablePanel(
                              state,
                              self,
                              canScoutNow: canScoutNow,
                              isPendingShow: isPendingShow,
                            ),
                        ],
                      ),
                    ),

                    // Painel inferior fixo da MÃO DO JOGADOR (ordem fixa + rolagem horizontal invisível)
                    if (state.phase != ScoutPhase.roundEnd &&
                        state.phase != ScoutPhase.gameOver)
                      _buildPlayerHandDock(
                        state,
                        self,
                        isActiveTurn: isActiveTurn,
                        isPendingShow: isPendingShow,
                        showEval: showEval,
                        canScoutNow: canScoutNow,
                        canScoutAndShowNow: canScoutAndShowNow,
                      ),
                  ],
                ),

                // Cartas voando ao executar Scout
                CardDrawFlightOverlay(controller: _flightCtrl),

                // Sobreposição discreta estilo Discord na lateral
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

  Widget _buildOpponentChip(ScoutState state, ScoutPlayer p) {
    final isTurn = state.currentPlayer?.id == p.id &&
        (state.phase == ScoutPhase.playerTurn ||
            state.phase == ScoutPhase.scoutAndShowPendingShow);
    final isStarter = state.startingPlayer?.id == p.id;
    final isTableOwner = state.activeSetOwnerId == p.id;

    return Container(
      width: 158,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isTurn
            ? scoutAccent.withValues(alpha: 0.22)
            : NoirTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isTurn
              ? scoutGold
              : (isTableOwner
                  ? const Color(0xFF38BDF8)
                  : NoirTheme.border),
          width: isTurn ? 1.8 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              if (isStarter) ...[
                Image.asset(
                  ScoutCatalog.startingPlayerMarkerPath,
                  width: 15,
                  height: 15,
                  cacheWidth: 48,
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: isTurn ? scoutGold : NoirTheme.textPrimary,
                  ),
                ),
              ),
              Text(
                '${p.totalScore}p',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: scoutGold,
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '🃏${p.visibleHandCount}  🏆+${p.capturedCount}',
                style: const TextStyle(
                  fontSize: 11,
                  color: NoirTheme.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScoutChipBadge(count: p.scoutTokens),
                  if (!state.isTwoPlayerMode && p.hasScoutAndShowToken) ...[
                    const SizedBox(width: 4),
                    const Tooltip(
                      message: 'Possui Ficha Scout & Show',
                      child: Icon(
                        Icons.bolt_rounded,
                        size: 14,
                        color: scoutGold,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInitialOrientationPanel(ScoutState state, ScoutPlayer self) {
    final pendingCount =
        state.players.where((p) => !p.orientationConfirmed).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scoutIndigo.withValues(alpha: 0.45),
            NoirTheme.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scoutGold.withValues(alpha: 0.65), width: 1.4),
      ),
      child: Column(
        children: [
          const Icon(Icons.screen_rotation_rounded,
              color: scoutGold, size: 34),
          const SizedBox(height: 8),
          const Text(
            'ESCOLHA A ORIENTAÇÃO INICIAL DA MÃO',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 15,
              color: scoutGold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'REGRA DE OURO: depois de confirmar, você NÃO poderá reorganizar sua mão durante a rodada.\n'
            'Compare os números grandes no topo das suas cartas abaixo — se preferir os números da base, gire a MÃO INTEIRA 180° agora!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.2,
              color: NoirTheme.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          if (!self.orientationConfirmed)
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scoutGold,
                    side: const BorderSide(color: scoutGold),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                  onPressed: widget.controller.toggleInitialFlip,
                  icon: const Icon(Icons.flip_camera_android_rounded),
                  label: Text(
                    self.hasFlippedInitialHand
                        ? 'DESFAZER GIRO 180°'
                        : 'GIRAR MÃO INTEIRA 180°',
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: scoutAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                  ),
                  onPressed: widget.controller.confirmInitialOrientation,
                  icon: const Icon(Icons.lock_outline_rounded),
                  label: const Text('CONFIRMAR E TRAVAR MÃO'),
                ),
              ],
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: NoirTheme.locationGreen.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: NoirTheme.locationGreen),
              ),
              child: Text(
                'Orientação travada! Aguardando $pendingCount jogador(es)...',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: NoirTheme.locationGreen,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActiveTablePanel(
    ScoutState state,
    ScoutPlayer self, {
    required bool canScoutNow,
    required bool isPendingShow,
    List<ScoutCard>? overrideCards,
    String? holdCaption,
    Duration? holdDuration,
    int? holdSeq,
    VoidCallback? onDismissHold,
  }) {
    final cardsOnTable = overrideCards ?? state.activeSet;
    final owner = state.activeSetOwner;
    final tableEval = cardsOnTable.isNotEmpty
        ? ScoutEngine.evaluateCards(cardsOnTable)
        : null;
    final turnName = state.currentPlayer?.name ?? '...';
    final isMyTurn = state.currentPlayer?.id == self.id;

    // Cartas do Show diretamente sobre o picadeiro (sem caixa retangular pesada)
    return Padding(
      key: _tableKey,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Column(
        children: [
          if (holdCaption != null &&
              holdDuration != null &&
              holdSeq != null) ...[
            CardClearHoldPill(
              identity: GameVisualIdentity.scout,
              caption: holdCaption,
              duration: holdDuration,
              holdSeq: holdSeq,
              accentColor: scoutGold,
              onDismiss: onDismissHold,
            ),
            const SizedBox(height: 10),
          ] else
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                TabletopFloatingLabel(
                  icon: isMyTurn
                      ? Icons.play_circle_fill_rounded
                      : Icons.hourglass_bottom_rounded,
                  text: isPendingShow
                      ? 'SCOUT & SHOW: FAÇA SEU SHOW AGORA!'
                      : (isMyTurn ? 'SUA VEZ DE JOGAR!' : 'Vez de $turnName'),
                  color: isMyTurn ? scoutGold : const Color(0xFFE7D3C2),
                ),
                if (owner != null)
                  TabletopFloatingLabel(
                    text: 'Dono: ${owner.name}',
                    color: const Color(0xFF93C5FD),
                  ),
              ],
            ),
          const SizedBox(height: 12),

          if (cardsOnTable.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 14),
              child: Column(
                children: [
                  const Icon(Icons.festival_rounded,
                      color: scoutGold, size: 32),
                  const SizedBox(height: 6),
                  TabletopFloatingLabel(
                    text: isMyTurn
                        ? 'Mesa livre! Selecione cartas adjacentes e toque em SHOW!'
                        : 'Mesa livre — aguardando $turnName abrir o Show.',
                    color: const Color(0xFFE7D3C2),
                  ),
                ],
              ),
            )
          else ...[
            if (tableEval != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TabletopFloatingLabel(
                  icon: Icons.auto_awesome_rounded,
                  text: 'CONJUNTO ATIVO: ${tableEval.summaryPtBr}',
                  color: scoutGold,
                ),
              ),

            // Cartas do Conjunto Ativo direto sobre o picadeiro com sombra realista
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: List.generate(cardsOnTable.length, (i) {
                final card = cardsOnTable[i];
                final isLeftEnd = i == 0;
                final isRightEnd = i == cardsOnTable.length - 1;
                final isEnd = isLeftEnd || isRightEnd;
                final canRecruitThis =
                    overrideCards == null && canScoutNow && isEnd;

                String? badge;
                if (canRecruitThis) {
                  if (cardsOnTable.length == 1) {
                    badge = 'SCOUT';
                  } else if (isLeftEnd) {
                    badge = 'PONTA ESQ';
                  } else {
                    badge = 'PONTA DIR';
                  }
                }

                void openTableZoom() {
                  ScoutZoomDialog.showSwipeable(
                    context,
                    cards: cardsOnTable,
                    initialIndex: i,
                    actionLabelFor: (_, idx) {
                      final endL = idx == 0;
                      final endR = idx == cardsOnTable.length - 1;
                      if (overrideCards == null &&
                          canScoutNow &&
                          (endL || endR)) {
                        return 'Recrutar (Scout)';
                      }
                      return null;
                    },
                    onActionFor: (_, idx) {
                      final endL = idx == 0;
                      final endR = idx == cardsOnTable.length - 1;
                      if (overrideCards == null &&
                          canScoutNow &&
                          (endL || endR)) {
                        return () => _enterScoutMode(
                              side: endL
                                  ? ScoutEndSide.left
                                  : ScoutEndSide.right,
                              withScoutAndShow: _scoutAndShowToggle,
                            );
                      }
                      return null;
                    },
                  );
                }

                return TabletopCardShadow(
                  glowColor: canRecruitThis ? const Color(0xFF38BDF8) : null,
                  child: ScoutCardWidget(
                    card: card,
                    width: 92,
                    highlightRecruitable: canRecruitThis,
                    selected: _scoutMode &&
                        ((_scoutSide == ScoutEndSide.left && isLeftEnd) ||
                            (_scoutSide == ScoutEndSide.right && isRightEnd)),
                    topBadge: badge,
                    topBadgeColor: const Color(0xFF0284C7),
                    onTap: canRecruitThis
                        ? () => _enterScoutMode(
                              side: isLeftEnd
                                  ? ScoutEndSide.left
                                  : ScoutEndSide.right,
                              withScoutAndShow: _scoutAndShowToggle,
                            )
                        : openTableZoom,
                    onZoomTap: openTableZoom,
                  ),
                );
              }),
            ),
            if (_capturedSetHold.isHolding &&
                _capturedSetHold.heldValue != null &&
                overrideCards == null) ...[
              const SizedBox(height: 12),
              CardClearHoldPill(
                identity: GameVisualIdentity.scout,
                caption: _capturedSetHold.caption ?? 'Show anterior capturado!',
                duration: _capturedSetHold.duration,
                holdSeq: _capturedSetHold.holdSeq,
                accentColor: scoutAccent,
                onDismiss: _capturedSetHold.clearNow,
              ),
              const SizedBox(height: 6),
              Opacity(
                opacity: 0.78,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: _capturedSetHold.heldValue!
                      .map((c) => ScoutCardWidget(card: c, width: 52))
                      .toList(),
                ),
              ),
            ],
            if (canScoutNow && !_scoutMode && overrideCards == null)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: TabletopFloatingLabel(
                  text:
                      'Toque em uma ponta azul para Recrutar (Scout) ou selecione cartas para SHOW!',
                  color: Color(0xFFD8BEAC),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildPlayerHandDock(
    ScoutState state,
    ScoutPlayer self, {
    required bool isActiveTurn,
    required bool isPendingShow,
    required ScoutSetEvaluation showEval,
    required bool canScoutNow,
    required bool canScoutAndShowNow,
  }) {
    final activeRecruitCard = (_scoutMode && state.activeSet.isNotEmpty)
        ? (_scoutSide == ScoutEndSide.left
            ? state.activeSet.first
            : state.activeSet.last)
        : null;
    final previewCard = activeRecruitCard == null
        ? null
        : (_scoutFlip ? activeRecruitCard.flipped() : activeRecruitCard);

    return ThemedPlayerHandTray(
      key: _handKey,
      identity: GameVisualIdentity.scout,
      isActiveTurn: isActiveTurn,
      highlightColor: scoutGold,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cabeçalho da mão com estatísticas do jogador local
          Row(
            children: [
              if (state.startingPlayer?.id == self.id) ...[
                Image.asset(
                  ScoutCatalog.startingPlayerMarkerPath,
                  width: 18,
                  height: 18,
                  cacheWidth: 48,
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  'SUA MÃO (${self.hand.length}) • 🏆 Capturadas: ${self.capturedCount}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: scoutGold,
                  ),
                ),
              ),
              ScoutChipBadge(
                count: self.scoutTokens,
                tooltip: state.isTwoPlayerMode
                    ? 'Suas Fichas de Scout restantes (gasta 1 por Scout)'
                    : 'Fichas de Scout recebidas (+1 pt cada)',
              ),
              if (!state.isTwoPlayerMode) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: self.hasScoutAndShowToken
                        ? scoutAccent.withValues(alpha: 0.25)
                        : Colors.white10,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: self.hasScoutAndShowToken
                          ? scoutGold
                          : Colors.white24,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        size: 13,
                        color: self.hasScoutAndShowToken
                            ? scoutGold
                            : Colors.white38,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        self.hasScoutAndShowToken ? 'S&S 1x' : 'S&S usado',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: self.hasScoutAndShowToken
                              ? scoutGold
                              : Colors.white38,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),

          // Barra interativa de MODO SCOUT (escolha ponta, giro 180°, Scout & Show e clique em '+' na mão!)
          if (_scoutMode && previewCard != null)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF0B2336),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF38BDF8), width: 1.4),
              ),
              child: Row(
                children: [
                  ScoutCardWidget(
                    card: previewCard,
                    width: 50,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recrutando ${previewCard.characterName}: topo ${previewCard.activeValue} (base ${previewCard.inactiveValue})',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (state.activeSet.length > 1)
                              ActionChip(
                                visualDensity: VisualDensity.compact,
                                avatar: const Icon(Icons.swap_horiz_rounded,
                                    size: 15),
                                label: Text(
                                  _scoutSide == ScoutEndSide.left
                                      ? 'Ponta Esq'
                                      : 'Ponta Dir',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                onPressed: () => setState(() {
                                  _scoutSide = _scoutSide == ScoutEndSide.left
                                      ? ScoutEndSide.right
                                      : ScoutEndSide.left;
                                }),
                              ),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              avatar: const Icon(Icons.rotate_90_degrees_cw,
                                  size: 15, color: scoutGold),
                              label: Text(
                                _scoutFlip ? 'Girada 180°' : 'Girar 180°',
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w800),
                              ),
                              onPressed: () =>
                                  setState(() => _scoutFlip = !_scoutFlip),
                            ),
                            if (!state.isTwoPlayerMode &&
                                self.hasScoutAndShowToken)
                              FilterChip(
                                visualDensity: VisualDensity.compact,
                                selected: _scoutAndShowToggle,
                                selectedColor:
                                    scoutAccent.withValues(alpha: 0.45),
                                label: const Text(
                                  'Scout & Show',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800),
                                ),
                                onSelected: (v) =>
                                    setState(() => _scoutAndShowToggle = v),
                              ),
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                foregroundColor: NoirTheme.crimsonGlow,
                              ),
                              onPressed: () =>
                                  setState(() => _scoutMode = false),
                              child: const Text('Cancelar',
                                  style: TextStyle(fontSize: 11)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Toque em um botão "+" abaixo para escolher onde inserir a carta na sua mão!',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF7DD3FC),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Faixa horizontal da Mão Fixa com rolagem invisível por arrasto (touch + mouse)
          SizedBox(
            height: 138,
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
              child: ListView(
                controller: _handScrollCtrl,
                scrollDirection: Axis.horizontal,
                dragStartBehavior: DragStartBehavior.down,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                children: _buildHandItems(state, self, isActiveTurn),
              ),
            ),
          ),

          // Feedback de seleção + barra de ações do turno
          if (isActiveTurn && !_scoutMode) ...[
            if (_selectedHandIndices.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 6),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: showEval.isValid
                        ? NoirTheme.locationGreen.withValues(alpha: 0.16)
                        : NoirTheme.crimson.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: showEval.isValid
                          ? NoirTheme.locationGreen
                          : NoirTheme.crimsonGlow,
                    ),
                  ),
                  child: Text(
                    showEval.isValid
                        ? 'Válido: ${showEval.summaryPtBr} — pronto para SHOW!'
                        : (showEval.error ?? 'Seleção inválida'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: showEval.isValid
                          ? NoirTheme.locationGreen
                          : NoirTheme.crimsonGlow,
                    ),
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: scoutAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    onPressed: showEval.isValid ? _submitShow : null,
                    icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: Text(
                      isPendingShow ? 'CONFIRMAR SHOW!' : 'SHOW!',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                if (!isPendingShow && canScoutNow) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF38BDF8),
                        side: const BorderSide(color: Color(0xFF38BDF8)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      onPressed: () => _enterScoutMode(
                        side: ScoutEndSide.left,
                        withScoutAndShow: false,
                      ),
                      icon: const Icon(Icons.download_rounded, size: 17),
                      label: const Text('SCOUT'),
                    ),
                  ),
                ],
                if (!isPendingShow && canScoutAndShowNow) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scoutGold,
                        side: const BorderSide(color: scoutGold),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      onPressed: () => _enterScoutMode(
                        side: ScoutEndSide.left,
                        withScoutAndShow: true,
                      ),
                      icon: const Icon(Icons.bolt_rounded, size: 17),
                      label: const Text(
                        'S&S',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
                if (_selectedHandIndices.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Limpar seleção',
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () =>
                        setState(() => _selectedHandIndices.clear()),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildHandItems(
    ScoutState state,
    ScoutPlayer self,
    bool isActiveTurn,
  ) {
    final widgets = <Widget>[];

    Widget buildSlot(int insertIdx) {
      final allowed = !_scoutAndShowToggle ||
          ScoutEngine.canShowAfterScoutPlacement(
            hand: self.hand,
            activeSet: state.activeSet,
            side: _scoutSide,
            flip: _scoutFlip,
            insertIndex: insertIdx,
          );
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Tooltip(
          message: allowed
              ? 'Inserir carta aqui (posição ${insertIdx + 1})'
              : 'Posição não libera um Show válido para Scout & Show',
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: allowed ? () => _submitScoutAt(insertIdx) : null,
            child: Container(
              width: 34,
              height: 112,
              decoration: BoxDecoration(
                color: allowed
                    ? const Color(0xFF0284C7).withValues(alpha: 0.28)
                    : Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: allowed
                      ? const Color(0xFF38BDF8)
                      : Colors.white24,
                  width: allowed ? 1.8 : 1.0,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    allowed ? Icons.add_circle_rounded : Icons.block_rounded,
                    color: allowed
                        ? const Color(0xFF38BDF8)
                        : Colors.white24,
                    size: 20,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${insertIdx + 1}',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: allowed ? Colors.white : Colors.white24,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_scoutMode) {
      widgets.add(buildSlot(0));
    }

    for (int i = 0; i < self.hand.length; i++) {
      final card = self.hand[i];
      final isSelected = _selectedHandIndices.contains(i);
      void openHandZoom() {
        ScoutZoomDialog.showSwipeable(
          context,
          cards: self.hand,
          initialIndex: i,
          actionLabelFor: (_, idx) {
            if (isActiveTurn && !_scoutMode) {
              return _selectedHandIndices.contains(idx)
                  ? 'Desmarcar Carta'
                  : 'Selecionar para Show';
            }
            return null;
          },
          onActionFor: (_, idx) {
            if (isActiveTurn && !_scoutMode) {
              return () => _toggleHandCardSelection(idx);
            }
            return null;
          },
        );
      }

      widgets.add(
        Padding(
          padding: EdgeInsets.only(right: _scoutMode ? 0 : 6),
          child: ScoutCardWidget(
            card: card,
            width: 78,
            selected: isSelected,
            onTap: (isActiveTurn && !_scoutMode)
                ? () => _toggleHandCardSelection(i)
                : openHandZoom,
            onZoomTap: openHandZoom,
          ),
        ),
      );
      if (_scoutMode) {
        widgets.add(buildSlot(i + 1));
      }
    }

    return widgets;
  }

  Widget _buildScoreboardPanel(ScoutState state) {
    final isGameOver = state.phase == ScoutPhase.gameOver;
    final isHost = widget.controller.isHost;
    final sortedPlayers = List<ScoutPlayer>.from(state.players)
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: NoirTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scoutGold.withValues(alpha: 0.7), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isGameOver ? Icons.emoji_events_rounded : Icons.score_rounded,
                color: scoutGold,
                size: 28,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  isGameOver
                      ? 'PLACAR FINAL — FIM DE JOGO!'
                      : 'FIM DA RODADA ${state.round}/${state.maxRounds}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: scoutGold,
                  ),
                ),
              ),
            ],
          ),
          if (state.roundEndReason != null) ...[
            const SizedBox(height: 6),
            Text(
              state.roundEndReason!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.2,
                color: NoirTheme.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 14),

          // Detalhamento da última rodada
          ...state.lastRoundBreakdowns.map((b) {
            final isWinner = state.winnerIds.contains(b.playerId);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isWinner && isGameOver
                    ? scoutAccent.withValues(alpha: 0.25)
                    : NoirTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isWinner && isGameOver
                      ? scoutGold
                      : NoirTheme.border,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (isWinner && isGameOver) ...[
                              const Icon(Icons.star_rounded,
                                  color: scoutGold, size: 16),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              b.playerName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 13.5,
                              ),
                            ),
                            if (b.protectedFromHandPenalty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: NoirTheme.locationGreen
                                      .withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'PROTEGIDO',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    color: NoirTheme.locationGreen,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Capturadas +${b.capturedPoints}  •  Scout +${b.scoutTokenPoints}  •  Mão ${b.protectedFromHandPenalty ? "0 (protegido)" : "-${b.handCardsLeft}"}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: NoirTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${b.roundDelta >= 0 ? "+" : ""}${b.roundDelta} rod.',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: b.roundDelta >= 0
                              ? NoirTheme.locationGreen
                              : NoirTheme.crimsonGlow,
                        ),
                      ),
                      Text(
                        'Total: ${b.totalAfterRound}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: scoutGold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),

          if (isGameOver) ...[
            const SizedBox(height: 8),
            Text(
              'Classificação: ${sortedPlayers.map((p) => "${p.name} (${p.totalScore})").join(" • ")}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: NoirTheme.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 16),

          if (isHost)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: scoutAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: isGameOver
                  ? widget.controller.resetToLobby
                  : widget.controller.startNextRound,
              icon: Icon(
                isGameOver
                    ? Icons.replay_rounded
                    : Icons.skip_next_rounded,
              ),
              label: Text(
                isGameOver
                    ? 'NOVA PARTIDA (VOLTAR AO LOBBY)'
                    : 'INICIAR RODADA ${state.round + 1}/${state.maxRounds}',
              ),
            )
          else
            const Text(
              'Aguardando o anfitrião iniciar a próxima etapa...',
              textAlign: TextAlign.center,
              style: TextStyle(color: NoirTheme.textSecondary),
            ),
        ],
      ),
    );
  }
}
