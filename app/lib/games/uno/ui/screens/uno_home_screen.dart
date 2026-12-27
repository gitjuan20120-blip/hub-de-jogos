import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../data/uno_catalog.dart';
import '../../network/uno_session_controller.dart';
import 'uno_create_room_screen.dart';
import 'uno_join_room_screen.dart';
import 'uno_online_p2p_screen.dart';
import 'uno_rules_screen.dart';

class UnoHomeScreen extends StatefulWidget {
  const UnoHomeScreen({super.key});

  @override
  State<UnoHomeScreen> createState() => _UnoHomeScreenState();
}

class _UnoHomeScreenState extends State<UnoHomeScreen> {
  final UnoSessionController _controller = UnoSessionController();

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
              Color(0xFF220A0A),
              NoirTheme.bgDark,
              Color(0xFF0A101E),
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
                        width: 132,
                        height: 194,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: const Color(0xFFE53935), width: 2.2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFE53935)
                                  .withValues(alpha: 0.35),
                              blurRadius: 22,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            UnoCatalog.hubIconPath,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'UNO',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4.0,
                        color: NoirTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Clássico de 108 Cartas • 2 a 10 Jogadores',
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
                                UnoCreateRoomScreen(controller: _controller),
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
                                UnoJoinRoomScreen(controller: _controller),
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
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                            color: Color(0xFF26C6DA), width: 1.5),
                        foregroundColor: const Color(0xFF26C6DA),
                        backgroundColor:
                            const Color(0xFF26C6DA).withValues(alpha: 0.08),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                UnoOnlineP2pScreen(controller: _controller),
                          ),
                        );
                      },
                      icon: const Icon(Icons.hub_rounded, size: 22),
                      label: const Text(
                        'ONLINE P2P (TESTE WEBRTC)',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, letterSpacing: 0.4),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const UnoRulesScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.menu_book_rounded,
                          color: NoirTheme.textSecondary),
                      label: const Text(
                        'Regras do UNO',
                        style: TextStyle(color: NoirTheme.textSecondary),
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
