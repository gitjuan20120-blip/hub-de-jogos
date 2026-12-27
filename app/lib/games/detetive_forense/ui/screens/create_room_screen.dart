import 'package:flutter/material.dart';

import '../../../../core/network/network_info_service.dart';
import '../../../../core/network/online_server_config.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/online_room_widgets.dart';
import '../../engine/game_engine.dart';
import '../../models/card_models.dart';
import '../../models/game_models.dart';
import '../../network/game_session_controller.dart';
import 'lobby_screen.dart';

class CreateRoomScreen extends StatefulWidget {
  final GameSessionController controller;

  const CreateRoomScreen({super.key, required this.controller});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _nameCtrl = TextEditingController(text: 'Detetive Chefe');
  final _roomCtrl = TextEditingController(text: 'Caso Hong Kong');

  int _playerCount = 6;
  bool _useOnline = OnlineServerConfig.instance.useOnlineMode;
  NetworkConnectionType _connectionType = NetworkConnectionType.wifi;
  List<LocalNetworkAddress> _addresses = const [];
  bool _loadingNet = true;

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  Future<void> _loadAddresses() async {
    final list = await NetworkInfoService.listLocalAddresses();
    if (!mounted) return;
    setState(() {
      _addresses = list;
      _loadingNet = false;
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roomCtrl.dispose();
    super.dispose();
  }

  LocalNetworkAddress? get _selectedAddress {
    if (_addresses.isEmpty) return null;
    for (final a in _addresses) {
      if (a.type == _connectionType) return a;
    }
    return _addresses.first;
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe seu nome para criar a sala.')),
      );
      return;
    }

    final ok = await widget.controller.createRoom(
      hostName: name,
      roomName: _roomCtrl.text.trim(),
      targetPlayerCount: _playerCount,
      preferredConnection: _connectionType,
      useOnline: _useOnline,
    );

    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.errorMessage ?? 'Erro ao criar a sala.',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LobbyScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final breakdown = GameEngine.roleBreakdown(_playerCount);

    return Scaffold(
      appBar: AppBar(title: const Text('Criar Sala de Investigação')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NetworkModeSelectorCard(
                  useOnline: _useOnline,
                  accentColor: NoirTheme.crimsonGlow,
                  onChanged: (v) => setState(() => _useOnline = v),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Seu nome na mesa',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _roomCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nome da sala',
                    prefixIcon: Icon(Icons.meeting_room_outlined),
                  ),
                ),
                const SizedBox(height: 22),

                // Quantidade de jogadores (Regras 1.1 e 2.1 - 2.9)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Quantidade de Jogadores',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: NoirTheme.crimson.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: NoirTheme.crimson),
                              ),
                              child: Text(
                                '$_playerCount jogadores',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: NoirTheme.crimsonGlow,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            IconButton(
                              onPressed: _playerCount > GameEngine.minPlayers
                                  ? () => setState(() => _playerCount--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Expanded(
                              child: Slider(
                                value: _playerCount.toDouble(),
                                min: GameEngine.minPlayers.toDouble(),
                                max: GameEngine.maxPlayers.toDouble(),
                                divisions:
                                    GameEngine.maxPlayers - GameEngine.minPlayers,
                                activeColor: NoirTheme.crimson,
                                label: '$_playerCount',
                                onChanged: (v) =>
                                    setState(() => _playerCount = v.round()),
                              ),
                            ),
                            IconButton(
                              onPressed: _playerCount < GameEngine.maxPlayers
                                  ? () => setState(() => _playerCount++)
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                        const Divider(color: NoirTheme.border),
                        const SizedBox(height: 6),
                        const Text(
                          'Papéis nesta partida:',
                          style: TextStyle(
                            fontSize: 12,
                            color: NoirTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: RoleType.values.map((role) {
                            final qty = breakdown[role] ?? 0;
                            if (qty == 0) return const SizedBox.shrink();
                            return _RoleCountChip(role: role, count: qty);
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Seleção de conexão: Wi-Fi (Primário) ou LAN
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Modo de Conexão Local',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Wi-Fi é utilizado como fonte primária; LAN também é suportada na mesma rede local.',
                          style: TextStyle(
                            fontSize: 12,
                            color: NoirTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<NetworkConnectionType>(
                          segments: const [
                            ButtonSegment(
                              value: NetworkConnectionType.wifi,
                              icon: Icon(Icons.wifi),
                              label: Text('Wi-Fi (Primário)'),
                            ),
                            ButtonSegment(
                              value: NetworkConnectionType.lan,
                              icon: Icon(Icons.lan),
                              label: Text('LAN'),
                            ),
                          ],
                          selected: {_connectionType},
                          onSelectionChanged: (set) {
                            setState(() => _connectionType = set.first);
                          },
                        ),
                        const SizedBox(height: 12),
                        if (_loadingNet)
                          const LinearProgressIndicator()
                        else
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: NoirTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: NoirTheme.border),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _connectionType == NetworkConnectionType.wifi
                                      ? Icons.wifi_tethering
                                      : Icons.settings_ethernet,
                                  color: NoirTheme.locationGreen,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _selectedAddress != null
                                        ? 'IP detectado (${_selectedAddress!.interfaceName}): ${_selectedAddress!.ip}'
                                        : 'Rede local pronta (127.0.0.1)',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: _loadAddresses,
                                  icon: const Icon(Icons.refresh, size: 18),
                                  tooltip: 'Atualizar IP',
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                ListenableBuilder(
                  listenable: widget.controller,
                  builder: (ctx, _) => ElevatedButton.icon(
                    onPressed: widget.controller.isConnecting ? null : _submit,
                    icon: widget.controller.isConnecting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.rocket_launch_rounded),
                    label: Text(
                      widget.controller.isConnecting
                          ? 'ABRINDO SALA...'
                          : 'CRIAR SALA E ABRIR LOBBY',
                    ),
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

class _RoleCountChip extends StatelessWidget {
  final RoleType role;
  final int count;

  const _RoleCountChip({required this.role, required this.count});

  Color get _color {
    switch (role) {
      case RoleType.forensicScientist:
        return NoirTheme.badgeGold;
      case RoleType.murderer:
        return NoirTheme.crimsonGlow;
      case RoleType.accomplice:
        return NoirTheme.clueAmber;
      case RoleType.witness:
        return NoirTheme.locationGreen;
      case RoleType.investigator:
        return NoirTheme.weaponCyan;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _color.withValues(alpha: 0.65)),
      ),
      child: Text(
        '${count}x ${role.displayName}',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: _color,
        ),
      ),
    );
  }
}
