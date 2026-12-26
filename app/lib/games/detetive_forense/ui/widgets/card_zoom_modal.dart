import 'package:flutter/material.dart';

import '../../models/card_models.dart';
import '../../../../core/theme/noir_theme.dart';
import 'game_card_widget.dart';

/// Visualizador fullscreen com Zoom interativo (pinch-to-zoom, duplo toque e controles +/-)
/// para qualquer carta de jogador ou carta de pista do Cientista Forense.
class CardZoomModal extends StatefulWidget {
  final String title;
  final String? subtitle;
  final String? assetPath;
  final int quarterTurns;
  final ScientistTile? scientistTile;
  final int? selectedOptionIndex;

  const CardZoomModal({
    super.key,
    required this.title,
    this.subtitle,
    this.assetPath,
    this.quarterTurns = 0,
    this.scientistTile,
    this.selectedOptionIndex,
  });

  static Future<void> showEvidence(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String assetPath,
    int quarterTurns = 0,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (_) => CardZoomModal(
        title: title,
        subtitle: subtitle,
        assetPath: assetPath,
        quarterTurns: quarterTurns,
      ),
    );
  }

  static Future<void> showScientistTile(
    BuildContext context, {
    required ScientistTile tile,
    int? selectedOptionIndex,
  }) {
    final optText = (selectedOptionIndex != null &&
            selectedOptionIndex >= 0 &&
            selectedOptionIndex < tile.options.length)
        ? 'Marcado com a bala: ${tile.options[selectedOptionIndex]}'
        : tile.eventDescription ?? 'Peça do Cientista Forense';
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (_) => CardZoomModal(
        title: tile.title,
        subtitle: optText,
        scientistTile: tile,
        selectedOptionIndex: selectedOptionIndex,
      ),
    );
  }

  @override
  State<CardZoomModal> createState() => _CardZoomModalState();
}

class _CardZoomModalState extends State<CardZoomModal> {
  final TransformationController _transform = TransformationController();
  double _currentScale = 1.0;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _setScale(double target) {
    final clamped = target.clamp(1.0, 5.0);
    setState(() {
      _currentScale = clamped;
      _transform.value = Matrix4.diagonal3Values(clamped, clamped, 1.0);
    });
  }

  void _toggleDoubleTapZoom() {
    if (_currentScale > 1.2) {
      _setScale(1.0);
    } else {
      _setScale(2.4);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black.withValues(alpha: 0.92),
      child: SafeArea(
        child: Column(
          children: [
            // Barra superior com título + botão fechar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: NoirTheme.textPrimary,
                          ),
                        ),
                        if (widget.subtitle != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              widget.subtitle!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: NoirTheme.badgeGold,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'Fechar zoom',
                  ),
                ],
              ),
            ),

            // Área interativa com Pinch-to-Zoom e arrasto
            Expanded(
              child: GestureDetector(
                onDoubleTap: _toggleDoubleTapZoom,
                child: InteractiveViewer(
                  transformationController: _transform,
                  minScale: 1.0,
                  maxScale: 5.0,
                  panEnabled: true,
                  scaleEnabled: true,
                  onInteractionEnd: (_) {
                    setState(() {
                      _currentScale = _transform.value.getMaxScaleOnAxis();
                    });
                  },
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: widget.scientistTile != null
                          ? ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 560),
                              child: ScientistTileWidget(
                                tile: widget.scientistTile!,
                                selectedOptionIndex: widget.selectedOptionIndex,
                                isHighlighted: widget.selectedOptionIndex != null,
                              ),
                            )
                          : ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxHeight: 560,
                                maxWidth: 420,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: OrientedCardImage(
                                  assetPath: widget.assetPath!,
                                  quarterTurns: widget.quarterTurns,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),

            // Controles táteis de Zoom (-, %, +, Reset)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _setScale(_currentScale - 0.5),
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
                      '${(_currentScale * 100).round()}%',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: NoirTheme.badgeGold,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _setScale(_currentScale + 0.5),
                    icon: const Icon(Icons.zoom_in, size: 18),
                    label: const Text('Ampliar'),
                  ),
                  TextButton.icon(
                    onPressed: () => _setScale(1.0),
                    icon: const Icon(Icons.restart_alt, size: 18),
                    label: const Text('100%'),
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
