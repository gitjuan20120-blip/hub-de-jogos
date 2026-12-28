import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../../data/coup_catalog.dart';
import '../../engine/coup_engine.dart';
import '../../models/coup_models.dart';
import '../../network/coup_session_controller.dart';
import 'coup_create_room_screen.dart';
import 'coup_join_room_screen.dart';
import 'coup_lobby_screen.dart';
import 'coup_rules_screen.dart';

class CoupHomeScreen extends StatefulWidget {
  const CoupHomeScreen({super.key});

  @override
  State<CoupHomeScreen> createState() => _CoupHomeScreenState();
}

class _CoupHomeScreenState extends State<CoupHomeScreen> {
  final CoupSessionController _controller = CoupSessionController();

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
              Color(0xFF1F0C14),
              NoirTheme.bgDark,
              Color(0xFF0C121C),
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
                        width: 140,
                        height: 186,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: NoirTheme.badgeGold, width: 2.2),
                          boxShadow: [
                            BoxShadow(
                              color: NoirTheme.badgeGold.withValues(alpha: 0.28),
                              blurRadius: 20,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            CoupCatalog.hubIconPath,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'COUP',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3.5,
                        color: NoirTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Blefe, Intriga e Poder na Corte • 3 a 10 Jogadores',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: NoirTheme.badgeGold,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 26),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                CoupCreateRoomScreen(controller: _controller),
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
                                CoupJoinRoomScreen(controller: _controller),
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
                                _CoupOnlineP2pScreen(controller: _controller),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CoupRulesScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.menu_book_rounded,
                          color: NoirTheme.textSecondary),
                      label: const Text(
                        'Regras da Corte e Personagens',
                        style: TextStyle(color: NoirTheme.textSecondary),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: NoirTheme.surface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: NoirTheme.border),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Destaques desta edição:',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: NoirTheme.badgeGold,
                              fontSize: 13,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            '• Todos os 6 personagens: Duque, Capitão, Assassino, Condessa, Embaixador e Inquisidor.\n'
                            '• Golpe de Estado estratégico: escolha o alvo e acerte qual carta ele possui (se errar, perde apenas as 7 moedas).\n'
                            '• Turnos no sentido horário começando sempre por quem venceu a última partida.\n'
                            '• Multiplayer local por Wi-Fi com chat de voz integrado sem retorno.',
                            style: TextStyle(
                              fontSize: 12.2,
                              color: NoirTheme.textSecondary,
                              height: 1.45,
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

class _CoupOnlineP2pScreen extends StatefulWidget {
  final CoupSessionController controller;

  const _CoupOnlineP2pScreen({required this.controller});

  @override
  State<_CoupOnlineP2pScreen> createState() => _CoupOnlineP2pScreenState();
}

class _CoupOnlineP2pScreenState extends State<_CoupOnlineP2pScreen> {
  int _playerCount = 6;
  CoupDeckMode _deckMode = CoupDeckMode.allSix;

  @override
  Widget build(BuildContext context) {
    final copies = CoupCatalog.copiesPerCharacter(_playerCount);
    final totalCards = copies * _deckMode.activeCharacters.length;

    return P2pOnlineRoomScreen(
      gameTitle: 'Coup',
      defaultRoomName: 'Corte Real Online',
      defaultHostName: 'Nobre',
      defaultGuestName: 'Nobre',
      controllerListenable: widget.controller,
      isConnecting: () => widget.controller.isConnecting,
      statusText: () => widget.controller.p2pStatusText,
      errorMessage: () => widget.controller.errorMessage,
      onClearError: widget.controller.clearError,
      createOptions: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          P2pPlayerCountCard(
            value: _playerCount,
            min: CoupEngine.minPlayers,
            max: CoupEngine.maxPlayers,
            onChanged: (v) => setState(() => _playerCount = v),
            helperText:
                'Baralho da Corte: $totalCards cartas (${copies}x de cada personagem).',
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Baralho da Corte',
                    style:
                        TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  for (final mode in CoupDeckMode.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _deckMode = mode),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: _deckMode == mode
                                ? kP2pOnlineAccent.withValues(alpha: 0.14)
                                : NoirTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _deckMode == mode
                                  ? kP2pOnlineAccent
                                  : NoirTheme.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _deckMode == mode
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                size: 18,
                                color: _deckMode == mode
                                    ? kP2pOnlineAccent
                                    : NoirTheme.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  mode.label,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      onCreateRoom: ({required hostName, required roomName, required iceConfig}) =>
          widget.controller.createOnlineP2pRoom(
        hostName: hostName,
        roomName: roomName,
        targetPlayerCount: _playerCount,
        deckMode: _deckMode,
        iceConfig: iceConfig,
      ),
      onJoinRoom: ({required roomCode, required playerName, required iceConfig}) =>
          widget.controller.joinOnlineP2pRoom(
        roomCode: roomCode,
        playerName: playerName,
        iceConfig: iceConfig,
      ),
      lobbyBuilder: (_) => CoupLobbyScreen(controller: widget.controller),
    );
  }
}
