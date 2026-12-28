import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../../engine/uu_engine.dart';
import '../../models/uu_models.dart';
import '../../network/uu_session_controller.dart';
import '../widgets/uu_card_widget.dart';
import 'uu_game_screen.dart';
import 'uu_rules_screen.dart';

class UuLobbyScreen extends StatefulWidget {
  final UuSessionController controller;

  const UuLobbyScreen({super.key, required this.controller});

  @override
  State<UuLobbyScreen> createState() => _UuLobbyScreenState();
}

class _UuLobbyScreenState extends State<UuLobbyScreen> {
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
    if (s != null && s.phase != UuPhase.lobby && !_navigated && mounted) {
      _navigated = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => UuGameScreen(controller: widget.controller),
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

        final isHost = widget.controller.isHost;
        final isP2p = widget.controller.isP2pOnline;
        final canStart = state.players.length >= UuEngine.minPlayers &&
            state.players.length <= UuEngine.maxPlayers;

        return GameThemeScope(
          identity: GameVisualIdentity.unstableUnicorns,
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
                  icon: const Icon(Icons.menu_book_rounded, color: uuAccent),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const UuRulesScreen()),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (isP2p ? kP2pOnlineAccent : uuAccent)
                            .withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: isP2p ? kP2pOnlineAccent : uuAccent),
                      ),
                      child: Text(
                        isP2p ? 'P2P • ${state.roomCode}' : state.roomCode,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: isP2p ? kP2pOnlineAccentLight : uuAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.unstableUnicorns,
              child: Stack(
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isP2p)
                            P2pLobbyRoomCard(
                              roomCode: state.roomCode,
                              subtitle:
                                  'Meta: ${state.targetUnicornsToWin} Unicórnios',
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
                                            'Meta: ${state.targetUnicornsToWin} Unicórnios para vencer (${state.players.length}/${state.targetPlayerCount} jogadores)',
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Jogadores no Estábulo (${state.players.length}/${state.targetPlayerCount})',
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
                                              UuEngine.maxPlayers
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
                            child: ListView.separated(
                              itemCount: state.players.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 6),
                              itemBuilder: (_, i) {
                                final p = state.players[i];
                                final isMe = p.id == widget.controller.selfId;
                                return Card(
                                  margin: EdgeInsets.zero,
                                  child: ListTile(
                                    dense: true,
                                    leading: CircleAvatar(
                                      backgroundColor: p.isBot
                                          ? uuCyan.withValues(alpha: 0.22)
                                          : uuAccent.withValues(alpha: 0.22),
                                      child: Icon(
                                        p.isBot
                                            ? Icons.smart_toy_rounded
                                            : Icons.auto_awesome_rounded,
                                        color: p.isBot ? uuCyan : uuAccent,
                                        size: 18,
                                      ),
                                    ),
                                    title: Text(
                                      '${p.name}${isMe ? " (Você)" : ""}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800),
                                    ),
                                    subtitle: Text(
                                      p.isHost
                                          ? 'Anfitrião'
                                          : (p.isBot
                                              ? 'Bot automático'
                                              : 'Jogador Wi-Fi'),
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          color: NoirTheme.textSecondary),
                                    ),
                                    trailing: widget.controller.isHost &&
                                            !p.isHost
                                        ? IconButton(
                                            icon: const Icon(
                                                Icons.remove_circle_outline,
                                                color: NoirTheme.crimsonGlow),
                                            onPressed: () => widget.controller
                                                .removePlayer(p.id),
                                          )
                                        : null,
                                  ),
                                );
                              },
                            ),
                          ),
                          if (widget.controller.errorMessage != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              widget.controller.errorMessage!,
                              textAlign: TextAlign.center,
                              style:
                                  const TextStyle(color: NoirTheme.crimsonGlow),
                            ),
                          ],
                          const SizedBox(height: 12),
                          if (widget.controller.isHost)
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: uuAccent,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                              ),
                              onPressed: canStart
                                  ? widget.controller.startGame
                                  : null,
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: Text(canStart
                                  ? 'INICIAR PARTIDA'
                                  : 'PRECISA DE PELO MENOS 2 JOGADORES'),
                            )
                          else
                            const Text(
                              'Aguardando o anfitrião iniciar a partida...',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: NoirTheme.textSecondary),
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
