import 'package:flutter/material.dart';

import '../../models/game_models.dart';
import '../../network/game_session_controller.dart';
import '../../voice/voice_chat_service.dart';
import '../theme/noir_theme.dart';

/// Barra persistente de Chat de Voz integrado (Wi-Fi/LAN) com botão de Mutar/Desmutar Microfone.
class VoiceBar extends StatelessWidget {
  final GameSessionController controller;

  const VoiceBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final voice = controller.voice;
    final state = controller.state;
    final isMuted = voice.isMuted;

    final Color statusColor;
    final IconData micIcon;
    if (isMuted) {
      statusColor = NoirTheme.crimsonGlow;
      micIcon = Icons.mic_off_rounded;
    } else if (voice.status == VoiceStatus.active) {
      statusColor = NoirTheme.locationGreen;
      micIcon = Icons.mic_rounded;
    } else {
      statusColor = NoirTheme.badgeGold;
      micIcon = Icons.headset_mic_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: NoirTheme.surface,
        border: const Border(
          bottom: BorderSide(color: NoirTheme.border, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Botão principal: Mutar / Desmutar Microfone
          Tooltip(
            message: isMuted ? 'Desmutar microfone' : 'Mutar microfone',
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: controller.toggleVoiceMute,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: statusColor, width: 1.4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(micIcon, color: statusColor, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      isMuted ? 'MUTADO' : 'VOZ ATIVA',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      state?.connectionType == NetworkConnectionType.wifi
                          ? Icons.wifi
                          : (state?.connectionType == NetworkConnectionType.lan
                              ? Icons.lan
                              : Icons.devices),
                      size: 13,
                      color: NoirTheme.weaponCyan,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Chat de Voz ${state?.connectionType.label ?? "Wi-Fi"} • ${voice.connectedPeersCount} pares',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: NoirTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (voice.statusMessage != null)
                  Text(
                    voice.statusMessage!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: NoirTheme.textSecondary,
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
