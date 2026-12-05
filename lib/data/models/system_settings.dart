/// Configurable audio, visual, and local System notification preferences.
class SystemSettings {
  const SystemSettings({
    this.soundEffectsEnabled = true,
    this.visualEffectsEnabled = true,
    this.reducedMotion = false,
    this.dailyReminderEnabled = false,
    this.dailyReminderHour = 20,
    this.dailyReminderMinute = 0,
  });

  final bool soundEffectsEnabled;
  final bool visualEffectsEnabled;
  final bool reducedMotion;
  final bool dailyReminderEnabled;
  final int dailyReminderHour;
  final int dailyReminderMinute;

  String get formattedDailyReminderTime {
    final period = dailyReminderHour >= 12 ? 'PM' : 'AM';
    final displayH = dailyReminderHour % 12 == 0 ? 12 : dailyReminderHour % 12;
    final m = dailyReminderMinute.toString().padLeft(2, '0');
    return '$displayH:$m $period';
  }

  SystemSettings copyWith({
    bool? soundEffectsEnabled,
    bool? visualEffectsEnabled,
    bool? reducedMotion,
    bool? dailyReminderEnabled,
    int? dailyReminderHour,
    int? dailyReminderMinute,
  }) {
    return SystemSettings(
      soundEffectsEnabled: soundEffectsEnabled ?? this.soundEffectsEnabled,
      visualEffectsEnabled: visualEffectsEnabled ?? this.visualEffectsEnabled,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      dailyReminderHour: dailyReminderHour ?? this.dailyReminderHour,
      dailyReminderMinute: dailyReminderMinute ?? this.dailyReminderMinute,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'soundEffectsEnabled': soundEffectsEnabled,
      'visualEffectsEnabled': visualEffectsEnabled,
      'reducedMotion': reducedMotion,
      'dailyReminderEnabled': dailyReminderEnabled,
      'dailyReminderHour': dailyReminderHour,
      'dailyReminderMinute': dailyReminderMinute,
    };
  }

  factory SystemSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SystemSettings();
    return SystemSettings(
      soundEffectsEnabled: json['soundEffectsEnabled'] as bool? ?? true,
      visualEffectsEnabled: json['visualEffectsEnabled'] as bool? ?? true,
      reducedMotion: json['reducedMotion'] as bool? ?? false,
      dailyReminderEnabled: json['dailyReminderEnabled'] as bool? ?? false,
      dailyReminderHour: (json['dailyReminderHour'] as num?)?.toInt() ?? 20,
      dailyReminderMinute: (json['dailyReminderMinute'] as num?)?.toInt() ?? 0,
    );
  }
}
