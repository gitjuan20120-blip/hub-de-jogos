import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../models/fishing_models.dart';

Color fishingSuitColor(FishingSuit suit) {
  switch (suit) {
    case FishingSuit.caranguejo:
      return const Color(0xFF1995AD); // Azul oceano
    case FishingSuit.cavaloMarinho:
      return const Color(0xFFF5B700); // Amarelo dourado
    case FishingSuit.gaivota:
      return const Color(0xFF8B5CF6); // Roxo
    case FishingSuit.polvo:
      return const Color(0xFFE53935); // Vermelho
    case FishingSuit.peixe:
      return const Color(0xFF4ADE80); // Verde Trunfo
    case FishingSuit.boia:
      return const Color(0xFF38BDF8); // Boia ciano claro
  }
}

class FishingCardWidget extends StatelessWidget {
  final FishingCard card;
  final bool playable;
  final bool dimmed;
  final bool highlighted;
  final VoidCallback? onTap;
  final VoidCallback? onZoomTap;

  const FishingCardWidget({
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
    final accent = highlighted
        ? NoirTheme.badgeGold
        : (playable ? const Color(0xFF4ADE80) : Colors.white24);

    return GestureDetector(
      onTap: onTap ?? onZoomTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        transform: playable
            ? Matrix4.translationValues(0, -6, 0)
            : Matrix4.identity(),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: accent,
            width: (highlighted || playable) ? 2.4 : 1.0,
          ),
          boxShadow: [
            if (playable || highlighted)
              BoxShadow(
                color: accent.withValues(alpha: 0.45),
                blurRadius: 10,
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
                Opacity(
                  opacity: dimmed ? 0.42 : 1.0,
                  child: Image.asset(
                    card.assetPath,
                    fit: BoxFit.cover,
                    cacheWidth: 320,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                if (onZoomTap != null)
                  Positioned(
                    top: 3,
                    right: 3,
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.65),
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

class FishingZoomModal extends StatefulWidget {
  final String title;
  final String assetPath;
  final String? subtitle;

  const FishingZoomModal({
    super.key,
    required this.title,
    required this.assetPath,
    this.subtitle,
  });

  static String _cardSubtitle(FishingCard card) {
    if (card.isBuoy) {
      return '${card.stars}★ Boia • ${card.buoyEffect.shortDescription}';
    } else if (card.isZero) {
      return '${card.stars}★ Carta 0 • Segue o naipe normalmente; não vence a vaza, mas permite escolher 1 outra carta da vaza para o seu Pescador.';
    } else if (card.isTrump) {
      return '${card.stars}★ Trunfo Verde • Vence qualquer carta das 4 cores comuns.';
    } else if (card.stars > 0) {
      return '${card.stars}★ Carta do Oceano • ${card.suit.displayName}.';
    }
    return 'Carta Inicial • ${card.suit.displayName}.';
  }

  static Future<void> showCard(
    BuildContext context,
    FishingCard card, {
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
    required List<FishingCard> cards,
    int initialIndex = 0,
    String? Function(FishingCard card, int index)? actionLabelFor,
    VoidCallback? Function(FishingCard card, int index)? onActionFor,
    String? Function(FishingCard card, int index)? blockedReasonFor,
  }) {
    return showSwipeableCardZoom(
      context,
      initialIndex: initialIndex,
      items: [
        for (int i = 0; i < cards.length; i++)
          SwipeableZoomCardItem(
            title: cards[i].displayName,
            assetPath: cards[i].assetPath,
            subtitle: _cardSubtitle(cards[i]),
            accentColor: fishingSuitColor(cards[i].suit),
            tags: [
              (
                label: cards[i].suit.displayName,
                color: fishingSuitColor(cards[i].suit),
              ),
              if (cards[i].stars > 0)
                (
                  label: '★' * cards[i].stars,
                  color: NoirTheme.badgeGold,
                ),
            ],
            actionLabel: actionLabelFor?.call(cards[i], i),
            onAction: onActionFor?.call(cards[i], i),
            blockedReason: blockedReasonFor?.call(cards[i], i),
          ),
      ],
    );
  }

  static Future<void> showImage(
    BuildContext context, {
    required String title,
    required String assetPath,
    String? subtitle,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (_) => FishingZoomModal(
        title: title,
        assetPath: assetPath,
        subtitle: subtitle,
      ),
    );
  }

  @override
  State<FishingZoomModal> createState() => _FishingZoomModalState();
}

class _FishingZoomModalState extends State<FishingZoomModal> {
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
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 17,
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
            if (widget.subtitle != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: NoirTheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: NoirTheme.border),
                  ),
                  child: Text(
                    widget.subtitle!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: NoirTheme.textSecondary,
                      height: 1.35,
                    ),
                  ),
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
                      padding: const EdgeInsets.all(20),
                      child: Image.asset(
                        widget.assetPath,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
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
