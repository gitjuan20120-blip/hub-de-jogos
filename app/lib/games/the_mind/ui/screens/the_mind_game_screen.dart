import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/card_clear_delay.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/the_mind_catalog.dart';
import '../../models/the_mind_models.dart';
import '../../network/the_mind_session_controller.dart';
import '../widgets/the_mind_card_widget.dart';
import 'the_mind_lobby_screen.dart';
import 'the_mind_rules_screen.dart';

class TheMindGameScreen extends StatefulWidget {
  final TheMindSessionController controller;

  const TheMindGameScreen({super.key, required this.controller});

  @override
  State<TheMindGameScreen> createState() => _TheMindGameScreenState();
}

class _TheMindGameScreenState extends State<TheMindGameScreen> {
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _deckKey = GlobalKey();
  final GlobalKey _tableKey = GlobalKey();
  final GlobalKey _handKey = GlobalKey();
  final ScrollController _teamScrollCtrl = ScrollController();
  final ScrollController _handScrollCtrl = ScrollController();
  final CardDrawAnimationController _flightCtrl = CardDrawAnimationController();
  final CardClearHoldController<List<TheMindPlayedCard>> _tableClearHold =
      CardClearHoldController<List<TheMindPlayedCard>>();

  bool _returnedToLobby = false;
  int _lastDealSeq = 0;
  int _lastPlaySeq = 0;
  int _lastDiscardCount = 0;
  TheMindPhase? _lastPhase;
  List<TheMindPlayedCard> _lastNonEmptyTablePile = const [];

  @override
  void initState() {
    super.initState();
    final s = widget.controller.state;
    _lastDealSeq = s?.dealAnimSeq ?? 0;
    _lastPlaySeq = s?.playAnimSeq ?? 0;
    _lastDiscardCount = s?.discardPile.length ?? 0;
    _lastPhase = s?.phase;
    if (s != null && s.tablePile.isNotEmpty) {
      _lastNonEmptyTablePile = List<TheMindPlayedCard>.from(s.tablePile);
    }
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _teamScrollCtrl.dispose();
    _handScrollCtrl.dispose();
    _flightCtrl.dispose();
    _tableClearHold.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    final state = widget.controller.state;
    if (state == null) return;

    if (state.phase == TheMindPhase.lobby && !_returnedToLobby) {
      _returnedToLobby = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => TheMindLobbyScreen(controller: widget.controller),
        ),
      );
      return;
    }

    if (state.tablePile.isNotEmpty) {
      _lastNonEmptyTablePile = List<TheMindPlayedCard>.from(state.tablePile);
    }

    // Segura a última carta jogada visível sobre a mesa por 2,3s antes de limpar/mudar para Tela de Nível Concluído ou Fim de Jogo
    final prevPhase = _lastPhase;
    _lastPhase = state.phase;
    if (prevPhase == TheMindPhase.realtimePlay &&
        (state.phase == TheMindPhase.levelClear ||
            state.phase == TheMindPhase.victory ||
            state.phase == TheMindPhase.defeat) &&
        _lastNonEmptyTablePile.isNotEmpty) {
      final finalEntry = _lastNonEmptyTablePile.last;
      _tableClearHold.hold(
        List<TheMindPlayedCard>.from(_lastNonEmptyTablePile),
        caption: state.phase == TheMindPhase.defeat
            ? 'Última carta na mesa: ${finalEntry.cardNumber} (${finalEntry.playerName})'
            : 'Nível ${state.currentLevel} fechado com ${finalEntry.cardNumber} (${finalEntry.playerName})!',
        duration: const Duration(milliseconds: 2300),
      );
    }

    if (state.dealAnimSeq > _lastDealSeq) {
      _lastDealSeq = state.dealAnimSeq;
      _tableClearHold.clearNow();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _flightCtrl.triggerFlight(
          fromKey: _deckKey,
          toKey: _handKey,
          stackKey: _stackKey,
          cardBackAsset: TheMindCatalog.cardBackPath,
          accentColor: mindGlow,
          count: state.currentLevel.clamp(1, 4),
        );
      });
    }

    if (state.playAnimSeq > _lastPlaySeq) {
      _lastPlaySeq = state.playAnimSeq;
      final topPlay = state.tablePile.isNotEmpty ? state.tablePile.last : null;
      final topAsset = topPlay != null
          ? TheMindCatalog.numberCardPath(topPlay.cardNumber)
          : TheMindCatalog.cardBackPath;
      final playedBySelf = topPlay?.playerId == widget.controller.selfId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _flightCtrl.triggerFlight(
          fromKey: playedBySelf ? _handKey : null,
          toKey: _tableKey,
          stackKey: _stackKey,
          cardBackAsset: topAsset,
          accentColor: mindAccent,
          count: 1,
          actorLabel: topPlay != null
              ? '${topPlay.playerName} jogou ${topPlay.cardNumber}!'
              : null,
          fallbackStartFraction:
              playedBySelf ? const Offset(0.5, 0.85) : const Offset(0.5, 0.16),
          fallbackEndFraction: const Offset(0.5, 0.45),
        );
      });
    }

    if (state.discardPile.length > _lastDiscardCount) {
      final latestDisc = state.discardPile.last;
      _lastDiscardCount = state.discardPile.length;
      final isSelf = latestDisc.playerId == widget.controller.selfId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _flightCtrl.triggerFlight(
          fromKey: isSelf ? _handKey : null,
          stackKey: _stackKey,
          cardBackAsset: TheMindCatalog.numberCardPath(latestDisc.cardNumber),
          accentColor: NoirTheme.crimsonGlow,
          actorLabel: '${latestDisc.playerName} descartou ${latestDisc.cardNumber}',
          fallbackStartFraction:
              isSelf ? const Offset(0.5, 0.85) : const Offset(0.5, 0.16),
          fallbackEndFraction: const Offset(0.5, 0.64),
        );
      });
    } else if (state.discardPile.length < _lastDiscardCount) {
      _lastDiscardCount = state.discardPile.length;
    }

    final err = widget.controller.errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      widget.controller.clearError();
    }
  }

  Future<void> _confirmLeave() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NoirTheme.surface,
        title: const Text('Sair da partida de The Mind?'),
        content: const Text(
          'Você será desconectado da equipe Wi-Fi e do chat de voz.',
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

  void _showLogsSheet(BuildContext context, TheMindState state) {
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
                'HISTÓRICO DA EQUIPE',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                  color: mindGlow,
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
                    return Text(log, style: const TextStyle(fontSize: 12.5));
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
      listenable: Listenable.merge([widget.controller, _tableClearHold]),
      builder: (context, _) {
        final state = widget.controller.state;
        final self = widget.controller.selfPlayer;
        if (state == null || self == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final isRealtime = state.phase == TheMindPhase.realtimePlay;
        final isSync = state.phase == TheMindPhase.syncCheck;
        final isVote = state.phase == TheMindPhase.shurikenVote;
        final isEnded = state.phase == TheMindPhase.victory ||
            state.phase == TheMindPhase.defeat;
        final canPlayLowest = isRealtime && self.hand.isNotEmpty;
        final canAskShuriken = isRealtime && state.shurikens > 0;
        final deckRemaining = (100 -
                state.tablePile.length -
                state.discardPile.length -
                state.totalRemainingCards)
            .clamp(0, 100);

        return GameThemeScope(
          identity: GameVisualIdentity.theMind,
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
              title: Text(
                'THE MIND • Nível ${state.currentLevel}/${state.maxLevel}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: 'Histórico',
                  icon: const Icon(Icons.history_rounded),
                  onPressed: () => _showLogsSheet(context, state),
                ),
                IconButton(
                  tooltip: 'Regras do The Mind',
                  icon: const Icon(Icons.menu_book_rounded, color: mindAccent),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TheMindRulesScreen(),
                    ),
                  ),
                ),
              ],
            ),
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.theMind,
              scrimOverride: 0.32,
              child: Stack(
              key: _stackKey,
              children: [
                Column(
                  children: [
                    SharedVoiceBar(session: widget.controller),

                    // Faixa de reserva cooperativa: Vidas + Estrelas Ninjas + Equipe
                    _buildResourcesAndTeamStrip(state, self),

                    // Área central da mesa
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        children: [
                          if (state.lastMistakeAlert != null)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: NoirTheme.crimson.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: NoirTheme.crimsonGlow,
                                  width: 1.6,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.warning_amber_rounded,
                                      color: NoirTheme.crimsonGlow),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      state.lastMistakeAlert!,
                                      style: const TextStyle(
                                        fontSize: 12.2,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (state.lastAnnouncement != null && !isSync)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Center(
                                child: TabletopFloatingLabel(
                                  icon: Icons.psychology_rounded,
                                  text: state.lastAnnouncement!,
                                  color: isRealtime ? mindAccent : mindGlow,
                                ),
                              ),
                            ),

                          if (_tableClearHold.isHolding) ...[
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: CardClearHoldPill(
                                  identity: GameVisualIdentity.theMind,
                                  caption: _tableClearHold.caption ??
                                      'Última carta jogada na mesa',
                                  duration: _tableClearHold.duration,
                                  holdSeq: _tableClearHold.holdSeq,
                                  accentColor: mindAccent,
                                  onDismiss: _tableClearHold.clearNow,
                                ),
                              ),
                            ),
                            _buildCenterTable(
                              context,
                              state,
                              deckRemaining: deckRemaining,
                              isRealtime: false,
                              overrideTablePile: _tableClearHold.heldValue,
                            ),
                          ] else if (isEnded)
                            _buildEndGamePanel(state)
                          else if (state.phase == TheMindPhase.levelClear)
                            _buildLevelClearPanel(state)
                          else ...[
                            if (isVote) _buildShurikenVotePanel(state, self),
                            if (isSync) _buildSyncCheckPanel(state, self),

                            // Mesa principal aberta: Baralho + Pilha Central + Carta de Nível direto na mesa
                            _buildCenterTable(
                              context,
                              state,
                              deckRemaining: deckRemaining,
                              isRealtime: isRealtime,
                            ),

                            // Cartas descartadas flutuantes sobre a mesa
                            if (state.discardPile.isNotEmpty)
                              _buildDiscardStrip(context, state),
                          ],
                        ],
                      ),
                    ),

                    // Mão inferior do jogador (sempre ordenada + rolagem horizontal invisível)
                    if (!isEnded && state.phase != TheMindPhase.levelClear)
                      _buildHandDock(
                        state,
                        self,
                        canPlayLowest: canPlayLowest,
                        canAskShuriken: canAskShuriken,
                      ),
                  ],
                ),

                // Cartas voando entre baralho, mão e mesa
                CardDrawFlightOverlay(controller: _flightCtrl),

                // Sobreposição discreta estilo Discord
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

  Widget _buildResourcesAndTeamStrip(TheMindState state, TheMindPlayer self) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      color: const Color(0xFF0A0F24).withValues(alpha: 0.72),
      child: Column(
        children: [
          Row(
            children: [
              // Reserva de Vidas (Coelho)
              _resourceCounter(
                assetPath: TheMindCatalog.lifeCardPath,
                label: 'Vidas',
                count: state.lives,
                max: TheMindState.maxLivesCap,
                accent: const Color(0xFFFB7185),
              ),
              const SizedBox(width: 8),
              // Reserva de Estrelas Ninjas
              _resourceCounter(
                assetPath: TheMindCatalog.shurikenCardPath,
                label: 'Estrelas',
                count: state.shurikens,
                max: TheMindState.maxShurikensCap,
                accent: mindAccent,
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: NoirTheme.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: mindGlow.withValues(alpha: 0.55)),
                ),
                child: Text(
                  'Restam ${state.totalRemainingCards} carta(s)',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: mindGlow,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 44,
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
                controller: _teamScrollCtrl,
                scrollDirection: Axis.horizontal,
                itemCount: state.players.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final p = state.players[i];
                  final isSelf = p.id == self.id;
                  Color border = NoirTheme.border;
                  IconData? statusIcon;
                  Color? iconColor;

                  if (state.phase == TheMindPhase.syncCheck) {
                    if (p.visibleHandCount == 0 || p.isReady) {
                      border = NoirTheme.locationGreen;
                      statusIcon = Icons.check_circle_rounded;
                      iconColor = NoirTheme.locationGreen;
                    } else {
                      statusIcon = Icons.hourglass_top_rounded;
                      iconColor = mindGlow;
                    }
                  } else if (state.phase == TheMindPhase.shurikenVote) {
                    if (p.shurikenVote == true) {
                      border = NoirTheme.locationGreen;
                      statusIcon = Icons.thumb_up_alt_rounded;
                      iconColor = NoirTheme.locationGreen;
                    } else {
                      statusIcon = Icons.how_to_vote_rounded;
                      iconColor = mindAccent;
                    }
                  } else if (p.visibleHandCount == 0) {
                    border = NoirTheme.locationGreen.withValues(alpha: 0.7);
                  }

                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isSelf
                          ? mindAccent.withValues(alpha: 0.16)
                          : NoirTheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (statusIcon != null) ...[
                          Icon(statusIcon, size: 14, color: iconColor),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          isSelf ? '${p.name} (Você)' : p.name,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '🃏${p.visibleHandCount}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: NoirTheme.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resourceCounter({
    required String assetPath,
    required String label,
    required int count,
    required int max,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.65)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.asset(
              assetPath,
              width: 18,
              height: 26,
              cacheWidth: 64,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$label: $count/$max',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncCheckPanel(TheMindState state, TheMindPlayer self) {
    final needReady = self.hand.isNotEmpty && !self.isReady;
    final waiting = state.players
        .where((p) => p.visibleHandCount > 0 && !p.isReady)
        .length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF0C2340),
            NoirTheme.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: mindGlow, width: 1.5),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.self_improvement_rounded, color: mindGlow, size: 24),
              SizedBox(width: 8),
              Text(
                'FASE DE CONCENTRAÇÃO MENTAL',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  color: mindGlow,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Olhe suas cartas em silêncio absoluto. Quando estiver concentrado, toque em "Pronto / Concentrar" para liberar a mesa em tempo real.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: NoirTheme.textSecondary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          if (needReady)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: mindGlow,
                foregroundColor: const Color(0xFF06101E),
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              ),
              onPressed: () => widget.controller.setReady(true),
              icon: const Icon(Icons.back_hand_rounded),
              label: const Text(
                'PRONTO / CONCENTRAR',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: NoirTheme.locationGreen.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: NoirTheme.locationGreen),
              ),
              child: Text(
                'Você está sincronizado! Aguardando $waiting colega(s)...',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: NoirTheme.locationGreen,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildShurikenVotePanel(TheMindState state, TheMindPlayer self) {
    final requester =
        state.playerById(state.shurikenRequesterId)?.name ?? 'Um colega';
    final alreadyVoted = self.shurikenVote != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF231308),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: mindAccent, width: 1.8),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Image.asset(
                  TheMindCatalog.shurikenCardPath,
                  width: 24,
                  height: 34,
                  cacheWidth: 72,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$requester pediu ESTRELA NINJA! (Votação Unânime)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                    color: mindAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Se TODOS concordarem, gasta-se 1 Estrela Ninja e cada jogador descarta sua menor carta virada para cima. Se 1 recusar, a estrela é preservada.',
            style: TextStyle(fontSize: 12, color: NoirTheme.textSecondary),
          ),
          const SizedBox(height: 10),
          if (!alreadyVoted)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: NoirTheme.crimsonGlow,
                      side: const BorderSide(color: NoirTheme.crimsonGlow),
                    ),
                    onPressed: () => widget.controller.voteShuriken(false),
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('RECUSAR'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: mindAccent,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => widget.controller.voteShuriken(true),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('CONCORDAR'),
                  ),
                ),
              ],
            )
          else
            const Text(
              'Seu voto foi registrado — aguardando os demais jogadores...',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: mindAccent,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCenterTable(
    BuildContext context,
    TheMindState state, {
    required int deckRemaining,
    required bool isRealtime,
    List<TheMindPlayedCard>? overrideTablePile,
  }) {
    final pile = overrideTablePile ?? state.tablePile;
    final top = pile.isNotEmpty ? pile.last : null;

    // Cartas centrais diretamente sobre a mesa cósmica (sem caixa retangular pesada)
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
      child: Column(
        children: [
          if (isRealtime)
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: TabletopFloatingLabel(
                icon: Icons.bolt_rounded,
                text: 'TEMPO REAL • SEM TURNOS • SILÊNCIO MENTAL!',
                color: mindAccent,
              ),
            ),
          Wrap(
            spacing: 22,
            runSpacing: 16,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Baralho empilhado direto sobre a mesa
              TabletopCardShadow(
                child: StackedDrawDeckWidget(
                  key: _deckKey,
                  title: 'BARALHO',
                  cardCount: deckRemaining,
                  cardBackAsset: TheMindCatalog.cardBackPath,
                  accentColor: mindGlow,
                  canDraw: false,
                  width: 84,
                ),
              ),

              // Pilha central da mesa (carta apoiada diretamente sobre a mesa cósmica)
              KeyedSubtree(
                key: _tableKey,
                child: top != null
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TabletopCardShadow(
                            glowColor: mindAccent,
                            child: TheMindNumberCardWidget(
                              number: top.cardNumber,
                              width: 102,
                              onZoomTap: () =>
                                  TheMindZoomDialog.showSwipeableNumbers(
                                context,
                                numbers:
                                    pile.map((e) => e.cardNumber).toList(),
                                initialIndex: pile.length - 1,
                                subtitleFor: (_, idx) =>
                                    'Jogada por ${pile[idx].playerName} na pilha central.',
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          TabletopFloatingLabel(
                            text: 'Por ${top.playerName}',
                            color: mindGlow,
                          ),
                        ],
                      )
                    : Container(
                        width: 102,
                        height: 148,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: mindGlow.withValues(alpha: 0.42),
                            width: 1.4,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.psychology_alt_rounded,
                              color: mindGlow.withValues(alpha: 0.78),
                              size: 34,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'MESA\n(1 → 100)',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFB4C0E0),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),

              // Carta oficial do Nível atual diretamente sobre a mesa
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => TheMindZoomDialog.show(
                  context,
                  assetPath: TheMindCatalog.levelCardPath(state.currentLevel),
                  title: 'Nível ${state.currentLevel}/${state.maxLevel}',
                  subtitle: TheMindCatalog.rewardDescriptionForLevel(
                          state.currentLevel) ??
                      'Complete para avançar ao próximo nível',
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TabletopCardShadow(
                      child: Container(
                        width: 84,
                        height: 124,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: mindAccent.withValues(alpha: 0.75)),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Image.asset(
                            TheMindCatalog.levelCardPath(state.currentLevel),
                            fit: BoxFit.cover,
                            cacheWidth: 200,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    TabletopFloatingLabel(
                      text: 'NÍVEL ${state.currentLevel}',
                      color: mindAccent,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDiscardStrip(BuildContext context, TheMindState state) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          const TabletopFloatingLabel(
            text: 'CARTAS DESCARTADAS VISÍVEIS',
            color: Color(0xFFB4C0E0),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: state.discardPile.map((d) {
              final isStar = d.reason == 'shuriken';
              final c = isStar ? mindAccent : NoirTheme.crimsonGlow;
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: c.withValues(alpha: 0.8)),
                ),
                child: Text(
                  '${isStar ? "★" : "✕"} ${d.cardNumber} (${d.playerName})',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: c,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHandDock(
    TheMindState state,
    TheMindPlayer self, {
    required bool canPlayLowest,
    required bool canAskShuriken,
  }) {
    final lowest = self.hand.isNotEmpty ? self.hand.first : null;

    return ThemedPlayerHandTray(
      key: _handKey,
      identity: GameVisualIdentity.theMind,
      isActiveTurn: canPlayLowest,
      highlightColor: mindAccent,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  self.hand.isEmpty
                      ? 'SUA MÃO ESTÁ VAZIA! Aguarde seus colegas concluírem o nível.'
                      : 'SUA MÃO (${self.hand.length}) • Menor carta jogável: $lowest',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: mindGlow,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (self.hand.isNotEmpty)
            SizedBox(
              height: 136,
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
                  controller: _handScrollCtrl,
                  scrollDirection: Axis.horizontal,
                  dragStartBehavior: DragStartBehavior.down,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.only(top: 10, bottom: 4),
                  itemCount: self.hand.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final numVal = self.hand[i];
                    final isLowest = i == 0;
                    void openHandZoom() {
                      TheMindZoomDialog.showSwipeableNumbers(
                        context,
                        numbers: self.hand,
                        initialIndex: i,
                        actionLabelFor: (n, idx) =>
                            (idx == 0 && canPlayLowest)
                                ? 'Jogar Menor ($n)'
                                : null,
                        onActionFor: (_, idx) =>
                            (idx == 0 && canPlayLowest)
                                ? widget.controller.playLowestCard
                                : null,
                        blockedReasonFor: (_, idx) =>
                            (idx > 0 && canPlayLowest)
                                ? 'Você só pode jogar sua menor carta ($lowest) primeiro!'
                                : null,
                      );
                    }

                    return TheMindNumberCardWidget(
                      number: numVal,
                      width: 80,
                      isLowestPlayable: isLowest && canPlayLowest,
                      dimmed: !isLowest && canPlayLowest,
                      onTap: () {
                        if (isLowest && canPlayLowest) {
                          widget.controller.playLowestCard();
                        } else if (!isLowest && canPlayLowest) {
                          openHandZoom();
                        } else {
                          openHandZoom();
                        }
                      },
                      onZoomTap: openHandZoom,
                    );
                  },
                ),
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: mindAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed:
                      canPlayLowest ? widget.controller.playLowestCard : null,
                  icon: const Icon(Icons.bolt_rounded, size: 19),
                  label: Text(
                    lowest != null
                        ? 'JOGAR MENOR ($lowest)'
                        : 'SEM CARTAS NA MÃO',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: mindGlow,
                    side: BorderSide(
                      color: canAskShuriken ? mindGlow : Colors.white24,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed:
                      canAskShuriken ? widget.controller.requestShuriken : null,
                  icon: const Icon(Icons.star_rounded, size: 18),
                  label: Text(
                    'ESTRELA (${state.shurikens})',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLevelClearPanel(TheMindState state) {
    final isHost = widget.controller.isHost;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            NoirTheme.locationGreen.withValues(alpha: 0.25),
            NoirTheme.surface,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: NoirTheme.locationGreen, width: 1.6),
      ),
      child: Column(
        children: [
          const Icon(Icons.verified_rounded,
              color: NoirTheme.locationGreen, size: 42),
          const SizedBox(height: 8),
          Text(
            'NÍVEL ${state.currentLevel}/${state.maxLevel} CONCLUÍDO!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 18,
              color: NoirTheme.locationGreen,
            ),
          ),
          if (state.lastRewardMessage != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: mindAccent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: mindAccent),
              ),
              child: Text(
                state.lastRewardMessage!,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 12.5,
                  color: mindAccent,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (isHost)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: mindAccent,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              ),
              onPressed: widget.controller.advanceToNextLevel,
              icon: const Icon(Icons.skip_next_rounded),
              label: Text(
                'DISTRIBUIR NÍVEL ${state.currentLevel + 1}/${state.maxLevel}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            )
          else
            const Text(
              'Aguardando o anfitrião iniciar o próximo nível...',
              style: TextStyle(color: NoirTheme.textSecondary),
            ),
        ],
      ),
    );
  }

  Widget _buildEndGamePanel(TheMindState state) {
    final won = state.phase == TheMindPhase.victory;
    final isHost = widget.controller.isHost;
    final accent = won ? NoirTheme.locationGreen : NoirTheme.crimsonGlow;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: NoirTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent, width: 1.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            won ? Icons.emoji_events_rounded : Icons.heart_broken_rounded,
            color: accent,
            size: 46,
          ),
          const SizedBox(height: 8),
          Text(
            won ? 'VITÓRIA DA EQUIPE!' : 'DERROTA — SEM VIDAS',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 20,
              color: accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            won
                ? 'Vocês sincronizaram as mentes e venceram todos os ${state.maxLevel} níveis com ${state.lives} vida(s) restante(s)!'
                : 'A equipe chegou até o Nível ${state.currentLevel}/${state.maxLevel}. Tentem novamente!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: NoirTheme.textSecondary,
            ),
          ),
          if (state.tablePile.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Cartas jogadas na última mesa: ${state.tablePile.map((e) => "${e.cardNumber} (${e.playerName})").join(" → ")}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
          const SizedBox(height: 18),
          if (isHost)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: mindAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: widget.controller.resetToLobby,
              icon: const Icon(Icons.replay_rounded),
              label: const Text('JOGAR NOVAMENTE (LOBBY)'),
            )
          else
            const Text(
              'Aguardando o anfitrião reiniciar a sala...',
              textAlign: TextAlign.center,
              style: TextStyle(color: NoirTheme.textSecondary),
            ),
        ],
      ),
    );
  }
}
