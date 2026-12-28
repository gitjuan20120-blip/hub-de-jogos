import 'package:flutter/material.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../../data/uu_catalog.dart';
import '../../engine/uu_engine.dart';
import '../../network/uu_session_controller.dart';
import '../widgets/uu_card_widget.dart';
import 'uu_create_room_screen.dart';
import 'uu_join_room_screen.dart';
import 'uu_lobby_screen.dart';
import 'uu_rules_screen.dart';

class UuHomeScreen extends StatefulWidget {
  const UuHomeScreen({super.key});

  @override
  State<UuHomeScreen> createState() => _UuHomeScreenState();
}

class _UuHomeScreenState extends State<UuHomeScreen> {
  final UuSessionController _controller = UuSessionController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GameThemeScope(
      identity: GameVisualIdentity.unstableUnicorns,
      child: Scaffold(
        appBar: AppBar(
        title: const Text('Unstable Unicorns'),
        leading: IconButton(
          tooltip: 'Biblioteca de Jogos',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const UuRulesScreen()),
            ),
            icon: const Icon(Icons.menu_book_rounded, color: uuAccent, size: 18),
            label: const Text(
              'Regras',
              style: TextStyle(color: uuAccent, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      body: GameEnvironmentBackdrop(
        identity: GameVisualIdentity.unstableUnicorns,
        scrimOverride: 0.38,
        child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 126,
                    height: 126,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: uuAccent, width: 2.2),
                      boxShadow: [
                        BoxShadow(
                          color: uuAccent.withValues(alpha: 0.35),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.asset(
                        UuCatalog.hubIconPath,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'UNSTABLE UNICORNS',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Monte seu exército de Unicórnios. Traia seus amigos.\n2 a 8 jogadores • Multiplayer Wi-Fi + Chat de Voz.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: NoirTheme.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 22),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: uuAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            UuCreateRoomScreen(controller: _controller),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: const Text('CRIAR SALA (WI-FI)'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: uuCyan,
                    side: BorderSide(color: uuCyan.withValues(alpha: 0.85)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            UuJoinRoomScreen(controller: _controller),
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
                            _UuOnlineP2pScreen(controller: _controller),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const UuRulesScreen()),
                    );
                  },
                  icon: const Icon(Icons.menu_book_rounded, color: uuGold),
                  label: const Text(
                    'REGRAS E TODAS AS CARTAS (PT-BR)',
                    style: TextStyle(
                      color: uuGold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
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
                        'Resumo Rápido',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: uuAccent,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        '• Reúna 7 Unicórnios no Estábulo (ou 6 com 6–8 jogadores) para vencer.\n'
                        '• Pilha de Neigh & Super Neigh em tempo real para cancelar jogadas.\n'
                        '• Todos os Upgrades, Downgrades, Mágicas e Unicórnios Mágicos automatizados.\n'
                        '• Bots opcionais no lobby (+ Bot / Preencher) + Chat de Voz Wi-Fi sem retorno.',
                        style: TextStyle(
                          fontSize: 12,
                          color: NoirTheme.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.apps_rounded, size: 18),
                  label: const Text('Biblioteca de Jogos'),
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

class _UuOnlineP2pScreen extends StatefulWidget {
  final UuSessionController controller;

  const _UuOnlineP2pScreen({required this.controller});

  @override
  State<_UuOnlineP2pScreen> createState() => _UuOnlineP2pScreenState();
}

class _UuOnlineP2pScreenState extends State<_UuOnlineP2pScreen> {
  int _playerCount = 4;
  bool _twoPlayerOfficialVariant = false;

  @override
  Widget build(BuildContext context) {
    final goal = UuEngine.targetUnicornsForPlayers(_playerCount);
    return P2pOnlineRoomScreen(
      gameTitle: 'Unstable Unicorns',
      defaultRoomName: 'Estábulo Online',
      defaultHostName: 'Unicórnio 1',
      defaultGuestName: 'Unicórnio',
      visualIdentity: GameVisualIdentity.unstableUnicorns,
      controllerListenable: widget.controller,
      isConnecting: () => widget.controller.isConnecting,
      statusText: () => widget.controller.p2pStatusText,
      errorMessage: () => widget.controller.errorMessage,
      onClearError: widget.controller.clearError,
      createOptions: P2pPlayerCountCard(
        value: _playerCount,
        min: UuEngine.minPlayers,
        max: UuEngine.maxPlayers,
        onChanged: (v) => setState(() => _playerCount = v),
        helperText:
            'Meta oficial: $goal Unicórnios no Estábulo • 1 Bebê inicial + 5 cartas.',
        footer: _playerCount == 2
            ? SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Ajuste oficial para 2 jogadores',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                subtitle: const Text(
                  'Remove Unicórnios Básicos e cartas dependentes deles.',
                  style:
                      TextStyle(fontSize: 11.5, color: NoirTheme.textSecondary),
                ),
                value: _twoPlayerOfficialVariant,
                activeThumbColor: NoirTheme.badgeGold,
                onChanged: (v) => setState(() => _twoPlayerOfficialVariant = v),
              )
            : null,
      ),
      onCreateRoom: ({required hostName, required roomName, required iceConfig}) =>
          widget.controller.createOnlineP2pRoom(
        hostName: hostName,
        roomName: roomName,
        targetPlayerCount: _playerCount,
        twoPlayerOfficialVariant:
            _playerCount == 2 && _twoPlayerOfficialVariant,
        iceConfig: iceConfig,
      ),
      onJoinRoom: ({required roomCode, required playerName, required iceConfig}) =>
          widget.controller.joinOnlineP2pRoom(
        roomCode: roomCode,
        playerName: playerName,
        iceConfig: iceConfig,
      ),
      lobbyBuilder: (_) => UuLobbyScreen(controller: widget.controller),
    );
  }
}
