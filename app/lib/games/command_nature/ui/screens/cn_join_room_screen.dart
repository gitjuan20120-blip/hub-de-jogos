import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/network/lan_discovery_service.dart';
import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../models/cn_models.dart';
import '../../network/cn_host_server.dart';
import '../../network/cn_session_controller.dart';
import '../widgets/cn_card_widget.dart';
import 'cn_lobby_screen.dart';

class CnJoinRoomScreen extends StatefulWidget {
  final CnSessionController controller;

  const CnJoinRoomScreen({super.key, required this.controller});

  @override
  State<CnJoinRoomScreen> createState() => _CnJoinRoomScreenState();
}

class _CnJoinRoomScreenState extends State<CnJoinRoomScreen> {
  final _nameCtrl = TextEditingController(text: 'Sábio 2');
  final _ipCtrl = TextEditingController(text: '192.168.0.');
  final _portCtrl = TextEditingController(text: '${CnHostServer.defaultPort}');

  final LanDiscoveryService _discovery = LanDiscoveryService();
  StreamSubscription<List<DiscoveredRoom>>? _sub;
  List<DiscoveredRoom> _rooms = const [];

  @override
  void initState() {
    super.initState();
    _sub = _discovery.roomsStream.listen((rooms) {
      if (mounted) setState(() => _rooms = rooms);
    });
    _discovery.start(filterGameId: 'command_nature');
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
        builder: (_) => CnLobbyScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameThemeScope(
      identity: GameVisualIdentity.commandNature,
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Entrar em Sala • Command of Nature (Wi-Fi)'),
        actions: [
          IconButton(
            onPressed: _discovery.triggerProbe,
            icon: const Icon(Icons.radar_rounded),
          ),
        ],
      ),
      body: GameEnvironmentBackdrop(
        identity: GameVisualIdentity.commandNature,
        child: Center(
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
                    labelText: 'Seu nome de Sábio',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Salas de Command of Nature no Wi-Fi',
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
                              size: 34, color: cnPrimary),
                          SizedBox(height: 8),
                          Text(
                            'Procurando salas de Command of Nature no Wi-Fi...',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Todos devem estar no mesmo Wi-Fi, ou conecte diretamente pelo IP do anfitrião abaixo.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: NoirTheme.textSecondary,
                            ),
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
                            backgroundColor: cnPrimary.withValues(alpha: 0.2),
                            child: const Icon(Icons.forest_rounded,
                                color: cnPrimary),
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
                            style: ElevatedButton.styleFrom(
                              backgroundColor: cnPrimary,
                              foregroundColor: Colors.black,
                            ),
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
                          labelText: 'IP do anfitrião',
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
                    backgroundColor: cnDropletColor,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: widget.controller.isConnecting
                      ? null
                      : () {
                          final ip = _ipCtrl.text.trim();
                          final port = int.tryParse(_portCtrl.text.trim()) ??
                              CnHostServer.defaultPort;
                          if (ip.isEmpty) return;
                          _join(ip, port);
                        },
                  icon: const Icon(Icons.login_rounded),
                  label: const Text(
                    'CONECTAR POR IP (WI-FI)',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
      ),
    );
  }
}
