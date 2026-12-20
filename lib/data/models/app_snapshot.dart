import 'achievement.dart';
import 'activity.dart';
import 'activity_completion.dart';
import 'aura_style.dart';
import 'character_attribute.dart';
import 'character_profile.dart';
import 'chronicle_entry.dart';
import 'daily_directive.dart';
import 'environment_scene.dart';
import 'honor_badge.dart';
import 'system_settings.dart';
import 'system_trial.dart';

/// Complete persisted state envelope with schema versioning and offline backup support.
///
/// Backward compatible with legacy Schema v1–v7 snapshots (migrating legacy
/// cosmetics/equipment aura selections into AuraStyle while preserving all
/// character XP, attributes, tasks, habits, and unlocked progression).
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
    this.chronicleEntries = const [],
    required this.achievements,
    required this.auras,
    this.environments = const [],
    required this.honorBadges,
    required this.dailyDirective,
    this.trialBoard,
    required this.totalFocusMinutes,
    required this.dailyDirectivesCleared,
    this.consecutiveSlips = 0,
    this.isAuraFractured = false,
    required this.settings,
  });

  static const int currentSchemaVersion = 12;

  final int schemaVersion;
  final DateTime lastModifiedAt;
  final DateTime? lastSyncedAt;
  final bool onboardingCompleted;
  final CharacterProfile character;
  final List<CharacterAttribute> attributes;
  final List<Activity> activities;
  final List<ActivityCompletion> completions;
  final List<ChronicleEntry> chronicleEntries;
  final List<Achievement> achievements;
  final List<AuraStyle> auras;
  final List<EnvironmentScene> environments;
  final List<HonorBadge> honorBadges;
  final DailyDirectiveState dailyDirective;
  final TrialBoardState? trialBoard;
  final int totalFocusMinutes;
  final int dailyDirectivesCleared;
  final int consecutiveSlips;
  final bool isAuraFractured;
  final SystemSettings settings;

  factory AppSnapshot.initial({DateTime? now}) {
    final timestamp = now ?? DateTime.now();
    final defaultAttributes = CharacterAttribute.defaults(now: timestamp);
    return AppSnapshot(
      schemaVersion: currentSchemaVersion,
      lastModifiedAt: timestamp,
      lastSyncedAt: null,
      onboardingCompleted: false,
      character: CharacterProfile.initial(now: timestamp),
      attributes: defaultAttributes,
      activities: const [],
      completions: const [],
      chronicleEntries: const [],
      achievements: Achievement.defaults(),
      auras: AuraStyle.catalog(initialUnlockTime: timestamp),
      environments: EnvironmentScene.catalog(initialUnlockTime: timestamp),
      honorBadges: HonorBadge.catalog(),
      dailyDirective: DailyDirectiveState.forDate(timestamp),
      trialBoard: TrialBoardState.forWeek(
        attributes: defaultAttributes,
        now: timestamp,
      ),
      totalFocusMinutes: 0,
      dailyDirectivesCleared: 0,
      consecutiveSlips: 0,
      isAuraFractured: false,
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
    List<ChronicleEntry>? chronicleEntries,
    List<Achievement>? achievements,
    List<AuraStyle>? auras,
    List<EnvironmentScene>? environments,
    List<HonorBadge>? honorBadges,
    DailyDirectiveState? dailyDirective,
    TrialBoardState? trialBoard,
    int? totalFocusMinutes,
    int? dailyDirectivesCleared,
    int? consecutiveSlips,
    bool? isAuraFractured,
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
      chronicleEntries: chronicleEntries ?? this.chronicleEntries,
      achievements: achievements ?? this.achievements,
      auras: auras ?? this.auras,
      environments: environments ?? this.environments,
      honorBadges: honorBadges ?? this.honorBadges,
      dailyDirective: dailyDirective ?? this.dailyDirective,
      trialBoard: trialBoard ?? this.trialBoard,
      totalFocusMinutes: totalFocusMinutes ?? this.totalFocusMinutes,
      dailyDirectivesCleared:
          dailyDirectivesCleared ?? this.dailyDirectivesCleared,
      consecutiveSlips: consecutiveSlips ?? this.consecutiveSlips,
      isAuraFractured: isAuraFractured ?? this.isAuraFractured,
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
      'chronicleEntries': chronicleEntries.map((e) => e.toJson()).toList(),
      'achievements': achievements.map((e) => e.toJson()).toList(),
      'auras': auras.map((e) => e.toJson()).toList(),
      'environments': environments.map((e) => e.toJson()).toList(),
      'honorBadges': honorBadges.map((e) => e.toJson()).toList(),
      'dailyDirective': dailyDirective.toJson(),
      if (trialBoard != null) 'trialBoard': trialBoard!.toJson(),
      'totalFocusMinutes': totalFocusMinutes,
      'dailyDirectivesCleared': dailyDirectivesCleared,
      'consecutiveSlips': consecutiveSlips,
      'isAuraFractured': isAuraFractured,
      'settings': settings.toJson(),
    };
  }

  factory AppSnapshot.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();

    var character = json['character'] is Map<String, dynamic>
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

    final parsedChronicle = (json['chronicleEntries'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(ChronicleEntry.fromJson)
            .toList() ??
        <ChronicleEntry>[];

    // Seed Chronicle from existing completions for seamless pre-v9 migration
    final chronicleEntries = parsedChronicle.isNotEmpty
        ? parsedChronicle
        : rawCompletions
            .take(50)
            .map(
              (c) => ChronicleEntry(
                id: 'chr_${c.id}',
                type: ChronicleEventType.taskCompleted,
                title: c.activityTitleSnapshot,
                detail: c.xpAwarded > 0
                    ? '+${c.xpAwarded} XP · ${c.attributeNameSnapshot}'
                    : '+${c.quantity} logged · ${c.attributeNameSnapshot}',
                timestamp: c.completedAt,
                attributeId: c.attributeId,
                xpDelta: c.xpAwarded,
              ),
            )
            .toList();

    final savedAchievements = (json['achievements'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(Achievement.fromJson)
            .toList() ??
        <Achievement>[];
    final mergedAchievements = _mergeAchievements(savedAchievements);

    // Load v8 `auras` or migrate legacy v1–v7 `cosmetics` list seamlessly.
    final rawAuraList =
        (json['auras'] as List<dynamic>?) ?? (json['cosmetics'] as List<dynamic>?);
    final savedAuras = rawAuraList
            ?.whereType<Map<String, dynamic>>()
            .map(AuraStyle.fromJson)
            .toList() ??
        <AuraStyle>[];
    final mergedAuras = _mergeAuras(savedAuras, now);

    // Migrate legacy equipped Aura name from v1–v7 `equipmentSlots` if needed.
    if (json['character'] is Map<String, dynamic> &&
        (json['character'] as Map<String, dynamic>)['activeAuraId'] == null &&
        json['equipmentSlots'] is List<dynamic>) {
      final legacyAuraName = _extractLegacyAuraName(
        json['equipmentSlots'] as List<dynamic>,
      );
      if (legacyAuraName != null) {
        final match = mergedAuras
            .where((a) => a.name.toLowerCase() == legacyAuraName.toLowerCase())
            .firstOrNull;
        if (match != null) {
          character = character.copyWith(activeAuraId: match.id);
        }
      }
    }

    // Ensure activeAuraId points to a valid catalog entry.
    final validAuraIds = {for (final a in mergedAuras) a.id};
    if (!validAuraIds.contains(character.activeAuraId)) {
      character = character.copyWith(activeAuraId: AuraStyle.defaultAuraId);
    }

    final savedEnvironments = (json['environments'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(EnvironmentScene.fromJson)
            .toList() ??
        <EnvironmentScene>[];
    final mergedEnvironments = _mergeEnvironments(savedEnvironments, now);

    // Ensure activeEnvironmentId points to a valid catalog entry.
    final validEnvIds = {for (final e in mergedEnvironments) e.id};
    if (!validEnvIds.contains(character.activeEnvironmentId)) {
      character = character.copyWith(
        activeEnvironmentId: EnvironmentScene.defaultEnvironmentId,
      );
    }

    final savedBadges = (json['honorBadges'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(HonorBadge.fromJson)
            .toList() ??
        <HonorBadge>[];
    final mergedBadges = _mergeBadges(savedBadges);

    final resolvedAttributes = rawAttributes.isEmpty
        ? CharacterAttribute.defaults(now: now)
        : rawAttributes;

    final dailyDirective = DailyDirectiveState.fromJson(
      json['dailyDirective'] as Map<String, dynamic>?,
      now,
    );

    final trialBoard = TrialBoardState.fromJson(
      json['trialBoard'] as Map<String, dynamic>?,
      attributes: resolvedAttributes,
      now: now,
    );

    final hasExistingProgress = character.totalXp > 0 ||
        rawActivities.isNotEmpty ||
        rawCompletions.isNotEmpty;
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
      attributes: resolvedAttributes,
      activities: rawActivities,
      completions: rawCompletions,
      chronicleEntries: chronicleEntries,
      achievements: mergedAchievements,
      auras: mergedAuras,
      environments: mergedEnvironments,
      honorBadges: mergedBadges,
      dailyDirective: dailyDirective,
      trialBoard: trialBoard,
      totalFocusMinutes: (json['totalFocusMinutes'] as num?)?.toInt() ?? 0,
      dailyDirectivesCleared:
          (json['dailyDirectivesCleared'] as num?)?.toInt() ?? 0,
      consecutiveSlips: (json['consecutiveSlips'] as num?)?.toInt() ?? 0,
      isAuraFractured: json['isAuraFractured'] as bool? ?? false,
      settings:
          SystemSettings.fromJson(json['settings'] as Map<String, dynamic>?),
    );
  }

  static String? _extractLegacyAuraName(List<dynamic> slots) {
    for (final raw in slots.whereType<Map<String, dynamic>>()) {
      if (raw['type'] == 'aura') {
        final name = raw['equippedItemName'] as String?;
        if (name == null || name.isEmpty) return null;
        if (name == 'Azure Spark (Default)') return 'Azure Spark';
        return name;
      }
    }
    return null;
  }

  static List<Achievement> _mergeAchievements(List<Achievement> saved) {
    final savedMap = {for (final a in saved) a.id: a};
    return Achievement.defaults().map((def) {
      final existing = savedMap[def.id];
      return existing != null ? def.copyWith(unlockedAt: existing.unlockedAt) : def;
    }).toList();
  }

  static List<AuraStyle> _mergeAuras(List<AuraStyle> saved, DateTime now) {
    final savedMap = {for (final a in saved) a.id: a};
    return AuraStyle.catalog(initialUnlockTime: now).map((def) {
      final existing = savedMap[def.id];
      if (existing != null && existing.unlockedAt != null) {
        return def.copyWith(unlockedAt: existing.unlockedAt);
      }
      return def;
    }).toList();
  }

  static List<EnvironmentScene> _mergeEnvironments(
    List<EnvironmentScene> saved,
    DateTime now,
  ) {
    final savedMap = {for (final e in saved) e.id: e};
    return EnvironmentScene.catalog(initialUnlockTime: now).map((def) {
      final existing = savedMap[def.id];
      if (existing != null && existing.unlockedAt != null) {
        return def.copyWith(unlockedAt: existing.unlockedAt);
      }
      return def;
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
