import 'package:flutter/material.dart';

import '../../../../core/voice/voice_widgets.dart';
import '../../network/game_session_controller.dart';

export '../../../../core/voice/voice_widgets.dart' show AnimatedMicIcon;

class VoiceBar extends StatelessWidget {
  final GameSessionController controller;

  const VoiceBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return SharedVoiceBar(session: controller);
  }
}

class DiscordVoiceOverlay extends StatelessWidget {
  final GameSessionController controller;

  const DiscordVoiceOverlay({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return SharedDiscordVoiceOverlay(session: controller);
  }
}
