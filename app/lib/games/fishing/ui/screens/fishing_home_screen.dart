import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../../data/fishing_catalog.dart';
import '../../engine/fishing_engine.dart';
import '../../network/fishing_session_controller.dart';
import 'fishing_create_room_screen.dart';
import 'fishing_join_room_screen.dart';
import 'fishing_lobby_screen.dart';
import 'fishing_rules_screen.dart';

class FishingHomeScreen extends StatefulWidget {
  const FishingHomeScreen({super.key});

  @override
  State<FishingHomeScreen> createState() => _FishingHomeScreenState();
}

class _FishingHomeScreenState extends State<FishingHomeScreen> {
  final FishingSessionController _controller = FishingSessionController();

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
              Color(0xFF07232E),
              NoirTheme.bgDark,
              Color(0xFF0A141E),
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
                        width: 146,
                        height: 194,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: const Color(0xFF1995AD), width: 2.2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1995AD)
                                  .withValues(alpha: 0.35),
                              blurRadius: 22,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            FishingCatalog.hubIconPath,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'FISHING',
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
                      'Vazas & Construção de Baralho • 3 a 5 Jogadores • 8 Rodadas',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF38BDF8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => FishingCreateRoomScreen(
                                controller: _controller),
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
                                FishingJoinRoomScreen(controller: _controller),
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
                                _FishingOnlineP2pScreen(controller: _controller),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                            color: Color(0xFF38BDF8), width: 1.3),
                        foregroundColor: const Color(0xFF38BDF8),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const FishingRulesScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.menu_book_rounded, size: 20),
                      label: const Text(
                        'REGRAS E COMO JOGAR (PT-BR)',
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

class _FishingOnlineP2pScreen extends StatefulWidget {
  final FishingSessionController controller;

  const _FishingOnlineP2pScreen({required this.controller});

  @override
  State<_FishingOnlineP2pScreen> createState() =>
      _FishingOnlineP2pScreenState();
}

class _FishingOnlineP2pScreenState extends State<_FishingOnlineP2pScreen> {
  int _playerCount = 4;

  @override
  Widget build(BuildContext context) {
    return P2pOnlineRoomScreen(
      gameTitle: 'Fishing',
      defaultRoomName: 'Pescaria Online',
      defaultHostName: 'Anfitrião',
      defaultGuestName: 'Pescador',
      controllerListenable: widget.controller,
      isConnecting: () => widget.controller.isConnecting,
      statusText: () => widget.controller.p2pStatusText,
      errorMessage: () => widget.controller.errorMessage,
      onClearError: widget.controller.clearError,
      createOptions: P2pPlayerCountCard(
        value: _playerCount,
        min: FishingEngine.minPlayers,
        max: FishingEngine.maxPlayers,
        onChanged: (v) => setState(() => _playerCount = v),
        helperText: '8 Rodadas • Baralho do Oceano 1★ a 5★ • 3 a 5 jogadores.',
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
      lobbyBuilder: (_) => FishingLobbyScreen(controller: widget.controller),
    );
  }
}
