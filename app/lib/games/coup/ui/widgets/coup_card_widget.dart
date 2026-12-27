import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/coup_catalog.dart';
import '../../models/coup_models.dart';

/// Renderiza uma carta do Coup (personagem revelado/próprio ou verso elegante da Corte para cartas ocultas).
class CoupCardWidget extends StatelessWidget {
  final CoupInfluenceCard card;
  final bool isSelected;
  final VoidCallback? onTap;
  final VoidCallback? onZoomTap;

  const CoupCardWidget({
    super.key,
    required this.card,
    this.isSelected = false,
    this.onTap,
    this.onZoomTap,
  });

  @override
  Widget build(BuildContext context) {
    final visibleCharacter = card.character;
    final isLost = card.isRevealed;

    return GestureDetector(
      onTap: onTap ?? (visibleCharacter != null ? onZoomTap : null),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isSelected
                ? NoirTheme.badgeGold
                : (isLost
                    ? NoirTheme.crimsonGlow.withValues(alpha: 0.75)
                    : (visibleCharacter != null
                        ? NoirTheme.badgeGold.withValues(alpha: 0.55)
                        : NoirTheme.border)),
            width: isSelected ? 2.6 : 1.4,
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: NoirTheme.badgeGold.withValues(alpha: 0.45),
                blurRadius: 10,
                spreadRadius: 1,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(9.5),
          child: AspectRatio(
            aspectRatio: 0.58,
            child: visibleCharacter == null
                ? _buildHiddenBack()
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      ColorFiltered(
                        colorFilter: isLost
                            ? const ColorFilter.mode(
                                Color(0x8820080A),
                                BlendMode.darken,
                              )
                            : const ColorFilter.mode(
                                Colors.transparent,
                                BlendMode.srcOver,
                              ),
                        child: Image.asset(
                          visibleCharacter.assetPath,
                          fit: BoxFit.cover,
                          cacheWidth: 360,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                      if (isLost)
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: NoirTheme.crimson.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'PERDIDA',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ),
                      if (onZoomTap != null)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Material(
                            color: Colors.black.withValues(alpha: 0.65),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: onZoomTap,
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.zoom_in,
                                    size: 13, color: Colors.white),
                              ),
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

  Widget _buildHiddenBack() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF28121B),
            Color(0xFF140A10),
            Color(0xFF1C1426),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            margin: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: NoirTheme.badgeGold.withValues(alpha: 0.35),
                width: 1,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.shield_moon_outlined,
                color: NoirTheme.badgeGold.withValues(alpha: 0.72),
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                'COUP',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.6,
                  color: NoirTheme.badgeGold.withValues(alpha: 0.72),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Badge compacto mostrando quantidade de moedas com a arte oficial `moedas.png`.
class CoupCoinsBadge extends StatelessWidget {
  final int coins;

  const CoupCoinsBadge({super.key, required this.coins});

  @override
  Widget build(BuildContext context) {
    final danger = coins >= 10;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: danger
            ? NoirTheme.crimson.withValues(alpha: 0.25)
            : NoirTheme.badgeGold.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: danger ? NoirTheme.crimsonGlow : NoirTheme.badgeGold,
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipOval(
            child: Image.asset(
              CoupCatalog.coinsAssetPath,
              width: 18,
              height: 18,
              cacheWidth: 64,
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            '$coins',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: danger ? NoirTheme.crimsonGlow : NoirTheme.badgeGold,
            ),
          ),
        ],
      ),
    );
  }
}

/// Visualizador fullscreen com Zoom interativo (100% até 500%) para cartas e regras do Coup.
class CoupZoomModal extends StatefulWidget {
  final String title;
  final String subtitle;
  final String assetPath;

  const CoupZoomModal({
    super.key,
    required this.title,
    required this.subtitle,
    required this.assetPath,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String assetPath,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return showSwipeableCardZoom(
      context,
      items: [
        SwipeableZoomCardItem(
          title: title,
          subtitle: subtitle,
          assetPath: assetPath,
          accentColor: NoirTheme.badgeGold,
          actionLabel: actionLabel,
          onAction: onAction,
        ),
      ],
    );
  }

  static Future<void> showSwipeableCharacters(
    BuildContext context, {
    required List<CoupCharacter> characters,
    int initialIndex = 0,
    String? Function(CoupCharacter ch, int index)? actionLabelFor,
    VoidCallback? Function(CoupCharacter ch, int index)? onActionFor,
  }) {
    return showSwipeableCardZoom(
      context,
      initialIndex: initialIndex,
      items: [
        for (int i = 0; i < characters.length; i++)
          SwipeableZoomCardItem(
            title: characters[i].displayName,
            subtitle: characters[i].abilitySummary,
            assetPath: characters[i].assetPath,
            accentColor: NoirTheme.badgeGold,
            actionLabel: actionLabelFor?.call(characters[i], i),
            onAction: onActionFor?.call(characters[i], i),
          ),
      ],
    );
  }

  @override
  State<CoupZoomModal> createState() => _CoupZoomModalState();
}

class _CoupZoomModalState extends State<CoupZoomModal> {
  final TransformationController _transform = TransformationController();
  double _scale = 1.0;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _setScale(double target) {
    final clamped = target.clamp(1.0, 5.0);
    setState(() {
      _scale = clamped;
      _transform.value = Matrix4.diagonal3Values(clamped, clamped, 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black.withValues(alpha: 0.93),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.subtitle,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: NoirTheme.badgeGold,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GestureDetector(
                onDoubleTap: () => _setScale(_scale > 1.2 ? 1.0 : 2.3),
                child: InteractiveViewer(
                  transformationController: _transform,
                  minScale: 1.0,
                  maxScale: 5.0,
                  onInteractionEnd: (_) {
                    setState(() {
                      _scale = _transform.value.getMaxScaleOnAxis();
                    });
                  },
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          widget.assetPath,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _setScale(_scale - 0.5),
                    icon: const Icon(Icons.zoom_out, size: 18),
                    label: const Text('Reduzir'),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: NoirTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: NoirTheme.border),
                    ),
                    child: Text(
                      '${(_scale * 100).round()}%',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: NoirTheme.badgeGold,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _setScale(_scale + 0.5),
                    icon: const Icon(Icons.zoom_in, size: 18),
                    label: const Text('Ampliar'),
                  ),
                  TextButton.icon(
                    onPressed: () => _setScale(1.0),
                    icon: const Icon(Icons.restart_alt, size: 18),
                    label: const Text('100%'),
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
