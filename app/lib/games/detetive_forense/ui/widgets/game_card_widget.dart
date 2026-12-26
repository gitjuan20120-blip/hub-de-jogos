import 'package:flutter/material.dart';

import '../../models/card_models.dart';
import '../../../../core/theme/noir_theme.dart';

/// Renderiza uma imagem de carta aplicando a rotação correta sem alterar o arquivo original.
class OrientedCardImage extends StatelessWidget {
  final String assetPath;
  final int quarterTurns;
  final BoxFit fit;
  final int? cacheWidth;

  const OrientedCardImage({
    super.key,
    required this.assetPath,
    this.quarterTurns = 0,
    this.fit = BoxFit.cover,
    this.cacheWidth,
  });

  @override
  Widget build(BuildContext context) {
    final img = Image.asset(
      assetPath,
      fit: fit,
      cacheWidth: cacheWidth,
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
              OrientedCardImage(
                assetPath: displayAsset,
                quarterTurns: turns,
                cacheWidth: 320,
              ),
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

/// Peça de Pista do Cientista Forense com sobreposição do Marcador Forense vetorial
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
                    cacheWidth: 420,
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        tile.frontAssetPath,
                        fit: BoxFit.cover,
                        cacheWidth: 420,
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

/// Ícone personalizado de marcador de bala forense usado pelo Cientista Forense
/// para apontar a opção escolhida em cada carta de pista.
class BulletMarkerChip extends StatelessWidget {
  final bool compact;

  const BulletMarkerChip({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final width = compact ? 38.0 : 54.0;
    final height = compact ? 20.0 : 28.0;
    return Container(
      width: width,
      height: height,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 4 : 6,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: const Color(0xE611141C),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: NoirTheme.badgeGold, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: NoirTheme.badgeGold.withValues(alpha: 0.65),
            blurRadius: 8,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: CustomPaint(
        painter: _ForensicBulletPainter(),
      ),
    );
  }
}

class _ForensicBulletPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h / 2;

    // 1. Base / Culote da cápsula (lado esquerdo)
    final rimRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, h * 0.14, w * 0.11, h * 0.72),
      Radius.circular(h * 0.15),
    );
    final brassShader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFFFFF1B8),
        Color(0xFFE5A93B),
        Color(0xFF9C6615),
        Color(0xFFD79B2D),
      ],
      stops: [0.0, 0.35, 0.78, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    final brassPaint = Paint()..shader = brassShader;
    canvas.drawRRect(rimRect, brassPaint);

    // 2. Ranhura de extração
    final groovePaint = Paint()..color = const Color(0xFF5D3A08);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.11, h * 0.24, w * 0.06, h * 0.52),
      groovePaint,
    );

    // 3. Corpo principal do estojo metálico
    final casingRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.17, h * 0.16, w * 0.45, h * 0.68),
      topLeft: Radius.circular(h * 0.08),
      bottomLeft: Radius.circular(h * 0.08),
    );
    canvas.drawRRect(casingRect, brassPaint);

    // 4. Ranhura de crimpagem entre estojo e ogiva
    canvas.drawRect(
      Rect.fromLTWH(w * 0.58, h * 0.18, w * 0.04, h * 0.64),
      groovePaint,
    );

    // 5. Ponta ogival polida em cobre/dourado apontando para a direita
    final tipPath = Path()
      ..moveTo(w * 0.62, h * 0.18)
      ..quadraticBezierTo(w * 0.88, h * 0.20, w, cy)
      ..quadraticBezierTo(w * 0.88, h * 0.80, w * 0.62, h * 0.82)
      ..close();

    final copperShader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFFFFE5B4),
        Color(0xFFD97932),
        Color(0xFF8A3E12),
        Color(0xFFC66826),
      ],
      stops: [0.0, 0.35, 0.8, 1.0],
    ).createShader(Rect.fromLTWH(w * 0.62, 0, w * 0.38, h));

    canvas.drawPath(tipPath, Paint()..shader = copperShader);

    // 6. Brilho especular superior (efeito metálico polido)
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = (h * 0.10).clamp(1.0, 2.2)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.21, h * 0.30),
      Offset(w * 0.80, h * 0.34),
      highlightPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
                cacheWidth: 128,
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
