import 'package:flutter/material.dart';

import '../../../../core/network/online_server_config.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/online_room_widgets.dart';
import '../../engine/the_mind_engine.dart';
import '../../network/the_mind_session_controller.dart';
import '../widgets/the_mind_card_widget.dart';
import 'the_mind_lobby_screen.dart';

class TheMindCreateRoomScreen extends StatefulWidget {
  final TheMindSessionController controller;

  const TheMindCreateRoomScreen({super.key, required this.controller});

  @override
  State<TheMindCreateRoomScreen> createState() =>
      _TheMindCreateRoomScreenState();
}

class _TheMindCreateRoomScreenState extends State<TheMindCreateRoomScreen> {
  final _nameCtrl = TextEditingController(text: 'Mente 1');
  final _roomCtrl = TextEditingController(text: 'Sincronia Mental');
  int _playerCount = 4;
  bool _useOnline = OnlineServerConfig.instance.useOnlineMode;
  bool _creating = false;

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
          _nameCtrl.text.trim().isEmpty ? 'Mente 1' : _nameCtrl.text.trim(),
      roomName: _roomCtrl.text.trim().isEmpty
          ? 'Sincronia Mental'
          : _roomCtrl.text.trim(),
      targetPlayerCount: _playerCount,
      useOnline: _useOnline,
    );
    if (!mounted) return;
    setState(() => _creating = false);
    if (ok) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => TheMindLobbyScreen(controller: widget.controller),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.errorMessage ?? 'Erro ao criar sala The Mind.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = TheMindEngine.setupConfigForPlayers(_playerCount);

    return Scaffold(
      appBar: AppBar(title: const Text('Criar Sala • The Mind')),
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
                  accentColor: mindAccent,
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
                    prefixIcon: Icon(Icons.psychology_rounded),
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Quantidade de Jogadores',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: mindAccent.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: mindAccent),
                            ),
                            child: Text(
                              '$_playerCount jogadores',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: mindAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _playerCount.toDouble(),
                        min: TheMindEngine.minPlayers.toDouble(),
                        max: TheMindEngine.maxPlayers.toDouble(),
                        divisions:
                            TheMindEngine.maxPlayers - TheMindEngine.minPlayers,
                        activeColor: mindAccent,
                        label: '$_playerCount',
                        onChanged: (v) =>
                            setState(() => _playerCount = v.round()),
                      ),
                      Text(
                        'Setup oficial: ${cfg.lives} Vidas • ${cfg.shurikens} Estrela Ninja • ${cfg.maxLevel} Níveis para vencer (máx. 5 vidas / 3 estrelas).',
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
                    backgroundColor: mindAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: _creating ? null : _submit,
                  icon: _creating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.wifi_tethering_rounded),
                  label: Text(
                    _creating ? 'CRIANDO SALA...' : 'ABRIR SALA WI-FI',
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
