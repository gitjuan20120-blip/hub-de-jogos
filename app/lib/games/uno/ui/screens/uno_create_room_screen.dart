import 'package:flutter/material.dart';

import '../../../../core/network/network_info_service.dart';
import '../../../../core/network/online_server_config.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/online_room_widgets.dart';
import '../../engine/uno_engine.dart';
import '../../models/uno_models.dart';
import '../../network/uno_session_controller.dart';
import 'uno_lobby_screen.dart';

class UnoCreateRoomScreen extends StatefulWidget {
  final UnoSessionController controller;

  const UnoCreateRoomScreen({super.key, required this.controller});

  @override
  State<UnoCreateRoomScreen> createState() => _UnoCreateRoomScreenState();
}

class _UnoCreateRoomScreenState extends State<UnoCreateRoomScreen> {
  final _nameCtrl = TextEditingController(text: 'Jogador');
  final _roomCtrl = TextEditingController(text: 'Mesa UNO');

  int _playerCount = 4;
  bool _useOnline = OnlineServerConfig.instance.useOnlineMode;
  bool _allowStacking = false;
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
        const SnackBar(content: Text('Digite seu nome para criar a sala.')),
      );
      return;
    }

    final ok = await widget.controller.createRoom(
      hostName: name,
      roomName: _roomCtrl.text.trim(),
      targetPlayerCount: _playerCount,
      allowStacking: _allowStacking,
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
        builder: (_) => UnoLobbyScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Criar Sala • UNO')),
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
                  accentColor: const Color(0xFFE53935),
                  onChanged: (v) => setState(() => _useOnline = v),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Seu nome na mesa',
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
                              onPressed: _playerCount > UnoEngine.minPlayers
                                  ? () => setState(() => _playerCount--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Expanded(
                              child: Slider(
                                value: _playerCount.toDouble(),
                                min: UnoEngine.minPlayers.toDouble(),
                                max: UnoEngine.maxPlayers.toDouble(),
                                divisions:
                                    UnoEngine.maxPlayers - UnoEngine.minPlayers,
                                activeColor: NoirTheme.crimson,
                                label: '$_playerCount',
                                onChanged: (v) =>
                                    setState(() => _playerCount = v.round()),
                              ),
                            ),
                            IconButton(
                              onPressed: _playerCount < UnoEngine.maxPlayers
                                  ? () => setState(() => _playerCount++)
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                        const Divider(color: NoirTheme.border),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Permitir empilhar +2 e +4',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                          subtitle: const Text(
                            'Desativado = regra oficial clássica (compra imediata e perde a vez).',
                            style: TextStyle(
                                fontSize: 11.5, color: NoirTheme.textSecondary),
                          ),
                          value: _allowStacking,
                          activeThumbColor: NoirTheme.badgeGold,
                          onChanged: (v) => setState(() => _allowStacking = v),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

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
