import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../models/rats_relics_models.dart';

const Color rrGold = Color(0xFFD6A85B);
const Color rrEmerald = Color(0xFF2D8A68);
const Color rrCrimson = Color(0xFFC43E2F);
const Color rrArcane = Color(0xFF4F8CC9);
const Color rrBgDark = Color(0xFF14110F);

Color relicTypeColor(RelicType type) {
  switch (type) {
    case RelicType.trinket:
      return rrGold;
    case RelicType.weapon:
      return rrCrimson;
    case RelicType.arcane:
      return rrArcane;
  }
}

/// Carta individual de Rato com arte oficial, destaque de seleção e zoom em PT-BR.
class RatCardWidget extends StatelessWidget {
  final RatCard card;
  final double width;
  final bool selected;
  final bool markedAsDiscard;
  final bool playable;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const RatCardWidget({
    super.key,
    required this.card,
    this.width = 92,
    this.selected = false,
    this.markedAsDiscard = false,
    this.playable = true,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final height = width * 1.40;
    final borderColor = markedAsDiscard
        ? rrCrimson
        : (selected
            ? rrGold
            : (playable ? rrEmerald.withValues(alpha: 0.75) : Colors.white24));

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress ?? () => showRatZoomDialog(context, card),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: width,
        height: height,
        transform: selected
            ? Matrix4.translationValues(0, -6, 0)
            : Matrix4.identity(),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: borderColor,
            width: selected || markedAsDiscard ? 2.6 : 1.3,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: rrGold.withValues(alpha: 0.45),
                blurRadius: 12,
                spreadRadius: 1,
              )
            else if (markedAsDiscard)
              BoxShadow(
                color: rrCrimson.withValues(alpha: 0.45),
                blurRadius: 10,
              )
            else
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7.2),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Opacity(
                opacity: playable || selected || markedAsDiscard ? 1.0 : 0.52,
                child: Image.asset(
                  card.assetPath,
                  fit: BoxFit.cover,
                  cacheWidth: 280,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2.5),
                  color: Colors.black.withValues(alpha: 0.78),
                  child: Text(
                    card.namePtBr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: rrGold,
                    ),
                  ),
                ),
              ),
              if (markedAsDiscard)
                Positioned(
                  top: 4,
                  left: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    decoration: BoxDecoration(
                      color: rrCrimson.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'DESCARTAR',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 3,
                right: 3,
                child: GestureDetector(
                  onTap: () => showRatZoomDialog(context, card),
                  child: Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.zoom_in_rounded,
                        size: 12, color: Colors.white70),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Carta individual de Relíquia com arte oficial, badge de tipo (T/W/A) e zoom PT-BR.
class RelicCardWidget extends StatelessWidget {
  final RelicCard card;
  final double width;
  final bool selected;
  final bool markedAsDiscard;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const RelicCardWidget({
    super.key,
    required this.card,
    this.width = 92,
    this.selected = false,
    this.markedAsDiscard = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final height = width * 1.40;
    final typeColor = relicTypeColor(card.type);
    final borderColor =
        markedAsDiscard ? rrCrimson : (selected ? rrGold : typeColor);

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress ?? () => showRelicZoomDialog(context, card),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: width,
        height: height,
        transform: selected
            ? Matrix4.translationValues(0, -6, 0)
            : Matrix4.identity(),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: borderColor,
            width: selected || markedAsDiscard ? 2.6 : 1.3,
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: rrGold.withValues(alpha: 0.45),
                blurRadius: 12,
                spreadRadius: 1,
              )
            else
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7.2),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                card.assetPath,
                fit: BoxFit.cover,
                cacheWidth: 280,
                filterQuality: FilterQuality.medium,
              ),
              Positioned(
                top: 3,
                left: 3,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.black54, width: 0.8),
                  ),
                  child: Text(
                    card.type.shortCode,
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2.5),
                  color: Colors.black.withValues(alpha: 0.78),
                  child: Text(
                    card.namePtBr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: typeColor,
                    ),
                  ),
                ),
              ),
              if (markedAsDiscard)
                Positioned(
                  top: 20,
                  left: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    decoration: BoxDecoration(
                      color: rrCrimson.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'DESCARTAR',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 3,
                right: 3,
                child: GestureDetector(
                  onTap: () => showRelicZoomDialog(context, card),
                  child: Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.zoom_in_rounded,
                        size: 12, color: Colors.white70),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Par em jogo `[Rato | Relíquia]` unido lado a lado como no jogo físico!
class BoardPairWidget extends StatelessWidget {
  final BoardPair pair;
  final double cardWidth;
  final bool highlightEligible;
  final bool selected;
  final String? badgeText;
  final Color highlightColor;
  final VoidCallback? onTap;

  const BoardPairWidget({
    super.key,
    required this.pair,
    this.cardWidth = 74,
    this.highlightEligible = false,
    this.selected = false,
    this.badgeText,
    this.highlightColor = rrGold,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cardH = cardWidth * 1.40;
    final typeColor = relicTypeColor(pair.relic.type);
    final borderColor = selected
        ? rrCrimson
        : (highlightEligible
            ? highlightColor
            : typeColor.withValues(alpha: 0.65));

    return GestureDetector(
      onTap: onTap ?? () => showBoardPairZoomDialog(context, pair),
      onLongPress: () => showBoardPairZoomDialog(context, pair),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: const Color(0xFF1D1714),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: borderColor,
            width: selected || highlightEligible ? 2.4 : 1.2,
          ),
          boxShadow: [
            if (selected || highlightEligible)
              BoxShadow(
                color: borderColor.withValues(alpha: 0.45),
                blurRadius: 10,
                spreadRadius: 1,
              ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: cardWidth,
                        height: cardH,
                        child: Image.asset(
                          pair.rat.assetPath,
                          fit: BoxFit.cover,
                          cacheWidth: 240,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        height: cardH,
                        child: Image.asset(
                          pair.relic.assetPath,
                          fit: BoxFit.cover,
                          cacheWidth: 240,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  width: cardWidth * 2,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          '${pair.rat.namePtBr} + ${pair.relic.namePtBr}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: NoirTheme.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 0.5),
                        decoration: BoxDecoration(
                          color: typeColor.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: typeColor, width: 0.8),
                        ),
                        child: Text(
                          pair.relic.type.shortCode,
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: typeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (badgeText != null)
              Positioned(
                top: 4,
                left: 4,
                right: 4,
                child: Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: (selected ? rrCrimson : highlightColor)
                          .withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.black54),
                    ),
                    child: Text(
                      badgeText!,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: selected ? Colors.white : Colors.black,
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

void showRatZoomDialog(BuildContext context, RatCard card) {
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: NoirTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: rrGold, width: 1.5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${card.namePtBr} (Rato)',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: rrGold,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  card.assetPath,
                  height: 270,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 12),
              _InfoRow(
                label: 'Condição de Jogo:',
                value: card.playConditionPtBr,
                color: rrCrimson,
              ),
              const SizedBox(height: 6),
              _InfoRow(
                label: 'Gatilho:',
                value: card.triggerPtBr,
                color: rrEmerald,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('FECHAR'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void showRelicZoomDialog(BuildContext context, RelicCard card) {
  final c = relicTypeColor(card.type);
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: NoirTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c, width: 1.5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${card.namePtBr} • ${card.type.labelPtBr} (${card.type.shortCode})',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: c,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  card.assetPath,
                  height: 270,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 12),
              _InfoRow(
                label: 'Efeito:',
                value: card.effectPtBr,
                color: c,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('FECHAR'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void showBoardPairZoomDialog(BuildContext context, BoardPair pair) {
  final c = relicTypeColor(pair.relic.type);
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: NoirTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c, width: 1.5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${pair.rat.namePtBr} com ${pair.relic.namePtBr}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: rrGold,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Image.asset(
                        pair.rat.assetPath,
                        height: 230,
                        fit: BoxFit.contain,
                      ),
                    ),
                    Flexible(
                      child: Image.asset(
                        pair.relic.assetPath,
                        height: 230,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _InfoRow(
                label: 'Gatilho (${pair.rat.namePtBr}):',
                value: pair.rat.triggerPtBr,
                color: rrEmerald,
              ),
              const SizedBox(height: 6),
              _InfoRow(
                label: 'Efeito (${pair.relic.namePtBr} - ${pair.relic.type.shortCode}):',
                value: pair.relic.effectPtBr,
                color: c,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('FECHAR'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _InfoRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: rrBgDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              color: NoirTheme.textPrimary,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
