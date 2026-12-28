import 'package:flutter/material.dart';

import 'noir_theme.dart';

/// Identidade visual completa e exclusiva de cada um dos 9 jogos do Hub.
///
/// Define:
/// - Arte de ambiente/mesa (`backgroundAsset`)
/// - Paleta temática (superfície, elevação, borda, destaque primário e secundário)
/// - Estilo próprio de caixas de texto (`TextField`), cards, diálogos e banners
/// - Rótulo narrativo do ambiente (ex.: "DELEGACIA • DOSSIÊ", "MESA DE JOGOS", etc.)
enum GameVisualIdentity {
  deception(
    id: 'detetive_forense',
    environmentTag: 'DELEGACIA • ARQUIVO FORENSE',
    backgroundAsset: 'assets/themes/bg_deception.jpg',
    bgBase: Color(0xFF120D0A),
    surface: Color(0xFF1D1510),
    surfaceElevated: Color(0xFF291E16),
    border: Color(0xFF5D442B),
    accent: Color(0xFFE0A44C),
    secondaryAccent: Color(0xFFD14343),
    textPrimary: Color(0xFFF6EFE4),
    textSecondary: Color(0xFFCBBBA4),
    inputFill: Color(0xFF18110C),
    inputRadius: 6.0,
    cardRadius: 8.0,
    scrimOpacity: 0.44,
    bannerIcon: Icons.local_police_outlined,
  ),
  uno(
    id: 'uno',
    environmentTag: 'MESA DE CARTAS • SALÃO UNO',
    backgroundAsset: 'assets/themes/bg_uno.jpg',
    bgBase: Color(0xFF0A1D19),
    surface: Color(0xFF102A24),
    surfaceElevated: Color(0xFF163830),
    border: Color(0xFF3E6B5B),
    accent: Color(0xFFF4C430),
    secondaryAccent: Color(0xFFE53935),
    textPrimary: Color(0xFFF7FAFC),
    textSecondary: Color(0xFFBBD3CA),
    inputFill: Color(0xFF0C221D),
    inputRadius: 16.0,
    cardRadius: 18.0,
    scrimOpacity: 0.34,
    bannerIcon: Icons.style_rounded,
  ),
  coup(
    id: 'coup',
    environmentTag: 'SALÃO DA CORTE REAL',
    backgroundAsset: 'assets/themes/bg_coup.jpg',
    bgBase: Color(0xFF1A090E),
    surface: Color(0xFF280E16),
    surfaceElevated: Color(0xFF36141F),
    border: Color(0xFF8C6B32),
    accent: Color(0xFFE2B857),
    secondaryAccent: Color(0xFFC62839),
    textPrimary: Color(0xFFF8F0E2),
    textSecondary: Color(0xFFD4BEA0),
    inputFill: Color(0xFF210B12),
    inputRadius: 8.0,
    cardRadius: 12.0,
    scrimOpacity: 0.42,
    bannerIcon: Icons.workspace_premium_rounded,
  ),
  fishing(
    id: 'fishing',
    environmentTag: 'CONVÉS NÁUTICO • OCEANO PROFUNDO',
    backgroundAsset: 'assets/themes/bg_fishing.jpg',
    bgBase: Color(0xFF071A24),
    surface: Color(0xFF0C2735),
    surfaceElevated: Color(0xFF123648),
    border: Color(0xFF2E6B84),
    accent: Color(0xFF38BDF8),
    secondaryAccent: Color(0xFFD9A441),
    textPrimary: Color(0xFFF0F9FF),
    textSecondary: Color(0xFFA7CBD9),
    inputFill: Color(0xFF091F2B),
    inputRadius: 12.0,
    cardRadius: 14.0,
    scrimOpacity: 0.38,
    bannerIcon: Icons.sailing_rounded,
  ),
  flip7(
    id: 'flip7',
    environmentTag: 'SALÃO ART DÉCO • FLIP 7',
    backgroundAsset: 'assets/themes/bg_flip7.jpg',
    bgBase: Color(0xFF081920),
    surface: Color(0xFF0E252E),
    surfaceElevated: Color(0xFF153440),
    border: Color(0xFF8F742C),
    accent: Color(0xFFF5B700),
    secondaryAccent: Color(0xFF2DD4BF),
    textPrimary: Color(0xFFFDF8EA),
    textSecondary: Color(0xFFB8C9CE),
    inputFill: Color(0xFF0A1D24),
    inputRadius: 5.0,
    cardRadius: 10.0,
    scrimOpacity: 0.40,
    bannerIcon: Icons.auto_awesome_rounded,
  ),
  scout(
    id: 'scout',
    environmentTag: 'PICADEIRO DO CIRCO • SHOW',
    backgroundAsset: 'assets/themes/bg_scout.jpg',
    bgBase: Color(0xFF1A1116),
    surface: Color(0xFF27181F),
    surfaceElevated: Color(0xFF352128),
    border: Color(0xFF9C6936),
    accent: Color(0xFFFBBF24),
    secondaryAccent: Color(0xFFEF4444),
    textPrimary: Color(0xFFFFF7ED),
    textSecondary: Color(0xFFD8BEAC),
    inputFill: Color(0xFF201319),
    inputRadius: 10.0,
    cardRadius: 14.0,
    scrimOpacity: 0.48,
    bannerIcon: Icons.festival_rounded,
  ),
  theMind(
    id: 'the_mind',
    environmentTag: 'SANTUÁRIO CÓSMICO • SINCRONIA',
    backgroundAsset: 'assets/themes/bg_the_mind.jpg',
    bgBase: Color(0xFF080B1A),
    surface: Color(0xFF111730),
    surfaceElevated: Color(0xFF1A2245),
    border: Color(0xFF3C4D87),
    accent: Color(0xFFFF9E3D),
    secondaryAccent: Color(0xFF38BDF8),
    textPrimary: Color(0xFFF3F6FF),
    textSecondary: Color(0xFFB4C0E0),
    inputFill: Color(0xFF0D1227),
    inputRadius: 20.0,
    cardRadius: 18.0,
    scrimOpacity: 0.36,
    bannerIcon: Icons.psychology_rounded,
  ),
  unstableUnicorns(
    id: 'unstable_unicorns',
    environmentTag: 'ESTÁBULO MÁGICO ENCANTADO',
    backgroundAsset: 'assets/themes/bg_unstable_unicorns.jpg',
    bgBase: Color(0xFF160B22),
    surface: Color(0xFF221234),
    surfaceElevated: Color(0xFF2E1A46),
    border: Color(0xFF7B4AA8),
    accent: Color(0xFFE040FB),
    secondaryAccent: Color(0xFFF4A7B9),
    textPrimary: Color(0xFFFAF5FF),
    textSecondary: Color(0xFFD3BBE8),
    inputFill: Color(0xFF1C0E2B),
    inputRadius: 16.0,
    cardRadius: 16.0,
    scrimOpacity: 0.40,
    bannerIcon: Icons.auto_fix_high_rounded,
  ),
  commandNature(
    id: 'command_nature',
    environmentTag: 'SANTUÁRIO ELEMENTAL ANCESTRAL',
    backgroundAsset: 'assets/themes/bg_command_nature.jpg',
    bgBase: Color(0xFF0D1613),
    surface: Color(0xFF14221C),
    surfaceElevated: Color(0xFF1D3028),
    border: Color(0xFF3B6654),
    accent: Color(0xFF10B981),
    secondaryAccent: Color(0xFFE5B94E),
    textPrimary: Color(0xFFECFDF5),
    textSecondary: Color(0xFFAAC7BA),
    inputFill: Color(0xFF101C17),
    inputRadius: 8.0,
    cardRadius: 12.0,
    scrimOpacity: 0.42,
    bannerIcon: Icons.forest_rounded,
  );

  final String id;
  final String environmentTag;
  final String backgroundAsset;
  final Color bgBase;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color accent;
  final Color secondaryAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color inputFill;
  final double inputRadius;
  final double cardRadius;
  final double scrimOpacity;
  final IconData bannerIcon;

  const GameVisualIdentity({
    required this.id,
    required this.environmentTag,
    required this.backgroundAsset,
    required this.bgBase,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.accent,
    required this.secondaryAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.inputFill,
    required this.inputRadius,
    required this.cardRadius,
    required this.scrimOpacity,
    required this.bannerIcon,
  });

  ThemeData buildTheme() {
    final base = NoirTheme.buildTheme();
    return base.copyWith(
      scaffoldBackgroundColor: bgBase,
      colorScheme: base.colorScheme.copyWith(
        primary: accent,
        secondary: secondaryAccent,
        surface: surface,
        onSurface: textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bgBase.withValues(alpha: 0.90),
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: this == deception ? 1.0 : 0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface.withValues(alpha: 0.88),
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.55),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: border.withValues(alpha: 0.85), width: 1.2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius + 2),
          side: BorderSide(color: accent.withValues(alpha: 0.7), width: 1.4),
        ),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill.withValues(alpha: 0.92),
        labelStyle: TextStyle(
          color: textSecondary,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(
          color: textSecondary.withValues(alpha: 0.65),
        ),
        prefixIconColor: accent.withValues(alpha: 0.88),
        suffixIconColor: accent.withValues(alpha: 0.88),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide(color: border, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide(color: border, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide(color: accent, width: 1.9),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: accent.withValues(alpha: 0.7)),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: DividerThemeData(
        color: border.withValues(alpha: 0.55),
        thickness: 1,
      ),
    );
  }
}

/// Injeta o tema visual específico de um jogo na árvore de widgets (caixas de texto,
/// cards, diálogos, AppBar e SnackBars passam a refletir a identidade daquele jogo).
class GameThemeScope extends StatelessWidget {
  final GameVisualIdentity identity;
  final Widget child;

  const GameThemeScope({
    super.key,
    required this.identity,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: identity.buildTheme(),
      child: child,
    );
  }
}

/// Fundo imersivo temático de cada jogo com arte de ambiente/mesa, vinheta de leitura
/// e brilho dinâmico opcional (ex.: cor ativa da rodada no UNO).
class GameEnvironmentBackdrop extends StatelessWidget {
  final GameVisualIdentity identity;
  final Widget child;
  final Color? dynamicGlowColor;
  final double? scrimOverride;

  const GameEnvironmentBackdrop({
    super.key,
    required this.identity,
    required this.child,
    this.dynamicGlowColor,
    this.scrimOverride,
  });

  @override
  Widget build(BuildContext context) {
    final scrim = scrimOverride ?? identity.scrimOpacity;

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: identity.bgBase),
        Image.asset(
          identity.backgroundAsset,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          cacheWidth: 1280,
          errorBuilder: (_, __, ___) => DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.1,
                colors: [
                  identity.surfaceElevated,
                  identity.bgBase,
                ],
              ),
            ),
          ),
        ),
        // Vinheta atmosférica para manter contraste alto em cartas e textos
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.15,
              colors: [
                identity.bgBase.withValues(alpha: (scrim * 0.65).clamp(0.12, 0.85)),
                identity.bgBase.withValues(alpha: (scrim * 1.25).clamp(0.28, 0.90)),
              ],
            ),
          ),
        ),
        // Brilho ambiente dinâmico (ex.: cor ativa da mesa no UNO ou alerta de fase)
        if (dynamicGlowColor != null)
          IgnorePointer(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.05),
                  radius: 0.95,
                  colors: [
                    dynamicGlowColor!.withValues(alpha: 0.22),
                    dynamicGlowColor!.withValues(alpha: 0.05),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}

/// Caixa de texto / banner temático estilizado de acordo com o universo de cada jogo
/// (ex.: Pasta de Dossiê no Deception, Placar da Mesa no UNO, Decreto Real no Coup,
/// Diário de Bordo no Fishing, Tábua Rúnica no Command of Nature, etc.).
class ThemedAtmosphereBox extends StatelessWidget {
  final GameVisualIdentity identity;
  final String? tag;
  final String text;
  final String? subtitle;
  final IconData? icon;
  final Color? highlightColor;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const ThemedAtmosphereBox({
    super.key,
    required this.identity,
    required this.text,
    this.tag,
    this.subtitle,
    this.icon,
    this.highlightColor,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
  });

  @override
  Widget build(BuildContext context) {
    final accent = highlightColor ?? identity.accent;
    final isDossier = identity == GameVisualIdentity.deception;
    final isDeco = identity == GameVisualIdentity.flip7;
    final isCosmic = identity == GameVisualIdentity.theMind;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            identity.surfaceElevated.withValues(alpha: isCosmic ? 0.78 : 0.92),
            identity.surface.withValues(alpha: isCosmic ? 0.68 : 0.90),
          ],
        ),
        borderRadius: BorderRadius.circular(identity.cardRadius),
        border: Border.all(
          color: accent.withValues(alpha: isDeco ? 0.85 : 0.65),
          width: isDeco ? 1.5 : 1.25,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.42),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
          if (highlightColor != null)
            BoxShadow(
              color: accent.withValues(alpha: 0.18),
              blurRadius: 14,
            ),
        ],
      ),
      child: Row(
        children: [
          if (isDossier)
            Container(
              width: 3.5,
              height: 30,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(isDossier ? 5 : 999),
              border: Border.all(color: accent.withValues(alpha: 0.55)),
            ),
            child: Icon(
              icon ?? identity.bannerIcon,
              size: 16,
              color: accent,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (tag != null && tag!.isNotEmpty)
                  Text(
                    tag!.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: isDossier ? 1.3 : 0.9,
                      color: accent,
                    ),
                  ),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: identity.textPrimary,
                    height: 1.25,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 11,
                      color: identity.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Moldura de Quadro de Evidências da Delegacia (cortiça escura + borda de madeira
/// nobre + tachinhas metálicas nos cantos) para as pistas do Cientista Forense em Deception.
class PrecinctEvidenceBoardFrame extends StatelessWidget {
  final String headerTitle;
  final Widget? headerTrailing;
  final Widget child;

  const PrecinctEvidenceBoardFrame({
    super.key,
    required this.headerTitle,
    this.headerTrailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF231810).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF7B5634),
          width: 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Tachinhas decorativas nos 4 cantos do quadro de cortiça
          const Positioned(top: 6, left: 6, child: _CorkPin(color: Color(0xFFD14343))),
          const Positioned(top: 6, right: 6, child: _CorkPin(color: Color(0xFFE0A44C))),
          const Positioned(bottom: 6, left: 6, child: _CorkPin(color: Color(0xFFE0A44C))),
          const Positioned(bottom: 6, right: 6, child: _CorkPin(color: Color(0xFFD14343))),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.push_pin_rounded,
                        size: 16, color: Color(0xFFE0A44C)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        headerTitle,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          color: Color(0xFFE0A44C),
                        ),
                      ),
                    ),
                    if (headerTrailing != null) headerTrailing!,
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(color: Color(0xFF5D442B), height: 1),
                ),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CorkPin extends StatelessWidget {
  final Color color;

  const _CorkPin({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.7),
            blurRadius: 2,
            offset: const Offset(0.5, 1),
          ),
        ],
      ),
    );
  }
}

/// Painel estilizado para envolver áreas de jogo (mesa central, bandeja de cartas)
/// respeitando a identidade de cada jogo.
class ThemedTableSurface extends StatelessWidget {
  final GameVisualIdentity identity;
  final Widget child;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;
  final double? borderRadius;

  const ThemedTableSurface({
    super.key,
    required this.identity,
    required this.child,
    this.borderColor,
    this.padding = const EdgeInsets.all(12),
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final border = borderColor ?? identity.border;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: identity.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(borderRadius ?? identity.cardRadius),
        border: Border.all(
          color: border.withValues(alpha: 0.75),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 12,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Bandeja personalizada exclusiva para a área onde ficam as cartas do jogador
/// (Sua Mão / Suas Influências / Estábulo / Dossiê).
///
/// Cada um dos 9 jogos recebe material, textura de gradiente, borda superior
/// temática e ornamentos próprios (madeira nogueira no UNO, teca náutica no Fishing,
/// vidro cósmico no The Mind, veludo real no Coup, picadeiro no Scout, etc.),
/// enquanto as cartas centrais ficam diretamente sobre a mesa sem caixas extras.
class ThemedPlayerHandTray extends StatelessWidget {
  final GameVisualIdentity identity;
  final Widget child;
  final bool isActiveTurn;
  final Color? highlightColor;
  final EdgeInsetsGeometry padding;
  final bool roundedCard;

  const ThemedPlayerHandTray({
    super.key,
    required this.identity,
    required this.child,
    this.isActiveTurn = false,
    this.highlightColor,
    this.padding = const EdgeInsets.fromLTRB(12, 10, 12, 12),
    this.roundedCard = false,
  });

  List<Color> _trayGradientColors() {
    switch (identity) {
      case GameVisualIdentity.uno:
        return const [Color(0xFF3E2414), Color(0xFF24140B), Color(0xFF150B06)];
      case GameVisualIdentity.theMind:
        return const [Color(0xE0131C3D), Color(0xEB0B1026), Color(0xF5070A18)];
      case GameVisualIdentity.fishing:
        return const [Color(0xFF2F2117), Color(0xFF1A1E24), Color(0xFF0A1B26)];
      case GameVisualIdentity.scout:
        return const [Color(0xFF381620), Color(0xFF231118), Color(0xFF140B10)];
      case GameVisualIdentity.coup:
        return const [Color(0xFF3A1220), Color(0xFF240B14), Color(0xFF16070C)];
      case GameVisualIdentity.flip7:
        return const [Color(0xFF123440), Color(0xFF0B222B), Color(0xFF07161C)];
      case GameVisualIdentity.unstableUnicorns:
        return const [Color(0xFF31194B), Color(0xFF201033), Color(0xFF140A21)];
      case GameVisualIdentity.commandNature:
        return const [Color(0xFF1A2F26), Color(0xFF11201A), Color(0xFF0B1511)];
      case GameVisualIdentity.deception:
        return const [Color(0xFF2D1F15), Color(0xFF1F150E), Color(0xFF140D09)];
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = highlightColor ?? identity.accent;
    final topBorderColor = isActiveTurn
        ? activeColor
        : identity.border.withValues(alpha: 0.92);
    final colors = _trayGradientColors();

    final topRadius = BorderRadius.vertical(
      top: Radius.circular(identity.cardRadius + 4),
    );
    final allRadius = BorderRadius.circular(identity.cardRadius + 2);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
        borderRadius: roundedCard ? allRadius : topRadius,
        border: Border.all(
          color: roundedCard
              ? topBorderColor
              : identity.border.withValues(alpha: 0.55),
          width: roundedCard ? (isActiveTurn ? 2.1 : 1.4) : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: (isActiveTurn ? activeColor : Colors.black)
                .withValues(alpha: isActiveTurn ? 0.28 : 0.58),
            blurRadius: isActiveTurn ? 18 : 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: roundedCard ? allRadius : topRadius,
        child: Stack(
          children: [
            // Faixa superior luminosa exclusiva da bandeja do jogador
            if (!roundedCard)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: isActiveTurn ? 2.6 : 1.6,
                  color: topBorderColor,
                ),
              ),
            // Detalhe ornamental sutil nos cantos superiores da bandeja do jogador
            Positioned(
              top: 6,
              left: 8,
              child: _TrayCornerAccent(
                color: isActiveTurn ? activeColor : identity.accent,
              ),
            ),
            Positioned(
              top: 6,
              right: 8,
              child: _TrayCornerAccent(
                color: isActiveTurn ? activeColor : identity.accent,
              ),
            ),
            Padding(
              padding: padding,
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

class _TrayCornerAccent extends StatelessWidget {
  final Color color;

  const _TrayCornerAccent({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.72),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.45),
            blurRadius: 4,
          ),
        ],
      ),
    );
  }
}

/// Sombra realista de carta apoiada diretamente sobre a superfície da mesa.
class TabletopCardShadow extends StatelessWidget {
  final Widget child;
  final Color? glowColor;

  const TabletopCardShadow({
    super.key,
    required this.child,
    this.glowColor,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.52),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
          if (glowColor != null)
            BoxShadow(
              color: glowColor!.withValues(alpha: 0.28),
              blurRadius: 18,
            ),
        ],
      ),
      child: child,
    );
  }
}

/// Etiqueta flutuante leve sobre a mesa (substitui caixas pesadas em volta das cartas centrais).
class TabletopFloatingLabel extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;

  const TabletopFloatingLabel({
    super.key,
    required this.text,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.48),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.65)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
