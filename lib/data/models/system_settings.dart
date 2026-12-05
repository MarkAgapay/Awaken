/// Configurable audio and visual presentation preferences.
class SystemSettings {
  const SystemSettings({
    this.soundEffectsEnabled = true,
    this.visualEffectsEnabled = true,
    this.reducedMotion = false,
  });

  final bool soundEffectsEnabled;
  final bool visualEffectsEnabled;
  final bool reducedMotion;

  SystemSettings copyWith({
    bool? soundEffectsEnabled,
    bool? visualEffectsEnabled,
    bool? reducedMotion,
  }) {
    return SystemSettings(
      soundEffectsEnabled: soundEffectsEnabled ?? this.soundEffectsEnabled,
      visualEffectsEnabled: visualEffectsEnabled ?? this.visualEffectsEnabled,
      reducedMotion: reducedMotion ?? this.reducedMotion,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'soundEffectsEnabled': soundEffectsEnabled,
      'visualEffectsEnabled': visualEffectsEnabled,
      'reducedMotion': reducedMotion,
    };
  }

  factory SystemSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SystemSettings();
    return SystemSettings(
      soundEffectsEnabled: json['soundEffectsEnabled'] as bool? ?? true,
      visualEffectsEnabled: json['visualEffectsEnabled'] as bool? ?? true,
      reducedMotion: json['reducedMotion'] as bool? ?? false,
    );
  }
}
