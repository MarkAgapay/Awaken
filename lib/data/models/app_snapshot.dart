import 'achievement.dart';
import 'activity.dart';
import 'activity_completion.dart';
import 'character_attribute.dart';
import 'character_profile.dart';
import 'cosmetic_item.dart';
import 'equipment_slot.dart';
import 'grand_quest.dart';
import 'system_settings.dart';

/// Complete persisted state envelope with schema versioning and cloud-sync metadata.
///
/// Backward compatible with Schema v1 snapshots: missing Phase 2 collections
/// automatically merge defaults without losing any existing XP or records.
class AppSnapshot {
  const AppSnapshot({
    required this.schemaVersion,
    required this.lastModifiedAt,
    this.lastSyncedAt,
    required this.character,
    required this.attributes,
    required this.activities,
    required this.completions,
    required this.grandQuests,
    required this.achievements,
    required this.equipmentSlots,
    required this.cosmetics,
    required this.discoveredRegionIds,
    required this.settings,
  });

  static const int currentSchemaVersion = 2;

  final int schemaVersion;
  final DateTime lastModifiedAt;
  final DateTime? lastSyncedAt;
  final CharacterProfile character;
  final List<CharacterAttribute> attributes;
  final List<Activity> activities;
  final List<ActivityCompletion> completions;
  final List<GrandQuest> grandQuests;
  final List<Achievement> achievements;
  final List<EquipmentSlot> equipmentSlots;
  final List<CosmeticItem> cosmetics;
  final List<String> discoveredRegionIds;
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
      grandQuests: const [],
      achievements: Achievement.defaults(),
      equipmentSlots: EquipmentSlot.defaults(),
      cosmetics: CosmeticItem.catalog(initialUnlockTime: timestamp),
      discoveredRegionIds: const ['region_sanctuary'],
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
    List<GrandQuest>? grandQuests,
    List<Achievement>? achievements,
    List<EquipmentSlot>? equipmentSlots,
    List<CosmeticItem>? cosmetics,
    List<String>? discoveredRegionIds,
    SystemSettings? settings,
  }) {
    return AppSnapshot(
      schemaVersion: currentSchemaVersion,
      lastModifiedAt: lastModifiedAt ?? this.lastModifiedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      character: character ?? this.character,
      attributes: attributes ?? this.attributes,
      activities: activities ?? this.activities,
      completions: completions ?? this.completions,
      grandQuests: grandQuests ?? this.grandQuests,
      achievements: achievements ?? this.achievements,
      equipmentSlots: equipmentSlots ?? this.equipmentSlots,
      cosmetics: cosmetics ?? this.cosmetics,
      discoveredRegionIds: discoveredRegionIds ?? this.discoveredRegionIds,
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
      'grandQuests': grandQuests.map((e) => e.toJson()).toList(),
      'achievements': achievements.map((e) => e.toJson()).toList(),
      'equipmentSlots': equipmentSlots.map((e) => e.toJson()).toList(),
      'cosmetics': cosmetics.map((e) => e.toJson()).toList(),
      'discoveredRegionIds': discoveredRegionIds,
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

    final rawGrandQuests = (json['grandQuests'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(GrandQuest.fromJson)
            .toList() ??
        <GrandQuest>[];

    // Merge saved achievements with any newly introduced achievements
    final savedAchievements = (json['achievements'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(Achievement.fromJson)
            .toList() ??
        <Achievement>[];
    final mergedAchievements = _mergeAchievements(savedAchievements);

    final rawEquipment = (json['equipmentSlots'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(EquipmentSlot.fromJson)
            .toList() ??
        EquipmentSlot.defaults();

    // Normalize starter aura label from v1 ("Azure Spark (Default)" -> "Azure Spark")
    final normalizedEquipment = rawEquipment.map((slot) {
      if (slot.type == EquipmentSlotType.aura &&
          slot.equippedItemName == 'Azure Spark (Default)') {
        return slot.copyWith(equippedItemName: 'Azure Spark');
      }
      return slot;
    }).toList();

    // Merge saved cosmetics with catalog
    final savedCosmetics = (json['cosmetics'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(CosmeticItem.fromJson)
            .toList() ??
        <CosmeticItem>[];
    final mergedCosmetics = _mergeCosmetics(savedCosmetics, now);

    final rawRegions = (json['discoveredRegionIds'] as List<dynamic>?)
            ?.whereType<String>()
            .toList() ??
        const <String>['region_sanctuary'];
    final discoveredRegions =
        rawRegions.isEmpty ? const ['region_sanctuary'] : rawRegions;

    return AppSnapshot(
      schemaVersion: currentSchemaVersion,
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
      grandQuests: rawGrandQuests,
      achievements: mergedAchievements,
      equipmentSlots: normalizedEquipment.isEmpty
          ? EquipmentSlot.defaults()
          : normalizedEquipment,
      cosmetics: mergedCosmetics,
      discoveredRegionIds: discoveredRegions,
      settings:
          SystemSettings.fromJson(json['settings'] as Map<String, dynamic>?),
    );
  }

  static List<Achievement> _mergeAchievements(List<Achievement> saved) {
    final savedMap = {for (final a in saved) a.id: a};
    return Achievement.defaults().map((def) {
      final existing = savedMap[def.id];
      return existing != null ? def.copyWith(unlockedAt: existing.unlockedAt) : def;
    }).toList();
  }

  static List<CosmeticItem> _mergeCosmetics(
    List<CosmeticItem> saved,
    DateTime now,
  ) {
    final savedMap = {for (final c in saved) c.id: c};
    return CosmeticItem.catalog(initialUnlockTime: now).map((def) {
      final existing = savedMap[def.id];
      if (existing != null && existing.unlockedAt != null) {
        return def.copyWith(unlockedAt: existing.unlockedAt);
      }
      return def;
    }).toList();
  }
}
