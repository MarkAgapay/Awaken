import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import '../../data/models/system_settings.dart';

/// Named Awaken "System" UI sound cues bundled in `assets/sfx/`.
enum SystemSfx {
  uiRegister('sfx/ui_register.wav', 0.80),
  xpGain('sfx/xp_gain.wav', 0.88),
  levelUp('sfx/level_up.wav', 0.96),
  challengeAccept('sfx/challenge_accept.wav', 0.90),
  challengeClear('sfx/challenge_clear.wav', 0.94),
  penaltyAlert('sfx/penalty_alert.wav', 0.86);

  const SystemSfx(this.assetSubPath, this.defaultVolume);

  /// Relative path under `assets/` expected by [AssetSource].
  final String assetSubPath;
  final double defaultVolume;

  String get fullAssetPath => 'assets/$assetSubPath';
}

/// Centralized tactile and custom audio feedback service respecting user settings.
///
/// Plays non-intrusive dark holographic "System" chimes bundled offline in
/// `assets/sfx/` without interrupting background music (e.g. Spotify at the gym),
/// and gracefully falls back to silence if audio platform channels are unavailable
/// (such as in headless widget/unit tests).
class SystemFeedbackService {
  const SystemFeedbackService();

  Future<void> onObjectiveRegistered(SystemSettings settings) async {
    unawaited(_safeHaptic(HapticFeedback.selectionClick));
    if (settings.soundEffectsEnabled) {
      unawaited(_SystemSfxEngine.play(SystemSfx.uiRegister));
    }
  }

  Future<void> onObjectiveCompleted(SystemSettings settings) async {
    unawaited(_safeHaptic(HapticFeedback.mediumImpact));
    if (settings.soundEffectsEnabled) {
      unawaited(_SystemSfxEngine.play(SystemSfx.xpGain));
    }
  }

  Future<void> onLevelUp(SystemSettings settings) async {
    unawaited(_safeHaptic(HapticFeedback.heavyImpact));
    if (settings.soundEffectsEnabled) {
      unawaited(_SystemSfxEngine.play(SystemSfx.levelUp));
    }
  }

  Future<void> onChallengeAccepted(SystemSettings settings) async {
    unawaited(_safeHaptic(HapticFeedback.mediumImpact));
    if (settings.soundEffectsEnabled) {
      unawaited(_SystemSfxEngine.play(SystemSfx.challengeAccept));
    }
  }

  Future<void> onChallengeCleared(SystemSettings settings) async {
    unawaited(_safeHaptic(HapticFeedback.heavyImpact));
    if (settings.soundEffectsEnabled) {
      unawaited(_SystemSfxEngine.play(SystemSfx.challengeClear));
    }
  }

  Future<void> onPenaltyLogged(SystemSettings settings) async {
    unawaited(_safeHaptic(HapticFeedback.heavyImpact));
    if (settings.soundEffectsEnabled) {
      unawaited(_SystemSfxEngine.play(SystemSfx.penaltyAlert));
    }
  }

  static Future<void> _safeHaptic(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Safe no-op in headless/unsupported environments.
    }
  }
}

/// Lazy, round-robin 3-player SFX pool so rapid habit taps can overlap smoothly
/// without cutting off tails or taking audio focus away from music apps.
class _SystemSfxEngine {
  static const int _poolSize = 3;
  static List<AudioPlayer>? _pool;
  static Future<List<AudioPlayer>?>? _initFuture;
  static int _cursor = 0;
  static bool _audioDisabledByPlatform = false;

  static Future<void> play(SystemSfx sfx) async {
    if (_audioDisabledByPlatform) return;
    try {
      final pool = await _ensurePool();
      if (pool == null) return;
      final player = pool[_cursor];
      _cursor = (_cursor + 1) % pool.length;
      await player.stop();
      await player.play(
        AssetSource(sfx.assetSubPath),
        volume: sfx.defaultVolume,
      );
    } on MissingPluginException {
      _audioDisabledByPlatform = true;
    } catch (_) {
      // Never block progression UX if a device audio session rejects playback.
    }
  }

  static Future<List<AudioPlayer>?> _ensurePool() {
    if (_pool != null) return Future.value(_pool);
    return _initFuture ??= _createPool();
  }

  static Future<List<AudioPlayer>?> _createPool() async {
    try {
      // Use AndroidUsageType.game so Android routes SFX to STREAM_MUSIC
      // (controlled by the Media volume buttons and audible even on Vibrate)
      // instead of STREAM_SYSTEM, while keeping audioFocus = none so Spotify
      // or other background music is never paused.
      final context = AudioContext(
        android: const AudioContextAndroid(
          isSpeakerphoneOn: false,
          stayAwake: false,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.ambient,
        ),
      );
      await AudioPlayer.global.setAudioContext(context);

      final players = <AudioPlayer>[];
      for (var i = 0; i < _poolSize; i++) {
        final player = AudioPlayer(playerId: 'awaken_sfx_$i');
        await player.setAudioContext(context);
        await player.setReleaseMode(ReleaseMode.stop);
        players.add(player);
      }
      _pool = players;
      return players;
    } on MissingPluginException {
      _audioDisabledByPlatform = true;
      _initFuture = null;
      return null;
    } catch (_) {
      _initFuture = null;
      return null;
    }
  }
}
