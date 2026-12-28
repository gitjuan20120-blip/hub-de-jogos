import 'package:flutter/material.dart';

import '../../engine/game_engine.dart';
import '../../models/card_models.dart';
import '../../network/game_session_controller.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../widgets/game_card_widget.dart';
import 'create_room_screen.dart';
import 'join_room_screen.dart';
import 'lobby_screen.dart';
import 'rules_screen.dart';

class HomeScreen extends StatelessWidget {
  final GameSessionController controller;

  const HomeScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF140B10),
              NoirTheme.bgDark,
              Color(0xFF0A0E16),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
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
                    const SizedBox(height: 4),
                    // Leque decorativo com cartas reais do jogo
                    SizedBox(
                      height: 152,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.translate(
                            offset: const Offset(-68, 12),
                            child: Transform.rotate(
                              angle: -0.22,
                              child: _miniHeroCard(
                                RoleType.murderer.assetPath,
                                RoleType.murderer.quarterTurns,
                                NoirTheme.crimson,
                              ),
                            ),
                          ),
                          Transform.translate(
                            offset: const Offset(68, 12),
                            child: Transform.rotate(
                              angle: 0.22,
                              child: _miniHeroCard(
                                RoleType.investigator.assetPath,
                                RoleType.investigator.quarterTurns,
                                NoirTheme.weaponCyan,
                              ),
                            ),
                          ),
                          _miniHeroCard(
                            RoleType.forensicScientist.assetPath,
                            RoleType.forensicScientist.quarterTurns,
                            NoirTheme.badgeGold,
                            scale: 1.12,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'DECEPTION',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3.0,
                        color: NoirTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Investigação, Dedução e Blefe • 4 a 12 Jogadores',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: NoirTheme.badgeGold,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Ação principal: Criar Sala
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                CreateRoomScreen(controller: controller),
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

                    // Ação secundária: Entrar em Sala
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
                                JoinRoomScreen(controller: controller),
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
                                _DeceptionOnlineP2pScreen(controller: controller),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),

                    // Regras do jogo
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RulesScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.menu_book_rounded,
                          color: NoirTheme.textSecondary),
                      label: const Text(
                        'Como Jogar e Cartas de Evento',
                        style: TextStyle(color: NoirTheme.textSecondary),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Destaques de funcionalidades
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: NoirTheme.surface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: NoirTheme.border),
                      ),
                      child: const Column(
                        children: [
                          _FeatureRow(
                            icon: Icons.wifi_rounded,
                            color: NoirTheme.locationGreen,
                            text:
                                'Jogue no Wi-Fi local ou à distância em Online P2P com código da sala.',
                          ),
                          SizedBox(height: 8),
                          _FeatureRow(
                            icon: Icons.mic_rounded,
                            color: NoirTheme.weaponCyan,
                            text:
                                'Chat de voz integrado com indicador de quem está falando e mute.',
                          ),
                          SizedBox(height: 8),
                          _FeatureRow(
                            icon: Icons.zoom_in_rounded,
                            color: NoirTheme.badgeGold,
                            text:
                                'Zoom interativo em todas as cartas dos jogadores e do Cientista.',
                          ),
                          SizedBox(height: 8),
                          _FeatureRow(
                            icon: Icons.shield_outlined,
                            color: NoirTheme.causePurple,
                            text:
                                'Privacidade total: tudo funciona 100% na sua rede local.',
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

  Widget _miniHeroCard(String assetPath, int turns, Color glow,
      {double scale = 1.0}) {
    return Container(
      width: 82 * scale,
      height: 118 * scale,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: glow, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: 0.35),
            blurRadius: 14,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8.5),
        child: OrientedCardImage(
          assetPath: assetPath,
          quarterTurns: turns,
        ),
      ),
    );
  }
}

class _DeceptionOnlineP2pScreen extends StatefulWidget {
  final GameSessionController controller;

  const _DeceptionOnlineP2pScreen({required this.controller});

  @override
  State<_DeceptionOnlineP2pScreen> createState() =>
      _DeceptionOnlineP2pScreenState();
}

class _DeceptionOnlineP2pScreenState extends State<_DeceptionOnlineP2pScreen> {
  int _playerCount = 6;

  @override
  Widget build(BuildContext context) {
    final breakdown = GameEngine.roleBreakdown(_playerCount);
    return P2pOnlineRoomScreen(
      gameTitle: 'Deception',
      defaultRoomName: 'Caso Deception Online',
      defaultHostName: 'Anfitrião',
      defaultGuestName: 'Detetive',
      controllerListenable: widget.controller,
      isConnecting: () => widget.controller.isConnecting,
      statusText: () => widget.controller.p2pStatusText,
      errorMessage: () => widget.controller.errorMessage,
      onClearError: widget.controller.clearError,
      createOptions: P2pPlayerCountCard(
        value: _playerCount,
        min: GameEngine.minPlayers,
        max: GameEngine.maxPlayers,
        onChanged: (v) => setState(() => _playerCount = v),
        helperText:
            'Papéis: 1 Cientista, 1 Assassino, ${breakdown[RoleType.investigator] ?? 0} Investigadores'
            '${(breakdown[RoleType.accomplice] ?? 0) > 0 ? ', 1 Cúmplice' : ''}'
            '${(breakdown[RoleType.witness] ?? 0) > 0 ? ', 1 Testemunha' : ''}.',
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
      lobbyBuilder: (_) => LobbyScreen(controller: widget.controller),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _FeatureRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12.5, color: NoirTheme.textSecondary),
          ),
        ),
      ],
    );
  }
}
