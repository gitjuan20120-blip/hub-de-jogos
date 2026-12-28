import 'package:flutter/material.dart';

import '../../../../core/network/network_info_service.dart';
import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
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
  LocalNetworkAddress? _wifiAddress;
  bool _loadingNet = true;

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  Future<void> _loadAddresses() async {
    final addr = await NetworkInfoService.pickPrimaryAddress(
      preferred: NetworkConnectionType.wifi,
    );
    if (!mounted) return;
    setState(() {
      _wifiAddress = addr;
      _loadingNet = false;
    });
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
        const SnackBar(content: Text('Informe seu nome para criar a sala.')),
      );
      return;
    }

    final ok = await widget.controller.createRoom(
      hostName: name,
      roomName: _roomCtrl.text.trim(),
      targetPlayerCount: _playerCount,
      preferredConnection: NetworkConnectionType.wifi,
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

    return GameThemeScope(
      identity: GameVisualIdentity.deception,
      child: Scaffold(
        appBar: AppBar(title: const Text('Delegacia • Criar Caso')),
        body: GameEnvironmentBackdrop(
          identity: GameVisualIdentity.deception,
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

                // Cartão de conexão Wi-Fi
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Conexão via Wi-Fi',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Todos os jogadores devem estar conectados na mesma rede Wi-Fi.',
                          style: TextStyle(
                            fontSize: 12,
                            color: NoirTheme.textSecondary,
                          ),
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
                                const Icon(
                                  Icons.wifi_tethering,
                                  color: NoirTheme.locationGreen,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _wifiAddress != null
                                        ? 'IP Wi-Fi: ${_wifiAddress!.ip}'
                                        : 'Wi-Fi pronto (127.0.0.1)',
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
