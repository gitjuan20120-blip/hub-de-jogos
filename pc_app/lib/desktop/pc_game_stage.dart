import 'package:detetive_forense/core/theme/noir_theme.dart';
import 'package:detetive_forense/core/widgets/p2p_online_widgets.dart';
import 'package:flutter/material.dart';

import 'pc_game_catalog.dart';

/// Moldura dedicada de execução de um jogo dentro do aplicativo de computador.
///
/// Mantém uma barra superior discreta de desktop (voltar à Biblioteca PC,
/// alternar entre Tela Cheia Widescreen e Mesa Compacta) e isola a navegação
/// interna do jogo em um [Navigator] próprio.
class PcGameStage extends StatefulWidget {
  final PcGameDefinition game;
  final WidgetBuilder? customInitialScreenBuilder;

  const PcGameStage({
    super.key,
    required this.game,
    this.customInitialScreenBuilder,
  });

  @override
  State<PcGameStage> createState() => _PcGameStageState();
}

class _PcGameStageState extends State<PcGameStage> {
  bool _widescreenMode = true;
  final GlobalKey<NavigatorState> _innerNavKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final contentBuilder =
        widget.customInitialScreenBuilder ?? widget.game.pcLayoutBuilder;

    final identity = widget.game.visualIdentity;

    return Scaffold(
      backgroundColor: identity.bgBase,
      body: Column(
        children: [
          // Barra superior dedicada do aplicativo de PC com identidade visual do jogo
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: identity.surface.withValues(alpha: 0.96),
              border: Border(
                bottom: BorderSide(color: identity.border, width: 1.2),
              ),
            ),
            child: Row(
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: identity.textPrimary,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded, size: 17),
                  label: const Text(
                    'Biblioteca PC',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 1,
                  height: 18,
                  color: identity.border,
                ),
                const SizedBox(width: 12),
                Icon(identity.bannerIcon, size: 16, color: identity.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${widget.game.title} • Hub de Jogos PC',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: identity.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: identity.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: identity.accent.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            identity.environmentTag,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: identity.accent,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: kP2pOnlineAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: kP2pOnlineAccent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.devices_rounded,
                          size: 13, color: kP2pOnlineAccent),
                      SizedBox(width: 5),
                      Text(
                        'Cross-Play PC ↔ Celular',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: kP2pOnlineAccentLight,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: _widescreenMode
                      ? 'Alternar para Mesa Compacta (960px)'
                      : 'Alternar para Tela Cheia (Widescreen)',
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      _widescreenMode
                          ? Icons.fit_screen_rounded
                          : Icons.fullscreen_rounded,
                      size: 19,
                      color: NoirTheme.textSecondary,
                    ),
                    onPressed: () =>
                        setState(() => _widescreenMode = !_widescreenMode),
                  ),
                ),
              ],
            ),
          ),

          // Área jogável com Navigator próprio
          Expanded(
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                constraints: BoxConstraints(
                  maxWidth: _widescreenMode ? double.infinity : 960,
                ),
                decoration: _widescreenMode
                    ? null
                    : BoxDecoration(
                        border: const Border.symmetric(
                          vertical: BorderSide(color: NoirTheme.border),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.5),
                            blurRadius: 24,
                          ),
                        ],
                      ),
                child: ClipRect(
                  child: Navigator(
                    key: _innerNavKey,
                    onGenerateRoute: (_) => MaterialPageRoute(
                      builder: contentBuilder,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
