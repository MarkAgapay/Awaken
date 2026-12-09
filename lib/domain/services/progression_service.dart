import 'package:flutter/material.dart';

import '../../core/constants/progression_config.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/achievement.dart';
import '../../data/models/character_attribute.dart';
import '../../data/models/character_profile.dart';
import '../../data/models/cosmetic_item.dart';
import '../../data/models/honor_badge.dart';
import '../../data/models/realm_trial.dart';

enum LevelUpTargetType {
  attribute,
  character,
}

/// Reusable event payload driving the cinematic System Level-Up presentation.
class LevelUpEvent {
  const LevelUpEvent({
    required this.targetType,
    required this.targetName,
    required this.previousLevel,
    required this.newLevel,
    required this.currentXp,
    required this.xpRequiredForNext,
    required this.accentColor,
    required this.iconKey,
    required this.systemHeadline,
    required this.systemMessage,
    this.attributeId,
  });

  final LevelUpTargetType targetType;
  final String targetName;
  final int previousLevel;
  final int newLevel;
  final int currentXp;
  final int xpRequiredForNext;
  final Color accentColor;
  final String iconKey;
  final String systemHeadline;
  final String systemMessage;
  final String? attributeId;

  int get levelsGained => newLevel - previousLevel;
}

/// Output of applying an XP reward to both an attribute and the overall character.
class ProgressionAwardResult {
  const ProgressionAwardResult({
    required this.updatedCharacter,
    required this.updatedAttribute,
    required this.xpAwarded,
    required this.levelUpEvents,
  });

  final CharacterProfile updatedCharacter;
  final CharacterAttribute updatedAttribute;
  final int xpAwarded;
  final List<LevelUpEvent> levelUpEvents;

  bool get hasLevelUps => levelUpEvents.isNotEmpty;
}

class _LevelCalculation {
  const _LevelCalculation({
    required this.level,
    required this.currentXp,
    required this.totalXp,
  });

  final int level;
  final int currentXp;
  final int totalXp;
}

/// Centralized progression engine.
///
/// Handles all XP thresholds, overflow/carryover, multi-level jumps,
/// independent character/attribute progression, achievements, and cosmetic unlocks.
/// Earned XP and levels can never decrease.
class ProgressionService {
  const ProgressionService();

  int characterXpToNextLevel(int level) {
    return ProgressionConfig.characterXpForNextLevel(level);
  }

  int attributeXpToNextLevel(int level) {
    return ProgressionConfig.attributeXpForNextLevel(level);
  }

  double characterProgressRatio(CharacterProfile character) {
    final needed = characterXpToNextLevel(character.level);
    if (needed <= 0) return 0;
    return (character.currentXp / needed).clamp(0.0, 1.0);
  }

  double attributeProgressRatio(CharacterAttribute attribute) {
    final needed = attributeXpToNextLevel(attribute.level);
    if (needed <= 0) return 0;
    return (attribute.currentXp / needed).clamp(0.0, 1.0);
  }

  String characterRankLabel(CharacterProfile character) {
    return ProgressionConfig.rankLabelForLevel(character.level);
  }

  /// Awards [xpAmount] simultaneously to [attribute] and [character].
  ///
  /// Handles single and multi-level jumps with accurate XP carryover.
  /// Non-positive XP amounts are safely ignored so progression never regresses.
  ProgressionAwardResult awardExperience({
    required CharacterProfile character,
    required CharacterAttribute attribute,
    required int xpAmount,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    if (xpAmount <= 0) {
      return ProgressionAwardResult(
        updatedCharacter: character,
        updatedAttribute: attribute,
        xpAwarded: 0,
        levelUpEvents: const [],
      );
    }

    final attrCalc = _accumulateXp(
      startLevel: attribute.level,
      startCurrentXp: attribute.currentXp,
      startTotalXp: attribute.totalXp,
      xpToAdd: xpAmount,
      thresholdForLevel: attributeXpToNextLevel,
    );

    final charCalc = _accumulateXp(
      startLevel: character.level,
      startCurrentXp: character.currentXp,
      startTotalXp: character.totalXp,
      xpToAdd: xpAmount,
      thresholdForLevel: characterXpToNextLevel,
    );

    final updatedAttribute = attribute.copyWith(
      level: attrCalc.level,
      currentXp: attrCalc.currentXp,
      totalXp: attrCalc.totalXp,
      updatedAt: now,
    );

    final updatedCharacter = character.copyWith(
      level: charCalc.level,
      currentXp: charCalc.currentXp,
      totalXp: charCalc.totalXp,
      updatedAt: now,
    );

    final events = <LevelUpEvent>[];

    if (updatedAttribute.level > attribute.level) {
      events.add(
        LevelUpEvent(
          targetType: LevelUpTargetType.attribute,
          targetName: updatedAttribute.name,
          attributeId: updatedAttribute.id,
          previousLevel: attribute.level,
          newLevel: updatedAttribute.level,
          currentXp: updatedAttribute.currentXp,
          xpRequiredForNext: attributeXpToNextLevel(updatedAttribute.level),
          accentColor: updatedAttribute.color,
          iconKey: updatedAttribute.iconKey,
          systemHeadline: 'ATTRIBUTE LEVEL UP',
          systemMessage: '${updatedAttribute.name} has increased.',
        ),
      );
    }

    if (updatedCharacter.level > character.level) {
      events.add(
        LevelUpEvent(
          targetType: LevelUpTargetType.character,
          targetName: updatedCharacter.name,
          previousLevel: character.level,
          newLevel: updatedCharacter.level,
          currentXp: updatedCharacter.currentXp,
          xpRequiredForNext: characterXpToNextLevel(updatedCharacter.level),
          accentColor: AppColors.cyan,
          iconKey: 'achievement',
          systemHeadline: 'LEVEL UP',
          systemMessage: 'Character level increased.',
        ),
      );
    }

    return ProgressionAwardResult(
      updatedCharacter: updatedCharacter,
      updatedAttribute: updatedAttribute,
      xpAwarded: xpAmount,
      levelUpEvents: events,
    );
  }

  /// Evaluates real progression state against cosmetic achievements.
  ({List<Achievement> achievements, List<Achievement> newlyUnlocked})
      evaluateAchievements({
    required List<Achievement> currentAchievements,
    required CharacterProfile character,
    required List<CharacterAttribute> attributes,
    required int totalCompletions,
    required int completedMilestonesCount,
    required int completedQuestsCount,
    required int discoveredRegionsCount,
    required int dailyDirectivesCleared,
    required int totalFocusMinutes,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    final newlyUnlocked = <Achievement>[];
    final updated = <Achievement>[];

    final maxAttributeLevel = attributes.fold<int>(
      1,
      (maxLv, attr) => attr.level > maxLv ? attr.level : maxLv,
    );
    final levelByKey = {for (final a in attributes) a.key: a.level};
    int attrLv(String key) => levelByKey[key] ?? 1;

    for (final achievement in currentAchievements) {
      if (achievement.isUnlocked) {
        updated.add(achievement);
        continue;
      }

      final shouldUnlock = switch (achievement.id) {
        // Multi-tier completion milestones
        'ach_first_completion' => totalCompletions >= 1,
        'ach_five_completions' => totalCompletions >= 5,
        'ach_25_completions' => totalCompletions >= 25,
        'ach_100_completions' => totalCompletions >= 100,
        'ach_250_completions' => totalCompletions >= 250,
        // Multi-tier character level milestones
        'ach_attribute_lv2' => maxAttributeLevel >= 2,
        'ach_char_lv2' => character.level >= 2,
        'ach_char_lv5' => character.level >= 5,
        'ach_char_lv12' => character.level >= 12,
        'ach_char_lv22' => character.level >= 22,
        'ach_char_lv35' => character.level >= 35,
        'ach_char_lv50' => character.level >= 50,
        // Quests, World, Directives & Focus multi-tier
        'ach_first_milestone' => completedMilestonesCount >= 1,
        'ach_first_quest' => completedQuestsCount >= 1,
        'ach_three_quests' => completedQuestsCount >= 3,
        'ach_ten_quests' => completedQuestsCount >= 10,
        'ach_realm_explorer' => discoveredRegionsCount >= 2,
        'ach_daily_clear' => dailyDirectivesCleared >= 1,
        'ach_daily_7' => dailyDirectivesCleared >= 7,
        'ach_daily_30' => dailyDirectivesCleared >= 30,
        'ach_focus_initiate' => totalFocusMinutes >= 1,
        'ach_focus_120' => totalFocusMinutes >= 120,
        'ach_focus_600' => totalFocusMinutes >= 600,
        // Attribute-specific build trees
        'ach_str_lv3' => attrLv('strength') >= 3,
        'ach_str_lv7' => attrLv('strength') >= 7,
        'ach_str_lv15' => attrLv('strength') >= 15,
        'ach_int_lv3' => attrLv('intelligence') >= 3,
        'ach_int_lv7' => attrLv('intelligence') >= 7,
        'ach_int_lv15' => attrLv('intelligence') >= 15,
        'ach_disc_lv3' => attrLv('discipline') >= 3,
        'ach_disc_lv7' => attrLv('discipline') >= 7,
        'ach_disc_lv15' => attrLv('discipline') >= 15,
        'ach_soul_lv3' => attrLv('soul') >= 3,
        'ach_soul_lv7' => attrLv('soul') >= 7,
        'ach_soul_lv15' => attrLv('soul') >= 15,
        'ach_ach_lv3' => attrLv('achievement') >= 3,
        'ach_ach_lv7' => attrLv('achievement') >= 7,
        'ach_ach_lv15' => attrLv('achievement') >= 15,
        _ => false,
      };

      if (shouldUnlock) {
        final unlocked = achievement.copyWith(unlockedAt: now);
        updated.add(unlocked);
        newlyUnlocked.add(unlocked);
      } else {
        updated.add(achievement);
      }
    }

    return (achievements: updated, newlyUnlocked: newlyUnlocked);
  }

  /// Evaluates real progression state against purely cosmetic equipment & auras.
  ({List<CosmeticItem> cosmetics, List<CosmeticItem> newlyUnlocked})
      evaluateCosmetics({
    required List<CosmeticItem> currentCosmetics,
    required CharacterProfile character,
    required List<CharacterAttribute> attributes,
    required int totalCompletions,
    required int completedQuestsCount,
    required int discoveredRegionsCount,
    required int dailyDirectivesCleared,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    final newlyUnlocked = <CosmeticItem>[];
    final updated = <CosmeticItem>[];

    final maxAttributeLevel = attributes.fold<int>(
      1,
      (maxLv, attr) => attr.level > maxLv ? attr.level : maxLv,
    );
    final levelByKey = {for (final a in attributes) a.key: a.level};
    int attrLv(String key) => levelByKey[key] ?? 1;

    for (final item in currentCosmetics) {
      if (item.isUnlocked) {
        updated.add(item);
        continue;
      }

      final shouldUnlock = switch (item.id) {
        'cos_weapon_initiate_blade' => totalCompletions >= 1,
        'cos_aura_crimson' => maxAttributeLevel >= 2,
        'cos_armor_obsidian_coat' => character.level >= 2,
        'cos_cloak_rift_mantle' => totalCompletions >= 5,
        'cos_aura_violet' => character.level >= 5,
        'cos_weapon_sovereign_lance' => completedQuestsCount >= 1,
        'cos_cloak_horizon_shroud' => discoveredRegionsCount >= 2,
        'cos_aura_sovereign_gold' => dailyDirectivesCleared >= 1,
        'cos_armor_sovereign_regalia' => character.level >= 22,
        // Attribute-specific build cosmetics
        'cos_weapon_titan_greatsword' => attrLv('strength') >= 5,
        'cos_aura_berserker_flare' => attrLv('strength') >= 10,
        'cos_weapon_chronicle_grimoire' => attrLv('intelligence') >= 5,
        'cos_armor_sage_trenchcoat' => attrLv('intelligence') >= 10,
        'cos_armor_warden_platecoat' => attrLv('discipline') >= 5,
        'cos_cloak_monolith_cloak' => attrLv('discipline') >= 10,
        'cos_cloak_eclipse_shroud' => attrLv('soul') >= 5,
        'cos_aura_lunar_serenity' => attrLv('soul') >= 10,
        'cos_weapon_sovereign_halberd' => attrLv('achievement') >= 5,
        'cos_cloak_apex_banner' => attrLv('achievement') >= 10,
        _ => false,
      };

      if (shouldUnlock) {
        final unlocked = item.copyWith(unlockedAt: now);
        updated.add(unlocked);
        newlyUnlocked.add(unlocked);
      } else {
        updated.add(item);
      }
    }

    return (cosmetics: updated, newlyUnlocked: newlyUnlocked);
  }

  /// Advances active Realm Trials from a genuine real-life XP-earning action.
  ({List<RealmTrial> trials, List<RealmTrial> newlyCompleted})
      advanceActiveTrials({
    required List<RealmTrial> currentTrials,
    required String attributeId,
    required int xpAwarded,
    DateTime? timestamp,
  }) {
    if (xpAwarded <= 0) {
      return (trials: currentTrials, newlyCompleted: const []);
    }
    final now = timestamp ?? DateTime.now();
    final newlyCompleted = <RealmTrial>[];
    final updated = <RealmTrial>[];

    for (final trial in currentTrials) {
      if (!trial.isActive) {
        updated.add(trial);
        continue;
      }

      var nextProgress = trial.currentProgress;
      var trackedAttrs = trial.trackedAttributeIds;

      switch (trial.objectiveType) {
        case RealmTrialObjectiveType.completionsCount:
          nextProgress += 1;
        case RealmTrialObjectiveType.xpEarned:
          nextProgress += xpAwarded;
        case RealmTrialObjectiveType.distinctAttributes:
          if (!trackedAttrs.contains(attributeId)) {
            trackedAttrs = [...trackedAttrs, attributeId];
          }
          nextProgress = trackedAttrs.length;
      }

      final clamped = nextProgress.clamp(0, trial.targetValue);
      final done = clamped >= trial.targetValue;
      final nextTrial = trial.copyWith(
        currentProgress: clamped,
        trackedAttributeIds: trackedAttrs,
        status: done ? RealmTrialStatus.completed : RealmTrialStatus.active,
        completedAt: done ? now : null,
      );
      if (done) {
        newlyCompleted.add(nextTrial);
      }
      updated.add(nextTrial);
    }

    return (trials: updated, newlyCompleted: newlyCompleted);
  }

  /// Evaluates purely cosmetic Honor Badges based on trials, quests, streaks,
  /// and attribute specialization levels.
  ({List<HonorBadge> badges, List<HonorBadge> newlyUnlocked})
      evaluateHonorBadges({
    required List<HonorBadge> currentBadges,
    required List<RealmTrial> trials,
    required List<CharacterAttribute> attributes,
    required int completedQuestsCount,
    required int bestHabitStreak,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    final claimedBadgeIds = trials
        .where((t) => t.isClaimed && t.rewardBadgeId != null)
        .map((t) => t.rewardBadgeId!)
        .toSet();
    final levelByKey = {for (final a in attributes) a.key: a.level};
    int attrLv(String key) => levelByKey[key] ?? 1;

    final newlyUnlocked = <HonorBadge>[];
    final updated = <HonorBadge>[];

    for (final badge in currentBadges) {
      if (badge.isUnlocked) {
        updated.add(badge);
        continue;
      }

      final shouldUnlock = claimedBadgeIds.contains(badge.id) ||
          switch (badge.id) {
            'badge_campaign_star' => completedQuestsCount >= 1,
            'badge_iron_streak' => bestHabitStreak >= 3,
            'badge_streak_14' => bestHabitStreak >= 14,
            'badge_str_titan' => attrLv('strength') >= 5,
            'badge_int_aether' => attrLv('intelligence') >= 5,
            'badge_disc_aegis' => attrLv('discipline') >= 5,
            'badge_soul_lotus' => attrLv('soul') >= 5,
            'badge_ach_laurel' => attrLv('achievement') >= 5,
            _ => false,
          };

      if (shouldUnlock) {
        final unlocked = badge.copyWith(unlockedAt: now);
        updated.add(unlocked);
        newlyUnlocked.add(unlocked);
      } else {
        updated.add(badge);
      }
    }

    return (badges: updated, newlyUnlocked: newlyUnlocked);
  }

  _LevelCalculation _accumulateXp({
    required int startLevel,
    required int startCurrentXp,
    required int startTotalXp,
    required int xpToAdd,
    required int Function(int level) thresholdForLevel,
  }) {
    var level = startLevel < 1 ? 1 : startLevel;
    var currentXp = (startCurrentXp < 0 ? 0 : startCurrentXp) + xpToAdd;
    final totalXp = (startTotalXp < 0 ? 0 : startTotalXp) + xpToAdd;

    var requiredXp = thresholdForLevel(level);
    while (requiredXp > 0 && currentXp >= requiredXp) {
      currentXp -= requiredXp;
      level += 1;
      requiredXp = thresholdForLevel(level);
    }

    return _LevelCalculation(
      level: level,
      currentXp: currentXp,
      totalXp: totalXp,
    );
  }
}
