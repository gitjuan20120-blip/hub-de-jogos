import 'package:flutter/material.dart';

import '../../../../core/network/network_info_service.dart';
import '../../../../core/network/online_server_config.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/online_room_widgets.dart';
import '../../engine/fishing_engine.dart';
import '../../models/fishing_models.dart';
import '../../network/fishing_session_controller.dart';
import 'fishing_lobby_screen.dart';

class FishingCreateRoomScreen extends StatefulWidget {
  final FishingSessionController controller;

  const FishingCreateRoomScreen({super.key, required this.controller});

  @override
  State<FishingCreateRoomScreen> createState() =>
      _FishingCreateRoomScreenState();
}

class _FishingCreateRoomScreenState extends State<FishingCreateRoomScreen> {
  final _nameCtrl = TextEditingController(text: 'Capitão');
  final _roomCtrl = TextEditingController(text: 'Mesa Fishing');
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
          builder: (_) => FishingLobbyScreen(controller: widget.controller),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialCards = FishingEngine.handSizeForRound(_playerCount, 1);
    return Scaffold(
      appBar: AppBar(title: const Text('Criar Sala • Fishing')),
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
                      accentColor: const Color(0xFF1995AD),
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
                        prefixIcon: Icon(Icons.sailing_rounded),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Número de Jogadores (3 a 5)',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [3, 4, 5].map((n) {
                                final selected = _playerCount == n;
                                return Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4),
                                    child: ChoiceChip(
                                      label: Center(
                                        child: Text(
                                          '$n Jog.',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: selected
                                                ? Colors.white
                                                : NoirTheme.textSecondary,
                                          ),
                                        ),
                                      ),
                                      selected: selected,
                                      selectedColor: const Color(0xFF1995AD),
                                      onSelected: (_) =>
                                          setState(() => _playerCount = n),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '8 rodadas • Começa com $initialCards cartas cada + Baralho do Oceano (1★ a 5★).',
                              style: const TextStyle(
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
