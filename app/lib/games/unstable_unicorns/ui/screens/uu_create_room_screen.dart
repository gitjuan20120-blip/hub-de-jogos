import 'package:flutter/material.dart';

import '../../../../core/network/network_info_service.dart';
import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../engine/uu_engine.dart';
import '../../models/uu_models.dart';
import '../../network/uu_session_controller.dart';
import '../widgets/uu_card_widget.dart';
import 'uu_lobby_screen.dart';

class UuCreateRoomScreen extends StatefulWidget {
  final UuSessionController controller;

  const UuCreateRoomScreen({super.key, required this.controller});

  @override
  State<UuCreateRoomScreen> createState() => _UuCreateRoomScreenState();
}

class _UuCreateRoomScreenState extends State<UuCreateRoomScreen> {
  final _nameCtrl = TextEditingController(text: 'Unicórnio 1');
  final _roomCtrl = TextEditingController(text: 'Estábulo Caótico');
  int _playerCount = 4;
  bool _twoPlayerOfficialVariant = false;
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
      roomName: _roomCtrl.text.trim().isEmpty
          ? 'Estábulo Caótico'
          : _roomCtrl.text.trim(),
      targetPlayerCount: _playerCount,
      twoPlayerOfficialVariant: _playerCount == 2 && _twoPlayerOfficialVariant,
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.errorMessage ?? 'Erro ao criar sala Wi-Fi.',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => UuLobbyScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goal = UuEngine.targetUnicornsForPlayers(_playerCount);

    return GameThemeScope(
      identity: GameVisualIdentity.unstableUnicorns,
      child: Scaffold(
      appBar: AppBar(title: const Text('Criar Sala • Unstable Unicorns')),
      body: GameEnvironmentBackdrop(
        identity: GameVisualIdentity.unstableUnicorns,
        child: ListenableBuilder(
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
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Seu Nome',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _roomCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nome da Sala',
                        prefixIcon: Icon(Icons.auto_awesome_rounded),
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
                                  'Quantidade de Jogadores (2 a 8)',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: uuAccent.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: uuAccent),
                                  ),
                                  child: Text(
                                    '$_playerCount jogadores',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: uuAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: _playerCount.toDouble(),
                              min: UuEngine.minPlayers.toDouble(),
                              max: UuEngine.maxPlayers.toDouble(),
                              divisions:
                                  UuEngine.maxPlayers - UuEngine.minPlayers,
                              activeColor: uuAccent,
                              label: '$_playerCount',
                              onChanged: (v) =>
                                  setState(() => _playerCount = v.round()),
                            ),
                            Text(
                              'Meta oficial de vitória: $goal Unicórnios no Estábulo • 1 Bebê inicial + 5 cartas na mão.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: NoirTheme.textSecondary,
                              ),
                            ),
                            if (_playerCount == 2) ...[
                              const Divider(color: NoirTheme.border),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Ajuste oficial para 2 jogadores',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13),
                                ),
                                subtitle: const Text(
                                  'Remove Unicórnios Básicos e cartas dependentes deles para partidas de 2 jogadores mais dinâmicas.',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      color: NoirTheme.textSecondary),
                                ),
                                value: _twoPlayerOfficialVariant,
                                activeThumbColor: uuAccent,
                                onChanged: (v) => setState(
                                    () => _twoPlayerOfficialVariant = v),
                              ),
                            ],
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
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: uuAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: widget.controller.isConnecting ? null : _submit,
                      icon: widget.controller.isConnecting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.rocket_launch_rounded),
                      label: Text(widget.controller.isConnecting
                          ? 'ABRINDO SALA...'
                          : 'CRIAR SALA E ABRIR LOBBY'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      ),
      ),
    );
  }
}
