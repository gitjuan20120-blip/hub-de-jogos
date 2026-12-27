import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/models/common_network_models.dart';
import '../../../../core/network/lan_discovery_service.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../network/rats_relics_host_server.dart';
import '../../network/rats_relics_session_controller.dart';
import '../widgets/rats_relics_card_widget.dart';
import 'rats_relics_lobby_screen.dart';

class RatsRelicsJoinRoomScreen extends StatefulWidget {
  final RatsRelicsSessionController controller;

  const RatsRelicsJoinRoomScreen({
    super.key,
    required this.controller,
  });

  @override
  State<RatsRelicsJoinRoomScreen> createState() =>
      _RatsRelicsJoinRoomScreenState();
}

class _RatsRelicsJoinRoomScreenState extends State<RatsRelicsJoinRoomScreen> {
  final LanDiscoveryService _discovery = LanDiscoveryService();
  final _nameCtrl = TextEditingController(text: 'Rato Guerreiro');
  final _ipCtrl = TextEditingController();
  final _portCtrl =
      TextEditingController(text: '${RatsRelicsHostServer.defaultPort}');

  StreamSubscription<List<DiscoveredRoom>>? _sub;
  List<DiscoveredRoom> _rooms = const [];
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    _discovery.start(filterGameId: 'rats_relics');
    _sub = _discovery.roomsStream.listen((rooms) {
      if (mounted) setState(() => _rooms = rooms);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _discovery.stop();
    _nameCtrl.dispose();
    _ipCtrl.dispose();
    _portCtrl.dispose();
    super.dispose();
  }

  String get _playerName =>
      _nameCtrl.text.trim().isEmpty ? 'Rato Guerreiro' : _nameCtrl.text.trim();

  Future<void> _connect(String ip, int port) async {
    if (_joining) return;
    setState(() => _joining = true);
    final ok = await widget.controller.joinRoom(
      hostIp: ip,
      port: port,
      playerName: _playerName,
    );
    if (!mounted) return;
    setState(() => _joining = false);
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
            widget.controller.errorMessage ??
                'Não foi possível entrar na sala.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Entrar em Sala • Rats & Relics (Wi-Fi)'),
        actions: [
          IconButton(
            tooltip: 'Procurar salas Wi-Fi',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _discovery.triggerProbe(),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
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
                const SizedBox(height: 18),
                const Text(
                  'SALAS RATS & RELICS NO WI-FI',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: rrGold,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 8),
                if (_rooms.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: NoirTheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: NoirTheme.border),
                    ),
                    child: const Text(
                      'Procurando salas Rats & Relics na rede Wi-Fi...\nTodos devem estar no mesmo Wi-Fi, ou conecte pelo IP do anfitrião abaixo.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: NoirTheme.textSecondary,
                      ),
                    ),
                  )
                else
                  ..._rooms.map(
                    (room) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading:
                            const Icon(Icons.castle_rounded, color: rrGold),
                        title: Text(
                          '${room.roomName} (${room.roomCode})',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          'Host: ${room.hostName} • ${room.currentPlayers}/${room.maxPlayers} • ${room.hostIp}:${room.port}',
                        ),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: rrGold,
                            foregroundColor: Colors.black,
                          ),
                          onPressed: _joining || room.started
                              ? null
                              : () => _connect(room.hostIp, room.port),
                          child: Text(room.started ? 'Em jogo' : 'Entrar'),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                const Divider(),
                const SizedBox(height: 12),
                const Text(
                  'CONEXÃO MANUAL POR IP (WI-FI)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: NoirTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _ipCtrl,
                        decoration: const InputDecoration(
                          labelText: 'IP do Anfitrião',
                          hintText: '192.168.0.10',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: _portCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Porta'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: rrGold,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _joining
                      ? null
                      : () {
                          final ip = _ipCtrl.text.trim();
                          final port = int.tryParse(_portCtrl.text.trim()) ??
                              RatsRelicsHostServer.defaultPort;
                          if (ip.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Digite o IP do anfitrião primeiro.'),
                              ),
                            );
                            return;
                          }
                          _connect(ip, port);
                        },
                  icon: const Icon(Icons.wifi_rounded),
                  label: Text(
                    _joining ? 'CONECTANDO...' : 'CONECTAR PELO IP',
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
