import 'achievement.dart';
import 'activity.dart';
import 'activity_completion.dart';
import 'character_attribute.dart';
import 'character_profile.dart';
import 'cosmetic_item.dart';
import 'daily_directive.dart';
import 'equipment_slot.dart';
import 'grand_quest.dart';
import 'honor_badge.dart';
import 'realm_trial.dart';
import 'system_settings.dart';

/// Complete persisted state envelope with schema versioning and cloud-sync metadata.
///
/// Backward compatible with Schema v1–v4 snapshots.
class AppSnapshot {
  const AppSnapshot({
    required this.schemaVersion,
    required this.lastModifiedAt,
    this.lastSyncedAt,
    required this.onboardingCompleted,
    required this.character,
    required this.attributes,
    required this.activities,
    required this.completions,
    required this.grandQuests,
    required this.achievements,
    required this.equipmentSlots,
    required this.cosmetics,
    required this.discoveredRegionIds,
    required this.realmTrials,
    required this.honorBadges,
    required this.dailyDirective,
    required this.totalFocusMinutes,
    required this.dailyDirectivesCleared,
    required this.settings,
  });

  static const int currentSchemaVersion = 5;

  final int schemaVersion;
  final DateTime lastModifiedAt;
  final DateTime? lastSyncedAt;
  final bool onboardingCompleted;
  final CharacterProfile character;
  final List<CharacterAttribute> attributes;
  final List<Activity> activities;
  final List<ActivityCompletion> completions;
  final List<GrandQuest> grandQuests;
  final List<Achievement> achievements;
  final List<EquipmentSlot> equipmentSlots;
  final List<CosmeticItem> cosmetics;
  final List<String> discoveredRegionIds;
  final List<RealmTrial> realmTrials;
  final List<HonorBadge> honorBadges;
  final DailyDirectiveState dailyDirective;
  final int totalFocusMinutes;
  final int dailyDirectivesCleared;
  final SystemSettings settings;

  factory AppSnapshot.initial({DateTime? now}) {
    final timestamp = now ?? DateTime.now();
    return AppSnapshot(
      schemaVersion: currentSchemaVersion,
      lastModifiedAt: timestamp,
      lastSyncedAt: null,
      onboardingCompleted: false,
      character: CharacterProfile.initial(now: timestamp),
      attributes: CharacterAttribute.defaults(now: timestamp),
      activities: const [],
      completions: const [],
      grandQuests: const [],
      achievements: Achievement.defaults(),
      equipmentSlots: EquipmentSlot.defaults(),
      cosmetics: CosmeticItem.catalog(initialUnlockTime: timestamp),
      discoveredRegionIds: const ['region_sanctuary'],
      realmTrials: RealmTrial.catalog(),
      honorBadges: HonorBadge.catalog(),
      dailyDirective: DailyDirectiveState.forDate(timestamp),
      totalFocusMinutes: 0,
      dailyDirectivesCleared: 0,
      settings: const SystemSettings(),
    );
  }

  AppSnapshot copyWith({
    DateTime? lastModifiedAt,
    DateTime? lastSyncedAt,
    bool? onboardingCompleted,
    CharacterProfile? character,
    List<CharacterAttribute>? attributes,
    List<Activity>? activities,
    List<ActivityCompletion>? completions,
    List<GrandQuest>? grandQuests,
    List<Achievement>? achievements,
    List<EquipmentSlot>? equipmentSlots,
    List<CosmeticItem>? cosmetics,
    List<String>? discoveredRegionIds,
    List<RealmTrial>? realmTrials,
    List<HonorBadge>? honorBadges,
    DailyDirectiveState? dailyDirective,
    int? totalFocusMinutes,
    int? dailyDirectivesCleared,
    SystemSettings? settings,
  }) {
    return AppSnapshot(
      schemaVersion: currentSchemaVersion,
      lastModifiedAt: lastModifiedAt ?? this.lastModifiedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      character: character ?? this.character,
      attributes: attributes ?? this.attributes,
      activities: activities ?? this.activities,
      completions: completions ?? this.completions,
      grandQuests: grandQuests ?? this.grandQuests,
      achievements: achievements ?? this.achievements,
      equipmentSlots: equipmentSlots ?? this.equipmentSlots,
      cosmetics: cosmetics ?? this.cosmetics,
      discoveredRegionIds: discoveredRegionIds ?? this.discoveredRegionIds,
      realmTrials: realmTrials ?? this.realmTrials,
      honorBadges: honorBadges ?? this.honorBadges,
      dailyDirective: dailyDirective ?? this.dailyDirective,
      totalFocusMinutes: totalFocusMinutes ?? this.totalFocusMinutes,
      dailyDirectivesCleared:
          dailyDirectivesCleared ?? this.dailyDirectivesCleared,
      settings: settings ?? this.settings,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'lastModifiedAt': lastModifiedAt.toIso8601String(),
      'lastSyncedAt': lastSyncedAt?.toIso8601String(),
      'onboardingCompleted': onboardingCompleted,
      'character': character.toJson(),
      'attributes': attributes.map((e) => e.toJson()).toList(),
      'activities': activities.map((e) => e.toJson()).toList(),
      'completions': completions.map((e) => e.toJson()).toList(),
      'grandQuests': grandQuests.map((e) => e.toJson()).toList(),
      'achievements': achievements.map((e) => e.toJson()).toList(),
      'equipmentSlots': equipmentSlots.map((e) => e.toJson()).toList(),
      'cosmetics': cosmetics.map((e) => e.toJson()).toList(),
      'discoveredRegionIds': discoveredRegionIds,
      'realmTrials': realmTrials.map((e) => e.toJson()).toList(),
      'honorBadges': honorBadges.map((e) => e.toJson()).toList(),
      'dailyDirective': dailyDirective.toJson(),
      'totalFocusMinutes': totalFocusMinutes,
      'dailyDirectivesCleared': dailyDirectivesCleared,
      'settings': settings.toJson(),
    };
  }

  factory AppSnapshot.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();

    final character = json['character'] is Map<String, dynamic>
        ? CharacterProfile.fromJson(json['character'] as Map<String, dynamic>)
        : CharacterProfile.initial(now: now);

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

    final normalizedEquipment = rawEquipment.map((slot) {
      if (slot.type == EquipmentSlotType.aura &&
          slot.equippedItemName == 'Azure Spark (Default)') {
        return slot.copyWith(equippedItemName: 'Azure Spark');
      }
      return slot;
    }).toList();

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

    final savedTrials = (json['realmTrials'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(RealmTrial.fromJson)
            .toList() ??
        <RealmTrial>[];
    final mergedTrials = _mergeTrials(savedTrials);

    final savedBadges = (json['honorBadges'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(HonorBadge.fromJson)
            .toList() ??
        <HonorBadge>[];
    final mergedBadges = _mergeBadges(savedBadges);

    final dailyDirective = DailyDirectiveState.fromJson(
      json['dailyDirective'] as Map<String, dynamic>?,
      now,
    );

    // Existing v1-v4 players with progress bypass forced onboarding automatically
    final hasExistingProgress = character.totalXp > 0 ||
        rawActivities.isNotEmpty ||
        rawCompletions.isNotEmpty ||
        rawGrandQuests.isNotEmpty;
    final onboardingCompleted =
        json['onboardingCompleted'] as bool? ?? hasExistingProgress;

    return AppSnapshot(
      schemaVersion: currentSchemaVersion,
      lastModifiedAt:
          DateTime.tryParse(json['lastModifiedAt'] as String? ?? '') ?? now,
      lastSyncedAt: json['lastSyncedAt'] != null
          ? DateTime.tryParse(json['lastSyncedAt'] as String)
          : null,
      onboardingCompleted: onboardingCompleted,
      character: character,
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
      realmTrials: mergedTrials,
      honorBadges: mergedBadges,
      dailyDirective: dailyDirective,
      totalFocusMinutes: (json['totalFocusMinutes'] as num?)?.toInt() ?? 0,
      dailyDirectivesCleared:
          (json['dailyDirectivesCleared'] as num?)?.toInt() ?? 0,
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

  static List<RealmTrial> _mergeTrials(List<RealmTrial> saved) {
    final savedMap = {for (final t in saved) t.id: t};
    return RealmTrial.catalog().map((def) {
      final existing = savedMap[def.id];
      if (existing == null) return def;
      return def.copyWith(
        currentProgress: existing.currentProgress,
        status: existing.status,
        acceptedAt: existing.acceptedAt,
        completedAt: existing.completedAt,
        trackedAttributeIds: existing.trackedAttributeIds,
      );
    }).toList();
  }

  static List<HonorBadge> _mergeBadges(List<HonorBadge> saved) {
    final savedMap = {for (final b in saved) b.id: b};
    return HonorBadge.catalog().map((def) {
      final existing = savedMap[def.id];
      return existing != null ? def.copyWith(unlockedAt: existing.unlockedAt) : def;
    }).toList();
  }
}
