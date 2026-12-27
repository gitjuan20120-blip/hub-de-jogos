import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/uno_catalog.dart';
import '../../models/uno_models.dart';

Color unoColorToUiColor(UnoColor color) {
  switch (color) {
    case UnoColor.vermelho:
      return const Color(0xFFE53935);
    case UnoColor.azul:
      return const Color(0xFF3949AB);
    case UnoColor.verde:
      return const Color(0xFF2E9E5B);
    case UnoColor.amarelo:
      return const Color(0xFFF5A623);
    case UnoColor.coringa:
      return NoirTheme.badgeGold;
  }
}

class UnoCardWidget extends StatelessWidget {
  final UnoCard? card;
  final bool playable;
  final bool dimmed;
  final bool highlighted;
  final VoidCallback? onTap;
  final VoidCallback? onZoomTap;

  const UnoCardWidget({
    super.key,
    required this.card,
    this.playable = false,
    this.dimmed = false,
    this.highlighted = false,
    this.onTap,
    this.onZoomTap,
  });

  @override
  Widget build(BuildContext context) {
    final asset = card?.assetPath ?? UnoCatalog.cardBackPath;

    return GestureDetector(
      onTap: onTap ?? (card != null ? onZoomTap : null),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        transform: playable
            ? Matrix4.translationValues(0, -6, 0)
            : Matrix4.identity(),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: highlighted
                ? NoirTheme.badgeGold
                : (playable ? const Color(0xFF4ADE80) : Colors.white24),
            width: (highlighted || playable) ? 2.4 : 1.0,
          ),
          boxShadow: [
            if (playable || highlighted)
              BoxShadow(
                color: (highlighted
                        ? NoirTheme.badgeGold
                        : const Color(0xFF4ADE80))
                    .withValues(alpha: 0.45),
                blurRadius: 10,
                spreadRadius: 1,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(9.5),
          child: AspectRatio(
            aspectRatio: 0.66,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Opacity(
                  opacity: dimmed ? 0.45 : 1.0,
                  child: Image.asset(
                    asset,
                    fit: BoxFit.cover,
                    cacheWidth: 320,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                if (onZoomTap != null && card != null)
                  Positioned(
                    top: 3,
                    right: 3,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.62),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onZoomTap,
                        child: const Padding(
                          padding: EdgeInsets.all(3.5),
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
}

class UnoZoomModal extends StatefulWidget {
  final UnoCard card;

  const UnoZoomModal({super.key, required this.card});

  static Future<void> show(
    BuildContext context,
    UnoCard card, {
    String? actionLabel,
    VoidCallback? onAction,
    String? blockedReason,
  }) {
    return showSwipeable(
      context,
      cards: [card],
      initialIndex: 0,
      actionLabelFor: (_, __) => actionLabel,
      onActionFor: (_, __) => onAction,
      blockedReasonFor: (_, __) => blockedReason,
    );
  }

  static Future<void> showSwipeable(
    BuildContext context, {
    required List<UnoCard> cards,
    int initialIndex = 0,
    String? Function(UnoCard card, int index)? actionLabelFor,
    VoidCallback? Function(UnoCard card, int index)? onActionFor,
    String? Function(UnoCard card, int index)? blockedReasonFor,
  }) {
    return showSwipeableCardZoom(
      context,
      initialIndex: initialIndex,
      items: [
        for (int i = 0; i < cards.length; i++)
          SwipeableZoomCardItem(
            title: cards[i].displayName,
            assetPath: cards[i].assetPath,
            accentColor: unoColorToUiColor(cards[i].color),
            tags: [
              (
                label: cards[i].color.displayName.toUpperCase(),
                color: unoColorToUiColor(cards[i].color),
              ),
            ],
            actionLabel: actionLabelFor?.call(cards[i], i),
            onAction: onActionFor?.call(cards[i], i),
            blockedReason: blockedReasonFor?.call(cards[i], i),
          ),
      ],
    );
  }

  @override
  State<UnoZoomModal> createState() => _UnoZoomModalState();
}

class _UnoZoomModalState extends State<UnoZoomModal> {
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
      backgroundColor: Colors.black.withValues(alpha: 0.92),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.card.displayName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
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
                onDoubleTap: () => _setScale(_scale > 1.2 ? 1.0 : 2.2),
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
                      padding: const EdgeInsets.all(24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 460),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset(
                            widget.card.assetPath,
                            fit: BoxFit.contain,
                          ),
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
