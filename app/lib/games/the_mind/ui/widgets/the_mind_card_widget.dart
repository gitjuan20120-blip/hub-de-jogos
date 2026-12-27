import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/the_mind_catalog.dart';

const Color mindAccent = Color(0xFFFF7A18);
const Color mindGlow = Color(0xFF38BDF8);
const Color mindDeep = Color(0xFF0A1224);

/// Carta numérica oficial (1..100) do The Mind com destaque para a menor carta jogável e zoom.
class TheMindNumberCardWidget extends StatelessWidget {
  final int number;
  final double width;
  final bool isLowestPlayable;
  final bool dimmed;
  final VoidCallback? onTap;
  final VoidCallback? onZoomTap;

  const TheMindNumberCardWidget({
    super.key,
    required this.number,
    this.width = 86,
    this.isLowestPlayable = false,
    this.dimmed = false,
    this.onTap,
    this.onZoomTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isLowestPlayable ? mindAccent : Colors.white24;
    return GestureDetector(
      onTap: onTap ?? onZoomTap,
      onLongPress: onZoomTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: width,
        transform: Matrix4.translationValues(0, isLowestPlayable ? -8 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: borderColor,
            width: isLowestPlayable ? 2.5 : 1.1,
          ),
          boxShadow: [
            if (isLowestPlayable)
              BoxShadow(
                color: mindAccent.withValues(alpha: 0.45),
                blurRadius: 14,
                spreadRadius: 1,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(9.5),
          child: AspectRatio(
            aspectRatio: 0.64,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Opacity(
                  opacity: dimmed ? 0.5 : 1.0,
                  child: Image.asset(
                    TheMindCatalog.numberCardPath(number),
                    fit: BoxFit.cover,
                    cacheWidth: 280,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                if (isLowestPlayable)
                  Positioned(
                    top: 4,
                    left: 4,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        color: mindAccent.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Text(
                        'JOGAR',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
                if (onZoomTap != null)
                  Positioned(
                    bottom: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: onZoomTap,
                      child: Container(
                        padding: const EdgeInsets.all(3.5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.zoom_in_rounded,
                          size: 13,
                          color: Colors.white,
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
}

class TheMindZoomDialog extends StatelessWidget {
  final String assetPath;
  final String title;
  final String subtitle;

  const TheMindZoomDialog({
    super.key,
    required this.assetPath,
    required this.title,
    required this.subtitle,
  });

  static Future<void> show(
    BuildContext context, {
    required String assetPath,
    required String title,
    String subtitle = 'Use pinça ou arraste para ampliar',
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return showSwipeableCardZoom(
      context,
      items: [
        SwipeableZoomCardItem(
          title: title,
          assetPath: assetPath,
          subtitle: subtitle,
          accentColor: mindAccent,
          actionLabel: actionLabel,
          onAction: onAction,
        ),
      ],
    );
  }

  static Future<void> showSwipeableNumbers(
    BuildContext context, {
    required List<int> numbers,
    int initialIndex = 0,
    String? Function(int number, int index)? subtitleFor,
    String? Function(int number, int index)? actionLabelFor,
    VoidCallback? Function(int number, int index)? onActionFor,
    String? Function(int number, int index)? blockedReasonFor,
  }) {
    return showSwipeableCardZoom(
      context,
      initialIndex: initialIndex,
      items: [
        for (int i = 0; i < numbers.length; i++)
          SwipeableZoomCardItem(
            title: 'Carta ${numbers[i]}',
            assetPath: TheMindCatalog.numberCardPath(numbers[i]),
            subtitle: subtitleFor?.call(numbers[i], i) ??
                'As cartas devem ser jogadas em ordem crescente (1 → 100) em silêncio!',
            accentColor: mindAccent,
            actionLabel: actionLabelFor?.call(numbers[i], i),
            onAction: onActionFor?.call(numbers[i], i),
            blockedReason: blockedReasonFor?.call(numbers[i], i),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: NoirTheme.surface,
      insetPadding: const EdgeInsets.all(14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: mindAccent.withValues(alpha: 0.65)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: mindAccent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: NoirTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: InteractiveViewer(
                  minScale: 0.9,
                  maxScale: 4.0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      assetPath,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
