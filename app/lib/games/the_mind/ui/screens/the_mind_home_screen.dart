import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../../data/the_mind_catalog.dart';
import '../../engine/the_mind_engine.dart';
import '../../network/the_mind_session_controller.dart';
import '../widgets/the_mind_card_widget.dart';
import 'the_mind_create_room_screen.dart';
import 'the_mind_join_room_screen.dart';
import 'the_mind_lobby_screen.dart';
import 'the_mind_rules_screen.dart';

class TheMindHomeScreen extends StatefulWidget {
  const TheMindHomeScreen({super.key});

  @override
  State<TheMindHomeScreen> createState() => _TheMindHomeScreenState();
}

class _TheMindHomeScreenState extends State<TheMindHomeScreen> {
  final TheMindSessionController _controller = TheMindSessionController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0A162E),
              NoirTheme.bgDark,
              Color(0xFF1A0F0A),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text('Voltar ao Hub'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        width: 148,
                        height: 148,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: mindAccent.withValues(alpha: 0.85),
                            width: 2.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: mindGlow.withValues(alpha: 0.32),
                              blurRadius: 24,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Image.asset(
                            TheMindCatalog.hubIconPath,
                            fit: BoxFit.cover,
                            cacheWidth: 320,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'THE MIND',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3.0,
                        color: mindAccent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Cooperativo em tempo real (sem turnos) • Cartas 1 a 100 • Estrela Ninja & Vidas • 2 a 12 jogadores via Wi-Fi',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: NoirTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: mindAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                TheMindCreateRoomScreen(controller: _controller),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: const Text('CRIAR SALA (WI-FI)'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: mindGlow,
                        side: BorderSide(
                            color: mindGlow.withValues(alpha: 0.85)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                TheMindJoinRoomScreen(controller: _controller),
                          ),
                        );
                      },
                      icon: const Icon(Icons.wifi_find_rounded),
                      label: const Text('ENTRAR EM SALA (WI-FI)'),
                    ),
                    const SizedBox(height: 12),
                    P2pOnlineMenuButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                _TheMindOnlineP2pScreen(controller: _controller),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const TheMindRulesScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.menu_book_rounded,
                          color: mindAccent),
                      label: const Text(
                        'REGRAS E RECOMPENSAS (PT-BR)',
                        style: TextStyle(
                          color: mindAccent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: NoirTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: NoirTheme.border),
                      ),
                      child: const Text(
                        '• Joguem todas as cartas de 1 a 100 em ordem estritamente crescente — SEM turnos e SEM dicas!\n'
                        '• 2 jogadores = 12 níveis (2 vidas) • 3 jogadores = 10 níveis (3 vidas) • 4 a 12 jogadores = 8 níveis (4 vidas).\n'
                        '• Estrela Ninja com votação unânime descarta a menor carta de cada jogador.\n'
                        '• Bots cooperativos com relógio mental no lobby (+ Bot / Preencher) para treinar sozinho.',
                        style: TextStyle(
                          fontSize: 12.2,
                          height: 1.45,
                          color: NoirTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TheMindOnlineP2pScreen extends StatefulWidget {
  final TheMindSessionController controller;

  const _TheMindOnlineP2pScreen({required this.controller});

  @override
  State<_TheMindOnlineP2pScreen> createState() =>
      _TheMindOnlineP2pScreenState();
}

class _TheMindOnlineP2pScreenState extends State<_TheMindOnlineP2pScreen> {
  int _playerCount = 4;

  @override
  Widget build(BuildContext context) {
    final cfg = TheMindEngine.setupConfigForPlayers(_playerCount);
    return P2pOnlineRoomScreen(
      gameTitle: 'The Mind',
      defaultRoomName: 'The Mind Online',
      defaultHostName: 'Anfitrião',
      defaultGuestName: 'Mente',
      controllerListenable: widget.controller,
      isConnecting: () => widget.controller.isConnecting,
      statusText: () => widget.controller.p2pStatusText,
      errorMessage: () => widget.controller.errorMessage,
      onClearError: widget.controller.clearError,
      createOptions: P2pPlayerCountCard(
        value: _playerCount,
        min: TheMindEngine.minPlayers,
        max: TheMindEngine.maxPlayers,
        onChanged: (v) => setState(() => _playerCount = v),
        helperText:
            'Configuração oficial: ${cfg.lives} Vidas • ${cfg.shurikens} Estrela Ninja • ${cfg.maxLevel} Níveis.',
      ),
      onCreateRoom: ({required hostName, required roomName, required iceConfig}) =>
          widget.controller.createOnlineP2pRoom(
        hostName: hostName,
        roomName: roomName,
        targetPlayerCount: _playerCount,
        iceConfig: iceConfig,
      ),
      onJoinRoom: ({required roomCode, required playerName, required iceConfig}) =>
          widget.controller.joinOnlineP2pRoom(
        roomCode: roomCode,
        playerName: playerName,
        iceConfig: iceConfig,
      ),
      lobbyBuilder: (_) => TheMindLobbyScreen(controller: widget.controller),
    );
  }
}
