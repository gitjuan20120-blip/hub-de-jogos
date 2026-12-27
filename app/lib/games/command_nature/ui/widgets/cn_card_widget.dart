import 'package:flutter/material.dart';

import '../../../../core/theme/noir_theme.dart';
import '../../../../core/widgets/card_draw_widgets.dart';
import '../../data/cn_catalog.dart';
import '../../models/cn_models.dart';

const Color cnPrimary = Color(0xFF10B981);
const Color cnGold = Color(0xFFFACC15);
const Color cnDropletColor = Color(0xFF38BDF8);
const Color cnLeafColor = Color(0xFF22C55E);
const Color cnPebbleColor = Color(0xFFF59E0B);
const Color cnTwigColor = Color(0xFFE879F9);
const Color cnNeutralColor = Color(0xFF94A3B8);

Color cnFactionColor(CnFaction faction) {
  switch (faction) {
    case CnFaction.droplet:
      return cnDropletColor;
    case CnFaction.leaf:
      return cnLeafColor;
    case CnFaction.pebble:
      return cnPebbleColor;
    case CnFaction.twig:
      return cnTwigColor;
    case CnFaction.neutral:
      return cnNeutralColor;
  }
}

Color cnKindColor(CnCardKind kind) {
  switch (kind) {
    case CnCardKind.sage:
      return cnGold;
    case CnCardKind.championElemental:
      return const Color(0xFFC084FC);
    case CnCardKind.warriorElemental:
      return cnPrimary;
    case CnCardKind.basicElemental:
      return const Color(0xFF64748B);
    case CnCardKind.attackMelee:
      return const Color(0xFFEF4444);
    case CnCardKind.attackRanged:
      return const Color(0xFFF97316);
    case CnCardKind.utilityCommand:
      return const Color(0xFF06B6D4);
    case CnCardKind.instantCommand:
      return const Color(0xFFA855F7);
    case CnCardKind.ritualCommand:
      return const Color(0xFFEAB308);
  }
}

class CnCardTile extends StatelessWidget {
  final CnCard card;
  final CnBoardUnit? boardUnit;
  final double width;
  final double height;
  final bool selected;
  final bool highlighted;
  final Color? highlightColor;
  final bool daybreakReady;
  final bool dimmed;
  final String? badgeText;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const CnCardTile({
    super.key,
    required this.card,
    this.boardUnit,
    this.width = 86,
    this.height = 122,
    this.selected = false,
    this.highlighted = false,
    this.highlightColor,
    this.daybreakReady = false,
    this.dimmed = false,
    this.badgeText,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? cnGold
        : (highlighted
            ? (highlightColor ?? cnPrimary)
            : (daybreakReady
                ? cnGold
                : cnFactionColor(card.faction).withValues(alpha: 0.72)));

    final borderWidth = (selected || highlighted || daybreakReady) ? 2.4 : 1.2;

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress ?? () => showCnCardZoomDialog(context, card, unit: boardUnit),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: width,
        height: height,
        transform: selected
            ? Matrix4.translationValues(0, -6, 0)
            : Matrix4.identity(),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: const Color(0xFF141820),
          border: Border.all(color: borderColor, width: borderWidth),
          boxShadow: [
            if (selected || highlighted || daybreakReady)
              BoxShadow(
                color: borderColor.withValues(alpha: 0.45),
                blurRadius: 10,
                spreadRadius: 1,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.5),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Opacity(
                opacity: dimmed ? 0.55 : 1.0,
                child: Image.asset(
                  card.assetPath,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: cnFactionColor(card.faction).withValues(alpha: 0.25),
                    padding: const EdgeInsets.all(6),
                    child: Center(
                      child: Text(
                        card.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Gradiente inferior leve para leitura dos indicadores
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: height * 0.34,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.88),
                      ],
                    ),
                  ),
                ),
              ),

              // Custo (para cartas de mercado)
              if (card.cost > 0 && boardUnit == null)
                Positioned(
                  top: 3,
                  left: 3,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: cnGold, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(CnCatalog.gold1TokenPath,
                            width: 11, height: 11),
                        const SizedBox(width: 2),
                        Text(
                          '${card.cost}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: cnGold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Badge de Daybreak disponível
              if (daybreakReady)
                Positioned(
                  top: 3,
                  right: 3,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: cnGold,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: cnGold.withValues(alpha: 0.7),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.wb_sunny_rounded,
                        size: 12, color: Colors.black),
                  ),
                ),

              // Badge extra opcional
              if (badgeText != null)
                Positioned(
                  top: 3,
                  left: 3,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: cnPrimary),
                    ),
                    child: Text(
                      badgeText!,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

              // Fichas ao vivo sobre Elementais no tabuleiro (Impulso / Escudo / Dano)
              if (boardUnit != null) ...[
                Positioned(
                  top: 3,
                  left: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (boardUnit!.boosts > 0)
                        _TokenBadge(
                          assetPath: CnCatalog.boostTokenPath,
                          count: boardUnit!.boosts,
                          borderColor: const Color(0xFFFB7185),
                        ),
                      if (boardUnit!.shields > 0) ...[
                        const SizedBox(height: 2),
                        _TokenBadge(
                          assetPath: CnCatalog.shieldTokenPath,
                          count: boardUnit!.shields,
                          borderColor: const Color(0xFF38BDF8),
                        ),
                      ],
                      if (boardUnit!.damage > 0) ...[
                        const SizedBox(height: 2),
                        _TokenBadge(
                          assetPath: CnCatalog.damageTokenPath,
                          count: boardUnit!.damage,
                          borderColor: const Color(0xFFEF4444),
                        ),
                      ],
                    ],
                  ),
                ),
                if (boardUnit!.attackedThisTurn &&
                    boardUnit!.lastUsedCommandName == null)
                  Positioned(
                    top: 3,
                    right: daybreakReady ? 24 : 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Icon(Icons.gavel_rounded,
                          size: 11, color: Colors.white54),
                    ),
                  ),

                // Carta de ataque/comando utilizada por este personagem (visível até o fim do turno!)
                if (boardUnit!.lastUsedCommandName != null)
                  Positioned(
                    left: 2,
                    right: 2,
                    bottom: height * 0.34,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 3, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFFF97316),
                          width: 1.1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF97316)
                                .withValues(alpha: 0.45),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (boardUnit!.lastUsedCommandAssetPath != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: Image.asset(
                                boardUnit!.lastUsedCommandAssetPath!,
                                width: 14,
                                height: 20,
                                fit: BoxFit.cover,
                                cacheWidth: 64,
                              ),
                            ),
                            const SizedBox(width: 3),
                          ],
                          Expanded(
                            child: Text(
                              boardUnit!.lastUsedCommandName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFFDBA74),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],

              // Rodapé: nome + stats FOR / HP
              Positioned(
                left: 3,
                right: 3,
                bottom: 3,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (card.isElemental)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _StatMiniPill(
                              label:
                                  '${card.str}${boardUnit != null && boardUnit!.boosts > 0 ? "+${boardUnit!.boosts}" : ""}',
                              color: const Color(0xFFEF4444),
                              icon: Icons.flash_on_rounded,
                            ),
                            const SizedBox(width: 4),
                            _StatMiniPill(
                              label: boardUnit != null
                                  ? '${boardUnit!.remainingHp}/${card.hp}'
                                  : '${card.hp}',
                              color: boardUnit != null && boardUnit!.damage > 0
                                  ? const Color(0xFFF97316)
                                  : const Color(0xFF22C55E),
                              icon: Icons.favorite_rounded,
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: cnKindColor(card.kind).withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _shortKind(card.kind),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    const SizedBox(height: 1.5),
                    Text(
                      card.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _shortKind(CnCardKind kind) {
    switch (kind) {
      case CnCardKind.attackMelee:
        return 'CORPO A CORPO';
      case CnCardKind.attackRanged:
        return 'DISTÂNCIA';
      case CnCardKind.utilityCommand:
        return 'UTILIDADE';
      case CnCardKind.instantCommand:
        return 'INSTANTÂNEO';
      case CnCardKind.ritualCommand:
        return 'RITUAL';
      default:
        return kind.label;
    }
  }
}

class _TokenBadge extends StatelessWidget {
  final String assetPath;
  final int count;
  final Color borderColor;

  const _TokenBadge({
    required this.assetPath,
    required this.count,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(assetPath, width: 11, height: 11),
          const SizedBox(width: 2),
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatMiniPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _StatMiniPill({
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 1),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.85), width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 9, color: color),
          const SizedBox(width: 1.5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pilha de baralho clicável com destaque pulsante quando o jogador precisa/pode comprar cartas.
class CnDeckPileWidget extends StatelessWidget {
  final int deckCount;
  final CnFaction faction;
  final bool highlightDraw;
  final String label;
  final VoidCallback? onTap;

  const CnDeckPileWidget({
    super.key,
    required this.deckCount,
    required this.faction,
    required this.highlightDraw,
    this.label = 'BARALHO',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = highlightDraw ? cnGold : cnFactionColor(faction);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 72,
        height: 102,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: highlightDraw ? 0.42 : 0.22),
              const Color(0xFF10161D),
            ],
          ),
          border: Border.all(
            color: accent,
            width: highlightDraw ? 2.6 : 1.4,
          ),
          boxShadow: [
            if (highlightDraw)
              BoxShadow(
                color: cnGold.withValues(alpha: 0.5),
                blurRadius: 14,
                spreadRadius: 1,
              ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              faction.tokenAssetPath,
              width: 28,
              height: 28,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.style_rounded, color: accent, size: 26),
            ),
            const SizedBox(height: 4),
            Text(
              '$deckCount',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: highlightDraw ? cnGold : Colors.white,
              ),
            ),
            Text(
              highlightDraw ? 'COMPRAR!' : label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.4,
                color: highlightDraw ? cnGold : NoirTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

SwipeableZoomCardItem buildCnZoomItem(
  CnCard card, {
  CnBoardUnit? unit,
  String? actionLabel,
  VoidCallback? onAction,
  String? blockedReason,
}) {
  final tags = <({String label, Color color})>[
    (label: card.faction.displayName, color: cnFactionColor(card.faction)),
    (label: card.kind.label, color: cnKindColor(card.kind)),
    if (card.isElemental)
      (label: 'FOR ${card.str} • HP ${card.hp}', color: cnPrimary),
    if (card.cost > 0) (label: 'Custo: ${card.cost} ouro', color: cnGold),
    (label: 'Venda: +${card.sellValue} ouro', color: const Color(0xFFF59E0B)),
    if (card.activeRows.isNotEmpty)
      (
        label: 'Fileiras: ${card.activeRows.map((r) => "F$r").join(", ")}',
        color: const Color(0xFF38BDF8),
      ),
  ];

  final extraLines = <String>[
    if (unit != null)
      'No tabuleiro: HP ${unit.remainingHp}/${card.hp} • Dano ${unit.damage} • Impulsos ${unit.boosts} • Escudos ${unit.shields}',
    if (unit?.lastUsedCommandName != null)
      '⚔️ Usou neste turno: ${unit!.lastUsedCommandName}${unit.lastUsedByPlayerName != null ? " (por ${unit.lastUsedByPlayerName})" : ""}',
    card.description,
  ];

  return SwipeableZoomCardItem(
    title: '${card.name} (${card.englishName})',
    assetPath: card.assetPath,
    subtitle: extraLines.join('\n'),
    tags: tags,
    accentColor: cnFactionColor(card.faction),
    actionLabel: actionLabel,
    onAction: onAction,
    blockedReason: blockedReason,
  );
}

Future<void> showCnSwipeableCardZoom(
  BuildContext context, {
  required List<CnCard> cards,
  int initialIndex = 0,
  Map<String, CnBoardUnit> unitsByCardId = const {},
  String? Function(CnCard card, int index)? actionLabelFor,
  VoidCallback? Function(CnCard card, int index)? onActionFor,
  String? Function(CnCard card, int index)? blockedReasonFor,
}) {
  final items = [
    for (int i = 0; i < cards.length; i++)
      buildCnZoomItem(
        cards[i],
        unit: unitsByCardId[cards[i].id],
        actionLabel: actionLabelFor?.call(cards[i], i),
        onAction: onActionFor?.call(cards[i], i),
        blockedReason: blockedReasonFor?.call(cards[i], i),
      ),
  ];
  return showSwipeableCardZoom(
    context,
    items: items,
    initialIndex: initialIndex,
  );
}

Future<void> showCnCardZoomDialog(
  BuildContext context,
  CnCard card, {
  CnBoardUnit? unit,
  String? actionLabel,
  VoidCallback? onAction,
  String? blockedReason,
}) {
  return showSwipeableCardZoom(
    context,
    items: [
      buildCnZoomItem(
        card,
        unit: unit,
        actionLabel: actionLabel,
        onAction: onAction,
        blockedReason: blockedReason,
      ),
    ],
  );
}
