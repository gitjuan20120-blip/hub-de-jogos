import 'package:flutter/material.dart';

import '../../../../core/network/online_server_config.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/online_room_widgets.dart';
import '../../engine/scout_engine.dart';
import '../../network/scout_session_controller.dart';
import '../widgets/scout_card_widget.dart';
import 'scout_lobby_screen.dart';

class ScoutCreateRoomScreen extends StatefulWidget {
  final ScoutSessionController controller;

  const ScoutCreateRoomScreen({super.key, required this.controller});

  @override
  State<ScoutCreateRoomScreen> createState() => _ScoutCreateRoomScreenState();
}

class _ScoutCreateRoomScreenState extends State<ScoutCreateRoomScreen> {
  final _nameCtrl = TextEditingController(text: 'Diretor');
  final _roomCtrl = TextEditingController(text: 'Circo Scout');
  int _playerCount = 4;
  bool _useOnline = OnlineServerConfig.instance.useOnlineMode;
  bool _creating = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roomCtrl.dispose();
    super.dispose();
  }

  String _deckSummary(int count) {
    if (count == 2) {
      return 'Modo 2 jogadores: 44 cartas (sem 9/10), 2 rodadas (11 cartas + 22 reservadas), 3 Fichas de Scout cada.';
    }
    if (count == 3) {
      return '3 jogadores: 36 cartas (sem cartas com 10), 12 cartas por jogador, 3 rodadas.';
    }
    if (count == 4) {
      return '4 jogadores: 44 cartas (sem 9/10), 11 cartas por jogador, 4 rodadas.';
    }
    return '5 jogadores: todas as 45 cartas, 9 cartas por jogador, 5 rodadas.';
  }

  Future<void> _submit() async {
    if (_creating) return;
    setState(() => _creating = true);
    final ok = await widget.controller.createRoom(
      hostName: _nameCtrl.text.trim().isEmpty ? 'Diretor' : _nameCtrl.text.trim(),
      roomName: _roomCtrl.text.trim().isEmpty ? 'Circo Scout' : _roomCtrl.text.trim(),
      targetPlayerCount: _playerCount,
      useOnline: _useOnline,
    );
    if (!mounted) return;
    setState(() => _creating = false);
    if (ok) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ScoutLobbyScreen(controller: widget.controller),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.errorMessage ?? 'Erro ao criar sala Scout.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Criar Sala • SCOUT')),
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
                  accentColor: scoutAccent,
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
                    prefixIcon: Icon(Icons.festival_rounded),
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
                              color: scoutAccent.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: scoutAccent),
                            ),
                            child: Text(
                              '$_playerCount jogadores',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: scoutGold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _playerCount.toDouble(),
                        min: ScoutEngine.minPlayers.toDouble(),
                        max: ScoutEngine.maxPlayers.toDouble(),
                        divisions:
                            ScoutEngine.maxPlayers - ScoutEngine.minPlayers,
                        activeColor: scoutAccent,
                        label: '$_playerCount',
                        onChanged: (v) =>
                            setState(() => _playerCount = v.round()),
                      ),
                      Text(
                        _deckSummary(_playerCount),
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
                    backgroundColor: scoutAccent,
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
