import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/rats_relics_catalog.dart';
import '../../engine/rats_relics_engine.dart';
import '../../models/rats_relics_models.dart';
import '../../network/rats_relics_session_controller.dart';
import '../widgets/rats_relics_card_widget.dart';
import 'rats_relics_lobby_screen.dart';
import 'rats_relics_rules_screen.dart';

class RatsRelicsGameScreen extends StatefulWidget {
  final RatsRelicsSessionController controller;

  const RatsRelicsGameScreen({super.key, required this.controller});

  @override
  State<RatsRelicsGameScreen> createState() => _RatsRelicsGameScreenState();
}

class _RatsRelicsGameScreenState extends State<RatsRelicsGameScreen> {
  final CardDrawAnimationController _flightCtrl = CardDrawAnimationController();

  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _ratDeckKey = GlobalKey();
  final GlobalKey _relicDeckKey = GlobalKey();
  final GlobalKey _handKey = GlobalKey();

  String? _selectedRatId;
  String? _selectedRelicId;
  final List<String> _selectedSacrificePairIds = [];
  String? _selectedDiscardRatId;
  String? _selectedDiscardRelicId;
  final List<String> _selectedChoicePairIds = [];

  int _lastDrawAnimSeq = 0;
  bool _returningLobby = false;

  @override
  void initState() {
    super.initState();
    _lastDrawAnimSeq = widget.controller.state?.drawAnimSeq ?? 0;
    widget.controller.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onStateChanged);
    _flightCtrl.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    final s = widget.controller.state;
    if (s == null) return;

    if (s.phase == RatsRelicsPhase.lobby && !_returningLobby) {
      _returningLobby = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RatsRelicsLobbyScreen(controller: widget.controller),
        ),
      );
      return;
    }

    if (s.drawAnimSeq > _lastDrawAnimSeq) {
      _lastDrawAnimSeq = s.drawAnimSeq;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _flightCtrl.triggerFlight(
          fromKey: _ratDeckKey,
          toKey: _handKey,
          stackKey: _stackKey,
          cardBackAsset: RatsRelicsCatalog.ratBackPath,
          accentColor: rrEmerald,
          count: 1,
        );
        _flightCtrl.triggerFlight(
          fromKey: _relicDeckKey,
          toKey: _handKey,
          stackKey: _stackKey,
          cardBackAsset: RatsRelicsCatalog.relicBackPath,
          accentColor: rrCrimson,
          count: 1,
        );
      });
    }

    // Limpa seleções de cartas que já saíram da mão ou mesa
    final self = widget.controller.selfPlayer;
    if (self != null) {
      if (_selectedRatId != null &&
          !self.handRats.any((c) => c.id == _selectedRatId)) {
        _selectedRatId = null;
        _selectedSacrificePairIds.clear();
        _selectedDiscardRatId = null;
        _selectedDiscardRelicId = null;
      }
      if (_selectedRelicId != null &&
          !self.handRelics.any((c) => c.id == _selectedRelicId)) {
        _selectedRelicId = null;
      }
      if (_selectedDiscardRatId != null &&
          !self.handRats.any((c) => c.id == _selectedDiscardRatId)) {
        _selectedDiscardRatId = null;
      }
      if (_selectedDiscardRelicId != null &&
          !self.handRelics.any((c) => c.id == _selectedDiscardRelicId)) {
        _selectedDiscardRelicId = null;
      }
      _selectedSacrificePairIds
          .removeWhere((id) => !self.boardPairs.any((bp) => bp.id == id));
    }

    final validPairIds = s.allBoardPairs.map((bp) => bp.id).toSet();
    _selectedChoicePairIds.removeWhere((id) => !validPairIds.contains(id));

    final err = widget.controller.errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), duration: const Duration(seconds: 3)),
      );
      widget.controller.clearError();
    }
  }

  void _clearHandSelection() {
    setState(() {
      _selectedRatId = null;
      _selectedRelicId = null;
      _selectedSacrificePairIds.clear();
      _selectedDiscardRatId = null;
      _selectedDiscardRelicId = null;
    });
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da partida?'),
        content: const Text('Você voltará ao menu de Rats & Relics.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Ficar'),
          ),
          ElevatedButton(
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

  void _showDiscardsDialog(RatsRelicsState state) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: NoirTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: rrGold),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 540),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Pilhas de Descarte (Abertas)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: rrGold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'O topo (primeiro da lista) é revivido pela Relíquia Osso (Bone).',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: NoirTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'RATOS DESCARTADOS (${state.ratDiscard.length})',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: rrEmerald,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (state.ratDiscard.isEmpty)
                          const Text('Nenhum rato descartado ainda.',
                              style: TextStyle(
                                  fontSize: 12, color: NoirTheme.textSecondary))
                        else
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: state.ratDiscard.reversed
                                .map((r) => RatCardWidget(card: r, width: 68))
                                .toList(),
                          ),
                        const SizedBox(height: 14),
                        Text(
                          'RELÍQUIAS DESCARTADAS (${state.relicDiscard.length})',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: rrCrimson,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (state.relicDiscard.isEmpty)
                          const Text('Nenhuma relíquia descartada ainda.',
                              style: TextStyle(
                                  fontSize: 12, color: NoirTheme.textSecondary))
                        else
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: state.relicDiscard.reversed
                                .map(
                                    (c) => RelicCardWidget(card: c, width: 68))
                                .toList(),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('FECHAR'),
                  ),
                ),
              ],
            ),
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

        final active = state.activePlayer;
        final isMyTurn = state.phase == RatsRelicsPhase.playerTurn &&
            active?.id == self.id &&
            !self.eliminated;
        final choice = state.pendingChoice;
        final isMyChoice = state.phase == RatsRelicsPhase.waitingChoice &&
            choice != null &&
            choice.chooserPlayerId == self.id;
        final isKeyChoice =
            isMyChoice && choice.kind == RatsRelicsChoiceKind.keyPlayPair;
        final canPlayFromHand = isMyTurn || isKeyChoice;

        final canDrawNow = isMyTurn &&
            self.handRats.length < RatsRelicsEngine.maxHandPairs &&
            self.handRelics.length < RatsRelicsEngine.maxHandPairs &&
            (state.ratDeckCount > 0 || state.ratDiscard.isNotEmpty) &&
            (state.relicDeckCount > 0 || state.relicDiscard.isNotEmpty);

        final hasAnyPlayableRat = self.handRats
            .any((r) => RatsRelicsEngine.playConditionError(self, r) == null);
        final canDeclareRareDraw = isMyTurn &&
            self.handRats.length >= RatsRelicsEngine.maxHandPairs &&
            !hasAnyPlayableRat;

        final selectedRat = _selectedRatId == null
            ? null
            : self.handRats
                .where((r) => r.id == _selectedRatId)
                .cast<RatCard?>()
                .firstWhere((_) => true, orElse: () => null);
        final selectedRelic = _selectedRelicId == null
            ? null
            : self.handRelics
                .where((c) => c.id == _selectedRelicId)
                .cast<RelicCard?>()
                .firstWhere((_) => true, orElse: () => null);

        final reqSacrifices = selectedRat != null
            ? RatsRelicsEngine.requiredSacrifices(selectedRat.kind)
            : 0;
        final reqDiscard = selectedRat != null &&
            RatsRelicsEngine.requiresHandDiscard(selectedRat.kind);

        final opponents =
            state.players.where((p) => p.id != self.id).toList();

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _confirmLeave();
          },
          child: Scaffold(
            backgroundColor: rrBgDark,
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.exit_to_app_rounded),
                onPressed: _confirmLeave,
              ),
              title: Text(
                'Rats & Relics • Turno ${state.turnNumber}',
                style: const TextStyle(fontSize: 15),
              ),
              actions: [
                IconButton(
                  tooltip: 'Ver Descartes Abertos',
                  icon: const Icon(Icons.layers_clear_rounded, color: rrGold),
                  onPressed: () => _showDiscardsDialog(state),
                ),
                IconButton(
                  tooltip: 'Regras PT-BR',
                  icon: const Icon(Icons.menu_book_rounded, color: rrGold),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const RatsRelicsRulesScreen(),
                    ),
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
                    // Faixa de status do turno / anúncio
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      color: const Color(0xFF1F1814),
                      child: Row(
                        children: [
                          Icon(
                            state.phase == RatsRelicsPhase.gameOver
                                ? Icons.emoji_events_rounded
                                : (isMyTurn || isMyChoice
                                    ? Icons.flash_on_rounded
                                    : Icons.hourglass_bottom_rounded),
                            size: 16,
                            color: (isMyTurn || isMyChoice)
                                ? rrGold
                                : NoirTheme.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              state.lastAnnouncement ??
                                  'Vez de ${active?.name ?? "..."}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: (isMyTurn || isMyChoice)
                                    ? rrGold
                                    : NoirTheme.textPrimary,
                              ),
                            ),
                          ),
                          if (state.effectQueue.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: rrCrimson.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: rrCrimson),
                              ),
                              child: Text(
                                'Fila: ${state.effectQueue.length}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: rrCrimson,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Área principal da mesa (rolável caso a tela seja compacta)
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1) Game Over banner
                            if (state.phase == RatsRelicsPhase.gameOver)
                              _buildGameOverBanner(state),

                            // 2) Painel de Escolha Pendente (Arco/Espada/Machado/Adaga/Amuleto/Alaúde/Chave/Ordem)
                            if (isMyChoice)
                              _buildPendingChoicePanel(state, choice),

                            if (state.phase == RatsRelicsPhase.waitingChoice &&
                                choice != null &&
                                !isMyChoice)
                              Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: NoirTheme.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: rrGold.withValues(alpha: 0.4)),
                                ),
                                child: Text(
                                  'Aguardando ${state.playerById(choice.chooserPlayerId)?.name ?? "oponente"} resolver: ${choice.promptPtBr}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: NoirTheme.textSecondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),

                            // 3) Aviso de compra de cartas (quando for seu turno e precisar ou puder comprar)
                            if (canDrawNow && !hasAnyPlayableRat)
                              const DrawCardPromptBanner(
                                title: 'NENHUM RATO JOGÁVEL — COMPRE CARTAS!',
                                subtitle:
                                    'Toque em um dos baralhos empilhados ao lado para comprar 1 Rato + 1 Relíquia.',
                                accentColor: rrGold,
                              )
                            else if (canDeclareRareDraw)
                              Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: rrCrimson.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: rrCrimson),
                                ),
                                child: Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Caso raro: você tem 5 Ratos na mão e nenhum pode ser jogado!',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: rrCrimson,
                                        foregroundColor: Colors.white,
                                      ),
                                      onPressed: widget
                                          .controller.declareUnplayableHandDraw,
                                      child: const Text('EMPATE'),
                                    ),
                                  ],
                                ),
                              ),

                            // 4) Mesa dos Oponentes
                            ...opponents.map(
                              (opp) => _buildPlayerBoardSection(
                                state: state,
                                player: opp,
                                isSelf: false,
                                isActive: active?.id == opp.id,
                                choice: isMyChoice ? choice : null,
                                selectingSacrifice: false,
                              ),
                            ),

                            // 5) Centro da Mesa: Baralhos Empilhados (Ratos & Relíquias) + Descartes Abertos
                            _buildCenterDecksRow(
                              state: state,
                              canDrawNow: canDrawNow,
                              isMyTurn: isMyTurn,
                            ),
                            const SizedBox(height: 10),

                            // 6) Sua Mesa (Seus Aliados em Jogo)
                            _buildPlayerBoardSection(
                              state: state,
                              player: self,
                              isSelf: true,
                              isActive: active?.id == self.id,
                              choice: isMyChoice ? choice : null,
                              selectingSacrifice: canPlayFromHand &&
                                  reqSacrifices > 0 &&
                                  selectedRat != null,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 7) Barra de Ação / Confirmação de Par + Dock da Sua Mão
                    if (state.phase != RatsRelicsPhase.gameOver &&
                        !self.eliminated)
                      _buildHandDock(
                        state: state,
                        self: self,
                        canPlayFromHand: canPlayFromHand,
                        isKeyChoice: isKeyChoice,
                        selectedRat: selectedRat,
                        selectedRelic: selectedRelic,
                        reqSacrifices: reqSacrifices,
                        reqDiscard: reqDiscard,
                      ),
                  ],
                ),
                CardDrawFlightOverlay(controller: _flightCtrl),
                SharedDiscordVoiceOverlay(session: widget.controller),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGameOverBanner(RatsRelicsState state) {
    final winner = state.winnerId != null
        ? state.playerById(state.winnerId)
        : null;
    final isHost = widget.controller.isHost;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            rrGold.withValues(alpha: 0.25),
            NoirTheme.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: rrGold, width: 2),
      ),
      child: Column(
        children: [
          Icon(
            state.isDraw
                ? Icons.handshake_rounded
                : Icons.emoji_events_rounded,
            color: rrGold,
            size: 36,
          ),
          const SizedBox(height: 6),
          Text(
            state.isDraw
                ? 'PARTIDA EMPATADA!'
                : 'VITÓRIA DE ${winner?.name.toUpperCase() ?? "CLÃ VENCEDOR"}!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: rrGold,
            ),
          ),
          if (state.endReason != null) ...[
            const SizedBox(height: 4),
            Text(
              state.endReason!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: NoirTheme.textPrimary,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (isHost)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: rrGold,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: widget.controller.startGame,
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text(
                    'JOGAR NOVAMENTE',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: widget.controller.resetToLobby,
                  icon: const Icon(Icons.meeting_room_outlined),
                  label: const Text('Lobby'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildPendingChoicePanel(
    RatsRelicsState state,
    RatsRelicsChoice choice,
  ) {
    final isTargetSelection =
        choice.kind == RatsRelicsChoiceKind.killTarget ||
            choice.kind == RatsRelicsChoiceKind.amuletTarget ||
            choice.kind == RatsRelicsChoiceKind.luteSwap;

    bool canConfirmTargets = false;
    if (choice.kind == RatsRelicsChoiceKind.killTarget ||
        choice.kind == RatsRelicsChoiceKind.amuletTarget) {
      canConfirmTargets = _selectedChoicePairIds.length == choice.maxSelect;
    } else if (choice.kind == RatsRelicsChoiceKind.luteSwap &&
        _selectedChoicePairIds.length == 2) {
      final p0 = state.pairById(_selectedChoicePairIds[0]);
      final p1 = state.pairById(_selectedChoicePairIds[1]);
      final selfId = widget.controller.selfId;
      canConfirmTargets = p0 != null &&
          p1 != null &&
          ((p0.ownerId == selfId && p1.ownerId != selfId) ||
              (p1.ownerId == selfId && p0.ownerId != selfId));
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: rrCrimson.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: rrGold, width: 1.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_fix_high_rounded, color: rrGold, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  choice.promptPtBr,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: rrGold,
                  ),
                ),
              ),
            ],
          ),
          if (choice.kind == RatsRelicsChoiceKind.chooseEffectOrder) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: choice.eligibleEffectIds.map((eid) {
                final eff = state.effectQueue
                    .where((e) => e.id == eid)
                    .cast<PendingRelicEffect?>()
                    .firstWhere((_) => true, orElse: () => null);
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: rrGold,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () =>
                      widget.controller.resolveChoice(effectId: eid),
                  child: Text(
                    eff?.labelPtBr ?? eid,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                );
              }).toList(),
            ),
          ] else if (isTargetSelection) ...[
            const SizedBox(height: 6),
            Text(
              choice.kind == RatsRelicsChoiceKind.luteSwap
                  ? 'Toque em 1 Aliado seu e 1 Inimigo destacados na mesa (${_selectedChoicePairIds.length}/2).'
                  : 'Toque nos pares destacados na mesa (${_selectedChoicePairIds.length}/${choice.maxSelect}).${choice.maxSelect == 2 ? " A ordem de seleção define quem vai para o topo do descarte." : ""}',
              style: const TextStyle(
                  fontSize: 11.5, color: NoirTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: rrGold,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: canConfirmTargets
                      ? () {
                          final ids = List<String>.from(_selectedChoicePairIds);
                          setState(() => _selectedChoicePairIds.clear());
                          widget.controller.resolveChoice(selectedPairIds: ids);
                        }
                      : null,
                  icon: const Icon(Icons.check_rounded, size: 17),
                  label: const Text(
                    'CONFIRMAR',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                if (choice.optional) ...[
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: () {
                      setState(() => _selectedChoicePairIds.clear());
                      widget.controller.resolveChoice(skip: true);
                    },
                    child: const Text('Pular (Opcional)'),
                  ),
                ],
              ],
            ),
          ] else if (choice.kind == RatsRelicsChoiceKind.keyPlayPair) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Selecione 1 Rato e 1 Relíquia na sua mão abaixo e clique em "JOGAR VIA CHAVE", ou pule:',
                    style: TextStyle(
                        fontSize: 11.5, color: NoirTheme.textPrimary),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () {
                    _clearHandSelection();
                    widget.controller.resolveChoice(skip: true);
                  },
                  child: const Text('Pular Chave'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCenterDecksRow({
    required RatsRelicsState state,
    required bool canDrawNow,
    required bool isMyTurn,
  }) {
    final topRatDiscard =
        state.ratDiscard.isEmpty ? null : state.ratDiscard.last;
    final topRelicDiscard =
        state.relicDiscard.isEmpty ? null : state.relicDiscard.last;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1512),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: canDrawNow
              ? rrGold.withValues(alpha: 0.65)
              : NoirTheme.border,
        ),
      ),
      child: Row(
        children: [
          // Baralhos empilhados à esquerda (clicar em qualquer um compra 1 Rato + 1 Relíquia!)
          Expanded(
            flex: 3,
            child: Wrap(
              spacing: 14,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                KeyedSubtree(
                  key: _ratDeckKey,
                  child: StackedDrawDeckWidget(
                    title: 'Baralho Ratos',
                    actionLabel: 'COMPRAR PAR',
                    cardCount: state.ratDeckCount,
                    cardBackAsset: RatsRelicsCatalog.ratBackPath,
                    accentColor: rrEmerald,
                    canDraw: canDrawNow,
                    width: 68,
                    aspectRatio: 0.71,
                    onTap: canDrawNow ? widget.controller.drawPair : null,
                  ),
                ),
                KeyedSubtree(
                  key: _relicDeckKey,
                  child: StackedDrawDeckWidget(
                    title: 'Baralho Relíquias',
                    actionLabel: 'COMPRAR PAR',
                    cardCount: state.relicDeckCount,
                    cardBackAsset: RatsRelicsCatalog.relicBackPath,
                    accentColor: rrCrimson,
                    canDraw: canDrawNow,
                    width: 68,
                    aspectRatio: 0.71,
                    onTap: canDrawNow ? widget.controller.drawPair : null,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 92,
            color: NoirTheme.border,
            margin: const EdgeInsets.symmetric(horizontal: 10),
          ),
          // Descartes abertos à direita (toque para inspecionar pilha completa)
          Expanded(
            flex: 2,
            child: InkWell(
              onTap: () => _showDiscardsDialog(state),
              borderRadius: BorderRadius.circular(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'DESCARTES (${state.ratDiscard.length})',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      color: rrGold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (topRatDiscard != null)
                        RatCardWidget(card: topRatDiscard, width: 52)
                      else
                        _emptyDiscardSlot('Rato'),
                      const SizedBox(width: 6),
                      if (topRelicDiscard != null)
                        RelicCardWidget(card: topRelicDiscard, width: 52)
                      else
                        _emptyDiscardSlot('Relíquia'),
                    ],
                  ),
                  if (isMyTurn && canDrawNow)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Toque nos baralhos para comprar',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9.5,
                          color: NoirTheme.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyDiscardSlot(String label) {
    return Container(
      width: 52,
      height: 73,
      decoration: BoxDecoration(
        color: rrBgDark,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: Center(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 9,
            color: NoirTheme.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerBoardSection({
    required RatsRelicsState state,
    required RatsRelicsPlayer player,
    required bool isSelf,
    required bool isActive,
    required RatsRelicsChoice? choice,
    required bool selectingSacrifice,
  }) {
    final winTarget = state.players.length >= 3 ? 6 : 7;
    final weaponCount = player.boardPairs
        .where((bp) => bp.relic.type == RelicType.weapon)
        .length;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isSelf
            ? const Color(0xFF1D1915)
            : NoirTheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: player.eliminated
              ? Colors.white12
              : (isActive
                  ? rrGold
                  : (isSelf
                      ? rrEmerald.withValues(alpha: 0.55)
                      : NoirTheme.border)),
          width: isActive ? 1.8 : 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                player.isBot
                    ? Icons.smart_toy_rounded
                    : Icons.shield_rounded,
                size: 15,
                color: isActive ? rrGold : rrEmerald,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${player.name}${isSelf ? " (Você)" : ""}${player.eliminated ? " • ELIMINADO" : ""}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: player.eliminated
                        ? NoirTheme.textSecondary
                        : (isActive ? rrGold : NoirTheme.textPrimary),
                  ),
                ),
              ),
              _MiniStatPill(
                label: 'Ratos ${player.boardPairs.length}/$winTarget',
                color: rrEmerald,
              ),
              const SizedBox(width: 5),
              _MiniStatPill(
                label: 'Armas $weaponCount/4',
                color: rrCrimson,
              ),
              const SizedBox(width: 5),
              _MiniStatPill(
                label: 'Mão ${player.totalHandCards}/10',
                color: rrArcane,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (player.boardPairs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Nenhum par [Rato + Relíquia] em jogo ainda.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: NoirTheme.textSecondary,
                ),
              ),
            )
          else
            ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: false),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: player.boardPairs.map((pair) {
                    bool isEligible = false;
                    bool isSelected = false;
                    String? badge;
                    Color hColor = rrGold;

                    if (choice != null &&
                        (choice.kind == RatsRelicsChoiceKind.killTarget ||
                            choice.kind == RatsRelicsChoiceKind.amuletTarget ||
                            choice.kind == RatsRelicsChoiceKind.luteSwap)) {
                      isEligible = choice.eligiblePairIds.contains(pair.id);
                      final selIdx = _selectedChoicePairIds.indexOf(pair.id);
                      isSelected = selIdx >= 0;
                      hColor = choice.kind == RatsRelicsChoiceKind.killTarget
                          ? rrCrimson
                          : rrArcane;
                      if (isSelected) {
                        badge = choice.maxSelect > 1
                            ? '${selIdx + 1}º ALVO'
                            : 'SELECIONADO';
                      } else if (isEligible) {
                        badge = choice.kind == RatsRelicsChoiceKind.luteSwap
                            ? (isSelf ? 'SEU ALIADO' : 'INIMIGO')
                            : 'ALVO';
                      }
                    } else if (selectingSacrifice && isSelf) {
                      isEligible = true;
                      isSelected = _selectedSacrificePairIds.contains(pair.id);
                      hColor = rrCrimson;
                      badge = isSelected ? 'SACRIFICAR' : 'TOQUE P/ SACRIFICAR';
                    }

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: BoardPairWidget(
                        pair: pair,
                        cardWidth: 66,
                        highlightEligible: isEligible,
                        selected: isSelected,
                        badgeText: badge,
                        highlightColor: hColor,
                        onTap: isEligible
                            ? () {
                                setState(() {
                                  if (choice != null &&
                                      (choice.kind ==
                                              RatsRelicsChoiceKind.killTarget ||
                                          choice.kind ==
                                              RatsRelicsChoiceKind
                                                  .amuletTarget ||
                                          choice.kind ==
                                              RatsRelicsChoiceKind.luteSwap)) {
                                    if (_selectedChoicePairIds
                                        .contains(pair.id)) {
                                      _selectedChoicePairIds.remove(pair.id);
                                    } else {
                                      if (_selectedChoicePairIds.length >=
                                          choice.maxSelect) {
                                        _selectedChoicePairIds.removeAt(0);
                                      }
                                      _selectedChoicePairIds.add(pair.id);
                                    }
                                  } else if (selectingSacrifice && isSelf) {
                                    if (_selectedSacrificePairIds
                                        .contains(pair.id)) {
                                      _selectedSacrificePairIds.remove(pair.id);
                                    } else {
                                      final need = _selectedRatId == null
                                          ? 0
                                          : RatsRelicsEngine.requiredSacrifices(
                                              player.handRats
                                                  .firstWhere((r) =>
                                                      r.id == _selectedRatId)
                                                  .kind,
                                            );
                                      if (_selectedSacrificePairIds.length >=
                                              need &&
                                          need > 0) {
                                        _selectedSacrificePairIds.removeAt(0);
                                      }
                                      _selectedSacrificePairIds.add(pair.id);
                                    }
                                  }
                                });
                              }
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHandDock({
    required RatsRelicsState state,
    required RatsRelicsPlayer self,
    required bool canPlayFromHand,
    required bool isKeyChoice,
    required RatCard? selectedRat,
    required RelicCard? selectedRelic,
    required int reqSacrifices,
    required bool reqDiscard,
  }) {
    final condErr = selectedRat != null
        ? RatsRelicsEngine.playConditionError(self, selectedRat)
        : null;

    final sacrificesReady = _selectedSacrificePairIds.length == reqSacrifices;
    final discardReady = !reqDiscard ||
        (_selectedDiscardRatId != null && _selectedDiscardRelicId != null);
    final canSubmitPair = canPlayFromHand &&
        selectedRat != null &&
        selectedRelic != null &&
        condErr == null &&
        sacrificesReady &&
        discardReady;

    String? helperHint;
    if (selectedRat != null && condErr != null) {
      helperHint = condErr;
    } else if (selectedRat != null && reqSacrifices > 0 && !sacrificesReady) {
      helperHint =
          '${selectedRat.namePtBr}: toque em $reqSacrifices aliado(s) seu(s) na mesa acima para sacrificar (${_selectedSacrificePairIds.length}/$reqSacrifices).';
    } else if (selectedRat != null && reqDiscard && !discardReady) {
      helperHint =
          'Armadilheiro: toque em 1 OUTRO Rato e 1 OUTRA Relíquia da mão abaixo para descartar.';
    } else if (canPlayFromHand &&
        (selectedRat == null || selectedRelic == null)) {
      helperHint = isKeyChoice
          ? 'Chave: escolha 1 Rato + 1 Relíquia da mão para jogar agora!'
          : 'Sua vez: selecione 1 Rato + 1 Relíquia para jogar, ou toque nos baralhos para comprar.';
    }

    return Container(
      key: _handKey,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF1B1512),
        border: Border(top: BorderSide(color: rrGold, width: 1.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Barra de dica + botão Jogar Par
          Row(
            children: [
              Expanded(
                child: Text(
                  helperHint ??
                      (selectedRat != null && selectedRelic != null
                          ? 'Pronto: ${selectedRat.namePtBr} + ${selectedRelic.namePtBr}'
                          : 'Sua Mão (${self.handRats.length} Ratos • ${self.handRelics.length} Relíquias) — segure para zoom'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: condErr != null
                        ? rrCrimson
                        : (canSubmitPair ? rrGold : NoirTheme.textSecondary),
                  ),
                ),
              ),
              if (selectedRat != null || selectedRelic != null) ...[
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Limpar seleção',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: _clearHandSelection,
                ),
              ],
              if (canPlayFromHand) ...[
                const SizedBox(width: 6),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: rrGold,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                  ),
                  onPressed: canSubmitPair
                      ? () {
                          final rId = selectedRat.id;
                          final cId = selectedRelic.id;
                          final sacs =
                              List<String>.from(_selectedSacrificePairIds);
                          final dRat = _selectedDiscardRatId;
                          final dRel = _selectedDiscardRelicId;
                          _clearHandSelection();
                          if (isKeyChoice) {
                            widget.controller.resolveChoice(
                              playRatId: rId,
                              playRelicId: cId,
                              sacrificePairIds: sacs,
                              discardRatId: dRat,
                              discardRelicId: dRel,
                            );
                          } else {
                            widget.controller.playPair(
                              ratId: rId,
                              relicId: cId,
                              sacrificePairIds: sacs,
                              discardRatId: dRat,
                              discardRelicId: dRel,
                            );
                          }
                        }
                      : null,
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: Text(
                    isKeyChoice ? 'JOGAR VIA CHAVE' : 'JOGAR PAR',
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          // Rolagem horizontal invisível (touch & mouse drag) com Ratos à esquerda e Relíquias à direita
          ScrollConfiguration(
            behavior:
                ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Ratos da mão
                  ...self.handRats.map((rat) {
                    final isMainSel = _selectedRatId == rat.id;
                    final isDiscSel = _selectedDiscardRatId == rat.id;
                    final playable =
                        RatsRelicsEngine.playConditionError(self, rat) == null;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6, top: 6),
                      child: RatCardWidget(
                        card: rat,
                        width: 74,
                        selected: isMainSel,
                        markedAsDiscard: isDiscSel,
                        playable: playable,
                        onTap: !canPlayFromHand
                            ? () => showRatZoomDialog(context, rat)
                            : () {
                                setState(() {
                                  if (isMainSel) {
                                    _selectedRatId = null;
                                    _selectedSacrificePairIds.clear();
                                    _selectedDiscardRatId = null;
                                    _selectedDiscardRelicId = null;
                                  } else if (reqDiscard &&
                                      _selectedRatId != null &&
                                      _selectedRatId != rat.id) {
                                    _selectedDiscardRatId =
                                        isDiscSel ? null : rat.id;
                                  } else {
                                    _selectedRatId = rat.id;
                                    _selectedSacrificePairIds.clear();
                                    _selectedDiscardRatId = null;
                                    _selectedDiscardRelicId = null;
                                  }
                                });
                              },
                      ),
                    );
                  }),
                  Container(
                    width: 2,
                    height: 94,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    color: rrGold.withValues(alpha: 0.35),
                  ),
                  // Relíquias da mão
                  ...self.handRelics.map((relic) {
                    final isMainSel = _selectedRelicId == relic.id;
                    final isDiscSel = _selectedDiscardRelicId == relic.id;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6, top: 6),
                      child: RelicCardWidget(
                        card: relic,
                        width: 74,
                        selected: isMainSel,
                        markedAsDiscard: isDiscSel,
                        onTap: !canPlayFromHand
                            ? () => showRelicZoomDialog(context, relic)
                            : () {
                                setState(() {
                                  if (isMainSel) {
                                    _selectedRelicId = null;
                                  } else if (reqDiscard &&
                                      _selectedRelicId != null &&
                                      _selectedRelicId != relic.id) {
                                    _selectedDiscardRelicId =
                                        isDiscSel ? null : relic.id;
                                  } else {
                                    _selectedRelicId = relic.id;
                                    if (_selectedDiscardRelicId == relic.id) {
                                      _selectedDiscardRelicId = null;
                                    }
                                  }
                                });
                              },
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatPill extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniStatPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }
}
