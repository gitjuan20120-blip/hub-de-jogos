import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../../models/cn_models.dart';
import '../../network/cn_session_controller.dart';
import '../widgets/cn_card_widget.dart';
import 'cn_game_screen.dart';
import 'cn_rules_screen.dart';

class CnLobbyScreen extends StatefulWidget {
  final CnSessionController controller;

  const CnLobbyScreen({super.key, required this.controller});

  @override
  State<CnLobbyScreen> createState() => _CnLobbyScreenState();
}

class _CnLobbyScreenState extends State<CnLobbyScreen> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onUpdate);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onUpdate);
    super.dispose();
  }

  void _onUpdate() {
    final s = widget.controller.state;
    if (s != null && s.phase != CnPhase.lobby && !_navigated && mounted) {
      _navigated = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => CnGameScreen(controller: widget.controller),
        ),
      );
    }
  }

  Future<void> _leave() async {
    await widget.controller.leaveSession();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        if (state == null) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final me = widget.controller.selfPlayer;
        final isHost = widget.controller.isHost;
        final isP2p = widget.controller.isP2pOnline;
        final t0Count = state.teamPlayers(0).length;
        final t1Count = state.teamPlayers(1).length;
        final perTeam = state.isFourPlayer ? 2 : 1;
        final canStart = state.players.length == state.targetPlayerCount &&
            t0Count == perTeam &&
            t1Count == perTeam;
        final usedFactions = state.players
            .where((p) => p.id != widget.controller.selfId)
            .map((p) => p.faction)
            .toSet();

        return GameThemeScope(
          identity: GameVisualIdentity.commandNature,
          child: PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _leave();
            },
            child: Scaffold(
            appBar: AppBar(
              title: Text('Lobby • ${state.roomName}'),
              leading: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: _leave,
              ),
              actions: [
                IconButton(
                  tooltip: 'Regras e Cartas (PT-BR)',
                  icon: const Icon(Icons.menu_book_rounded, color: cnPrimary),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CnRulesScreen()),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (isP2p ? kP2pOnlineAccent : cnPrimary)
                            .withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: isP2p ? kP2pOnlineAccent : cnPrimary),
                      ),
                      child: Text(
                        isP2p ? 'P2P • ${state.roomCode}' : state.roomCode,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: isP2p ? kP2pOnlineAccentLight : cnPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.commandNature,
              child: Stack(
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isP2p)
                            P2pLobbyRoomCard(
                              roomCode: state.roomCode,
                              subtitle: state.isFourPlayer
                                  ? '4P (2x2 Duplas • 6 AP)'
                                  : '2P (1x1 Duelo • 4 AP)',
                              isHost: isHost,
                              connectedRelays:
                                  widget.controller.p2pConnectedRelays,
                              remotePeersCount:
                                  widget.controller.p2pRemotePeersCount,
                            )
                          else
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    const Icon(Icons.wifi,
                                        color: NoirTheme.locationGreen),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Wi-Fi: ${state.hostIp}:${state.hostPort}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w800),
                                          ),
                                          Text(
                                            'Modo ${state.isFourPlayer ? "4P (2x2 Duplas • 6 AP)" : "2P (1x1 Duelo • 4 AP)"} • ${state.players.length}/${state.targetPlayerCount} jogadores',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: NoirTheme.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Copiar IP',
                                      icon: const Icon(Icons.copy_rounded,
                                          size: 18),
                                      onPressed: () {
                                        Clipboard.setData(ClipboardData(
                                            text:
                                                '${state.hostIp}:${state.hostPort}'));
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                              content: Text('IP copiado!')),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 10),
                          SharedVoiceBar(session: widget.controller),
                          const SizedBox(height: 12),

                          // Seletor rápido da própria Facção (e troca de time em 4P)
                          if (me != null) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Sua Facção (Sábio)',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5),
                                ),
                                if (state.isFourPlayer)
                                  TextButton.icon(
                                    onPressed: widget.controller.switchTeam,
                                    icon: const Icon(Icons.swap_horiz_rounded,
                                        size: 17),
                                    label: Text(
                                        'Trocar para Time ${me.teamId == 0 ? 2 : 1}'),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final f in CnFactionExt.playable)
                                  ChoiceChip(
                                    avatar: Image.asset(f.tokenAssetPath,
                                        width: 18, height: 18),
                                    label: Text(f.shortName),
                                    selected: me.faction == f,
                                    selectedColor:
                                        cnFactionColor(f).withValues(alpha: 0.35),
                                    onSelected: usedFactions.contains(f)
                                        ? null
                                        : (_) =>
                                            widget.controller.selectFaction(f),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                          ],

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Sábios na Arena (${state.players.length}/${state.targetPlayerCount})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              if (widget.controller.isHost)
                                Row(
                                  children: [
                                    TextButton.icon(
                                      onPressed: state.players.length <
                                              state.targetPlayerCount
                                          ? widget.controller.addBot
                                          : null,
                                      icon: const Icon(Icons.smart_toy_outlined,
                                          size: 17),
                                      label: const Text('+ Bot'),
                                    ),
                                    TextButton.icon(
                                      onPressed: state.players.length <
                                              state.targetPlayerCount
                                          ? widget.controller.fillWithBots
                                          : null,
                                      icon: const Icon(
                                          Icons.group_add_outlined,
                                          size: 17),
                                      label: const Text('Preencher'),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Expanded(
                            child: ListView.builder(
                              itemCount: state.players.length,
                              itemBuilder: (context, idx) {
                                final p = state.players[idx];
                                final fColor = cnFactionColor(p.faction);
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor:
                                          fColor.withValues(alpha: 0.22),
                                      child: Image.asset(
                                        p.faction.tokenAssetPath,
                                        width: 24,
                                        height: 24,
                                      ),
                                    ),
                                    title: Text(
                                      '${p.name}${p.isHost ? " (Anfitrião)" : ""}${p.isBot ? " [BOT]" : ""}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800),
                                    ),
                                    subtitle: Text(
                                      'Time ${p.teamId + 1} • ${p.faction.sageName}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: fColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    trailing: (widget.controller.isHost &&
                                            !p.isHost)
                                        ? IconButton(
                                            icon: const Icon(
                                              Icons.person_remove_rounded,
                                              color: NoirTheme.crimsonGlow,
                                            ),
                                            onPressed: () => widget.controller
                                                .removePlayer(p.id),
                                          )
                                        : null,
                                  ),
                                );
                              },
                            ),
                          ),
                          if (widget.controller.errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                widget.controller.errorMessage!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: NoirTheme.crimsonGlow,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (widget.controller.isHost)
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: cnPrimary,
                                foregroundColor: Colors.black,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                              ),
                              onPressed:
                                  canStart ? widget.controller.startGame : null,
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: Text(
                                canStart
                                    ? 'INICIAR PARTIDA'
                                    : 'AGUARDANDO ${state.targetPlayerCount} JOGADORES (T1:$t0Count / T2:$t1Count)',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900),
                              ),
                            )
                          else
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(14),
                                child: Text(
                                  'Aguardando o anfitrião iniciar a partida...',
                                  textAlign: TextAlign.center,
                                  style:
                                      TextStyle(color: NoirTheme.textSecondary),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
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
}
