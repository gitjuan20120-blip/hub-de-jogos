import 'package:flutter/material.dart';

import '../../models/card_models.dart';
import '../theme/noir_theme.dart';

/// Renderiza uma imagem de carta aplicando a rotação correta sem alterar o arquivo original.
class OrientedCardImage extends StatelessWidget {
  final String assetPath;
  final int quarterTurns;
  final BoxFit fit;

  const OrientedCardImage({
    super.key,
    required this.assetPath,
    this.quarterTurns = 0,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final img = Image.asset(
      assetPath,
      fit: fit,
      filterQuality: FilterQuality.medium,
      errorBuilder: (ctx, err, _) => Container(
        color: NoirTheme.surfaceElevated,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        child: const Icon(Icons.broken_image_outlined, color: Colors.white38),
      ),
    );
    if (quarterTurns == 0) return img;
    return RotatedBox(quarterTurns: quarterTurns, child: img);
  }
}

/// Carta de Arma do Crime ou Pista do Crime (com suporte a estado virado/excluído, destaque e toque para Zoom).
class EvidenceCardTile extends StatelessWidget {
  final String assetPath;
  final String label;
  final bool isWeapon;
  final bool isFaceDown;
  final bool isSelected;
  final bool isSuggested;
  final bool isKeyEvidence;
  final VoidCallback? onTap;
  final VoidCallback? onZoomTap;

  const EvidenceCardTile({
    super.key,
    required this.assetPath,
    required this.label,
    required this.isWeapon,
    this.isFaceDown = false,
    this.isSelected = false,
    this.isSuggested = false,
    this.isKeyEvidence = false,
    this.onTap,
    this.onZoomTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isKeyEvidence
        ? NoirTheme.crimsonGlow
        : isSelected
            ? NoirTheme.badgeGold
            : isSuggested
                ? NoirTheme.locationGreen
                : (isWeapon
                    ? NoirTheme.weaponCyan.withValues(alpha: 0.45)
                    : NoirTheme.clueAmber.withValues(alpha: 0.45));

    final displayAsset = isFaceDown
        ? (isWeapon ? WeaponCard.backAssetPath : ClueCard.backAssetPath)
        : assetPath;
    final turns = isFaceDown
        ? (isWeapon ? WeaponCard.backQuarterTurns : ClueCard.backQuarterTurns)
        : 0;

    return GestureDetector(
      onTap: onTap ?? onZoomTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: borderColor,
            width: (isSelected || isKeyEvidence || isSuggested) ? 2.5 : 1.1,
          ),
          boxShadow: [
            if (isSelected || isKeyEvidence)
              BoxShadow(
                color: borderColor.withValues(alpha: 0.4),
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
              OrientedCardImage(assetPath: displayAsset, quarterTurns: turns),
              // Gradiente discreto na base para o rótulo + botão de zoom
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                  child: Text(
                    isFaceDown ? 'Excluída' : label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isFaceDown ? Colors.redAccent : Colors.white,
                    ),
                  ),
                ),
              ),
              if (onZoomTap != null && !isFaceDown)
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
                            size: 14, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              if (isKeyEvidence)
                Positioned(
                  top: 4,
                  left: 4,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: NoirTheme.crimson,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'CRIME',
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                )
              else if (isSuggested)
                Positioned(
                  top: 4,
                  left: 4,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: NoirTheme.locationGreen,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'CÚMPLICE',
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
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

/// Peça de Pista do Cientista Forense com sobreposição fiel do Marcador de Bala (bullet.jpg)
/// posicionado na opção exata (0..5) e suporte a clique direto ou Zoom interativo.
class ScientistTileWidget extends StatelessWidget {
  final ScientistTile tile;
  final int? selectedOptionIndex;
  final bool showBack;
  final bool interactiveOptions;
  final bool isHighlighted;
  final ValueChanged<int>? onOptionSelected;
  final VoidCallback? onTapCard;
  final VoidCallback? onZoomTap;

  const ScientistTileWidget({
    super.key,
    required this.tile,
    this.selectedOptionIndex,
    this.showBack = false,
    this.interactiveOptions = false,
    this.isHighlighted = false,
    this.onOptionSelected,
    this.onTapCard,
    this.onZoomTap,
  });

  Color get _accentColor {
    switch (tile.kind) {
      case ScientistTileKind.causeOfDeath:
        return NoirTheme.causePurple;
      case ScientistTileKind.location:
        return NoirTheme.locationGreen;
      case ScientistTileKind.scene:
        return NoirTheme.clueAmber;
      case ScientistTileKind.event:
        return NoirTheme.weaponCyan;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: (!interactiveOptions) ? (onTapCard ?? onZoomTap) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isHighlighted ? NoirTheme.badgeGold : _accentColor.withValues(alpha: 0.7),
            width: isHighlighted ? 2.6 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10.5),
          child: AspectRatio(
            aspectRatio: 0.47,
            child: showBack
                ? OrientedCardImage(
                    assetPath: tile.backAssetPath,
                    quarterTurns: tile.backQuarterTurns,
                    fit: BoxFit.cover,
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        tile.frontAssetPath,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.medium,
                      ),
                      if (!tile.isEvent && tile.options.length == 6)
                        _buildSixOptionBands(),
                      if (onZoomTap != null)
                        Positioned(
                          top: 5,
                          right: 5,
                          child: Material(
                            color: Colors.black.withValues(alpha: 0.68),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: onZoomTap,
                              child: const Padding(
                                padding: EdgeInsets.all(5),
                                child: Icon(
                                  Icons.zoom_in,
                                  size: 15,
                                  color: Colors.white,
                                ),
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

  Widget _buildSixOptionBands() {
    // Nas cartas originais escaneadas, ~22% superior é o título e ~78% são as 6 opções iguais.
    return Column(
      children: [
        const Expanded(flex: 22, child: SizedBox.expand()),
        for (int i = 0; i < 6; i++)
          Expanded(
            flex: 13,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: interactiveOptions
                  ? () => onOptionSelected?.call(i)
                  : (onTapCard ?? onZoomTap),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                decoration: selectedOptionIndex == i
                    ? BoxDecoration(
                        color: NoirTheme.badgeGold.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: NoirTheme.badgeGold,
                          width: 1.8,
                        ),
                      )
                    : (interactiveOptions
                        ? BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                              width: 0.8,
                            ),
                          )
                        : null),
                child: selectedOptionIndex == i
                    ? Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: BulletMarkerChip(compact: true),
                        ),
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

/// Marcador de Bala oficial da pasta `itens de jogador/bala.jpg`.
class BulletMarkerChip extends StatelessWidget {
  final bool compact;

  const BulletMarkerChip({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final width = compact ? 34.0 : 48.0;
    final height = compact ? 20.0 : 28.0;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: NoirTheme.badgeGold, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: NoirTheme.badgeGold.withValues(alpha: 0.65),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Image.asset(
          ItemAssets.bulletPath,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Distintivo oficial da pasta `itens de jogador/distintivo.jpg`.
class DetectiveBadgeIcon extends StatelessWidget {
  final bool active;
  final double width;

  const DetectiveBadgeIcon({
    super.key,
    required this.active,
    this.width = 36,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: active ? 1.0 : 0.28,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: width,
            height: width * 0.62,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: active ? NoirTheme.badgeGold : Colors.white24,
                width: 1.2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Image.asset(
                ItemAssets.badgePath,
                fit: BoxFit.cover,
              ),
            ),
          ),
          if (!active)
            Icon(Icons.close, size: width * 0.55, color: NoirTheme.crimsonGlow),
        ],
      ),
    );
  }
}
