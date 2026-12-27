import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/network/lan_discovery_service.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/online_room_widgets.dart';
import '../../models/fishing_models.dart';
import '../../network/fishing_host_server.dart';
import '../../network/fishing_session_controller.dart';
import 'fishing_lobby_screen.dart';

class FishingJoinRoomScreen extends StatefulWidget {
  final FishingSessionController controller;
  final String? initialRoomCode;

  const FishingJoinRoomScreen({
    super.key,
    required this.controller,
    this.initialRoomCode,
  });

  @override
  State<FishingJoinRoomScreen> createState() => _FishingJoinRoomScreenState();
}

class _FishingJoinRoomScreenState extends State<FishingJoinRoomScreen> {
  final _nameCtrl = TextEditingController(text: 'Pescador');
  final _ipCtrl = TextEditingController(text: '192.168.0.');
  final _portCtrl =
      TextEditingController(text: '${FishingHostServer.defaultPort}');

  final LanDiscoveryService _discovery = LanDiscoveryService();
  StreamSubscription<List<DiscoveredRoom>>? _sub;
  List<DiscoveredRoom> _rooms = const [];

  @override
  void initState() {
    super.initState();
    _sub = _discovery.roomsStream.listen((rooms) {
      if (!mounted) return;
      setState(() => _rooms = rooms);
    });
    _discovery.start(filterGameId: 'fishing');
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
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Digite seu nome antes de entrar.')),
      );
      return;
    }
    final ok = await widget.controller.joinOnlineRoom(
      roomCode: roomCode,
      playerName: name,
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.errorMessage ?? 'Não foi possível entrar online.',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => FishingLobbyScreen(controller: widget.controller),
      ),
    );
  }

  Future<void> _join(String ip, int port) async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Digite seu nome antes de entrar.')),
      );
      return;
    }

    final ok = await widget.controller.joinRoom(
      hostIp: ip,
      port: port,
      playerName: name,
    );

    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.errorMessage ?? 'Não foi possível conectar.',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => FishingLobbyScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Entrar em Sala • Fishing (Wi-Fi)'),
        actions: [
          IconButton(
            onPressed: _discovery.triggerProbe,
            icon: const Icon(Icons.radar_rounded),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Seu nome de pescador',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 16),
                ListenableBuilder(
                  listenable: widget.controller,
                  builder: (_, __) => OnlineJoinSection(
                    gameId: 'fishing',
                    gameTitle: 'Fishing',
                    accentColor: const Color(0xFF1995AD),
                    initialRoomCode: widget.initialRoomCode,
                    busy: widget.controller.isConnecting,
                    onJoinRoomCode: _joinOnline,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Salas de Fishing no Wi-Fi',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    TextButton.icon(
                      onPressed: _discovery.triggerProbe,
                      icon: const Icon(Icons.refresh, size: 17),
                      label: const Text('Buscar'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_rooms.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Icon(Icons.wifi_find_rounded,
                              size: 34, color: Color(0xFF1995AD)),
                          SizedBox(height: 8),
                          Text(
                            'Procurando salas de Fishing na rede Wi-Fi...',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ..._rooms.map((room) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                const Color(0xFF1995AD).withValues(alpha: 0.2),
                            child: const Icon(Icons.sailing_rounded,
                                color: Color(0xFF38BDF8)),
                          ),
                          title: Text(
                            '${room.roomName} [${room.roomCode}]',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            'Host: ${room.hostName} • ${room.hostIp}:${room.port} • ${room.currentPlayers}/${room.maxPlayers} jogadores',
                            style: const TextStyle(
                              fontSize: 12,
                              color: NoirTheme.textSecondary,
                            ),
                          ),
                          trailing: ElevatedButton(
                            onPressed: room.started ||
                                    room.currentPlayers >= room.maxPlayers ||
                                    widget.controller.isConnecting
                                ? null
                                : () => _join(room.hostIp, room.port),
                            child: Text(room.started ? 'Em jogo' : 'Entrar'),
                          ),
                        ),
                      )),
                const SizedBox(height: 20),
                const Divider(color: NoirTheme.border),
                const SizedBox(height: 12),
                const Text(
                  'Conexão direta por IP (Wi-Fi)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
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
                          hintText: '192.168.1.10',
                          prefixIcon: Icon(Icons.dns_outlined),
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
                ListenableBuilder(
                  listenable: widget.controller,
                  builder: (_, __) => ElevatedButton.icon(
                    onPressed: widget.controller.isConnecting
                        ? null
                        : () {
                            final port = int.tryParse(_portCtrl.text.trim()) ??
                                FishingHostServer.defaultPort;
                            _join(_ipCtrl.text.trim(), port);
                          },
                    icon: const Icon(Icons.login_rounded),
                    label: Text(widget.controller.isConnecting
                        ? 'CONECTANDO...'
                        : 'CONECTAR PELO IP'),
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
