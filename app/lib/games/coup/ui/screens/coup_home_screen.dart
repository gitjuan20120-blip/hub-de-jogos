import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../data/coup_catalog.dart';
import '../../network/coup_session_controller.dart';
import 'coup_create_room_screen.dart';
import 'coup_join_room_screen.dart';
import 'coup_rules_screen.dart';

class CoupHomeScreen extends StatefulWidget {
  final String? initialRoomCode;

  const CoupHomeScreen({super.key, this.initialRoomCode});

  @override
  State<CoupHomeScreen> createState() => _CoupHomeScreenState();
}

class _CoupHomeScreenState extends State<CoupHomeScreen> {
  final CoupSessionController _controller = CoupSessionController();

  @override
  void initState() {
    super.initState();
    if (widget.initialRoomCode != null &&
        widget.initialRoomCode!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CoupJoinRoomScreen(
              controller: _controller,
              initialRoomCode: widget.initialRoomCode,
            ),
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1F0C14),
              NoirTheme.bgDark,
              Color(0xFF0C121C),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_rounded,
                            size: 18, color: NoirTheme.textSecondary),
                        label: const Text(
                          'Biblioteca de Jogos',
                          style: TextStyle(color: NoirTheme.textSecondary),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        width: 140,
                        height: 186,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: NoirTheme.badgeGold, width: 2.2),
                          boxShadow: [
                            BoxShadow(
                              color: NoirTheme.badgeGold.withValues(alpha: 0.28),
                              blurRadius: 20,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            CoupCatalog.hubIconPath,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'COUP',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3.5,
                        color: NoirTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Blefe, Intriga e Poder na Corte • 3 a 10 Jogadores',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: NoirTheme.badgeGold,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 26),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                CoupCreateRoomScreen(controller: _controller),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded,
                          size: 22),
                      label: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 4),
                        child: Text('CRIAR SALA (WI-FI)'),
                      ),
                    ),
                    const SizedBox(height: 12),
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
                                CoupJoinRoomScreen(controller: _controller),
                          ),
                        );
                      },
                      icon: const Icon(Icons.wifi_find_rounded, size: 22),
                      label: const Text(
                        'ENTRAR EM SALA (WI-FI)',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, letterSpacing: 0.4),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CoupRulesScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.menu_book_rounded,
                          color: NoirTheme.textSecondary),
                      label: const Text(
                        'Regras da Corte e Personagens',
                        style: TextStyle(color: NoirTheme.textSecondary),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: NoirTheme.surface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: NoirTheme.border),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Destaques desta edição:',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: NoirTheme.badgeGold,
                              fontSize: 13,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            '• Todos os 6 personagens: Duque, Capitão, Assassino, Condessa, Embaixador e Inquisidor.\n'
                            '• Golpe de Estado estratégico: escolha o alvo e acerte qual carta ele possui (se errar, perde apenas as 7 moedas).\n'
                            '• Turnos no sentido horário começando sempre por quem venceu a última partida.\n'
                            '• Multiplayer local por Wi-Fi com chat de voz integrado sem retorno.',
                            style: TextStyle(
                              fontSize: 12.2,
                              color: NoirTheme.textSecondary,
                              height: 1.45,
                            ),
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
}
