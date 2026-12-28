import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../../engine/scout_engine.dart';
import '../../models/scout_models.dart';
import '../../network/scout_session_controller.dart';
import '../widgets/scout_card_widget.dart';
import 'scout_game_screen.dart';
import 'scout_rules_screen.dart';

class ScoutLobbyScreen extends StatefulWidget {
  final ScoutSessionController controller;

  const ScoutLobbyScreen({super.key, required this.controller});

  @override
  State<ScoutLobbyScreen> createState() => _ScoutLobbyScreenState();
}

class _ScoutLobbyScreenState extends State<ScoutLobbyScreen> {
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
    if (s != null && s.phase != ScoutPhase.lobby && !_navigated) {
      _navigated = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ScoutGameScreen(controller: widget.controller),
        ),
      );
    }
    final err = widget.controller.errorMessage;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      widget.controller.clearError();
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
        final canStart = isHost &&
            state.players.length >= ScoutEngine.minPlayers &&
            state.players.length <= ScoutEngine.maxPlayers;

        return GameThemeScope(
          identity: GameVisualIdentity.scout,
          child: PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _leave();
            },
            child: Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: _leave,
              ),
              title: Text('Lobby • ${state.roomName}'),
              actions: [
                IconButton(
                  tooltip: 'Regras do SCOUT (PT-BR)',
                  icon: const Icon(Icons.menu_book_rounded, color: scoutGold),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const ScoutRulesScreen()),
                  ),
                ),
              ],
            ),
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.scout,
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
                                        '${state.players.length}/${state.targetPlayerCount} artistas • ${state.players.length == 2 ? "Modo 2 Jogadores" : "${state.targetPlayerCount} rodadas"}',
                                    isHost: isHost,
                                    connectedRelays:
                                        widget.controller.p2pConnectedRelays,
                                    remotePeersCount:
                                        widget.controller.p2pRemotePeersCount,
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: NoirTheme.surface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color:
                                            scoutAccent.withValues(alpha: 0.55),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.wifi_rounded,
                                            color: scoutGold, size: 28),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Código ${state.roomCode} • ${state.hostIp}:${state.hostPort}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${state.players.length}/${state.targetPlayerCount} jogadores • ${state.players.length == 2 ? "Modo 2 Jogadores" : "${state.targetPlayerCount} rodadas"}',
                                                style: const TextStyle(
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
                                          icon: const Icon(Icons.copy_rounded,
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
                                                    'IP da sala copiado!'),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 16),

                                // Controles de Bots (Host)
                                if (isHost) ...[
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: state.players.length <
                                                  state.targetPlayerCount
                                              ? widget.controller.addBot
                                              : null,
                                          icon: const Icon(
                                              Icons.smart_toy_outlined,
                                              size: 18),
                                          label: const Text('+ Bot'),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: state.players.length <
                                                  state.targetPlayerCount
                                              ? widget.controller.fillWithBots
                                              : null,
                                          icon: const Icon(
                                              Icons.groups_rounded,
                                              size: 18),
                                          label: const Text('Preencher'),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                ],

                                // Lista de jogadores
                                const Text(
                                  'ARTISTAS NA SALA',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                    color: scoutGold,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ...state.players.map(
                                  (p) => Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: p.isHost
                                            ? scoutAccent
                                            : scoutIndigo,
                                        child: Icon(
                                          p.isBot
                                              ? Icons.smart_toy_rounded
                                              : Icons.person_rounded,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                      ),
                                      title: Text(
                                        p.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800),
                                      ),
                                      subtitle: Text(
                                        p.isHost
                                            ? 'Anfitrião'
                                            : (p.isBot
                                                ? 'Bot de treino'
                                                : 'Conectado no Wi-Fi'),
                                      ),
                                      trailing: isHost && !p.isHost
                                          ? IconButton(
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                color: NoirTheme.crimsonGlow,
                                              ),
                                              onPressed: () => widget.controller
                                                  .kickPlayer(p.id),
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),

                                if (isHost)
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: scoutAccent,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 15),
                                    ),
                                    onPressed: canStart
                                        ? widget.controller.startGame
                                        : null,
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    label: Text(
                                      canStart
                                          ? 'INICIAR PARTIDA (${state.players.length} JOGADORES)'
                                          : 'AGUARDANDO JOGADORES (2 A 5)',
                                    ),
                                  )
                                else
                                  const Text(
                                    'Aguardando o anfitrião iniciar a partida...',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        color: NoirTheme.textSecondary),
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
