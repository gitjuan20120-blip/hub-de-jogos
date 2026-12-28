import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../models/common_network_models.dart';
import '../theme/noir_theme.dart';
import 'voice_chat_service.dart';

/// Interface comum para que qualquer jogo do Hub reutilize a barra de voz e a sobreposição estilo Discord.
abstract class VoiceSessionView implements Listenable {
  VoiceChatService get voice;
  NetworkConnectionType get activeConnectionType;
  bool get isP2pOnline;
  List<SpeakingParticipant> get activeSpeakers;
  void toggleVoiceMute();
}

/// Ícone de microfone com animação de preenchimento vertical baseada na altura da voz.
class AnimatedMicIcon extends StatelessWidget {
  final bool isMuted;
  final double audioLevel;
  final double size;

  const AnimatedMicIcon({
    super.key,
    required this.isMuted,
    required this.audioLevel,
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    if (isMuted) {
      return Icon(
        Icons.mic_off_rounded,
        color: NoirTheme.crimsonGlow,
        size: size,
      );
    }

    final level = audioLevel.clamp(0.0, 1.0);
    final isSpeaking = level >= VoiceChatService.speakingThreshold;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: level),
      duration: const Duration(milliseconds: 85),
      curve: Curves.easeOut,
      builder: (context, animatedLevel, _) {
        final fillFraction = animatedLevel.clamp(0.0, 1.0);
        return SizedBox(
          width: size + 6,
          height: size + 6,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isSpeaking)
                Container(
                  width: size + 4 + (fillFraction * 4),
                  height: size + 4 + (fillFraction * 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF23A55A)
                        .withValues(alpha: 0.16 + fillFraction * 0.25),
                  ),
                ),
              Icon(
                Icons.mic_none_rounded,
                size: size,
                color: Colors.white70,
              ),
              ClipRect(
                clipper: _BottomUpFillClipper(fillFraction),
                child: Icon(
                  Icons.mic_rounded,
                  size: size,
                  color: const Color(0xFF23A55A),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BottomUpFillClipper extends CustomClipper<Rect> {
  final double fraction;

  _BottomUpFillClipper(this.fraction);

  @override
  Rect getClip(Size size) {
    final top = size.height * (1.0 - fraction.clamp(0.0, 1.0));
    return Rect.fromLTRB(0, top, size.width, size.height);
  }

  @override
  bool shouldReclip(covariant _BottomUpFillClipper oldClipper) =>
      (oldClipper.fraction - fraction).abs() > 0.005;
}

/// Barra de voz compartilhada por todos os jogos do Hub.
class SharedVoiceBar extends StatelessWidget {
  final VoiceSessionView session;

  const SharedVoiceBar({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    final voice = session.voice;
    final isMuted = voice.isMuted;
    final level = voice.localAudioLevel;
    final isSpeaking = voice.isLocalSpeaking;

    final Color borderColor;
    final Color labelColor;
    final String labelText;

    if (isMuted) {
      borderColor = NoirTheme.crimsonGlow;
      labelColor = NoirTheme.crimsonGlow;
      labelText = 'MUTADO';
    } else if (isSpeaking) {
      borderColor = const Color(0xFF23A55A);
      labelColor = const Color(0xFF4ADE80);
      labelText = 'FALANDO';
    } else if (voice.status == VoiceStatus.active) {
      borderColor = NoirTheme.locationGreen.withValues(alpha: 0.8);
      labelColor = NoirTheme.locationGreen;
      labelText = 'VOZ ATIVA';
    } else {
      borderColor = NoirTheme.badgeGold;
      labelColor = NoirTheme.badgeGold;
      labelText = 'ESCUTA';
    }

    final themeSurface = Theme.of(context).colorScheme.surface;
    final themeBorder = Theme.of(context).dividerTheme.color ?? NoirTheme.border;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: themeSurface.withValues(alpha: 0.88),
        border: Border(
          bottom: BorderSide(color: themeBorder, width: 1),
        ),
      ),
      child: Row(
        children: [
          Tooltip(
            message: isMuted ? 'Desmutar microfone' : 'Mutar microfone',
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: session.toggleVoiceMute,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: borderColor.withValues(alpha: isSpeaking ? 0.24 : 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: borderColor,
                    width: isSpeaking ? 1.8 : 1.3,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedMicIcon(
                      isMuted: isMuted,
                      audioLevel: level,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      labelText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: labelColor,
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
                      session.isP2pOnline ? Icons.hub_rounded : Icons.wifi,
                      size: 13,
                      color: session.isP2pOnline
                          ? const Color(0xFF26C6DA)
                          : NoirTheme.weaponCyan,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        session.isP2pOnline
                            ? 'Chat de Voz Online P2P • ${voice.connectedPeersCount} conectados'
                            : 'Chat de Voz Wi-Fi • ${voice.connectedPeersCount} conectados',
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
                    isSpeaking
                        ? 'Transmitindo sua voz...'
                        : voice.statusMessage!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isSpeaking
                          ? const Color(0xFF4ADE80)
                          : NoirTheme.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (!kIsWeb)
            Tooltip(
              message: voice.speakerphoneOn
                  ? 'Viva-voz ativo (toque para trocar)'
                  : 'Fone/Auricular ativo (toque para viva-voz)',
              child: IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  voice.speakerphoneOn
                      ? Icons.volume_up_rounded
                      : Icons.hearing_rounded,
                  size: 19,
                  color: voice.speakerphoneOn
                      ? NoirTheme.locationGreen
                      : NoirTheme.textSecondary,
                ),
                onPressed: voice.toggleSpeakerphone,
              ),
            ),
          // Renderers ocultos APENAS para áudio remoto (garante reprodução Web e nativo sem retorno local).
          if (voice.remoteRenderers.isNotEmpty)
            SizedBox(
              width: 0,
              height: 0,
              child: Stack(
                children: voice.remoteRenderers
                    .map(
                      (r) => SizedBox(
                        width: 1,
                        height: 1,
                        child: RTCVideoView(r),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sobreposição discreta na lateral (estilo Discord Overlay em jogos).
class SharedDiscordVoiceOverlay extends StatelessWidget {
  final VoiceSessionView session;

  const SharedDiscordVoiceOverlay({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final speakers = session.activeSpeakers;
        if (speakers.isEmpty) return const SizedBox.shrink();

        return IgnorePointer(
          child: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 8, top: 8, bottom: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: speakers.take(6).map((s) {
                  final initials = s.name.trim().isEmpty
                      ? '?'
                      : s.name.trim()[0].toUpperCase();
                  final ringGlow = (0.45 + s.level * 0.55).clamp(0.45, 1.0);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      padding: const EdgeInsets.fromLTRB(5, 4, 10, 4),
                      decoration: BoxDecoration(
                        color: const Color(0xCC0D1017),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(0xFF23A55A)
                              .withValues(alpha: ringGlow),
                          width: 1.3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.45),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF1F2737),
                              border: Border.all(
                                color: const Color(0xFF23A55A),
                                width: 1.8,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF23A55A)
                                      .withValues(alpha: 0.45 * s.level),
                                  blurRadius: 6,
                                  spreadRadius: 0.6,
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              initials,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 112),
                            child: Text(
                              s.isSelf ? '${s.name} (Você)' : s.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _MiniEqualizerBars(level: s.level),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MiniEqualizerBars extends StatelessWidget {
  final double level;

  const _MiniEqualizerBars({required this.level});

  @override
  Widget build(BuildContext context) {
    final l = level.clamp(0.1, 1.0);
    final h1 = (4.0 + l * 8.0).clamp(3.0, 12.0);
    final h2 = (5.0 + l * 10.0).clamp(4.0, 14.0);
    final h3 = (3.5 + l * 7.0).clamp(3.0, 11.0);

    return SizedBox(
      height: 14,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _bar(h1),
          const SizedBox(width: 1.5),
          _bar(h2),
          const SizedBox(width: 1.5),
          _bar(h3),
        ],
      ),
    );
  }

  Widget _bar(double height) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 80),
      width: 2.4,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF4ADE80),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
