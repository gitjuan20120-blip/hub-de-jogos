import 'package:flutter/material.dart';

import '../../models/card_models.dart';
import '../../models/game_models.dart';
import '../../network/game_session_controller.dart';
import '../theme/noir_theme.dart';
import '../widgets/game_card_widget.dart';
import 'create_room_screen.dart';
import 'join_room_screen.dart';
import 'lobby_screen.dart';
import 'rules_screen.dart';

class HomeScreen extends StatelessWidget {
  final GameSessionController controller;

  const HomeScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF140B10),
              NoirTheme.bgDark,
              Color(0xFF0A0E16),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Leque decorativo com cartas reais do jogo
                    SizedBox(
                      height: 148,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.translate(
                            offset: const Offset(-68, 12),
                            child: Transform.rotate(
                              angle: -0.22,
                              child: _miniHeroCard(
                                RoleType.murderer.assetPath,
                                RoleType.murderer.quarterTurns,
                                NoirTheme.crimson,
                              ),
                            ),
                          ),
                          Transform.translate(
                            offset: const Offset(68, 12),
                            child: Transform.rotate(
                              angle: 0.22,
                              child: _miniHeroCard(
                                RoleType.investigator.assetPath,
                                RoleType.investigator.quarterTurns,
                                NoirTheme.weaponCyan,
                              ),
                            ),
                          ),
                          _miniHeroCard(
                            RoleType.forensicScientist.assetPath,
                            RoleType.forensicScientist.quarterTurns,
                            NoirTheme.badgeGold,
                            scale: 1.12,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'DETETIVE FORENSE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.4,
                        color: NoirTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Investigação, Dedução e Blefe • 4 a 12 Jogadores',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: NoirTheme.badgeGold,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 26),

                    // Ação principal: Criar Sala
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                CreateRoomScreen(controller: controller),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded,
                          size: 22),
                      label: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: Text('CRIAR SALA (WI-FI / LAN)'),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Ação secundária: Entrar em Sala
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                            color: NoirTheme.badgeGold, width: 1.4),
                        foregroundColor: NoirTheme.badgeGold,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                JoinRoomScreen(controller: controller),
                          ),
                        );
                      },
                      icon: const Icon(Icons.wifi_find_rounded, size: 22),
                      label: const Text(
                        'ENTRAR EM SALA (WI-FI / LAN)',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, letterSpacing: 0.4),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Modo rápido local com bots para testar imediatamente
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => _openQuickLocalTest(context),
                      icon: const Icon(Icons.play_arrow_rounded, size: 22),
                      label: const Text('TESTE RÁPIDO LOCAL (COM BOTS)'),
                    ),
                    const SizedBox(height: 12),

                    // Regras do jogo
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RulesScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.menu_book_rounded,
                          color: NoirTheme.textSecondary),
                      label: const Text(
                        'Ler Regras do Jogo e Cartas de Evento',
                        style: TextStyle(color: NoirTheme.textSecondary),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Destaques de funcionalidades & privacidade
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: NoirTheme.surface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: NoirTheme.border),
                      ),
                      child: const Column(
                        children: [
                          _FeatureRow(
                            icon: Icons.wifi_rounded,
                            color: NoirTheme.locationGreen,
                            text:
                                'Conexão primária via Wi-Fi com suporte completo a LAN local.',
                          ),
                          SizedBox(height: 8),
                          _FeatureRow(
                            icon: Icons.mic_rounded,
                            color: NoirTheme.weaponCyan,
                            text:
                                'Chat de voz integrado ponto-a-ponto com botão de mutar.',
                          ),
                          SizedBox(height: 8),
                          _FeatureRow(
                            icon: Icons.zoom_in_rounded,
                            color: NoirTheme.badgeGold,
                            text:
                                'Zoom interativo em todas as cartas dos jogadores e do Cientista.',
                          ),
                          SizedBox(height: 8),
                          _FeatureRow(
                            icon: Icons.shield_outlined,
                            color: NoirTheme.causePurple,
                            text:
                                'Zero coleta de dados: tudo funciona 100% na sua rede local.',
                          ),
                        ],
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

  Widget _miniHeroCard(String assetPath, int turns, Color glow,
      {double scale = 1.0}) {
    return Container(
      width: 82 * scale,
      height: 118 * scale,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: glow, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: 0.35),
            blurRadius: 14,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8.5),
        child: OrientedCardImage(
          assetPath: assetPath,
          quarterTurns: turns,
        ),
      ),
    );
  }

  Future<void> _openQuickLocalTest(BuildContext context) async {
    int selectedCount = 5;
    final nameCtrl = TextEditingController(text: 'Você');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: NoirTheme.surface,
          title: const Text('Teste Rápido Local'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Inicia uma sala local instantânea preenchida com bots para testar todas as regras, cartas, zoom e eventos.',
                style: TextStyle(fontSize: 13, color: NoirTheme.textSecondary),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Seu nome'),
              ),
              const SizedBox(height: 14),
              Text(
                'Quantidade de jogadores: $selectedCount',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Slider(
                value: selectedCount.toDouble(),
                min: 4,
                max: 12,
                divisions: 8,
                activeColor: NoirTheme.crimson,
                label: '$selectedCount',
                onChanged: (v) => setLocal(() => selectedCount = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Abrir Sala'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final ok = await controller.createRoom(
      hostName: nameCtrl.text.trim().isEmpty ? 'Você' : nameCtrl.text.trim(),
      roomName: 'Caso Local (Teste)',
      targetPlayerCount: selectedCount,
      preferredConnection: NetworkConnectionType.localDemo,
      demoLocalOnly: true,
    );

    if (ok && context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LobbyScreen(controller: controller),
        ),
      );
    }
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _FeatureRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12.5, color: NoirTheme.textSecondary),
          ),
        ),
      ],
    );
  }
}
