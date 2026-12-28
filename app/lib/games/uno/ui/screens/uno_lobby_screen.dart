import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/voice/voice_widgets.dart';
import '../../engine/uno_engine.dart';
import '../../models/uno_models.dart';
import '../../network/uno_session_controller.dart';
import 'uno_game_screen.dart';

class UnoLobbyScreen extends StatefulWidget {
  final UnoSessionController controller;

  const UnoLobbyScreen({super.key, required this.controller});

  @override
  State<UnoLobbyScreen> createState() => _UnoLobbyScreenState();
}

class _UnoLobbyScreenState extends State<UnoLobbyScreen> {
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
    if (s != null && s.phase != UnoPhase.lobby && !_navigated) {
      _navigated = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => UnoGameScreen(controller: widget.controller),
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
        final relays = widget.controller.p2pConnectedRelays;
        final p2pPeers = widget.controller.p2pRemotePeersCount;
        final canStart = state.players.length >= UnoEngine.minPlayers &&
            state.players.length <= UnoEngine.maxPlayers;
        final lastWinner = state.playerById(state.lastWinnerId);

        return GameThemeScope(
          identity: GameVisualIdentity.uno,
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
                        color: (isP2p
                                ? const Color(0xFF26C6DA)
                                : const Color(0xFFE53935))
                            .withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isP2p
                              ? const Color(0xFF26C6DA)
                              : const Color(0xFFE53935),
                        ),
                      ),
                      child: Text(
                        isP2p
                            ? 'P2P • ${state.roomCode}'
                            : 'UNO • ${state.roomCode}',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: isP2p
                              ? const Color(0xFF4DD0E1)
                              : const Color(0xFFFF6E6E),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: GameEnvironmentBackdrop(
              identity: GameVisualIdentity.uno,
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
                                Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              isP2p
                                                  ? Icons.hub_rounded
                                                  : Icons.wifi,
                                              color: isP2p
                                                  ? const Color(0xFF26C6DA)
                                                  : NoirTheme.locationGreen,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                isP2p
                                                    ? (state.allowStacking
                                                        ? 'Online P2P (WebRTC) • Empilhar +2/+4 ativo'
                                                        : 'Online P2P (WebRTC) • Regras Clássicas')
                                                    : (state.allowStacking
                                                        ? 'Sala Wi-Fi • Empilhar +2/+4 ativo'
                                                        : 'Sala Wi-Fi • Regras Clássicas (108 cartas)'),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        if (isP2p) ...[
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 10),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF26C6DA)
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: const Color(0xFF26C6DA)
                                                    .withValues(alpha: 0.55),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      const Text(
                                                        'CÓDIGO DA SALA P2P',
                                                        style: TextStyle(
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          letterSpacing: 1.1,
                                                          color: NoirTheme
                                                              .textSecondary,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        alignment: Alignment
                                                            .centerLeft,
                                                        child: Text(
                                                          state.roomCode,
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 26,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                            letterSpacing: 6,
                                                            color: Color(
                                                                0xFF4DD0E1),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                ElevatedButton.icon(
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        const Color(0xFF00838F),
                                                    foregroundColor:
                                                        Colors.white,
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 12,
                                                      vertical: 10,
                                                    ),
                                                  ),
                                                  onPressed: () {
                                                    Clipboard.setData(
                                                      ClipboardData(
                                                        text: state.roomCode,
                                                      ),
                                                    );
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'Código ${state.roomCode} copiado! Envie para seus amigos.',
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                  icon: const Icon(
                                                      Icons.copy_rounded,
                                                      size: 16),
                                                  label: const Text('COPIAR'),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 6,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color:
                                                      NoirTheme.surfaceElevated,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                      color: NoirTheme.border),
                                                ),
                                                child: Text(
                                                  relays.isNotEmpty
                                                      ? 'Relays: ${relays.join(', ')}'
                                                      : 'Túnel direto WebRTC ativo',
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color:
                                                        NoirTheme.textSecondary,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              if (isHost)
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 8,
                                                      vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: NoirTheme
                                                        .surfaceElevated,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    border: Border.all(
                                                        color:
                                                            NoirTheme.border),
                                                  ),
                                                  child: Text(
                                                    'Túneis WebRTC abertos: $p2pPeers',
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: Color(0xFF4DD0E1),
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ] else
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
                                              'Último vencedor: ${lastWinner.name} (começará a próxima partida).',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: NoirTheme.locationGreen,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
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
                                                    ? 'Anfitrião da Sala'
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
                                        ? 'INICIAR UNO (${state.players.length} JOGADORES)'
                                        : 'AGUARDANDO MÍNIMO DE 2 JOGADORES (${state.players.length}/2)'),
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
