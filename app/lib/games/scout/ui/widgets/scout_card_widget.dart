import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/scout_catalog.dart';
import '../../models/scout_models.dart';

const Color scoutAccent = Color(0xFFF97316);
const Color scoutGold = Color(0xFFFDE047);
const Color scoutIndigo = Color(0xFF3730A3);

/// Carta dupla face do SCOUT com rotação 180° exata quando `card.isFlipped == true`,
/// destaque de seleção/ponta recrutável e modal de Zoom em alta definição.
class ScoutCardWidget extends StatelessWidget {
  final ScoutCard card;
  final double width;
  final bool selected;
  final bool highlightRecruitable;
  final String? topBadge;
  final Color? topBadgeColor;
  final VoidCallback? onTap;
  final VoidCallback? onZoomTap;

  const ScoutCardWidget({
    super.key,
    required this.card,
    this.width = 88,
    this.selected = false,
    this.highlightRecruitable = false,
    this.topBadge,
    this.topBadgeColor,
    this.onTap,
    this.onZoomTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? scoutGold
        : highlightRecruitable
            ? const Color(0xFF38BDF8)
            : Colors.white24;

    return GestureDetector(
      onTap: onTap ?? onZoomTap,
      onLongPress: onZoomTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: width,
        transform: Matrix4.translationValues(0, selected ? -10 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: borderColor,
            width: (selected || highlightRecruitable) ? 2.5 : 1.1,
          ),
          boxShadow: [
            if (selected || highlightRecruitable)
              BoxShadow(
                color: borderColor.withValues(alpha: 0.45),
                blurRadius: 12,
                spreadRadius: 1,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(9.5),
          child: AspectRatio(
            aspectRatio: 0.65,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RotatedBox(
                  quarterTurns: card.isFlipped ? 2 : 0,
                  child: Image.asset(
                    card.assetPath,
                    fit: BoxFit.cover,
                    cacheWidth: 320,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                // Etiqueta opcional no topo (ex: PONTA ESQ / PONTA DIR)
                if (topBadge != null)
                  Positioned(
                    top: 4,
                    left: 4,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: (topBadgeColor ?? scoutAccent)
                            .withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        topBadge!,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                // Botão discreto de Zoom no canto inferior direito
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
                // Chip indicando valor ativo vs valor da base
                Positioned(
                  bottom: 4,
                  left: 4,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      '${card.activeValue}/${card.inactiveValue}',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: scoutGold,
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

/// Ficha oficial de Scout (+1 pt) usando `ficha_scout.png`.
class ScoutChipBadge extends StatelessWidget {
  final int count;
  final String? tooltip;

  const ScoutChipBadge({super.key, required this.count, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: scoutIndigo.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFF818CF8).withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: RotatedBox(
              quarterTurns: 2,
              child: Image.asset(
                ScoutCatalog.scoutChipPath,
                width: 22,
                height: 14,
                cacheWidth: 72,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
    if (tooltip == null) return child;
    return Tooltip(message: tooltip!, child: child);
  }
}

/// Modal interativo com pinça de Zoom em alta definição para cartas ou páginas do manual.
class ScoutZoomDialog extends StatelessWidget {
  final String assetPath;
  final String title;
  final String subtitle;
  final bool isFlipped;

  const ScoutZoomDialog({
    super.key,
    required this.assetPath,
    required this.title,
    required this.subtitle,
    this.isFlipped = false,
  });

  static Future<void> showCard(
    BuildContext context,
    ScoutCard card, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return showSwipeable(
      context,
      cards: [card],
      initialIndex: 0,
      actionLabelFor: (_, __) => actionLabel,
      onActionFor: (_, __) => onAction,
    );
  }

  static Future<void> showSwipeable(
    BuildContext context, {
    required List<ScoutCard> cards,
    int initialIndex = 0,
    String? Function(ScoutCard card, int index)? actionLabelFor,
    VoidCallback? Function(ScoutCard card, int index)? onActionFor,
  }) {
    return showSwipeableCardZoom(
      context,
      initialIndex: initialIndex,
      items: [
        for (int i = 0; i < cards.length; i++)
          SwipeableZoomCardItem(
            title:
                '${cards[i].characterName} • Valor Ativo: ${cards[i].activeValue}',
            assetPath: cards[i].assetPath,
            subtitle:
                'Valor na base (se girada 180°): ${cards[i].inactiveValue}',
            accentColor: scoutAccent,
            isFlipped: cards[i].isFlipped,
            tags: [
              (label: 'TOPO ${cards[i].activeValue}', color: scoutGold),
              (label: 'BASE ${cards[i].inactiveValue}', color: scoutAccent),
            ],
            actionLabel: actionLabelFor?.call(cards[i], i),
            onAction: onActionFor?.call(cards[i], i),
          ),
      ],
    );
  }

  static Future<void> showRuleImage(
    BuildContext context, {
    required String assetPath,
    required String title,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => ScoutZoomDialog(
        assetPath: assetPath,
        title: title,
        subtitle: 'Use pinça ou arraste para ampliar a página oficial',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: NoirTheme.surface,
      insetPadding: const EdgeInsets.all(14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scoutAccent.withValues(alpha: 0.65)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 680),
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
                            color: scoutGold,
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
                    child: RotatedBox(
                      quarterTurns: isFlipped ? 2 : 0,
                      child: Image.asset(
                        assetPath,
                        fit: BoxFit.contain,
                      ),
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
