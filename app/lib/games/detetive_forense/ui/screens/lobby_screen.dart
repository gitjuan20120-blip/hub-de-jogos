import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../engine/game_engine.dart';
import '../../models/card_models.dart';
import '../../models/game_models.dart';
import '../../network/game_session_controller.dart';
import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import 'game_screen.dart';

class LobbyScreen extends StatefulWidget {
  final GameSessionController controller;

  const LobbyScreen({super.key, required this.controller});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  bool _navigatedToGame = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    final state = widget.controller.state;
    if (state != null && state.phase != GamePhase.lobby && !_navigatedToGame) {
      _navigatedToGame = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GameScreen(controller: widget.controller),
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
          return Scaffold(
            appBar: AppBar(title: const Text('Lobby')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final isHost = widget.controller.isHost;
        final isP2p = widget.controller.isP2pOnline;
        final canStart = state.players.length >= GameEngine.minPlayers &&
            state.players.length <= GameEngine.maxPlayers;
        final breakdown = GameEngine.roleBreakdown(state.targetPlayerCount);

        return GameThemeScope(
          identity: GameVisualIdentity.deception,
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
                            : 'SALA ${state.roomCode}',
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
              identity: GameVisualIdentity.deception,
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
                            // Cartão de conexão (Online P2P ou Wi-Fi)
                            if (isP2p)
                              P2pLobbyRoomCard(
                                roomCode: state.roomCode,
                                subtitle:
                                    '${state.targetPlayerCount} jogadores • Deception',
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
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(
                                            Icons.wifi,
                                            color: NoirTheme.locationGreen,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Conexão: Wi-Fi',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 14,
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
                                            tooltip: 'Copiar IP',
                                            icon: const Icon(Icons.copy,
                                                size: 18),
                                            onPressed: () {
                                              Clipboard.setData(ClipboardData(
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
                                      const Text(
                                        'Outros jogadores na mesma rede Wi-Fi verão esta sala automaticamente em "Entrar em Sala (Wi-Fi)".',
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

                            // Jogadores na sala
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Jogadores (${state.players.length}/${state.targetPlayerCount})',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        if (isHost &&
                                            state.players.length <
                                                state.targetPlayerCount)
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              TextButton.icon(
                                                onPressed:
                                                    widget.controller.addBot,
                                                icon: const Icon(
                                                    Icons.smart_toy_outlined,
                                                    size: 16),
                                                label: const Text('+ Bot'),
                                              ),
                                              TextButton(
                                                onPressed: widget
                                                    .controller.fillWithBots,
                                                child: const Text('Preencher'),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                    if (isHost) ...[
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Text(
                                            'Limite da mesa:',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: NoirTheme.textSecondary,
                                            ),
                                          ),
                                          Expanded(
                                            child: Slider(
                                              value: state.targetPlayerCount
                                                  .toDouble(),
                                              min: GameEngine.minPlayers
                                                  .toDouble(),
                                              max: GameEngine.maxPlayers
                                                  .toDouble(),
                                              divisions: GameEngine.maxPlayers -
                                                  GameEngine.minPlayers,
                                              activeColor: NoirTheme.crimson,
                                              onChanged: (v) {
                                                final n = v.round();
                                                if (n >= state.players.length) {
                                                  widget.controller
                                                      .updateTargetPlayerCount(
                                                          n);
                                                }
                                              },
                                            ),
                                          ),
                                          Text(
                                            '${state.targetPlayerCount}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w800),
                                          ),
                                        ],
                                      ),
                                    ],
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
                                                ? 'Anfitrião da Sala'
                                                : (p.isBot
                                                    ? 'Bot'
                                                    : 'Conectado'),
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: NoirTheme.textSecondary,
                                            ),
                                          ),
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              AnimatedMicIcon(
                                                isMuted: p.isMuted,
                                                audioLevel: widget.controller
                                                    .voiceLevelForPlayer(p.id),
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
                            const SizedBox(height: 12),

                            // Composição de papéis prevista
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Papéis nesta partida:',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: breakdown.entries
                                          .map((e) => Chip(
                                                backgroundColor:
                                                    NoirTheme.surfaceElevated,
                                                side: const BorderSide(
                                                    color: NoirTheme.border),
                                                label: Text(
                                                  '${e.value}x ${e.key.displayName}',
                                                  style: const TextStyle(
                                                      fontSize: 12),
                                                ),
                                              ))
                                          .toList(),
                                    ),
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
                                icon: const Icon(Icons.gavel_rounded),
                                label: Text(
                                  canStart
                                      ? 'INICIAR PARTIDA (${state.players.length} JOGADORES)'
                                      : 'AGUARDANDO MÍNIMO DE 4 JOGADORES (${state.players.length}/4)',
                                ),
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
