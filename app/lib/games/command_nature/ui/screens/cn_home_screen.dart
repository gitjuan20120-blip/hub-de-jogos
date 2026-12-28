import 'package:flutter/material.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/p2p_online_widgets.dart';
import '../../data/cn_catalog.dart';
import '../../models/cn_models.dart';
import '../../network/cn_session_controller.dart';
import '../widgets/cn_card_widget.dart';
import 'cn_create_room_screen.dart';
import 'cn_join_room_screen.dart';
import 'cn_lobby_screen.dart';
import 'cn_rules_screen.dart';

class CnHomeScreen extends StatefulWidget {
  const CnHomeScreen({super.key});

  @override
  State<CnHomeScreen> createState() => _CnHomeScreenState();
}

class _CnHomeScreenState extends State<CnHomeScreen> {
  final CnSessionController _controller = CnSessionController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GameThemeScope(
      identity: GameVisualIdentity.commandNature,
      child: Scaffold(
        appBar: AppBar(
        title: const Text('Command of Nature'),
        leading: IconButton(
          tooltip: 'Biblioteca de Jogos',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CnRulesScreen()),
            ),
            icon:
                const Icon(Icons.menu_book_rounded, color: cnPrimary, size: 18),
            label: const Text(
              'Regras',
              style: TextStyle(color: cnPrimary, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      body: GameEnvironmentBackdrop(
        identity: GameVisualIdentity.commandNature,
        scrimOverride: 0.40,
        child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 126,
                    height: 126,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: cnPrimary, width: 2.2),
                      boxShadow: [
                        BoxShadow(
                          color: cnPrimary.withValues(alpha: 0.38),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.asset(
                        CnCatalog.hubIconPath,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'COMMAND OF NATURE',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Duelo tático de deck-building com 4 Facções Elementais.\n2 Jogadores (1x1) ou 4 Jogadores (2x2) • Wi-Fi + Voz.',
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
                    backgroundColor: cnPrimary,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            CnCreateRoomScreen(controller: _controller),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: const Text(
                    'CRIAR SALA (WI-FI)',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: cnDropletColor,
                    side: BorderSide(
                        color: cnDropletColor.withValues(alpha: 0.85)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            CnJoinRoomScreen(controller: _controller),
                      ),
                    );
                  },
                  icon: const Icon(Icons.wifi_find_rounded),
                  label: const Text(
                    'ENTRAR EM SALA (WI-FI)',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 12),
                P2pOnlineMenuButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            _CnOnlineP2pScreen(controller: _controller),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CnRulesScreen()),
                    );
                  },
                  icon: const Icon(Icons.menu_book_rounded, color: cnGold),
                  label: const Text(
                    'REGRAS, TABULEIROS E 140 CARTAS (PT-BR)',
                    style: TextStyle(
                      color: cnGold,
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
                        'Resumo Oficial',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: cnPrimary,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        '• 4 Sábios jogáveis: Torrent (Gota), Porella (Folha), Gravel (Seixo) e Cedar (Galho).\n'
                        '• Formação triangular tática (Fileiras I, II e III), Avanço Obrigatório e Combate com Instantâneos (0 AP).\n'
                        '• Mercados de Elementais e Comandos com reposição imediata, Invocação Direta (+2 ouro) e subida de Nível (1→8) com Campeões!',
                        style: TextStyle(
                          fontSize: 12,
                          color: NoirTheme.textSecondary,
                          height: 1.4,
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

class _CnOnlineP2pScreen extends StatefulWidget {
  final CnSessionController controller;

  const _CnOnlineP2pScreen({required this.controller});

  @override
  State<_CnOnlineP2pScreen> createState() => _CnOnlineP2pScreenState();
}

class _CnOnlineP2pScreenState extends State<_CnOnlineP2pScreen> {
  bool _isFourPlayer = false;
  CnFaction _selectedFaction = CnFaction.droplet;

  @override
  Widget build(BuildContext context) {
    return P2pOnlineRoomScreen(
      gameTitle: 'Command of Nature',
      defaultRoomName: 'Arena Elemental Online',
      defaultHostName: 'Sábio 1',
      defaultGuestName: 'Sábio',
      visualIdentity: GameVisualIdentity.commandNature,
      controllerListenable: widget.controller,
      isConnecting: () => widget.controller.isConnecting,
      statusText: () => widget.controller.p2pStatusText,
      errorMessage: () => widget.controller.errorMessage,
      onClearError: widget.controller.clearError,
      createOptions: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Modo de Jogo',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('2P (1x1 • 4 AP)'),
                    selected: !_isFourPlayer,
                    selectedColor: kP2pOnlineAccent.withValues(alpha: 0.25),
                    onSelected: (_) => setState(() => _isFourPlayer = false),
                  ),
                  ChoiceChip(
                    label: const Text('4P (2x2 • 6 AP)'),
                    selected: _isFourPlayer,
                    selectedColor: kP2pOnlineAccent.withValues(alpha: 0.25),
                    onSelected: (_) => setState(() => _isFourPlayer = true),
                  ),
                ],
              ),
              const Divider(color: NoirTheme.border),
              const Text(
                'Escolha seu Sábio (Facção)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in CnFactionExt.playable)
                    ChoiceChip(
                      avatar: Image.asset(f.tokenAssetPath,
                          width: 18, height: 18),
                      label: Text(f.shortName),
                      selected: _selectedFaction == f,
                      selectedColor: cnFactionColor(f).withValues(alpha: 0.35),
                      onSelected: (_) => setState(() => _selectedFaction = f),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      onCreateRoom: ({required hostName, required roomName, required iceConfig}) =>
          widget.controller.createOnlineP2pRoom(
        hostName: hostName,
        roomName: roomName,
        isFourPlayer: _isFourPlayer,
        hostFaction: _selectedFaction,
        iceConfig: iceConfig,
      ),
      onJoinRoom: ({required roomCode, required playerName, required iceConfig}) =>
          widget.controller.joinOnlineP2pRoom(
        roomCode: roomCode,
        playerName: playerName,
        iceConfig: iceConfig,
      ),
      lobbyBuilder: (_) => CnLobbyScreen(controller: widget.controller),
    );
  }
}
