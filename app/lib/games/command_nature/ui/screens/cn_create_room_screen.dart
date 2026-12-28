import 'package:flutter/material.dart';

import '../../../../core/theme/game_atmosphere.dart';
import '../../../../core/theme/noir_theme.dart';
import '../../models/cn_models.dart';
import '../../network/cn_session_controller.dart';
import '../widgets/cn_card_widget.dart';
import 'cn_lobby_screen.dart';

class CnCreateRoomScreen extends StatefulWidget {
  final CnSessionController controller;

  const CnCreateRoomScreen({super.key, required this.controller});

  @override
  State<CnCreateRoomScreen> createState() => _CnCreateRoomScreenState();
}

class _CnCreateRoomScreenState extends State<CnCreateRoomScreen> {
  final _nameCtrl = TextEditingController(text: 'Sábio 1');
  final _roomCtrl = TextEditingController(text: 'Arena Elemental');
  bool _isFourPlayer = false;
  CnFaction _selectedFaction = CnFaction.droplet;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roomCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final hostName = _nameCtrl.text.trim();
    if (hostName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe seu nome de Sábio.')),
      );
      return;
    }

    final ok = await widget.controller.createRoom(
      hostName: hostName,
      roomName: _roomCtrl.text.trim().isEmpty
          ? 'Arena Elemental'
          : _roomCtrl.text.trim(),
      isFourPlayer: _isFourPlayer,
      hostFaction: _selectedFaction,
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.errorMessage ?? 'Falha ao criar sala Wi-Fi.',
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
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return GameThemeScope(
          identity: GameVisualIdentity.commandNature,
          child: Scaffold(
          appBar: AppBar(
            title: const Text('Criar Sala • Command of Nature (Wi-Fi)'),
          ),
          body: GameEnvironmentBackdrop(
            identity: GameVisualIdentity.commandNature,
            child: Center(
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
                        labelText: 'Seu nome de Sábio',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _roomCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nome da sala',
                        prefixIcon: Icon(Icons.forest_rounded),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Modo de Jogo',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _ModeCard(
                            title: '2 Jogadores (1x1)',
                            subtitle: '4 AP • Ouro máx. 12 • Triângulo 1-2-3',
                            selected: !_isFourPlayer,
                            onTap: () => setState(() => _isFourPlayer = false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ModeCard(
                            title: '4 Jogadores (2x2)',
                            subtitle: '6 AP • Ouro máx. 20 • Formação 2-4-6',
                            selected: _isFourPlayer,
                            onTap: () => setState(() => _isFourPlayer = true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Escolha seu Sábio (Facção)',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.35,
                      children: [
                        for (final f in CnFactionExt.playable)
                          _FactionOptionCard(
                            faction: f,
                            selected: _selectedFaction == f,
                            onTap: () => setState(() => _selectedFaction = f),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cnPrimary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border:
                            Border.all(color: cnPrimary.withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.wifi_rounded, color: cnPrimary),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Conexão direta via Wi-Fi local (porta 4554) com Chat de Voz integrado e Bots disponíveis no lobby.',
                              style: TextStyle(
                                fontSize: 12,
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
                        backgroundColor: cnPrimary,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: widget.controller.isConnecting ? null : _create,
                      icon: widget.controller.isConnecting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )
                          : const Icon(Icons.play_arrow_rounded),
                      label: const Text(
                        'CRIAR SALA (WI-FI)',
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
      },
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? cnPrimary.withValues(alpha: 0.18)
              : NoirTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? cnPrimary : NoirTheme.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: selected ? cnPrimary : Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: NoirTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FactionOptionCard extends StatelessWidget {
  final CnFaction faction;
  final bool selected;
  final VoidCallback onTap;

  const _FactionOptionCard({
    required this.faction,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = cnFactionColor(faction);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.22) : NoirTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : NoirTheme.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Image.asset(faction.tokenAssetPath, width: 28, height: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    faction.shortName,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                      color: selected ? color : Colors.white,
                    ),
                  ),
                  Text(
                    faction.sageName.split(',').first,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: NoirTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
