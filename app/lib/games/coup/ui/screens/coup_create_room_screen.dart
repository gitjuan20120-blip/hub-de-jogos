import 'package:flutter/material.dart';

import '../../../../core/network/network_info_service.dart';
import '../../../../core/network/online_server_config.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/online_room_widgets.dart';
import '../../data/coup_catalog.dart';
import '../../engine/coup_engine.dart';
import '../../models/coup_models.dart';
import '../../network/coup_session_controller.dart';
import 'coup_lobby_screen.dart';

class CoupCreateRoomScreen extends StatefulWidget {
  final CoupSessionController controller;

  const CoupCreateRoomScreen({super.key, required this.controller});

  @override
  State<CoupCreateRoomScreen> createState() => _CoupCreateRoomScreenState();
}

class _CoupCreateRoomScreenState extends State<CoupCreateRoomScreen> {
  final _nameCtrl = TextEditingController(text: 'Nobre');
  final _roomCtrl = TextEditingController(text: 'Corte Real');

  int _playerCount = 6;
  bool _useOnline = OnlineServerConfig.instance.useOnlineMode;
  CoupDeckMode _deckMode = CoupDeckMode.allSix;
  LocalNetworkAddress? _wifiAddr;
  bool _loadingNet = true;

  @override
  void initState() {
    super.initState();
    _loadWifi();
  }

  Future<void> _loadWifi() async {
    final addr = await NetworkInfoService.pickPrimaryAddress(
      preferred: NetworkConnectionType.wifi,
    );
    if (!mounted) return;
    setState(() {
      _wifiAddr = addr;
      _loadingNet = false;
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roomCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Digite seu nome para abrir a sala.')),
      );
      return;
    }

    final ok = await widget.controller.createRoom(
      hostName: name,
      roomName: _roomCtrl.text.trim(),
      targetPlayerCount: _playerCount,
      deckMode: _deckMode,
      useOnline: _useOnline,
    );

    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.errorMessage ?? 'Erro ao criar a sala Wi-Fi.',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => CoupLobbyScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copies = CoupCatalog.copiesPerCharacter(_playerCount);
    final totalCards = copies * _deckMode.activeCharacters.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Criar Sala • Coup')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NetworkModeSelectorCard(
                  useOnline: _useOnline,
                  accentColor: NoirTheme.badgeGold,
                  onChanged: (v) => setState(() => _useOnline = v),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Seu nome na Corte',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _roomCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nome da sala',
                    prefixIcon: Icon(Icons.meeting_room_outlined),
                  ),
                ),
                const SizedBox(height: 18),

                // Quantidade de jogadores (3 a 10)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Quantidade de Jogadores',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w800),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: NoirTheme.crimson.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: NoirTheme.crimson),
                              ),
                              child: Text(
                                '$_playerCount jogadores',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: NoirTheme.crimsonGlow,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            IconButton(
                              onPressed: _playerCount > CoupEngine.minPlayers
                                  ? () => setState(() => _playerCount--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Expanded(
                              child: Slider(
                                value: _playerCount.toDouble(),
                                min: CoupEngine.minPlayers.toDouble(),
                                max: CoupEngine.maxPlayers.toDouble(),
                                divisions:
                                    CoupEngine.maxPlayers - CoupEngine.minPlayers,
                                activeColor: NoirTheme.crimson,
                                label: '$_playerCount',
                                onChanged: (v) =>
                                    setState(() => _playerCount = v.round()),
                              ),
                            ),
                            IconButton(
                              onPressed: _playerCount < CoupEngine.maxPlayers
                                  ? () => setState(() => _playerCount++)
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                        Text(
                          'Baralho da Corte: $totalCards cartas (${copies}x de cada personagem).',
                          style: const TextStyle(
                            fontSize: 12,
                            color: NoirTheme.badgeGold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Personagens na Corte
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Baralho da Corte',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        ...CoupDeckMode.values.map((mode) {
                          final selected = _deckMode == mode;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => setState(() => _deckMode = mode),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? NoirTheme.badgeGold
                                          .withValues(alpha: 0.16)
                                      : NoirTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected
                                        ? NoirTheme.badgeGold
                                        : NoirTheme.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      selected
                                          ? Icons.radio_button_checked
                                          : Icons.radio_button_off,
                                      size: 19,
                                      color: selected
                                          ? NoirTheme.badgeGold
                                          : NoirTheme.textSecondary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            mode.label,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                          Text(
                                            mode.activeCharacters
                                                .map((c) => c.displayName)
                                                .join(', '),
                                            style: const TextStyle(
                                              fontSize: 11.5,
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
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Conexão Wi-Fi
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: _loadingNet
                        ? const LinearProgressIndicator()
                        : Row(
                            children: [
                              const Icon(Icons.wifi,
                                  color: NoirTheme.locationGreen),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Conexão Wi-Fi pronta (${_wifiAddr?.ip ?? "127.0.0.1"})',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              IconButton(
                                onPressed: _loadWifi,
                                icon: const Icon(Icons.refresh, size: 18),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),

                ListenableBuilder(
                  listenable: widget.controller,
                  builder: (_, __) => ElevatedButton.icon(
                    onPressed: widget.controller.isConnecting ? null : _submit,
                    icon: const Icon(Icons.rocket_launch_rounded),
                    label: Text(widget.controller.isConnecting
                        ? 'ABRINDO SALA...'
                        : 'CRIAR SALA E ABRIR LOBBY'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
