import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../../../core/widgets/online_room_widgets.dart';
import '../../engine/rats_relics_engine.dart';
import '../../models/rats_relics_models.dart';
import '../../network/rats_relics_session_controller.dart';
import '../widgets/rats_relics_card_widget.dart';
import 'rats_relics_game_screen.dart';
import 'rats_relics_rules_screen.dart';

class RatsRelicsLobbyScreen extends StatefulWidget {
  final RatsRelicsSessionController controller;

  const RatsRelicsLobbyScreen({super.key, required this.controller});

  @override
  State<RatsRelicsLobbyScreen> createState() => _RatsRelicsLobbyScreenState();
}

class _RatsRelicsLobbyScreenState extends State<RatsRelicsLobbyScreen> {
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
    if (s != null && s.phase != RatsRelicsPhase.lobby && !_navigated) {
      _navigated = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RatsRelicsGameScreen(controller: widget.controller),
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
        final canStart = isHost &&
            state.players.length >= RatsRelicsEngine.minPlayers &&
            state.players.length <= RatsRelicsEngine.maxPlayers;
        final isOnline =
            state.connectionType == NetworkConnectionType.online ||
                widget.controller.isOnlineSession;

        return PopScope(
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
                  tooltip: 'Regras de Rats & Relics',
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
                                if (isOnline)
                                  OnlineLobbyInviteCard(
                                    gameId: 'rats_relics',
                                    roomCode: state.roomCode,
                                    accentColor: rrGold,
                                  )
                                else
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 14),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: NoirTheme.surface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: rrGold.withValues(alpha: 0.5),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.castle_rounded,
                                            color: rrGold, size: 28),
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
                                                '${state.players.length}/${state.targetPlayerCount} clãs • ${state.targetPlayerCount == 3 ? "Modo 3P (Cetro & Adaga)" : "Modo 2P (Coroa & Machado)"}',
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
                                                    'Endereço da sala copiado!'),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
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
                                const Text(
                                  'CLÃS NA SALA',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                    color: rrGold,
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
                                            ? rrGold
                                            : rrEmerald,
                                        child: Icon(
                                          p.isBot
                                              ? Icons.smart_toy_rounded
                                              : Icons.person_rounded,
                                          color: Colors.black,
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
                                                ? 'Bot tático Rats & Relics'
                                                : (isOnline
                                                    ? 'Conectado Online'
                                                    : 'Conectado no Wi-Fi')),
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
                                      backgroundColor: rrGold,
                                      foregroundColor: Colors.black,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 15),
                                    ),
                                    onPressed: canStart
                                        ? widget.controller.startGame
                                        : null,
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    label: Text(
                                      canStart
                                          ? 'INICIAR RATS & RELICS (${state.players.length} JOGADORES)'
                                          : 'AGUARDANDO JOGADORES (2 OU 3)',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w900),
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
        );
      },
    );
  }
}
