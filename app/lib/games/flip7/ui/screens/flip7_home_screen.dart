import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../../data/flip7_catalog.dart';
import '../../engine/flip7_engine.dart';
import '../../network/flip7_session_controller.dart';
import 'flip7_create_room_screen.dart';
import 'flip7_join_room_screen.dart';
import 'flip7_lobby_screen.dart';
import 'flip7_rules_screen.dart';

class Flip7HomeScreen extends StatefulWidget {
  const Flip7HomeScreen({super.key});

  @override
  State<Flip7HomeScreen> createState() => _Flip7HomeScreenState();
}

class _Flip7HomeScreenState extends State<Flip7HomeScreen> {
  final Flip7SessionController _controller = Flip7SessionController();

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
              Color(0xFF1F1B0B),
              NoirTheme.bgDark,
              Color(0xFF0A191C),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_rounded,
                            size: 18, color: NoirTheme.textSecondary),
                        label: const Text(
                          'Biblioteca de Jogos',
                          style: TextStyle(color: NoirTheme.textSecondary),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        width: 136,
                        height: 196,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: const Color(0xFFF5B700), width: 2.2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFF5B700)
                                  .withValues(alpha: 0.35),
                              blurRadius: 22,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            Flip7Catalog.hubIconPath,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'FLIP 7',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4.0,
                        color: NoirTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Force a Sorte • 94 Cartas • Meta 200 Pontos • 3+ Jogadores',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFFF5B700),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                Flip7CreateRoomScreen(controller: _controller),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded,
                          size: 22),
                      label: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: Text('CRIAR SALA (WI-FI)'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                            color: NoirTheme.badgeGold, width: 1.4),
                        foregroundColor: NoirTheme.badgeGold,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                Flip7JoinRoomScreen(controller: _controller),
                          ),
                        );
                      },
                      icon: const Icon(Icons.wifi_find_rounded, size: 22),
                      label: const Text(
                        'ENTRAR EM SALA (WI-FI)',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, letterSpacing: 0.4),
                      ),
                    ),
                    const SizedBox(height: 12),
                    P2pOnlineMenuButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                _Flip7OnlineP2pScreen(controller: _controller),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                            color: Color(0xFF2DD4BF), width: 1.3),
                        foregroundColor: const Color(0xFF2DD4BF),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const Flip7RulesScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.menu_book_rounded, size: 20),
                      label: const Text(
                        'LIVRO DE REGRAS (PT-BR)',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, letterSpacing: 0.3),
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

class _Flip7OnlineP2pScreen extends StatefulWidget {
  final Flip7SessionController controller;

  const _Flip7OnlineP2pScreen({required this.controller});

  @override
  State<_Flip7OnlineP2pScreen> createState() => _Flip7OnlineP2pScreenState();
}

class _Flip7OnlineP2pScreenState extends State<_Flip7OnlineP2pScreen> {
  int _playerCount = 4;

  @override
  Widget build(BuildContext context) {
    return P2pOnlineRoomScreen(
      gameTitle: 'Flip 7',
      defaultRoomName: 'Mesa Flip 7 Online',
      defaultHostName: 'Anfitrião',
      defaultGuestName: 'Jogador',
      controllerListenable: widget.controller,
      isConnecting: () => widget.controller.isConnecting,
      statusText: () => widget.controller.p2pStatusText,
      errorMessage: () => widget.controller.errorMessage,
      onClearError: widget.controller.clearError,
      createOptions: P2pPlayerCountCard(
        value: _playerCount,
        min: Flip7Engine.minPlayers,
        max: Flip7Engine.maxPlayers,
        onChanged: (v) => setState(() => _playerCount = v),
        helperText:
            'Baralho de 94 cartas • Meta 200 pontos • Bônus Flip 7 (+15 pts).',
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
      lobbyBuilder: (_) => Flip7LobbyScreen(controller: widget.controller),
    );
  }
}
