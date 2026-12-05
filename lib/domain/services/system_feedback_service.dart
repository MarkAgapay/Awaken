import 'package:flutter/services.dart';

import '../../data/models/system_settings.dart';

/// Centralized tactile and audio feedback service respecting user settings.
///
/// Uses built-in platform feedback now so the app runs offline with zero audio
/// asset failures, while providing a single hook for custom SFX in future phases.
class SystemFeedbackService {
  const SystemFeedbackService();

  Future<void> onObjectiveRegistered(SystemSettings settings) async {
    await HapticFeedback.selectionClick();
    if (settings.soundEffectsEnabled) {
      await SystemSound.play(SystemSoundType.click);
    }
  }

  Future<void> onObjectiveCompleted(SystemSettings settings) async {
    await HapticFeedback.mediumImpact();
    if (settings.soundEffectsEnabled) {
      await SystemSound.play(SystemSoundType.click);
    }
  }

  Future<void> onLevelUp(SystemSettings settings) async {
    await HapticFeedback.heavyImpact();
    if (settings.soundEffectsEnabled) {
      await SystemSound.play(SystemSoundType.alert);
    }
  }
}
