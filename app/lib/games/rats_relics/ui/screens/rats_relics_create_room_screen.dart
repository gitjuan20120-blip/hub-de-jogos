import 'package:flutter/material.dart';

import '../../../../core/network/online_server_config.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/online_room_widgets.dart';
import '../../network/rats_relics_session_controller.dart';
import '../widgets/rats_relics_card_widget.dart';
import 'rats_relics_lobby_screen.dart';

class RatsRelicsCreateRoomScreen extends StatefulWidget {
  final RatsRelicsSessionController controller;

  const RatsRelicsCreateRoomScreen({super.key, required this.controller});

  @override
  State<RatsRelicsCreateRoomScreen> createState() =>
      _RatsRelicsCreateRoomScreenState();
}

class _RatsRelicsCreateRoomScreenState
    extends State<RatsRelicsCreateRoomScreen> {
  final _nameCtrl = TextEditingController(text: 'Líder do Clã');
  final _roomCtrl = TextEditingController(text: 'Ruínas da Ordem');
  int _playerCount = 2;
  bool _useOnline = OnlineServerConfig.instance.useOnlineMode;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    OnlineServerConfig.instance.initialize().then((_) {
      if (mounted) {
        setState(() {
          _useOnline = OnlineServerConfig.instance.useOnlineMode;
        });
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roomCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_creating) return;
    setState(() => _creating = true);
    final ok = await widget.controller.createRoom(
      hostName:
          _nameCtrl.text.trim().isEmpty ? 'Líder do Clã' : _nameCtrl.text.trim(),
      roomName: _roomCtrl.text.trim().isEmpty
          ? 'Ruínas da Ordem'
          : _roomCtrl.text.trim(),
      targetPlayerCount: _playerCount,
      useOnline: _useOnline,
    );
    if (!mounted) return;
    setState(() => _creating = false);
    if (ok) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RatsRelicsLobbyScreen(controller: widget.controller),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.errorMessage ?? 'Erro ao criar sala Rats & Relics.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Criar Sala • Rats & Relics')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NetworkModeSelectorCard(
                  useOnline: _useOnline,
                  accentColor: rrGold,
                  onChanged: (v) => setState(() => _useOnline = v),
                ),
                const SizedBox(height: 14),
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
                    prefixIcon: Icon(Icons.castle_rounded),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: NoirTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: NoirTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Modo de Partida (Oficial)',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              selected: _playerCount == 2,
                              selectedColor: rrGold.withValues(alpha: 0.25),
                              label: const Center(
                                child: Text(
                                  '2 Jogadores (Duelo)',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                              onSelected: (_) =>
                                  setState(() => _playerCount = 2),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ChoiceChip(
                              selected: _playerCount == 3,
                              selectedColor: rrGold.withValues(alpha: 0.25),
                              label: const Center(
                                child: Text(
                                  '3 Jogadores (Cetro+Adaga)',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                              onSelected: (_) =>
                                  setState(() => _playerCount = 3),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _playerCount == 2
                            ? 'Baralho base: 30 Ratos + 30 Relíquias com Coroa (7 ratos) e Machado (mata 2).'
                            : 'Modo 3 Jogadores: Coroas e Machados são trocados automaticamente por Cetros (6 ratos) e Adagas (mata 1).',
                        style: const TextStyle(
                          fontSize: 12,
                          color: NoirTheme.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: rrGold,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: _creating ? null : _submit,
                  icon: _creating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.black),
                        )
                      : Icon(_useOnline
                          ? Icons.public_rounded
                          : Icons.wifi_tethering_rounded),
                  label: Text(
                    _creating
                        ? 'CRIANDO SALA...'
                        : (_useOnline
                            ? 'ABRIR SALA ONLINE'
                            : 'ABRIR SALA WI-FI / BOTS'),
                    style: const TextStyle(fontWeight: FontWeight.w900),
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
