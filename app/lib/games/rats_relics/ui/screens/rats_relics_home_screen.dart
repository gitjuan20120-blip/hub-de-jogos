import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../data/rats_relics_catalog.dart';
import '../../network/rats_relics_session_controller.dart';
import '../widgets/rats_relics_card_widget.dart';
import 'rats_relics_create_room_screen.dart';
import 'rats_relics_join_room_screen.dart';
import 'rats_relics_rules_screen.dart';

class RatsRelicsHomeScreen extends StatefulWidget {
  final String? initialRoomCode;

  const RatsRelicsHomeScreen({super.key, this.initialRoomCode});

  @override
  State<RatsRelicsHomeScreen> createState() => _RatsRelicsHomeScreenState();
}

class _RatsRelicsHomeScreenState extends State<RatsRelicsHomeScreen> {
  final RatsRelicsSessionController _controller = RatsRelicsSessionController();

  @override
  void initState() {
    super.initState();
    if (widget.initialRoomCode != null &&
        widget.initialRoomCode!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => RatsRelicsJoinRoomScreen(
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
      appBar: AppBar(
        title: const Text('Rats & Relics'),
        actions: [
          IconButton(
            tooltip: 'Regras em Português',
            icon: const Icon(Icons.menu_book_rounded, color: rrGold),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const RatsRelicsRulesScreen()),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1F1713),
              rrBgDark,
              Color(0xFF0C0A09),
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 170,
                      height: 170,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: rrGold, width: 2.2),
                        boxShadow: [
                          BoxShadow(
                            color: rrGold.withValues(alpha: 0.25),
                            blurRadius: 22,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          RatsRelicsCatalog.hubIconPath,
                          fit: BoxFit.cover,
                          cacheWidth: 420,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'RATS & RELICS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.0,
                      color: rrGold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Combine Ratos e Relíquias em cadeias táticas para vencer pela Coroa, Cetro, Foice ou Lanterna!\n2 a 3 jogadores • Online pela Internet ou Wi-Fi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: NoirTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: rrGold,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => RatsRelicsCreateRoomScreen(
                            controller: _controller),
                      ),
                    ),
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    label: const Text(
                      'CRIAR SALA',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: rrGold,
                      side: const BorderSide(color: rrGold),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            RatsRelicsJoinRoomScreen(controller: _controller),
                      ),
                    ),
                    icon: const Icon(Icons.login_rounded),
                    label: const Text(
                      'ENTRAR EM UMA SALA',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const RatsRelicsRulesScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.menu_book_rounded, color: rrEmerald),
                    label: const Text(
                      'VER REGRAS E TODAS AS CARTAS (PT-BR)',
                      style: TextStyle(
                        color: rrEmerald,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
