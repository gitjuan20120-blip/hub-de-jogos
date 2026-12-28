import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../../engine/coup_engine.dart';
import '../../models/coup_models.dart';
import '../../network/coup_session_controller.dart';
import 'coup_game_screen.dart';

class CoupLobbyScreen extends StatefulWidget {
  final CoupSessionController controller;

  const CoupLobbyScreen({super.key, required this.controller});

  @override
  State<CoupLobbyScreen> createState() => _CoupLobbyScreenState();
}

class _CoupLobbyScreenState extends State<CoupLobbyScreen> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    final s = widget.controller.state;
    if (s != null && s.phase != CoupPhase.lobby && !_navigated) {
      _navigated = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => CoupGameScreen(controller: widget.controller),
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
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final isHost = widget.controller.isHost;
        final isP2p = widget.controller.isP2pOnline;
        final canStart = state.players.length >= CoupEngine.minPlayers &&
            state.players.length <= CoupEngine.maxPlayers;
        final lastWinner = state.playerById(state.lastWinnerId);

        return GameThemeScope(
          identity: GameVisualIdentity.coup,
          child: PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _leave();
            },
            child: Scaffold(
            appBar: AppBar(
              title: Text(state.roomName),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _leave,
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (isP2p ? kP2pOnlineAccent : NoirTheme.badgeGold)
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isP2p ? kP2pOnlineAccent : NoirTheme.badgeGold,
                        ),
                      ),
                      child: Text(
                        isP2p
                            ? 'P2P • ${state.roomCode}'
                            : 'COUP • ${state.roomCode}',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: isP2p
                              ? kP2pOnlineAccentLight
                              : NoirTheme.badgeGold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.coup,
              child: Stack(
              children: [
                Column(
                  children: [
                    SharedVoiceBar(session: widget.controller),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 560),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (isP2p)
                                  P2pLobbyRoomCard(
                                    roomCode: state.roomCode,
                                    subtitle: state.deckMode.label,
                                    isHost: isHost,
                                    connectedRelays:
                                        widget.controller.p2pConnectedRelays,
                                    remotePeersCount:
                                        widget.controller.p2pRemotePeersCount,
                                    footer: lastWinner != null
                                        ? Text(
                                            'Último vencedor: ${lastWinner.name} (começará a próxima partida em sentido horário).',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: NoirTheme.locationGreen,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          )
                                        : null,
                                  )
                                else
                                  Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(Icons.wifi,
                                                  color:
                                                      NoirTheme.locationGreen),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Sala Wi-Fi • ${state.deckMode.label}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  'IP para entrar: ${state.hostIp}:${state.hostPort}',
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    color: NoirTheme.badgeGold,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.copy,
                                                    size: 18),
                                                onPressed: () {
                                                  Clipboard.setData(
                                                      ClipboardData(
                                                    text:
                                                        '${state.hostIp}:${state.hostPort}',
                                                  ));
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                          'Endereço da sala copiado!'),
                                                    ),
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                          if (lastWinner != null)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.only(top: 6),
                                              child: Text(
                                                'Último vencedor: ${lastWinner.name} (começará a próxima partida em sentido horário).',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color:
                                                      NoirTheme.locationGreen,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            )
                                          else
                                            const Text(
                                              'Primeiro jogador será sorteado aleatoriamente (sentido horário).',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: NoirTheme.textSecondary,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 12),

                                // Lista de jogadores
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Jogadores (${state.players.length}/${state.targetPlayerCount})',
                                              style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800),
                                            ),
                                            if (isHost &&
                                                state.players.length <
                                                    state.targetPlayerCount)
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  TextButton.icon(
                                                    onPressed: widget
                                                        .controller.addBot,
                                                    icon: const Icon(
                                                        Icons
                                                            .smart_toy_outlined,
                                                        size: 16),
                                                    label: const Text('+ Bot'),
                                                  ),
                                                  TextButton(
                                                    onPressed: widget.controller
                                                        .fillWithBots,
                                                    child:
                                                        const Text('Preencher'),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),
                                        const Divider(color: NoirTheme.border),
                                        ...state.players.map((p) => ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              leading: CircleAvatar(
                                                backgroundColor: p.isHost
                                                    ? NoirTheme.badgeGold
                                                        .withValues(alpha: 0.25)
                                                    : NoirTheme.surfaceElevated,
                                                child: Icon(
                                                  p.isBot
                                                      ? Icons.smart_toy_outlined
                                                      : Icons.person,
                                                  color: p.isHost
                                                      ? NoirTheme.badgeGold
                                                      : NoirTheme.textPrimary,
                                                  size: 19,
                                                ),
                                              ),
                                              title: Text(
                                                '${p.name}${p.id == widget.controller.selfId ? " (Você)" : ""}',
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.w700),
                                              ),
                                              subtitle: Text(
                                                p.isHost
                                                    ? 'Anfitrião da Corte'
                                                    : (p.isBot
                                                        ? 'Bot'
                                                        : 'Conectado'),
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color:
                                                      NoirTheme.textSecondary,
                                                ),
                                              ),
                                              trailing: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  AnimatedMicIcon(
                                                    isMuted: p.isMuted,
                                                    audioLevel: widget
                                                        .controller
                                                        .voiceLevelForPlayer(
                                                            p.id),
                                                    size: 18,
                                                  ),
                                                  if (isHost && !p.isHost)
                                                    IconButton(
                                                      icon: const Icon(
                                                        Icons.close,
                                                        size: 18,
                                                        color: Colors.white54,
                                                      ),
                                                      onPressed: () => widget
                                                          .controller
                                                          .removePlayer(p.id),
                                                    ),
                                                ],
                                              ),
                                            )),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),

                                if (widget.controller.errorMessage != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Text(
                                      widget.controller.errorMessage!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          color: NoirTheme.crimsonGlow),
                                    ),
                                  ),

                                if (isHost)
                                  ElevatedButton.icon(
                                    onPressed: canStart
                                        ? widget.controller.startGame
                                        : null,
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    label: Text(canStart
                                        ? 'INICIAR COUP (${state.players.length} JOGADORES)'
                                        : 'AGUARDANDO MÍNIMO DE 3 JOGADORES (${state.players.length}/3)'),
                                  )
                                else
                                  const Card(
                                    child: Padding(
                                      padding: EdgeInsets.all(14),
                                      child: Text(
                                        'Aguardando o Anfitrião iniciar a partida...',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: NoirTheme.badgeGold,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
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
