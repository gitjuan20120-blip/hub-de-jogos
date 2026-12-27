import 'dart:math';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

import '../theme/noir_theme.dart';

/// Banner destacado que avisa o jogador quando ele precisa clicar em um baralho
/// para comprar novas cartas.
class DrawCardPromptBanner extends StatefulWidget {
  final String title;
  final String subtitle;
  final Color accentColor;
  final IconData icon;

  const DrawCardPromptBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.accentColor = const Color(0xFF4ADE80),
    this.icon = Icons.touch_app_rounded,
  });

  @override
  State<DrawCardPromptBanner> createState() => _DrawCardPromptBannerState();
}

class _DrawCardPromptBannerState extends State<DrawCardPromptBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final glow = 0.20 + (_pulse.value * 0.25);
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: widget.accentColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: widget.accentColor.withValues(alpha: 0.75 + _pulse.value * 0.25),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.accentColor.withValues(alpha: glow),
                blurRadius: 14,
                spreadRadius: 1,
              ),
            ],
          ),
          child: child,
        );
      },
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: widget.accentColor.withValues(alpha: 0.22),
              shape: BoxShape.circle,
            ),
            child: Icon(widget.icon, size: 19, color: widget.accentColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: widget.accentColor,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.subtitle,
                  style: const TextStyle(
                    fontSize: 11.8,
                    color: NoirTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Baralho empilhado visualmente ao lado da mesa com efeito de pulso quando o jogador
/// precisa clicar nele para comprar cartas.
class StackedDrawDeckWidget extends StatefulWidget {
  final String title;
  final int cardCount;
  final String? cardBackAsset;
  final Color accentColor;
  final bool canDraw;
  final String? actionLabel;
  final String? badgeText;
  final double width;
  final double aspectRatio;
  final VoidCallback? onTap;

  const StackedDrawDeckWidget({
    super.key,
    required this.title,
    required this.cardCount,
    this.cardBackAsset,
    this.accentColor = const Color(0xFF4ADE80),
    this.canDraw = false,
    this.actionLabel,
    this.badgeText,
    this.width = 88,
    this.aspectRatio = 0.66,
    this.onTap,
  });

  @override
  State<StackedDrawDeckWidget> createState() => _StackedDrawDeckWidgetState();
}

class _StackedDrawDeckWidgetState extends State<StackedDrawDeckWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.canDraw) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant StackedDrawDeckWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.canDraw && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.canDraw && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0.0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardH = widget.width / widget.aspectRatio;
    final hasCards = widget.cardCount > 0;
    final clickable = widget.canDraw && widget.onTap != null && hasCards;

    return MouseRegion(
      cursor: clickable ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: clickable ? widget.onTap : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) {
                final scale =
                    widget.canDraw ? (1.0 + _pulse.value * 0.045) : 1.0;
                return Transform.scale(
                  scale: scale,
                  child: SizedBox(
                    width: widget.width + 10,
                    height: cardH + 10,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        if (widget.cardCount >= 3)
                          Positioned(
                            left: 8,
                            top: 8,
                            width: widget.width,
                            height: cardH,
                            child: _buildLayerCard(opacity: 0.45),
                          ),
                        if (widget.cardCount >= 2)
                          Positioned(
                            left: 4,
                            top: 4,
                            width: widget.width,
                            height: cardH,
                            child: _buildLayerCard(opacity: 0.72),
                          ),
                        Positioned(
                          left: 0,
                          top: 0,
                          width: widget.width,
                          height: cardH,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: widget.canDraw
                                    ? widget.accentColor
                                    : Colors.white24,
                                width: widget.canDraw ? 2.4 : 1.2,
                              ),
                              boxShadow: [
                                if (widget.canDraw)
                                  BoxShadow(
                                    color: widget.accentColor.withValues(
                                      alpha: 0.35 + _pulse.value * 0.35,
                                    ),
                                    blurRadius: 16,
                                    spreadRadius: 1,
                                  )
                                else
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(9.5),
                              child: hasCards
                                  ? _buildTopFace()
                                  : _buildEmptyDeck(),
                            ),
                          ),
                        ),
                        // Contador de cartas no canto superior esquerdo
                        Positioned(
                          top: -5,
                          right: 2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: widget.canDraw
                                  ? widget.accentColor
                                  : NoirTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.black54),
                            ),
                            child: Text(
                              '${widget.cardCount}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: widget.canDraw
                                    ? Colors.black
                                    : NoirTheme.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        if (widget.badgeText != null)
                          Positioned(
                            bottom: 10,
                            left: 4,
                            right: 12,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.78),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: widget.accentColor
                                        .withValues(alpha: 0.8),
                                  ),
                                ),
                                child: Text(
                                  widget.badgeText!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    color: widget.accentColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 5),
            Text(
              widget.canDraw && widget.actionLabel != null
                  ? widget.actionLabel!
                  : widget.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: widget.canDraw
                    ? widget.accentColor
                    : NoirTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLayerCard({required double opacity}) {
    return Opacity(
      opacity: opacity,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A2233),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: Colors.white24, width: 1.0),
        ),
      ),
    );
  }

  Widget _buildTopFace() {
    if (widget.cardBackAsset != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            widget.cardBackAsset!,
            fit: BoxFit.cover,
            cacheWidth: 260,
            filterQuality: FilterQuality.medium,
          ),
          if (widget.canDraw)
            Container(
              color: widget.accentColor.withValues(alpha: 0.12),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.62),
                    shape: BoxShape.circle,
                    border: Border.all(color: widget.accentColor, width: 1.5),
                  ),
                  child: Icon(
                    Icons.touch_app_rounded,
                    color: widget.accentColor,
                    size: 20,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    // Verso estilizado (ex.: Baralho da Corte do Coup)
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF3A121C),
            Color(0xFF161326),
            Color(0xFF281912),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: NoirTheme.badgeGold.withValues(alpha: 0.65),
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  widget.canDraw
                      ? Icons.touch_app_rounded
                      : Icons.auto_awesome_rounded,
                  color: widget.canDraw
                      ? widget.accentColor
                      : NoirTheme.badgeGold,
                  size: 26,
                ),
                const SizedBox(height: 4),
                Text(
                  widget.title.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    color: widget.canDraw
                        ? widget.accentColor
                        : NoirTheme.badgeGold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyDeck() {
    return Container(
      color: NoirTheme.surface.withValues(alpha: 0.65),
      child: const Center(
        child: Text(
          'VAZIO',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: NoirTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _FlyingCardSpec {
  final int id;
  final Offset start;
  final Offset end;
  final String? cardBackAsset;
  final Color accentColor;
  final Duration delay;
  final Duration duration;
  final String? actorLabel;
  final bool isFlipped;

  const _FlyingCardSpec({
    required this.id,
    required this.start,
    required this.end,
    required this.cardBackAsset,
    required this.accentColor,
    required this.delay,
    required this.duration,
    this.actorLabel,
    this.isFlipped = false,
  });
}

/// Controlador leve que dispara animações de cartas voando (compra, jogada, ataque ou descarte)
/// entre qualquer origem e destino na tela, opcionalmente identificando quem usou a carta.
class CardDrawAnimationController extends ChangeNotifier {
  final List<_FlyingCardSpec> _active = [];
  int _seq = 0;

  List<_FlyingCardSpec> get _activeFlights => List.unmodifiable(_active);

  void triggerFlight({
    GlobalKey? fromKey,
    GlobalKey? toKey,
    GlobalKey? stackKey,
    String? cardBackAsset,
    Color accentColor = const Color(0xFF4ADE80),
    int count = 1,
    String? actorLabel,
    bool isFlipped = false,
    Offset fallbackStartFraction = const Offset(0.32, 0.42),
    Offset fallbackEndFraction = const Offset(0.50, 0.85),
    Duration? duration,
  }) {
    final stackBox =
        stackKey?.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || !stackBox.hasSize) return;

    Offset resolveCenter(GlobalKey? key, Offset fallbackFraction) {
      final box = key?.currentContext?.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) {
        final global = box.localToGlobal(box.size.center(Offset.zero));
        return stackBox.globalToLocal(global);
      }
      return Offset(
        stackBox.size.width * fallbackFraction.dx,
        stackBox.size.height * fallbackFraction.dy,
      );
    }

    final start = resolveCenter(fromKey, fallbackStartFraction);
    final end = resolveCenter(toKey, fallbackEndFraction);
    final visualCount = count.clamp(1, 5);
    final flightDuration = duration ??
        Duration(milliseconds: actorLabel != null ? 680 : 540);

    for (int i = 0; i < visualCount; i++) {
      _seq++;
      final spreadX = (i - (visualCount - 1) / 2.0) * 14.0;
      _active.add(_FlyingCardSpec(
        id: _seq,
        start: start,
        end: end + Offset(spreadX, 0),
        cardBackAsset: cardBackAsset,
        accentColor: accentColor,
        delay: Duration(milliseconds: i * 90),
        duration: flightDuration,
        actorLabel: i == 0 ? actorLabel : null,
        isFlipped: isFlipped,
      ));
    }
    notifyListeners();
  }

  void _complete(int id) {
    _active.removeWhere((e) => e.id == id);
    notifyListeners();
  }
}

/// Camada transparente (`IgnorePointer`) que renderiza as cartas voando na tela.
class CardDrawFlightOverlay extends StatelessWidget {
  final CardDrawAnimationController controller;

  const CardDrawFlightOverlay({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (controller._activeFlights.isEmpty) {
            return const SizedBox.shrink();
          }
          return Stack(
            fit: StackFit.expand,
            children: controller._activeFlights
                .map((spec) => _SingleFlyingCard(
                      key: ValueKey(spec.id),
                      spec: spec,
                      onFinished: () => controller._complete(spec.id),
                    ))
                .toList(),
          );
        },
      ),
    );
  }
}

class _SingleFlyingCard extends StatefulWidget {
  final _FlyingCardSpec spec;
  final VoidCallback onFinished;

  const _SingleFlyingCard({
    super.key,
    required this.spec,
    required this.onFinished,
  });

  @override
  State<_SingleFlyingCard> createState() => _SingleFlyingCardState();
}

class _SingleFlyingCardState extends State<_SingleFlyingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: widget.spec.duration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          widget.onFinished();
        }
      });

    if (widget.spec.delay == Duration.zero) {
      _started = true;
      _anim.forward();
    } else {
      Future<void>.delayed(widget.spec.delay, () {
        if (!mounted) return;
        setState(() => _started = true);
        _anim.forward();
      });
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) return const SizedBox.shrink();
    const w = 68.0;
    const h = 102.0;

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_anim.value);
        // Arco suave para cima durante o voo da carta até o destino
        final arcY = -sin(t * pi) * 48.0;
        final pos = Offset.lerp(widget.spec.start, widget.spec.end, t)! +
            Offset(0, arcY);
        final angle = (1.0 - t) * -0.18;
        final scale = 0.88 + sin(t * pi) * 0.24;
        final opacity = t > 0.84 ? ((1.0 - t) / 0.16).clamp(0.0, 1.0) : 1.0;

        return Positioned(
          left: pos.dx - (w + 64) / 2,
          top: pos.dy - (h + 26) / 2,
          width: w + 64,
          child: Opacity(
            opacity: opacity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.spec.actorLabel != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(999),
                      border:
                          Border.all(color: widget.spec.accentColor, width: 1.3),
                      boxShadow: [
                        BoxShadow(
                          color: widget.spec.accentColor.withValues(alpha: 0.45),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Text(
                      widget.spec.actorLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: widget.spec.accentColor,
                      ),
                    ),
                  ),
                Transform.rotate(
                  angle: angle,
                  child: Transform.scale(
                    scale: scale,
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        );
      },
      child: Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: widget.spec.accentColor, width: 2.2),
          boxShadow: [
            BoxShadow(
              color: widget.spec.accentColor.withValues(alpha: 0.5),
              blurRadius: 14,
              spreadRadius: 1,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.5),
          child: widget.spec.cardBackAsset != null
              ? RotatedBox(
                  quarterTurns: widget.spec.isFlipped ? 2 : 0,
                  child: Image.asset(
                    widget.spec.cardBackAsset!,
                    fit: BoxFit.cover,
                    cacheWidth: 260,
                  ),
                )
              : Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF3A121C), Color(0xFF161326)],
                    ),
                  ),
                  child: const Center(
                    child: Icon(Icons.auto_awesome_rounded,
                        color: NoirTheme.badgeGold, size: 22),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Chip discreto na mesa mostrando quem utilizou qual carta e para onde ela foi.
class CardPlayActorPill extends StatelessWidget {
  final String actorName;
  final String actionVerb;
  final String cardName;
  final String? cardAssetPath;
  final bool isFlipped;
  final Color accentColor;
  final VoidCallback? onTap;

  const CardPlayActorPill({
    super.key,
    required this.actorName,
    required this.actionVerb,
    required this.cardName,
    this.cardAssetPath,
    this.isFlipped = false,
    this.accentColor = const Color(0xFF4ADE80),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: NoirTheme.surfaceElevated.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: accentColor.withValues(alpha: 0.72)),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: 0.22),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (cardAssetPath != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: RotatedBox(
                  quarterTurns: isFlipped ? 2 : 0,
                  child: Image.asset(
                    cardAssetPath!,
                    width: 20,
                    height: 28,
                    fit: BoxFit.cover,
                    cacheWidth: 96,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.style_rounded,
                      size: 16,
                      color: accentColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                '$actorName $actionVerb $cardName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Representa uma carta dentro do modal de Zoom arrastável para os lados.
class SwipeableZoomCardItem {
  final String title;
  final String assetPath;
  final String? subtitle;
  final List<({String label, Color color})> tags;
  final Color accentColor;
  final bool isFlipped;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? blockedReason;

  const SwipeableZoomCardItem({
    required this.title,
    required this.assetPath,
    this.subtitle,
    this.tags = const [],
    this.accentColor = NoirTheme.badgeGold,
    this.isFlipped = false,
    this.actionLabel,
    this.onAction,
    this.blockedReason,
  });
}

class _SwipeScrollBehavior extends MaterialScrollBehavior {
  const _SwipeScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}

/// Abre o modal de Zoom em alta definição com troca de cartas arrastando para os lados,
/// botões de navegação, botão de Fechar e botão de Confirmar/Usar a carta exibida.
Future<void> showSwipeableCardZoom(
  BuildContext context, {
  required List<SwipeableZoomCardItem> items,
  int initialIndex = 0,
}) {
  if (items.isEmpty) return Future.value();
  final safeIndex = initialIndex.clamp(0, items.length - 1);
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.90),
    builder: (_) => SwipeableCardZoomDialog(
      items: items,
      initialIndex: safeIndex,
    ),
  );
}

class SwipeableCardZoomDialog extends StatefulWidget {
  final List<SwipeableZoomCardItem> items;
  final int initialIndex;

  const SwipeableCardZoomDialog({
    super.key,
    required this.items,
    this.initialIndex = 0,
  });

  @override
  State<SwipeableCardZoomDialog> createState() =>
      _SwipeableCardZoomDialogState();
}

class _SwipeableCardZoomDialogState extends State<SwipeableCardZoomDialog> {
  late final PageController _pageCtrl;
  late int _currentIndex;
  final TransformationController _transform = TransformationController();
  double _scale = 1.0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.items.length - 1);
    _pageCtrl = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _transform.dispose();
    super.dispose();
  }

  void _resetZoom() {
    _scale = 1.0;
    _transform.value = Matrix4.identity();
  }

  void _setScale(double target) {
    final clamped = target.clamp(1.0, 4.5);
    setState(() {
      _scale = clamped;
      _transform.value = Matrix4.diagonal3Values(clamped, clamped, 1.0);
    });
  }

  void _goToPage(int index) {
    if (index < 0 || index >= widget.items.length) return;
    _resetZoom();
    _pageCtrl.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.items[_currentIndex];
    final hasMultiple = widget.items.length > 1;

    return Dialog(
      backgroundColor: NoirTheme.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: current.accentColor, width: 1.8),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cabeçalho com título, contador de cartas e botão X
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          current.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (hasMultiple)
                          Text(
                            'Carta ${_currentIndex + 1} de ${widget.items.length} • Arraste para os lados',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: current.accentColor,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar zoom',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Área arrastável para os lados com setas laterais e zoom por pinça / toque duplo
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ScrollConfiguration(
                    behavior: const _SwipeScrollBehavior(),
                    child: PageView.builder(
                      controller: _pageCtrl,
                      physics: _scale > 1.05
                          ? const NeverScrollableScrollPhysics()
                          : const PageScrollPhysics(),
                      itemCount: widget.items.length,
                      onPageChanged: (idx) {
                        setState(() {
                          _currentIndex = idx;
                          _resetZoom();
                        });
                      },
                      itemBuilder: (context, idx) {
                        final item = widget.items[idx];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 6),
                          child: GestureDetector(
                            onDoubleTap: () =>
                                _setScale(_scale > 1.2 ? 1.0 : 2.2),
                            child: InteractiveViewer(
                              transformationController:
                                  idx == _currentIndex ? _transform : null,
                              panEnabled: _scale > 1.05,
                              minScale: 1.0,
                              maxScale: 4.5,
                              onInteractionEnd: (_) {
                                if (idx == _currentIndex) {
                                  setState(() {
                                    _scale =
                                        _transform.value.getMaxScaleOnAxis();
                                  });
                                }
                              },
                              child: Center(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: RotatedBox(
                                    quarterTurns: item.isFlipped ? 2 : 0,
                                    child: Image.asset(
                                      item.assetPath,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => Container(
                                        width: 220,
                                        height: 310,
                                        color: NoirTheme.surfaceElevated,
                                        padding: const EdgeInsets.all(16),
                                        child: Center(
                                          child: Text(
                                            item.title,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (hasMultiple && _currentIndex > 0)
                    Positioned(
                      left: 4,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.65),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Carta anterior',
                          icon: const Icon(Icons.chevron_left_rounded,
                              color: Colors.white),
                          onPressed: () => _goToPage(_currentIndex - 1),
                        ),
                      ),
                    ),
                  if (hasMultiple && _currentIndex < widget.items.length - 1)
                    Positioned(
                      right: 4,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.65),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Próxima carta',
                          icon: const Icon(Icons.chevron_right_rounded,
                              color: Colors.white),
                          onPressed: () => _goToPage(_currentIndex + 1),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Tags + descrição da carta atual
            if (current.tags.isNotEmpty ||
                (current.subtitle != null && current.subtitle!.isNotEmpty) ||
                current.blockedReason != null)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 145),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (current.tags.isNotEmpty)
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          runSpacing: 5,
                          children: [
                            for (final t in current.tags)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: t.color.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: t.color.withValues(alpha: 0.65)),
                                ),
                                child: Text(
                                  t.label,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: t.color,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      if (current.subtitle != null &&
                          current.subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          current.subtitle!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12.2,
                            color: NoirTheme.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                      if (current.blockedReason != null) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: NoirTheme.crimson.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color:
                                    NoirTheme.crimson.withValues(alpha: 0.55)),
                          ),
                          child: Text(
                            current.blockedReason!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: NoirTheme.crimsonGlow,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

            // Rodapé com botões claros: Fechar e Confirmar/Utilizar Jogada
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Fechar'),
                    ),
                  ),
                  if (current.actionLabel != null &&
                      current.onAction != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: current.accentColor,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        onPressed: () {
                          final cb = current.onAction!;
                          Navigator.of(context).pop();
                          cb();
                        },
                        icon: const Icon(Icons.check_circle_outline_rounded,
                            size: 18),
                        label: Text(
                          current.actionLabel!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
