import 'package:flutter/material.dart';

import '../../../../core/network/network_info_service.dart';
import '../../../../core/network/online_server_config.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/online_room_widgets.dart';
import '../../models/flip7_models.dart';
import '../../network/flip7_session_controller.dart';
import 'flip7_lobby_screen.dart';

class Flip7CreateRoomScreen extends StatefulWidget {
  final Flip7SessionController controller;

  const Flip7CreateRoomScreen({super.key, required this.controller});

  @override
  State<Flip7CreateRoomScreen> createState() => _Flip7CreateRoomScreenState();
}

class _Flip7CreateRoomScreenState extends State<Flip7CreateRoomScreen> {
  final _nameCtrl = TextEditingController(text: 'Jogador');
  final _roomCtrl = TextEditingController(text: 'Mesa Flip 7');
  int _playerCount = 4;
  bool _useOnline = OnlineServerConfig.instance.useOnlineMode;
  LocalNetworkAddress? _wifiInfo;

  @override
  void initState() {
    super.initState();
    _detectWifi();
  }

  Future<void> _detectWifi() async {
    final addr = await NetworkInfoService.pickPrimaryAddress(
      preferred: NetworkConnectionType.wifi,
    );
    if (mounted) setState(() => _wifiInfo = addr);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roomCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final ok = await widget.controller.hostRoom(
      playerName: _nameCtrl.text,
      roomName: _roomCtrl.text,
      targetPlayerCount: _playerCount,
      useOnline: _useOnline,
    );
    if (ok && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => Flip7LobbyScreen(controller: widget.controller),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Criar Sala • Flip 7')),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    NetworkModeSelectorCard(
                      useOnline: _useOnline,
                      accentColor: const Color(0xFFF5B700),
                      onChanged: (v) => setState(() => _useOnline = v),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Seu Nome',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _roomCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nome da Sala',
                        prefixIcon: Icon(Icons.style_rounded),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Jogadores na Mesa (3 a 18)',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  '$_playerCount jogadores',
                                  style: const TextStyle(
                                    color: Color(0xFFF5B700),
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: _playerCount.toDouble(),
                              min: 3,
                              max: 18,
                              divisions: 15,
                              activeColor: const Color(0xFFF5B700),
                              label: '$_playerCount',
                              onChanged: (v) =>
                                  setState(() => _playerCount = v.round()),
                            ),
                            const Text(
                              'Baralho oficial de 94 cartas • Meta 200 pontos • Flip 7 = +15 pts de bônus.',
                              style: TextStyle(
                                fontSize: 12,
                                color: NoirTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: NoirTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: NoirTheme.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.wifi,
                              color: NoirTheme.locationGreen, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _wifiInfo != null
                                  ? 'Conexão Wi-Fi pronta (${_wifiInfo!.ip})'
                                  : 'Detectando rede Wi-Fi local...',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: NoirTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.controller.errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        widget.controller.errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: NoirTheme.crimsonGlow),
                      ),
                    ],
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: widget.controller.isConnecting ? null : _create,
                      icon: widget.controller.isConnecting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.play_arrow_rounded),
                      label: const Text('CRIAR SALA E ABRIR LOBBY'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
