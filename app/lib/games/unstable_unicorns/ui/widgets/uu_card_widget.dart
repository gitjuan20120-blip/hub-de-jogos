import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/uu_catalog.dart';
import '../../models/uu_models.dart';

const Color uuAccent = Color(0xFFE040FB);
const Color uuCyan = Color(0xFF26C6DA);
const Color uuGold = Color(0xFFFFCA28);

Color uuTypeColor(UuCardType type) {
  switch (type) {
    case UuCardType.babyUnicorn:
      return const Color(0xFFEC407A);
    case UuCardType.basicUnicorn:
      return const Color(0xFF7E57C2);
    case UuCardType.magicalUnicorn:
      return const Color(0xFF26C6DA);
    case UuCardType.magic:
      return const Color(0xFF66BB6A);
    case UuCardType.upgrade:
      return const Color(0xFFFF7043);
    case UuCardType.downgrade:
      return const Color(0xFFFFB300);
    case UuCardType.instant:
      return const Color(0xFFEF5350);
  }
}

class UuCardWidget extends StatelessWidget {
  final UuCard card;
  final double width;
  final double height;
  final bool selected;
  final bool highlighted;
  final bool dimmed;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const UuCardWidget({
    super.key,
    required this.card,
    this.width = 92,
    this.height = 132,
    this.selected = false,
    this.highlighted = false,
    this.dimmed = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? uuGold
        : (highlighted
            ? uuAccent
            : uuTypeColor(card.type).withValues(alpha: 0.7));

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress ?? () => showUuCardZoom(context, card),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: width,
        height: height,
        transform: Matrix4.translationValues(0, selected ? -8 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: borderColor,
            width: selected || highlighted ? 2.6 : 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: (selected
                      ? uuGold
                      : highlighted
                          ? uuAccent
                          : Colors.black)
                  .withValues(alpha: selected || highlighted ? 0.45 : 0.35),
              blurRadius: selected || highlighted ? 10 : 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.5),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                card.assetPath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: NoirTheme.surfaceElevated,
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        card.name,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (dimmed)
                Container(
                  color: Colors.black.withValues(alpha: 0.42),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class UuDeckPileWidget extends StatelessWidget {
  final String label;
  final int count;
  final String assetPath;
  final bool highlightDraw;
  final VoidCallback? onTap;
  final double width;
  final double height;

  const UuDeckPileWidget({
    super.key,
    required this.label,
    required this.count,
    this.assetPath = UuCatalog.cardBackPath,
    this.highlightDraw = false,
    this.onTap,
    this.width = 74,
    this.height = 104,
  });

  @override
  Widget build(BuildContext context) {
    final stackLayers = count >= 12 ? 3 : (count >= 4 ? 2 : (count > 0 ? 1 : 0));

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: highlightDraw ? uuGold : Colors.transparent,
                width: highlightDraw ? 2.4 : 0,
              ),
              boxShadow: highlightDraw
                  ? [
                      BoxShadow(
                        color: uuGold.withValues(alpha: 0.55),
                        blurRadius: 14,
                        spreadRadius: 1,
                      ),
                    ]
                  : const [],
            ),
            child: SizedBox(
              width: width + 8,
              height: height + 8,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (stackLayers == 0)
                    Container(
                      width: width,
                      height: height,
                      decoration: BoxDecoration(
                        color: NoirTheme.surface,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: NoirTheme.border),
                      ),
                      child: const Center(
                        child: Icon(Icons.layers_clear_rounded,
                            color: NoirTheme.textSecondary, size: 22),
                      ),
                    ),
                  for (int i = stackLayers - 1; i >= 0; i--)
                    Positioned(
                      left: 4.0 + i * 2.5,
                      top: 4.0 - i * 1.8,
                      child: Container(
                        width: width,
                        height: height,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: i == 0 && highlightDraw
                                ? uuGold
                                : NoirTheme.border,
                            width: i == 0 && highlightDraw ? 2 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            assetPath,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: highlightDraw
                            ? uuGold
                            : Colors.black.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: highlightDraw ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: highlightDraw ? uuGold : NoirTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

void showUuSwipeableCardZoom(
  BuildContext context, {
  required List<UuCard> cards,
  int initialIndex = 0,
  String? Function(UuCard card, int index)? actionLabelFor,
  VoidCallback? Function(UuCard card, int index)? onActionFor,
  String? Function(UuCard card, int index)? blockedReasonFor,
}) {
  showSwipeableCardZoom(
    context,
    initialIndex: initialIndex,
    items: [
      for (int i = 0; i < cards.length; i++)
        SwipeableZoomCardItem(
          title: cards[i].name,
          assetPath: cards[i].assetPath,
          subtitle: cards[i].description,
          accentColor: uuTypeColor(cards[i].type),
          tags: [
            (label: cards[i].type.label, color: uuTypeColor(cards[i].type)),
          ],
          actionLabel: actionLabelFor?.call(cards[i], i),
          onAction: onActionFor?.call(cards[i], i),
          blockedReason: blockedReasonFor?.call(cards[i], i),
        ),
    ],
  );
}

void showUuCardZoom(
  BuildContext context,
  UuCard card, {
  String? actionLabel,
  VoidCallback? onAction,
  String? blockedReason,
}) {
  showUuSwipeableCardZoom(
    context,
    cards: [card],
    initialIndex: 0,
    actionLabelFor: (_, __) => actionLabel,
    onActionFor: (_, __) => onAction,
    blockedReasonFor: (_, __) => blockedReason,
  );
}
