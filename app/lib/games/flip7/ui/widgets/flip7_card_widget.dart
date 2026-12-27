import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../models/flip7_models.dart';

class Flip7CardWidget extends StatelessWidget {
  final Flip7Card card;
  final bool highlighted;
  final bool busted;
  final VoidCallback? onTap;

  const Flip7CardWidget({
    super.key,
    required this.card,
    this.highlighted = false,
    this.busted = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = busted
        ? NoirTheme.crimsonGlow
        : (highlighted
            ? NoirTheme.badgeGold
            : (card.type == Flip7CardType.modifier
                ? const Color(0xFFF5B700)
                : (card.type == Flip7CardType.action
                    ? const Color(0xFF38BDF8)
                    : Colors.white24)));

    return GestureDetector(
      onTap: onTap ?? () => Flip7ZoomModal.showCard(context, card),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: borderColor,
            width: (highlighted || busted) ? 2.4 : 1.2,
          ),
          boxShadow: [
            if (highlighted || busted)
              BoxShadow(
                color: borderColor.withValues(alpha: 0.45),
                blurRadius: 10,
                spreadRadius: 1,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.5),
          child: AspectRatio(
            aspectRatio: 0.66,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColorFiltered(
                  colorFilter: busted
                      ? ColorFilter.mode(
                          Colors.red.withValues(alpha: 0.35),
                          BlendMode.srcATop,
                        )
                      : const ColorFilter.mode(
                          Colors.transparent,
                          BlendMode.dst,
                        ),
                  child: Image.asset(
                    card.assetPath,
                    fit: BoxFit.cover,
                    cacheWidth: 320,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                Positioned(
                  top: 3,
                  right: 3,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.62),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.zoom_in,
                        size: 12, color: Colors.white),
                  ),
                ),
                if (busted)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: NoirTheme.crimsonGlow,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'BUST!',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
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

class Flip7ZoomModal extends StatefulWidget {
  final String title;
  final String assetPath;
  final String? subtitle;

  const Flip7ZoomModal({
    super.key,
    required this.title,
    required this.assetPath,
    this.subtitle,
  });

  static String _cardInfo(Flip7Card card) {
    switch (card.type) {
      case Flip7CardType.number:
        final v = card.numberValue ?? 0;
        return v == 0
            ? 'Número 0 (1 cópia no baralho) • Vale 0 pontos, nunca estoura sozinho e conta para completar o bônus Flip 7 (+15 pts)!'
            : 'Número $v ($v cópia${v > 1 ? "s" : ""} no baralho) • Soma $v pontos e conta como 1 dos 7 números únicos para o Flip 7.';
      case Flip7CardType.modifier:
        return card.isDouble
            ? 'Modificador ×2 (1 cópia no baralho) • Dobra a soma das suas Cartas de Número (antes de somar +2..+10 e o bônus Flip 7). Nunca estoura!'
            : 'Modificador +${card.bonusValue} (1 cópia no baralho) • Soma +${card.bonusValue} pontos extras após multiplicar pelo ×2. Nunca estoura!';
      case Flip7CardType.action:
        return 'Carta de Ação (3 cópias no baralho) • ${card.actionKind?.shortDescription ?? ""}';
    }
  }

  static Color _cardAccent(Flip7Card card) {
    switch (card.type) {
      case Flip7CardType.number:
        return const Color(0xFF4ADE80);
      case Flip7CardType.modifier:
        return const Color(0xFFF5B700);
      case Flip7CardType.action:
        return const Color(0xFF38BDF8);
    }
  }

  static Future<void> showCard(
    BuildContext context,
    Flip7Card card, {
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
    required List<Flip7Card> cards,
    int initialIndex = 0,
    String? Function(Flip7Card card, int index)? actionLabelFor,
    VoidCallback? Function(Flip7Card card, int index)? onActionFor,
  }) {
    return showSwipeableCardZoom(
      context,
      initialIndex: initialIndex,
      items: [
        for (int i = 0; i < cards.length; i++)
          SwipeableZoomCardItem(
            title: cards[i].displayName,
            assetPath: cards[i].assetPath,
            subtitle: _cardInfo(cards[i]),
            accentColor: _cardAccent(cards[i]),
            actionLabel: actionLabelFor?.call(cards[i], i),
            onAction: onActionFor?.call(cards[i], i),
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
      builder: (_) => Flip7ZoomModal(
        title: title,
        assetPath: assetPath,
        subtitle: subtitle,
      ),
    );
  }

  @override
  State<Flip7ZoomModal> createState() => _Flip7ZoomModalState();
}

class _Flip7ZoomModalState extends State<Flip7ZoomModal> {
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
