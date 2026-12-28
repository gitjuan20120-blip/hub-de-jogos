import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../../data/scout_catalog.dart';
import '../../engine/scout_engine.dart';
import '../../network/scout_session_controller.dart';
import '../widgets/scout_card_widget.dart';
import 'scout_create_room_screen.dart';
import 'scout_join_room_screen.dart';
import 'scout_lobby_screen.dart';
import 'scout_rules_screen.dart';

class ScoutHomeScreen extends StatefulWidget {
  const ScoutHomeScreen({super.key});

  @override
  State<ScoutHomeScreen> createState() => _ScoutHomeScreenState();
}

class _ScoutHomeScreenState extends State<ScoutHomeScreen> {
  final ScoutSessionController _controller = ScoutSessionController();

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
              Color(0xFF1F1A44),
              NoirTheme.bgDark,
              Color(0xFF0A0D18),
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
                            color: scoutAccent.withValues(alpha: 0.85),
                            width: 2.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: scoutAccent.withValues(alpha: 0.35),
                              blurRadius: 24,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Image.asset(
                            ScoutCatalog.hubIconPath,
                            fit: BoxFit.cover,
                            cacheWidth: 320,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'SCOUT',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3.0,
                        color: scoutGold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '45 cartas de dupla face • Mão fixa • Show, Scout & Scout & Show • 2 a 5 jogadores via Wi-Fi',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: NoirTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: scoutAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ScoutCreateRoomScreen(controller: _controller),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: const Text('CRIAR SALA (WI-FI)'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scoutGold,
                        side: BorderSide(
                            color: scoutAccent.withValues(alpha: 0.8)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ScoutJoinRoomScreen(controller: _controller),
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
                                _ScoutOnlineP2pScreen(controller: _controller),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ScoutRulesScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.menu_book_rounded,
                          color: scoutGold),
                      label: const Text(
                        'LIVRO DE REGRAS EM PORTUGUÊS (PT-BR)',
                        style: TextStyle(
                          color: scoutGold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: NoirTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: NoirTheme.border),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DESTAQUES DO SCOUT',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: scoutGold,
                              letterSpacing: 0.7,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            '• Regra de Ouro: você não pode reorganizar a mão — apenas girar a mão inteira 180° no início da rodada.\n'
                            '• Recrute (Scout) cartas das pontas da mesa, gire 180° se quiser e insira em qualquer espaço da mão!\n'
                            '• Suporte completo às regras oficiais de 3–5 jogadores e à variante oficial de 2 jogadores.\n'
                            '• Bots opcionais no lobby (+ Bot / Preencher) para treinar sozinho + Chat de Voz Wi-Fi.',
                            style: TextStyle(
                              fontSize: 12.2,
                              height: 1.45,
                              color: NoirTheme.textSecondary,
                            ),
                          ),
                        ],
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

class _ScoutOnlineP2pScreen extends StatefulWidget {
  final ScoutSessionController controller;

  const _ScoutOnlineP2pScreen({required this.controller});

  @override
  State<_ScoutOnlineP2pScreen> createState() => _ScoutOnlineP2pScreenState();
}

class _ScoutOnlineP2pScreenState extends State<_ScoutOnlineP2pScreen> {
  int _playerCount = 4;

  @override
  Widget build(BuildContext context) {
    return P2pOnlineRoomScreen(
      gameTitle: 'Scout',
      defaultRoomName: 'Circo Scout Online',
      defaultHostName: 'Anfitrião',
      defaultGuestName: 'Artista',
      controllerListenable: widget.controller,
      isConnecting: () => widget.controller.isConnecting,
      statusText: () => widget.controller.p2pStatusText,
      errorMessage: () => widget.controller.errorMessage,
      onClearError: widget.controller.clearError,
      createOptions: P2pPlayerCountCard(
        value: _playerCount,
        min: ScoutEngine.minPlayers,
        max: ScoutEngine.maxPlayers,
        onChanged: (v) => setState(() => _playerCount = v),
        helperText: _playerCount == 2
            ? 'Variante oficial de 2 jogadores (3 fichas Scout & Show).'
            : '$_playerCount rodadas • 45 cartas de dupla face • Mão fixa.',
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
      lobbyBuilder: (_) => ScoutLobbyScreen(controller: widget.controller),
    );
  }
}
