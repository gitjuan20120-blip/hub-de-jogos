import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/game_atmosphere.dart';

/// Controlador leve e seguro (sem vazamento de Timer em testes) para manter
/// cartas visíveis na mesa por alguns segundos antes de desaparecerem/limparem
/// ao fim de uma vaza, jogada, rodada ou janela de resposta.
class CardClearHoldController<T> extends ChangeNotifier {
  static const Duration defaultDuration = Duration(milliseconds: 2300);

  T? _heldValue;
  String? _caption;
  Duration _duration = defaultDuration;
  int _holdSeq = 0;
  Timer? _timer;
  bool _disposed = false;

  T? get heldValue => _heldValue;
  String? get caption => _caption;
  Duration get duration => _duration;
  int get holdSeq => _holdSeq;
  bool get isHolding => _heldValue != null;

  /// Mantém [value] visível na mesa durante [duration] (padrão 2,3 s).
  /// Opcionalmente chama [onExpire] exatamente quando o delay termina (ex.: para
  /// animar as cartas voando da mesa até o vencedor no Fishing).
  void hold(
    T value, {
    required String caption,
    Duration? duration,
    VoidCallback? onExpire,
  }) {
    if (_disposed) return;
    _timer?.cancel();
    _heldValue = value;
    _caption = caption;
    _duration = duration ?? defaultDuration;
    _holdSeq++;
    notifyListeners();
    _timer = Timer(_duration, () {
      if (_disposed) return;
      _heldValue = null;
      _caption = null;
      notifyListeners();
      onExpire?.call();
    });
  }

  /// Libera imediatamente a visualização retida (ex.: se o jogador tocar para continuar).
  void clearNow() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = null;
    if (_heldValue != null || _caption != null) {
      _heldValue = null;
      _caption = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}

/// Faixa discreta e flutuante exibida sobre a mesa durante o delay de visualização
/// antes de as cartas sumirem, com barra de progresso suave e botão rápido para avançar.
class CardClearHoldPill extends StatelessWidget {
  final GameVisualIdentity identity;
  final String caption;
  final Duration duration;
  final int holdSeq;
  final Color? accentColor;
  final VoidCallback? onDismiss;

  const CardClearHoldPill({
    super.key,
    required this.identity,
    required this.caption,
    required this.duration,
    required this.holdSeq,
    this.accentColor,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? identity.accent;
    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      padding: const EdgeInsets.fromLTRB(12, 7, 8, 6),
      decoration: BoxDecoration(
        color: identity.surfaceElevated.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.85), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.48),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.visibility_rounded, size: 15, color: accent),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: identity.textPrimary,
                  ),
                ),
              ),
              if (onDismiss != null) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: onDismiss,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      Icons.fast_forward_rounded,
                      size: 16,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              key: ValueKey(holdSeq),
              tween: Tween(begin: 1.0, end: 0.0),
              duration: duration,
              builder: (_, value, __) => LinearProgressIndicator(
                value: value,
                minHeight: 2.5,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
