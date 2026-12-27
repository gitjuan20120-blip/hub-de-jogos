import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/network/lan_discovery_service.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/online_room_widgets.dart';
import '../../models/the_mind_models.dart';
import '../../network/the_mind_host_server.dart';
import '../../network/the_mind_session_controller.dart';
import '../widgets/the_mind_card_widget.dart';
import 'the_mind_lobby_screen.dart';

class TheMindJoinRoomScreen extends StatefulWidget {
  final TheMindSessionController controller;
  final String? initialRoomCode;

  const TheMindJoinRoomScreen({
    super.key,
    required this.controller,
    this.initialRoomCode,
  });

  @override
  State<TheMindJoinRoomScreen> createState() => _TheMindJoinRoomScreenState();
}

class _TheMindJoinRoomScreenState extends State<TheMindJoinRoomScreen> {
  final LanDiscoveryService _discovery = LanDiscoveryService();
  final _nameCtrl = TextEditingController(text: 'Mente');
  final _ipCtrl = TextEditingController();
  final _portCtrl =
      TextEditingController(text: '${TheMindHostServer.defaultPort}');

  StreamSubscription<List<DiscoveredRoom>>? _sub;
  List<DiscoveredRoom> _rooms = const [];
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    _discovery.start(filterGameId: 'the_mind');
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

  Future<void> _joinOnline(String roomCode) async {
    if (_joining) return;
    setState(() => _joining = true);
    final ok = await widget.controller.joinOnlineRoom(
      roomCode: roomCode,
      playerName:
          _nameCtrl.text.trim().isEmpty ? 'Mente' : _nameCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _joining = false);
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
            widget.controller.errorMessage ?? 'Não foi possível entrar online.',
          ),
        ),
      );
    }
  }

  Future<void> _connect(String ip, int port) async {
    if (_joining) return;
    setState(() => _joining = true);
    final ok = await widget.controller.joinRoom(
      hostIp: ip,
      port: port,
      playerName:
          _nameCtrl.text.trim().isEmpty ? 'Mente' : _nameCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _joining = false);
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
            widget.controller.errorMessage ?? 'Não foi possível entrar na sala.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Entrar em Sala • The Mind'),
        actions: [
          IconButton(
            tooltip: 'Procurar novamente',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _discovery.triggerProbe(),
          ),
        ],
      ),
      body: Center(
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
                const SizedBox(height: 16),
                OnlineJoinSection(
                  gameId: 'the_mind',
                  gameTitle: 'The Mind',
                  accentColor: mindAccent,
                  initialRoomCode: widget.initialRoomCode,
                  busy: _joining,
                  onJoinRoomCode: _joinOnline,
                ),
                const SizedBox(height: 18),
                const Text(
                  'SALAS THE MIND NO WI-FI',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: mindGlow,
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
                      'Procurando salas The Mind na rede Wi-Fi local...\nTodos devem estar no mesmo Wi-Fi, ou conecte pelo IP do anfitrião abaixo.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: NoirTheme.textSecondary,
                      ),
                    ),
                  )
                else
                  ..._rooms.map(
                    (room) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(Icons.psychology_rounded,
                            color: mindAccent),
                        title: Text(
                          '${room.roomName} (${room.roomCode})',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          'Host: ${room.hostName} • ${room.currentPlayers}/${room.maxPlayers} • ${room.hostIp}:${room.port}',
                        ),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: mindAccent,
                            foregroundColor: Colors.white,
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
                  'CONEXÃO MANUAL POR IP',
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
                    backgroundColor: mindAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _joining
                      ? null
                      : () {
                          final ip = _ipCtrl.text.trim();
                          final port = int.tryParse(_portCtrl.text.trim()) ??
                              TheMindHostServer.defaultPort;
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
                  icon: const Icon(Icons.login_rounded),
                  label: Text(_joining ? 'CONECTANDO...' : 'CONECTAR PELO IP'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
