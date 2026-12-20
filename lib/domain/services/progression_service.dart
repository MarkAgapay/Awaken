import 'package:flutter/material.dart';

import '../../core/constants/progression_config.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/achievement.dart';
import '../../data/models/aura_style.dart';
import '../../data/models/character_attribute.dart';
import '../../data/models/character_profile.dart';
import '../../data/models/environment_scene.dart';
import '../../data/models/honor_badge.dart';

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

/// Output of deducting XP during a manual penalty (supporting real de-leveling).
class ProgressionDeductionResult {
  const ProgressionDeductionResult({
    required this.updatedCharacter,
    required this.updatedAttribute,
    required this.xpDeducted,
    required this.attributePreviousLevel,
    required this.attributeNewLevel,
    required this.characterPreviousLevel,
    required this.characterNewLevel,
    required this.previousRankCode,
    required this.newRankCode,
  });

  final CharacterProfile updatedCharacter;
  final CharacterAttribute updatedAttribute;
  final int xpDeducted;
  final int attributePreviousLevel;
  final int attributeNewLevel;
  final int characterPreviousLevel;
  final int characterNewLevel;
  final String previousRankCode;
  final String newRankCode;

  bool get didAttributeDeLevel => attributeNewLevel < attributePreviousLevel;
  bool get didCharacterDeLevel => characterNewLevel < characterPreviousLevel;
  bool get didRankDrop => newRankCode != previousRankCode;
}

class _LevelCalculation {
  const _LevelCalculation({
    required this.level,
    required this.currentXp,
    required this.totalXp,
    this.actualDelta = 0,
  });

  final int level;
  final int currentXp;
  final int totalXp;
  final int actualDelta;
}

/// Centralized progression engine.
///
/// Handles all XP thresholds, overflow/carryover, multi-level jumps,
/// independent character/attribute progression, achievements, auras, and badges.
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

  /// Deducts [xpPenalty] from [attribute] and overall [character] during an
  /// optional manual penalty.
  ///
  /// When [currentXp] drops below 0, decrements level and rolls remaining
  /// deduction into the previous level's XP threshold, floored at Level 1 (0 XP).
  ProgressionDeductionResult deductExperience({
    required CharacterProfile character,
    required CharacterAttribute attribute,
    required int xpPenalty,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    final prevRank = ProgressionConfig.rankTierForLevel(character.level).code;

    if (xpPenalty <= 0) {
      return ProgressionDeductionResult(
        updatedCharacter: character,
        updatedAttribute: attribute,
        xpDeducted: 0,
        attributePreviousLevel: attribute.level,
        attributeNewLevel: attribute.level,
        characterPreviousLevel: character.level,
        characterNewLevel: character.level,
        previousRankCode: prevRank,
        newRankCode: prevRank,
      );
    }

    final attrCalc = _deductXp(
      startLevel: attribute.level,
      startCurrentXp: attribute.currentXp,
      startTotalXp: attribute.totalXp,
      xpToDeduct: xpPenalty,
      thresholdForLevel: attributeXpToNextLevel,
    );

    final charCalc = _deductXp(
      startLevel: character.level,
      startCurrentXp: character.currentXp,
      startTotalXp: character.totalXp,
      xpToDeduct: attrCalc.actualDelta,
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

    final newRank =
        ProgressionConfig.rankTierForLevel(updatedCharacter.level).code;

    return ProgressionDeductionResult(
      updatedCharacter: updatedCharacter,
      updatedAttribute: updatedAttribute,
      xpDeducted: attrCalc.actualDelta,
      attributePreviousLevel: attribute.level,
      attributeNewLevel: updatedAttribute.level,
      characterPreviousLevel: character.level,
      characterNewLevel: updatedCharacter.level,
      previousRankCode: prevRank,
      newRankCode: newRank,
    );
  }

  /// Evaluates real progression state against cosmetic achievements & titles.
  ({List<Achievement> achievements, List<Achievement> newlyUnlocked})
      evaluateAchievements({
    required List<Achievement> currentAchievements,
    required CharacterProfile character,
    required List<CharacterAttribute> attributes,
    required int totalCompletions,
    required int bestHabitStreak,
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
    final minAttributeLevel = attributes.isEmpty
        ? 1
        : attributes.fold<int>(
            attributes.first.level,
            (minLv, attr) => attr.level < minLv ? attr.level : minLv,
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
        'ach_500_completions' => totalCompletions >= 500,
        'ach_1000_completions' => totalCompletions >= 1000,
        // Multi-tier character level milestones
        'ach_attribute_lv2' => maxAttributeLevel >= 2,
        'ach_char_lv2' => character.level >= 2,
        'ach_char_lv5' => character.level >= 5,
        'ach_char_lv12' => character.level >= 12,
        'ach_char_lv22' => character.level >= 22,
        'ach_char_lv35' => character.level >= 35,
        'ach_char_lv50' => character.level >= 50,
        // Habit Streaks, Balanced Builds, Directives & Focus Chamber
        'ach_streak_7' => bestHabitStreak >= 7,
        'ach_streak_30' => bestHabitStreak >= 30,
        'ach_streak_100' => bestHabitStreak >= 100,
        'ach_balance_lv5' => attributes.length >= 5 && minAttributeLevel >= 5,
        'ach_balance_lv15' => attributes.length >= 5 && minAttributeLevel >= 15,
        'ach_balance_lv30' => attributes.length >= 5 && minAttributeLevel >= 30,
        'ach_daily_clear' => dailyDirectivesCleared >= 1,
        'ach_daily_7' => dailyDirectivesCleared >= 7,
        'ach_daily_30' => dailyDirectivesCleared >= 30,
        'ach_focus_initiate' => totalFocusMinutes >= 1,
        'ach_focus_120' => totalFocusMinutes >= 120,
        'ach_focus_600' => totalFocusMinutes >= 600,
        'ach_focus_1800' => totalFocusMinutes >= 1800,
        // Attribute-specific high-difficulty trees (Lv. 3, 7, 15, 25, 40, 50)
        'ach_str_lv3' => attrLv('strength') >= 3,
        'ach_str_lv7' => attrLv('strength') >= 7,
        'ach_str_lv15' => attrLv('strength') >= 15,
        'ach_str_lv25' => attrLv('strength') >= 25,
        'ach_str_lv40' => attrLv('strength') >= 40,
        'ach_str_lv50' => attrLv('strength') >= 50,
        'ach_int_lv3' => attrLv('intelligence') >= 3,
        'ach_int_lv7' => attrLv('intelligence') >= 7,
        'ach_int_lv15' => attrLv('intelligence') >= 15,
        'ach_int_lv25' => attrLv('intelligence') >= 25,
        'ach_int_lv40' => attrLv('intelligence') >= 40,
        'ach_int_lv50' => attrLv('intelligence') >= 50,
        'ach_disc_lv3' => attrLv('discipline') >= 3,
        'ach_disc_lv7' => attrLv('discipline') >= 7,
        'ach_disc_lv15' => attrLv('discipline') >= 15,
        'ach_disc_lv25' => attrLv('discipline') >= 25,
        'ach_disc_lv40' => attrLv('discipline') >= 40,
        'ach_disc_lv50' => attrLv('discipline') >= 50,
        'ach_soul_lv3' => attrLv('soul') >= 3,
        'ach_soul_lv7' => attrLv('soul') >= 7,
        'ach_soul_lv15' => attrLv('soul') >= 15,
        'ach_soul_lv25' => attrLv('soul') >= 25,
        'ach_soul_lv40' => attrLv('soul') >= 40,
        'ach_soul_lv50' => attrLv('soul') >= 50,
        'ach_ach_lv3' => attrLv('achievement') >= 3,
        'ach_ach_lv7' => attrLv('achievement') >= 7,
        'ach_ach_lv15' => attrLv('achievement') >= 15,
        'ach_ach_lv25' => attrLv('achievement') >= 25,
        'ach_ach_lv40' => attrLv('achievement') >= 40,
        'ach_ach_lv50' => attrLv('achievement') >= 50,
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

  /// Evaluates real progression state against purely cosmetic Aura styles.
  ({List<AuraStyle> auras, List<AuraStyle> newlyUnlocked}) evaluateAuras({
    required List<AuraStyle> currentAuras,
    required CharacterProfile character,
    required List<CharacterAttribute> attributes,
    required int totalCompletions,
    required int dailyDirectivesCleared,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    final newlyUnlocked = <AuraStyle>[];
    final updated = <AuraStyle>[];

    final maxAttributeLevel = attributes.fold<int>(
      1,
      (maxLv, attr) => attr.level > maxLv ? attr.level : maxLv,
    );
    final levelByKey = {for (final a in attributes) a.key: a.level};
    int attrLv(String key) => levelByKey[key] ?? 1;

    for (final aura in currentAuras) {
      if (aura.isUnlocked) {
        updated.add(aura);
        continue;
      }

      final shouldUnlock = switch (aura.id) {
        AuraStyle.defaultAuraId => true,
        'aura_cobalt_edge' => totalCompletions >= 1,
        'aura_ember_pulse' => maxAttributeLevel >= 2,
        'aura_obsidian_nocturne' => character.level >= 2,
        'aura_riftwalker_drift' => totalCompletions >= 5,
        'aura_astral_resonance' => character.level >= 5,
        'aura_horizon_emerald' => totalCompletions >= 25,
        'aura_sovereign_gold' => dailyDirectivesCleared >= 1,
        'aura_vanguard_radiance' => character.level >= 12,
        'aura_sovereign_regalia' => character.level >= 22,
        'aura_monarch_zenith' => character.level >= 50,
        // Attribute-specific build auras (Lv. 5, 10, 25)
        'aura_str_obsidian_kinetic' => attrLv('strength') >= 5,
        'aura_str_titan_flare' => attrLv('strength') >= 10,
        'aura_str_colossus_nova' => attrLv('strength') >= 25,
        'aura_int_chronicle_sigils' => attrLv('intelligence') >= 5,
        'aura_int_aether_circuit' => attrLv('intelligence') >= 10,
        'aura_int_omniscient_lattice' => attrLv('intelligence') >= 25,
        'aura_disc_warden_bastion' => attrLv('discipline') >= 5,
        'aura_disc_monolith_pulse' => attrLv('discipline') >= 10,
        'aura_disc_absolute_law' => attrLv('discipline') >= 25,
        'aura_soul_eclipse_veil' => attrLv('soul') >= 5,
        'aura_soul_lunar_serenity' => attrLv('soul') >= 10,
        'aura_soul_celestial_lotus' => attrLv('soul') >= 25,
        'aura_ach_gilded_spire' => attrLv('achievement') >= 5,
        'aura_ach_apex_sovereign' => attrLv('achievement') >= 10,
        'aura_ach_mythic_zenith' => attrLv('achievement') >= 25,
        _ => false,
      };

      if (shouldUnlock) {
        final unlocked = aura.copyWith(unlockedAt: now);
        updated.add(unlocked);
        newlyUnlocked.add(unlocked);
      } else {
        updated.add(aura);
      }
    }

    return (auras: updated, newlyUnlocked: newlyUnlocked);
  }

  /// Evaluates real progression state against purely cosmetic Environment scenes.
  ({List<EnvironmentScene> environments, List<EnvironmentScene> newlyUnlocked})
      evaluateEnvironments({
    required List<EnvironmentScene> currentEnvironments,
    required CharacterProfile character,
    required List<CharacterAttribute> attributes,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    final newlyUnlocked = <EnvironmentScene>[];
    final updated = <EnvironmentScene>[];

    final levelByKey = {for (final a in attributes) a.key: a.level};
    int attrLv(String key) => levelByKey[key] ?? 1;

    for (final env in currentEnvironments) {
      if (env.isUnlocked) {
        updated.add(env);
        continue;
      }

      final shouldUnlock = switch (env.id) {
        'env_moonlit_waterfall' => attrLv('soul') >= 5,
        'env_midnight_library' => attrLv('intelligence') >= 5,
        'env_shadow_dojo' => attrLv('strength') >= 5,
        'env_rainy_shrine' => attrLv('discipline') >= 5,
        'env_hall_of_honors' => attrLv('achievement') >= 5,
        'env_astral_spire' => character.level >= 12,
        _ => env.isStarter,
      };

      if (shouldUnlock) {
        final unlocked = env.copyWith(unlockedAt: now);
        updated.add(unlocked);
        newlyUnlocked.add(unlocked);
      } else {
        updated.add(env);
      }
    }

    return (environments: updated, newlyUnlocked: newlyUnlocked);
  }

  /// Evaluates purely cosmetic Honor Badges based on real completions, levels,
  /// habit streaks, Focus Chamber time, and attribute specialization levels.
  ({List<HonorBadge> badges, List<HonorBadge> newlyUnlocked})
      evaluateHonorBadges({
    required List<HonorBadge> currentBadges,
    required CharacterProfile character,
    required List<CharacterAttribute> attributes,
    required int totalCompletions,
    required int bestHabitStreak,
    required int totalFocusMinutes,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    final levelByKey = {for (final a in attributes) a.key: a.level};
    int attrLv(String key) => levelByKey[key] ?? 1;
    final minAttributeLevel = attributes.isEmpty
        ? 1
        : attributes.fold<int>(
            attributes.first.level,
            (minLv, attr) => attr.level < minLv ? attr.level : minLv,
          );

    final newlyUnlocked = <HonorBadge>[];
    final updated = <HonorBadge>[];

    for (final badge in currentBadges) {
      if (badge.isUnlocked) {
        updated.add(badge);
        continue;
      }

      final shouldUnlock = switch (badge.id) {
        'badge_gatekeeper' => totalCompletions >= 10,
        'badge_riftbreaker' => totalCompletions >= 50,
        'badge_bastion_aegis' => character.level >= 15,
        'badge_astral_crown' => character.level >= 35,
        'badge_iron_streak' => bestHabitStreak >= 3,
        'badge_streak_14' => bestHabitStreak >= 14,
        'badge_streak_30' => bestHabitStreak >= 30,
        'badge_focus_master' => totalFocusMinutes >= 300,
        'badge_fivefold_crest' =>
            attributes.length >= 5 && minAttributeLevel >= 10,
        'badge_str_titan' => attrLv('strength') >= 5,
        'badge_str_apex' => attrLv('strength') >= 20,
        'badge_int_aether' => attrLv('intelligence') >= 5,
        'badge_int_apex' => attrLv('intelligence') >= 20,
        'badge_disc_aegis' => attrLv('discipline') >= 5,
        'badge_disc_apex' => attrLv('discipline') >= 20,
        'badge_soul_lotus' => attrLv('soul') >= 5,
        'badge_soul_apex' => attrLv('soul') >= 20,
        'badge_ach_laurel' => attrLv('achievement') >= 5,
        'badge_ach_apex' => attrLv('achievement') >= 20,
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
      actualDelta: xpToAdd,
    );
  }

  _LevelCalculation _deductXp({
    required int startLevel,
    required int startCurrentXp,
    required int startTotalXp,
    required int xpToDeduct,
    required int Function(int level) thresholdForLevel,
  }) {
    var level = startLevel < 1 ? 1 : startLevel;
    var currentXp = startCurrentXp < 0 ? 0 : startCurrentXp;
    var remaining = xpToDeduct < 0 ? 0 : xpToDeduct;
    var actualDeducted = 0;

    while (remaining > 0) {
      if (currentXp >= remaining) {
        currentXp -= remaining;
        actualDeducted += remaining;
        remaining = 0;
      } else {
        actualDeducted += currentXp;
        remaining -= currentXp;
        currentXp = 0;
        if (level > 1) {
          level -= 1;
          currentXp = thresholdForLevel(level);
        } else {
          break;
        }
      }
    }

    final nextTotal = (startTotalXp - actualDeducted);
    return _LevelCalculation(
      level: level,
      currentXp: currentXp,
      totalXp: nextTotal < 0 ? 0 : nextTotal,
      actualDelta: actualDeducted,
    );
  }
}
