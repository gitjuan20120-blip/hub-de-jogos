import 'package:flutter/material.dart';

import '../../data/card_catalog.dart';
import '../../models/card_models.dart';
import '../../models/game_models.dart';
import '../../network/game_session_controller.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../widgets/card_zoom_modal.dart';
import '../widgets/game_card_widget.dart';
import '../widgets/game_phase_panels.dart';
import 'lobby_screen.dart';
import 'rules_screen.dart';

class GameScreen extends StatefulWidget {
  final GameSessionController controller;

  const GameScreen({super.key, required this.controller});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final _chatCtrl = TextEditingController();
  bool _returnedToLobby = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _chatCtrl.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    final state = widget.controller.state;
    if (state != null && state.phase == GamePhase.lobby && !_returnedToLobby) {
      _returnedToLobby = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => LobbyScreen(controller: widget.controller),
        ),
      );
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
        title: const Text('Sair da partida?'),
        content: const Text(
            'Você será desconectado da sala Wi-Fi/LAN e do chat de voz.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Continuar jogando'),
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
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final self = widget.controller.selfPlayer;
        if (state == null || self == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final isDiscussion = state.phase == GamePhase.discussionRound;
        final isMySpeakTurn =
            isDiscussion && state.currentSpeakerId == self.id;
        final canUseBadge = isDiscussion &&
            self.role != RoleType.forensicScientist &&
            self.hasBadge;
        final nonScientists = state.players
            .where((p) => p.id != state.scientistId)
            .toList();

        return PopScope(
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
                      state.round > 0
                          ? 'Rodada ${state.round}/${state.maxRounds}'
                          : 'Preparação',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (state.countdownEndsAfterRound) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: NoirTheme.crimson,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'ÚLTIMA',
                        style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                // Botão para espiar a própria carta de papel / segredos a qualquer momento
                TextButton.icon(
                  onPressed: () => _showSecretRoleDialog(context, state, self),
                  icon: const Icon(Icons.badge_rounded,
                      size: 18, color: NoirTheme.badgeGold),
                  label: const Text(
                    'Meu Papel',
                    style: TextStyle(
                      color: NoirTheme.badgeGold,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Histórico e Chat',
                  icon: const Icon(Icons.forum_outlined),
                  onPressed: () => _showChatAndLogSheet(context, state),
                ),
                IconButton(
                  tooltip: 'Regras',
                  icon: const Icon(Icons.help_outline_rounded),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RulesScreen()),
                  ),
                ),
              ],
            ),
            body: Stack(
              children: [
                Column(
                  children: [
                    // Barra fixa de Chat de Voz com animação de microfone e mute
                    SharedVoiceBar(session: widget.controller),

                    // Lembrete secreto fixo para o Cientista / Assassino / Cúmplice / Testemunha
                    _buildSecretReminderStrip(context, state, self),

                    // Conteúdo rolável principal da mesa
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 96),
                        children: [
                          // Banner do último acontecimento
                          if (state.lastAnnouncement != null)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 9),
                              decoration: BoxDecoration(
                                color: NoirTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: NoirTheme.badgeGold
                                        .withValues(alpha: 0.45)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.campaign_rounded,
                                      size: 18, color: NoirTheme.badgeGold),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      state.lastAnnouncement!,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // Painel contextual da fase atual
                          _buildPhasePanel(state, self),
                          const SizedBox(height: 12),

                          // Painel da Cena do Crime: Cartas colocadas pelo Cientista Forense (com Zoom!)
                          if (state.boardTiles.isNotEmpty) ...[
                            _buildScientistBoardSection(context, state),
                            const SizedBox(height: 14),
                          ],

                          // Mesa de todos os jogadores (4 Armas + 4 Pistas cada, TODAS com Zoom!)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'CARTAS DOS JOGADORES (TOQUE PARA DAR ZOOM)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.7,
                                  color: NoirTheme.textSecondary,
                                ),
                              ),
                              if (state.accusations.isNotEmpty)
                                Text(
                                  '${state.accusations.length} palpite(s)',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: NoirTheme.crimsonGlow,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...nonScientists.map(
                            (player) => _PlayerTableCard(
                              player: player,
                              state: state,
                              self: self,
                              voiceLevel: widget.controller
                                  .voiceLevelForPlayer(player.id),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                // Sobreposição discreta na lateral estilo Discord mostrando quem está falando
                SharedDiscordVoiceOverlay(session: widget.controller),
              ],
            ),

            // Barra inferior de ações durante as rodadas de investigação (Falar + Usar Distintivo)
            bottomNavigationBar: isDiscussion
                ? Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                    decoration: const BoxDecoration(
                      color: Color(0xFF0E121A),
                      border: Border(
                        top: BorderSide(color: NoirTheme.border, width: 1.2),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          if (canUseBadge)
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: NoirTheme.badgeGold,
                                  foregroundColor: Colors.black,
                                ),
                                onPressed: () =>
                                    _openAccusationModal(context, state, self),
                                icon: const Icon(Icons.local_police_rounded),
                                label: const Text(
                                  'USAR DISTINTIVO',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          if (canUseBadge && isMySpeakTurn)
                            const SizedBox(width: 10),
                          if (isMySpeakTurn)
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: widget.controller.finishSpeakingTurn,
                                icon: const Icon(Icons.skip_next_rounded),
                                label: const Text(
                                  'ENCERRAR FALA',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                          else if (!canUseBadge)
                            Expanded(
                              child: Text(
                                self.role == RoleType.forensicScientist
                                    ? 'Vez de ${state.playerById(state.currentSpeakerId)?.name ?? "..."} falar (Cientista apenas observa).'
                                    : 'Distintivo já utilizado • Vez de ${state.playerById(state.currentSpeakerId)?.name ?? "..."} falar.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: NoirTheme.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  )
                : null,
          ),
        );
      },
    );
  }

  Widget _buildSecretReminderStrip(
    BuildContext context,
    GameState state,
    PlayerState self,
  ) {
    if (state.phase == GamePhase.roleReveal ||
        state.phase == GamePhase.gameOver) {
      return const SizedBox.shrink();
    }

    String? text;
    Color accent = NoirTheme.badgeGold;

    if (self.role == RoleType.forensicScientist &&
        state.chosenWeaponId != null &&
        state.chosenClueId != null) {
      final murderer = state.playerById(state.murdererId);
      final w = CardCatalog.weaponById(state.chosenWeaponId!);
      final c = CardCatalog.clueById(state.chosenClueId!);
      text =
          'SEGREDO DO CIENTISTA: ${murderer?.name ?? "?"} • Arma: ${w.name} • Pista: ${c.name}';
      accent = NoirTheme.badgeGold;
    } else if ((self.role == RoleType.murderer ||
            self.role == RoleType.accomplice) &&
        state.chosenWeaponId != null &&
        state.chosenClueId != null) {
      final w = CardCatalog.weaponById(state.chosenWeaponId!);
      final c = CardCatalog.clueById(state.chosenClueId!);
      text = 'SEU CRIME SECRETO: ${w.name} + ${c.name}';
      accent = NoirTheme.crimsonGlow;
    } else if (self.role == RoleType.witness &&
        state.witnessSuspectIds.isNotEmpty) {
      final names = state.witnessSuspectIds
          .map((id) => state.playerById(id)?.name ?? '?')
          .join(' e ');
      text = 'TESTEMUNHA (não se exponha!): Suspeitos são $names';
      accent = NoirTheme.locationGreen;
    }

    if (text == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: accent.withValues(alpha: 0.14),
      child: Row(
        children: [
          Icon(Icons.lock_outline, size: 15, color: accent),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhasePanel(GameState state, PlayerState self) {
    switch (state.phase) {
      case GamePhase.roleReveal:
        return RoleRevealPanel(
          controller: widget.controller,
          state: state,
          self: self,
        );
      case GamePhase.nightKillerSelection:
        return NightKillerPanel(
          controller: widget.controller,
          state: state,
          self: self,
        );
      case GamePhase.nightWitnessReveal:
        return NightWitnessPanel(
          controller: widget.controller,
          state: state,
          self: self,
        );
      case GamePhase.scientistSetupRound1:
        return ScientistSetupRound1Panel(
          controller: widget.controller,
          state: state,
          self: self,
        );
      case GamePhase.scientistNextRound:
        return ScientistNextRoundPanel(
          controller: widget.controller,
          state: state,
          self: self,
        );
      case GamePhase.eventResolution:
        return EventResolutionPanel(
          controller: widget.controller,
          state: state,
          self: self,
        );
      case GamePhase.witnessHunt:
        return WitnessHuntPanel(
          controller: widget.controller,
          state: state,
          self: self,
        );
      case GamePhase.gameOver:
        return GameOverPanel(
          controller: widget.controller,
          state: state,
        );
      case GamePhase.discussionRound:
        final speaker = state.playerById(state.currentSpeakerId);
        return Card(
          color: NoirTheme.surface,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.record_voice_over_rounded,
                    color: NoirTheme.weaponCyan, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EXPOSIÇÃO • RODADA ${state.round}/${state.maxRounds}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: NoirTheme.weaponCyan,
                          letterSpacing: 0.7,
                        ),
                      ),
                      Text(
                        speaker?.id == self.id
                            ? 'É a SUA vez de falar! Exponha sua teoria.'
                            : 'Vez de ${speaker?.name ?? "..."} falar.',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${state.currentSpeakerIndex + 1}/${state.speakingOrderIds.length}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: NoirTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      case GamePhase.lobby:
        return const SizedBox.shrink();
    }
  }

  Widget _buildScientistBoardSection(BuildContext context, GameState state) {
    final sciPlayer = state.playerById(state.scientistId);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.science_rounded,
                    size: 18, color: NoirTheme.badgeGold),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'PISTAS DO CIENTISTA (${sciPlayer?.name ?? "Forense"}) • ${state.boardTiles.length} na mesa',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: NoirTheme.badgeGold,
                    ),
                  ),
                ),
                const Text(
                  'Toque para zoom',
                  style: TextStyle(fontSize: 11, color: NoirTheme.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 274,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: state.boardTiles.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (ctx, i) {
                  final placed = state.boardTiles[i];
                  final tile = CardCatalog.scientistTileById(placed.tileId);
                  final optLabel = (placed.selectedOptionIndex != null &&
                          placed.selectedOptionIndex! < tile.options.length)
                      ? tile.options[placed.selectedOptionIndex!]
                      : '';
                  return SizedBox(
                    width: 112,
                    child: Column(
                      children: [
                        Expanded(
                          child: ScientistTileWidget(
                            tile: tile,
                            selectedOptionIndex: placed.selectedOptionIndex,
                            onZoomTap: () => CardZoomModal.showScientistTile(
                              context,
                              tile: tile,
                              selectedOptionIndex: placed.selectedOptionIndex,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: NoirTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: NoirTheme.badgeGold
                                    .withValues(alpha: 0.45)),
                          ),
                          child: Text(
                            optLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: NoirTheme.badgeGold,
                            ),
                          ),
                        ),
                      ],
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

  Future<void> _showSecretRoleDialog(
    BuildContext context,
    GameState state,
    PlayerState self,
  ) async {
    final role = self.role;
    if (role == null) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NoirTheme.surface,
        title: Text(role.displayName),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () => CardZoomModal.showEvidence(
                  context,
                  title: role.displayName,
                  subtitle: 'Sua Carta de Jogador',
                  assetPath: role.assetPath,
                  quarterTurns: role.quarterTurns,
                ),
                child: SizedBox(
                  height: 210,
                  width: 146,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: OrientedCardImage(
                      assetPath: role.assetPath,
                      quarterTurns: role.quarterTurns,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                role.shortDescription,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 13, color: NoirTheme.textSecondary),
              ),
              if (self.role == RoleType.forensicScientist &&
                  state.chosenWeaponId != null &&
                  state.chosenClueId != null) ...[
                const Divider(color: NoirTheme.border, height: 20),
                Text(
                  'Assassino: ${state.playerById(state.murdererId)?.name ?? "?"}\n'
                  'Arma: ${CardCatalog.weaponById(state.chosenWeaponId!).name}\n'
                  'Pista: ${CardCatalog.clueById(state.chosenClueId!).name}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: NoirTheme.badgeGold,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Esconder'),
          ),
        ],
      ),
    );
  }

  Future<void> _openAccusationModal(
    BuildContext context,
    GameState state,
    PlayerState self,
  ) async {
    final suspects = state.players
        .where((p) => p.id != state.scientistId)
        .toList();
    if (suspects.isEmpty) return;

    String selectedTargetId = suspects.first.id;
    String? selectedWeaponId;
    String? selectedClueId;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: NoirTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final target = suspects.firstWhere((p) => p.id == selectedTargetId);
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (ctx, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(18),
              children: [
                Row(
                  children: [
                    const DetectiveBadgeIcon(active: true, width: 44),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'USAR DISTINTIVO • PALPITE',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: NoirTheme.badgeGold,
                            ),
                          ),
                          Text(
                            'Você tem apenas 1 chance na partida! Escolha o suspeito, a Arma e a Pista.',
                            style: TextStyle(
                                fontSize: 12, color: NoirTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  '1) Quem você acusa de ser o Assassino?',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: suspects.map((p) {
                    return ChoiceChip(
                      label: Text(p.name),
                      selected: selectedTargetId == p.id,
                      selectedColor: NoirTheme.badgeGold.withValues(alpha: 0.3),
                      onSelected: (_) => setModal(() {
                        selectedTargetId = p.id;
                        selectedWeaponId = null;
                        selectedClueId = null;
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text(
                  '2) Arma do Crime de ${target.name}:',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: NoirTheme.weaponCyan,
                  ),
                ),
                const SizedBox(height: 8),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.72,
                  children: target.weaponIds.map((wId) {
                    final card = CardCatalog.weaponById(wId);
                    return EvidenceCardTile(
                      assetPath: card.assetPath,
                      label: card.name,
                      isWeapon: true,
                      isSelected: selectedWeaponId == wId,
                      onTap: () => setModal(() => selectedWeaponId = wId),
                      onZoomTap: () => CardZoomModal.showEvidence(
                        context,
                        title: card.name,
                        subtitle: 'Arma do Crime • ${target.name}',
                        assetPath: card.assetPath,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text(
                  '3) Pista do Crime de ${target.name}:',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: NoirTheme.clueAmber,
                  ),
                ),
                const SizedBox(height: 8),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.72,
                  children: target.clueIds.map((cId) {
                    final excluded = target.excludedClueIds.contains(cId);
                    final card = CardCatalog.clueById(cId);
                    return EvidenceCardTile(
                      assetPath: card.assetPath,
                      label: card.name,
                      isWeapon: false,
                      isFaceDown: excluded,
                      isSelected: selectedClueId == cId,
                      onTap: excluded
                          ? null
                          : () => setModal(() => selectedClueId = cId),
                      onZoomTap: excluded
                          ? null
                          : () => CardZoomModal.showEvidence(
                                context,
                                title: card.name,
                                subtitle: 'Pista do Crime • ${target.name}',
                                assetPath: card.assetPath,
                              ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: NoirTheme.badgeGold,
                    foregroundColor: Colors.black,
                  ),
                  onPressed:
                      (selectedWeaponId != null && selectedClueId != null)
                          ? () {
                              Navigator.pop(ctx);
                              widget.controller.submitAccusation(
                                targetPlayerId: selectedTargetId,
                                weaponId: selectedWeaponId!,
                                clueId: selectedClueId!,
                              );
                            }
                          : null,
                  icon: const Icon(Icons.gavel_rounded),
                  label: const Text('CONFIRMAR PALPITE COM DISTINTIVO'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showChatAndLogSheet(BuildContext context, GameState state) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: NoirTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: SizedBox(
          height: 460,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
                child: Row(
                  children: [
                    const Icon(Icons.forum_rounded,
                        color: NoirTheme.badgeGold),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Chat da Mesa & Histórico de Palpites',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800),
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
                child: ListenableBuilder(
                  listenable: widget.controller,
                  builder: (_, __) {
                    final msgs =
                        widget.controller.state?.messages ?? const <ChatMessage>[];
                    return ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: msgs.length,
                      itemBuilder: (_, i) {
                        final m = msgs[msgs.length - 1 - i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: m.isSystem
                                  ? NoirTheme.badgeGold.withValues(alpha: 0.1)
                                  : NoirTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: RichText(
                              text: TextSpan(
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    color: NoirTheme.textPrimary),
                                children: [
                                  TextSpan(
                                    text: '${m.senderName}: ',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: m.isSystem
                                          ? NoirTheme.badgeGold
                                          : NoirTheme.weaponCyan,
                                    ),
                                  ),
                                  TextSpan(text: m.text),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _chatCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Enviar mensagem na mesa...',
                          isDense: true,
                        ),
                        onSubmitted: (val) {
                          if (val.trim().isNotEmpty) {
                            widget.controller.sendChat(val);
                            _chatCtrl.clear();
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: () {
                        if (_chatCtrl.text.trim().isNotEmpty) {
                          widget.controller.sendChat(_chatCtrl.text);
                          _chatCtrl.clear();
                        }
                      },
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayerTableCard extends StatelessWidget {
  final PlayerState player;
  final GameState state;
  final PlayerState self;
  final double voiceLevel;

  const _PlayerTableCard({
    required this.player,
    required this.state,
    required this.self,
    required this.voiceLevel,
  });

  @override
  Widget build(BuildContext context) {
    final isCurrentSpeaker = state.phase == GamePhase.discussionRound &&
        state.currentSpeakerId == player.id;
    final isSelf = player.id == self.id;
    final isWitnessSuspect = state.witnessSuspectIds.contains(player.id) &&
        self.role == RoleType.witness;
    final showSecretMurdererCrime = player.id == state.murdererId &&
        state.chosenWeaponId != null &&
        state.chosenClueId != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isCurrentSpeaker
              ? NoirTheme.weaponCyan
              : (isWitnessSuspect ? NoirTheme.crimsonGlow : NoirTheme.border),
          width: isCurrentSpeaker ? 2.0 : 1.1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AnimatedMicIcon(
                  isMuted: player.isMuted,
                  audioLevel: voiceLevel,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${player.name}${isSelf ? " (Você)" : ""}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                if (isCurrentSpeaker)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: NoirTheme.weaponCyan.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: NoirTheme.weaponCyan),
                    ),
                    child: const Text(
                      'FALANDO',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: NoirTheme.weaponCyan,
                      ),
                    ),
                  ),
                if (isWitnessSuspect)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: NoirTheme.crimson.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: NoirTheme.crimsonGlow),
                    ),
                    child: const Text(
                      'SUSPEITO',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: NoirTheme.crimsonGlow,
                      ),
                    ),
                  ),
                Tooltip(
                  message: player.hasBadge
                      ? 'Possui Distintivo disponível'
                      : 'Distintivo já utilizado',
                  child: DetectiveBadgeIcon(active: player.hasBadge, width: 34),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // 4 Cartas de Arma do Crime
            const Text(
              'Armas do Crime',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: NoirTheme.weaponCyan,
              ),
            ),
            const SizedBox(height: 4),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 0.72,
              children: player.weaponIds.map((wId) {
                final card = CardCatalog.weaponById(wId);
                return EvidenceCardTile(
                  assetPath: card.assetPath,
                  label: card.name,
                  isWeapon: true,
                  isKeyEvidence:
                      showSecretMurdererCrime && state.chosenWeaponId == wId,
                  onZoomTap: () => CardZoomModal.showEvidence(
                    context,
                    title: card.name,
                    subtitle: 'Arma do Crime • ${player.name}',
                    assetPath: card.assetPath,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),

            // 4 Cartas de Pista do Crime
            const Text(
              'Pistas do Crime',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: NoirTheme.clueAmber,
              ),
            ),
            const SizedBox(height: 4),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 0.72,
              children: player.clueIds.map((cId) {
                final excluded = player.excludedClueIds.contains(cId);
                final card = CardCatalog.clueById(cId);
                return EvidenceCardTile(
                  assetPath: card.assetPath,
                  label: card.name,
                  isWeapon: false,
                  isFaceDown: excluded,
                  isKeyEvidence:
                      showSecretMurdererCrime && state.chosenClueId == cId,
                  onZoomTap: excluded
                      ? null
                      : () => CardZoomModal.showEvidence(
                            context,
                            title: card.name,
                            subtitle: 'Pista do Crime • ${player.name}',
                            assetPath: card.assetPath,
                          ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
