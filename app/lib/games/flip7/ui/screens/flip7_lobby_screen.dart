import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../../engine/flip7_engine.dart';
import '../../models/flip7_models.dart';
import '../../network/flip7_session_controller.dart';
import 'flip7_game_screen.dart';
import 'flip7_rules_screen.dart';

class Flip7LobbyScreen extends StatefulWidget {
  final Flip7SessionController controller;

  const Flip7LobbyScreen({super.key, required this.controller});

  @override
  State<Flip7LobbyScreen> createState() => _Flip7LobbyScreenState();
}

class _Flip7LobbyScreenState extends State<Flip7LobbyScreen> {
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
    if (s != null && s.phase != Flip7Phase.lobby && !_navigated) {
      _navigated = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => Flip7GameScreen(controller: widget.controller),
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
        final canStart = state.players.length >= Flip7Engine.minPlayers &&
            state.players.length <= Flip7Engine.maxPlayers;

        return GameThemeScope(
          identity: GameVisualIdentity.flip7,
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
                IconButton(
                  tooltip: 'Livro de Regras (PT-BR)',
                  icon: const Icon(Icons.menu_book_rounded,
                      color: Color(0xFF2DD4BF)),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const Flip7RulesScreen()),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (isP2p
                                ? kP2pOnlineAccent
                                : const Color(0xFFF5B700))
                            .withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isP2p
                              ? kP2pOnlineAccent
                              : const Color(0xFFF5B700),
                        ),
                      ),
                      child: Text(
                        isP2p
                            ? 'P2P • ${state.roomCode}'
                            : 'FLIP 7 • ${state.roomCode}',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: isP2p
                              ? kP2pOnlineAccentLight
                              : const Color(0xFFF5B700),
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.flip7,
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
                                    subtitle:
                                        '94 cartas • Meta 200 pts • Flip 7',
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
                                                  '${state.hostIp}:${state.hostPort}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                                const Text(
                                                  'Baralho de 94 cartas • Meta 200 pts • Flip 7 (+15 bônus)',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        NoirTheme.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Copiar IP',
                                            onPressed: () {
                                              Clipboard.setData(ClipboardData(
                                                text:
                                                    '${state.hostIp}:${state.hostPort}',
                                              ));
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                    content: Text(
                                                        'Endereço da sala copiado!')),
                                              );
                                            },
                                            icon: const Icon(Icons.copy,
                                                size: 18,
                                                color: NoirTheme.badgeGold),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 12),
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Jogadores (${state.players.length}/${state.targetPlayerCount})',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            if (isHost &&
                                                state.players.length <
                                                    state.targetPlayerCount) ...[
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
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        ...state.players.map((p) => ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              leading: CircleAvatar(
                                                radius: 17,
                                                backgroundColor: p.isHost
                                                    ? const Color(0xFFF5B700)
                                                        .withValues(alpha: 0.25)
                                                    : NoirTheme.surfaceElevated,
                                                child: Icon(
                                                  p.isBot
                                                      ? Icons.smart_toy_rounded
                                                      : (p.isHost
                                                          ? Icons.star_rounded
                                                          : Icons.person),
                                                  size: 17,
                                                  color: p.isHost
                                                      ? const Color(0xFFF5B700)
                                                      : NoirTheme.textPrimary,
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
                                                        ? 'Bot (teste solo)'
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
                                const SizedBox(height: 16),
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
                                        ? 'INICIAR FLIP 7 (${state.players.length} JOGADORES)'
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
