import 'achievement.dart';
import 'activity.dart';
import 'activity_completion.dart';
import 'character_attribute.dart';
import 'character_profile.dart';
import 'equipment_slot.dart';
import 'system_settings.dart';

/// Complete persisted state envelope with versioning and cloud-sync metadata.
class AppSnapshot {
  const AppSnapshot({
    required this.schemaVersion,
    required this.lastModifiedAt,
    this.lastSyncedAt,
    required this.character,
    required this.attributes,
    required this.activities,
    required this.completions,
    required this.achievements,
    required this.equipmentSlots,
    required this.settings,
  });

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final DateTime lastModifiedAt;
  final DateTime? lastSyncedAt;
  final CharacterProfile character;
  final List<CharacterAttribute> attributes;
  final List<Activity> activities;
  final List<ActivityCompletion> completions;
  final List<Achievement> achievements;
  final List<EquipmentSlot> equipmentSlots;
  final SystemSettings settings;

  factory AppSnapshot.initial({DateTime? now}) {
    final timestamp = now ?? DateTime.now();
    return AppSnapshot(
      schemaVersion: currentSchemaVersion,
      lastModifiedAt: timestamp,
      lastSyncedAt: null,
      character: CharacterProfile.initial(now: timestamp),
      attributes: CharacterAttribute.defaults(now: timestamp),
      activities: const [],
      completions: const [],
      achievements: Achievement.defaults(),
      equipmentSlots: EquipmentSlot.defaults(),
      settings: const SystemSettings(),
    );
  }

  AppSnapshot copyWith({
    DateTime? lastModifiedAt,
    DateTime? lastSyncedAt,
    CharacterProfile? character,
    List<CharacterAttribute>? attributes,
    List<Activity>? activities,
    List<ActivityCompletion>? completions,
    List<Achievement>? achievements,
    List<EquipmentSlot>? equipmentSlots,
    SystemSettings? settings,
  }) {
    return AppSnapshot(
      schemaVersion: schemaVersion,
      lastModifiedAt: lastModifiedAt ?? this.lastModifiedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      character: character ?? this.character,
      attributes: attributes ?? this.attributes,
      activities: activities ?? this.activities,
      completions: completions ?? this.completions,
      achievements: achievements ?? this.achievements,
      equipmentSlots: equipmentSlots ?? this.equipmentSlots,
      settings: settings ?? this.settings,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'lastModifiedAt': lastModifiedAt.toIso8601String(),
      'lastSyncedAt': lastSyncedAt?.toIso8601String(),
      'character': character.toJson(),
      'attributes': attributes.map((e) => e.toJson()).toList(),
      'activities': activities.map((e) => e.toJson()).toList(),
      'completions': completions.map((e) => e.toJson()).toList(),
      'achievements': achievements.map((e) => e.toJson()).toList(),
      'equipmentSlots': equipmentSlots.map((e) => e.toJson()).toList(),
      'settings': settings.toJson(),
    };
  }

  factory AppSnapshot.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final rawAttributes = (json['attributes'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(CharacterAttribute.fromJson)
            .toList() ??
        CharacterAttribute.defaults(now: now);

    final rawActivities = (json['activities'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(Activity.fromJson)
            .toList() ??
        <Activity>[];

    final rawCompletions = (json['completions'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(ActivityCompletion.fromJson)
            .toList() ??
        <ActivityCompletion>[];

    final rawAchievements = (json['achievements'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(Achievement.fromJson)
            .toList() ??
        Achievement.defaults();

    final rawEquipment = (json['equipmentSlots'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(EquipmentSlot.fromJson)
            .toList() ??
        EquipmentSlot.defaults();

    return AppSnapshot(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? currentSchemaVersion,
      lastModifiedAt:
          DateTime.tryParse(json['lastModifiedAt'] as String? ?? '') ?? now,
      lastSyncedAt: json['lastSyncedAt'] != null
          ? DateTime.tryParse(json['lastSyncedAt'] as String)
          : null,
      character: json['character'] is Map<String, dynamic>
          ? CharacterProfile.fromJson(json['character'] as Map<String, dynamic>)
          : CharacterProfile.initial(now: now),
      attributes: rawAttributes.isEmpty
          ? CharacterAttribute.defaults(now: now)
          : rawAttributes,
      activities: rawActivities,
      completions: rawCompletions,
      achievements: rawAchievements.isEmpty
          ? Achievement.defaults()
          : rawAchievements,
      equipmentSlots: rawEquipment.isEmpty
          ? EquipmentSlot.defaults()
          : rawEquipment,
      settings: SystemSettings.fromJson(json['settings'] as Map<String, dynamic>?),
    );
  }
}
