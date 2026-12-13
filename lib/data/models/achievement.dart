import 'package:flutter/material.dart';

/// Prestige & significance tier for unlocked character titles and milestones.
enum TitleRarity {
  starter,
  forged,
  ascendant,
  sovereign,
}

extension TitleRarityDisplay on TitleRarity {
  String get label => switch (this) {
        TitleRarity.starter => 'STARTER',
        TitleRarity.forged => 'FORGED',
        TitleRarity.ascendant => 'ASCENDANT',
        TitleRarity.sovereign => 'SOVEREIGN',
      };

  String get subtitle => switch (this) {
        TitleRarity.starter => 'Common',
        TitleRarity.forged => 'Rare',
        TitleRarity.ascendant => 'Epic',
        TitleRarity.sovereign => 'Mythic',
      };

  int get rankOrder => switch (this) {
        TitleRarity.starter => 0,
        TitleRarity.forged => 1,
        TitleRarity.ascendant => 2,
        TitleRarity.sovereign => 3,
      };

  Color get color => switch (this) {
        TitleRarity.starter => const Color(0xFF94A3B8), // Slate Silver
        TitleRarity.forged => const Color(0xFF38BDF8), // Steel Azure
        TitleRarity.ascendant => const Color(0xFFC084FC), // Arcane Violet
        TitleRarity.sovereign => const Color(0xFFF5B841), // Sovereign Gold
      };

  IconData get badgeIcon => switch (this) {
        TitleRarity.starter => Icons.circle_outlined,
        TitleRarity.forged => Icons.hexagon_outlined,
        TitleRarity.ascendant => Icons.diamond_outlined,
        TitleRarity.sovereign => Icons.auto_awesome_rounded,
      };
}

/// Tracks cosmetic achievements and unlocked titles derived from real progress,
/// including multi-tier, long-term, and attribute-specific milestones.
class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.rewardTitle,
    required this.iconKey,
    this.category = 'general',
    this.unlockedAt,
  });

  final String id;
  final String title;
  final String description;
  final String rewardTitle;
  final String iconKey;

  /// `'general'` or an attribute key (`'strength'`, `'intelligence'`, etc.).
  final String category;
  final DateTime? unlockedAt;

  bool get isUnlocked => unlockedAt != null;

  /// Derives the title/milestone's significance tier cleanly from its milestone ID.
  TitleRarity get rarity => rarityForAchievementId(id);

  static TitleRarity rarityForAchievementId(String id) {
    // Sovereign (Mythic): Pinnacle volume, high ranks, 100d streak, Lv. 40–50 attribute apex
    if (id == 'ach_500_completions' ||
        id == 'ach_1000_completions' ||
        id == 'ach_char_lv35' ||
        id == 'ach_char_lv50' ||
        id == 'ach_streak_100' ||
        id == 'ach_balance_lv30' ||
        id == 'ach_focus_1800' ||
        id.endsWith('_lv40') ||
        id.endsWith('_lv50')) {
      return TitleRarity.sovereign;
    }

    // Ascendant (Epic): Major long-term milestones, C/B-Rank, 30d streak, Lv. 7–25 attribute trees
    if (id == 'ach_100_completions' ||
        id == 'ach_250_completions' ||
        id == 'ach_char_lv12' ||
        id == 'ach_char_lv22' ||
        id == 'ach_streak_30' ||
        id == 'ach_balance_lv15' ||
        id == 'ach_daily_30' ||
        id == 'ach_focus_600' ||
        id.endsWith('_lv7') ||
        id.endsWith('_lv15') ||
        id.endsWith('_lv25')) {
      return TitleRarity.ascendant;
    }

    // Forged (Rare): Sustained early-mid progress, D-Rank, 7d streak, Lv. 3 attribute builds
    if (id == 'ach_five_completions' ||
        id == 'ach_25_completions' ||
        id == 'ach_char_lv5' ||
        id == 'ach_streak_7' ||
        id == 'ach_balance_lv5' ||
        id == 'ach_daily_7' ||
        id == 'ach_focus_120' ||
        id.endsWith('_lv3')) {
      return TitleRarity.forged;
    }

    // Starter (Common): Onboarding / first-step milestones
    return TitleRarity.starter;
  }

  static TitleRarity rarityForTitle(
    String title,
    List<Achievement> achievements,
  ) {
    for (final ach in achievements) {
      if (ach.rewardTitle == title) return ach.rarity;
    }
    return TitleRarity.starter;
  }

  static List<Achievement> defaults() {
    return const [
      // -----------------------------------------------------------------------
      // Multi-Tier Completion Volume Milestones
      // -----------------------------------------------------------------------
      Achievement(
        id: 'ach_first_completion',
        title: 'First Awakening',
        description: 'Complete your first registered objective.',
        rewardTitle: 'Initiate of Resolve',
        iconKey: 'bolt',
      ),
      Achievement(
        id: 'ach_five_completions',
        title: 'Relentless Momentum',
        description: 'Log 5 total rewarded completions.',
        rewardTitle: 'Unbroken Will',
        iconKey: 'flame',
      ),
      Achievement(
        id: 'ach_25_completions',
        title: 'Forged in Habit',
        description: 'Log 25 total rewarded completions.',
        rewardTitle: 'Tempered Strider',
        iconKey: 'flame',
      ),
      Achievement(
        id: 'ach_100_completions',
        title: 'Centurion of Discipline',
        description: 'Log 100 total rewarded completions.',
        rewardTitle: 'Iron Centurion',
        iconKey: 'discipline',
      ),
      Achievement(
        id: 'ach_250_completions',
        title: 'Eternal Engine',
        description: 'Log 250 total rewarded completions.',
        rewardTitle: 'Relentless Paragon',
        iconKey: 'star',
      ),
      Achievement(
        id: 'ach_500_completions',
        title: 'Five Hundred Victories',
        description: 'Log 500 total rewarded completions.',
        rewardTitle: 'Vanguard Legend',
        iconKey: 'achievement',
      ),
      Achievement(
        id: 'ach_1000_completions',
        title: 'Millennium Ascendant',
        description: 'Log 1,000 total rewarded completions.',
        rewardTitle: 'Immortal Strider',
        iconKey: 'star',
      ),

      // -----------------------------------------------------------------------
      // Multi-Tier Character Level Milestones
      // -----------------------------------------------------------------------
      Achievement(
        id: 'ach_attribute_lv2',
        title: 'Focused Refinement',
        description: 'Elevate any core attribute to Level 2.',
        rewardTitle: 'Honed Vessel',
        iconKey: 'star',
      ),
      Achievement(
        id: 'ach_char_lv2',
        title: 'Threshold Broken',
        description: 'Reach Character Level 2 through real-life actions.',
        rewardTitle: 'Threshold Breaker',
        iconKey: 'achievement',
      ),
      Achievement(
        id: 'ach_char_lv5',
        title: 'Ascendant Aura',
        description: 'Reach Character Level 5 and unlock D-Rank status.',
        rewardTitle: 'D-Rank Initiate',
        iconKey: 'soul',
      ),
      Achievement(
        id: 'ach_char_lv12',
        title: 'Warden Ascension',
        description: 'Reach Character Level 12 and attain C-Rank Warden.',
        rewardTitle: 'C-Rank Warden',
        iconKey: 'discipline',
      ),
      Achievement(
        id: 'ach_char_lv22',
        title: 'Ascendant Peak',
        description: 'Reach Character Level 22 and attain B-Rank Ascendant.',
        rewardTitle: 'B-Rank Ascendant',
        iconKey: 'bolt',
      ),
      Achievement(
        id: 'ach_char_lv35',
        title: 'A-Rank Vanguard',
        description: 'Reach Character Level 35 through sustained real-life mastery.',
        rewardTitle: 'A-Rank Vanguard',
        iconKey: 'achievement',
      ),
      Achievement(
        id: 'ach_char_lv50',
        title: 'Sovereign Awakening',
        description: 'Reach Character Level 50 and ascend to S-Rank Sovereign.',
        rewardTitle: 'S-Rank Sovereign',
        iconKey: 'star',
      ),

      // -----------------------------------------------------------------------
      // Habit Streaks, Balanced Builds, Daily Directives & Focus Chamber
      // -----------------------------------------------------------------------
      Achievement(
        id: 'ach_streak_7',
        title: 'Seven-Day Resolve',
        description: 'Sustain a 7-day scheduled streak on any Habit.',
        rewardTitle: 'Riftwalker',
        iconKey: 'compass',
      ),
      Achievement(
        id: 'ach_streak_30',
        title: 'Lunar Consistency',
        description: 'Sustain a 30-day scheduled streak on any Habit.',
        rewardTitle: 'Iron Vanguard',
        iconKey: 'flame',
      ),
      Achievement(
        id: 'ach_streak_100',
        title: 'Century of Flame',
        description: 'Sustain a 100-day scheduled streak on any Habit.',
        rewardTitle: 'Eternal Flamebearer',
        iconKey: 'star',
      ),
      Achievement(
        id: 'ach_balance_lv5',
        title: 'Fivefold Harmony I',
        description: 'Elevate all five attributes to at least Level 5.',
        rewardTitle: 'Harmonized Vessel',
        iconKey: 'target',
      ),
      Achievement(
        id: 'ach_balance_lv15',
        title: 'Fivefold Mastery II',
        description: 'Elevate all five attributes to at least Level 15.',
        rewardTitle: 'Apex Polymath',
        iconKey: 'star',
      ),
      Achievement(
        id: 'ach_balance_lv30',
        title: 'Sovereign Equilibrium III',
        description: 'Elevate all five attributes to at least Level 30.',
        rewardTitle: 'True Monarch',
        iconKey: 'achievement',
      ),
      Achievement(
        id: 'ach_daily_clear',
        title: 'Daily Awakening',
        description: 'Claim a full Daily System Directive clear.',
        rewardTitle: 'System Disciple',
        iconKey: 'bolt',
      ),
      Achievement(
        id: 'ach_daily_7',
        title: 'Seven-Day Protocol',
        description: 'Claim 7 full Daily System Directive clears.',
        rewardTitle: 'Protocol Keeper',
        iconKey: 'discipline',
      ),
      Achievement(
        id: 'ach_daily_30',
        title: 'Moon of Discipline',
        description: 'Claim 30 full Daily System Directive clears.',
        rewardTitle: 'System Arbiter',
        iconKey: 'star',
      ),
      Achievement(
        id: 'ach_focus_initiate',
        title: 'Deep Resonance',
        description: 'Complete a Focus Chamber session.',
        rewardTitle: 'Focused Mind',
        iconKey: 'intelligence',
      ),
      Achievement(
        id: 'ach_focus_120',
        title: 'Chamber Adept',
        description: 'Accumulate 120 minutes (2 hours) in the Focus Chamber.',
        rewardTitle: 'Time Weaver',
        iconKey: 'intelligence',
      ),
      Achievement(
        id: 'ach_focus_600',
        title: 'Monolith of Concentration',
        description: 'Accumulate 600 minutes (10 hours) in the Focus Chamber.',
        rewardTitle: 'Grand Savant',
        iconKey: 'soul',
      ),
      Achievement(
        id: 'ach_focus_1800',
        title: 'Timeless Citadel',
        description: 'Accumulate 1,800 minutes (30 hours) in the Focus Chamber.',
        rewardTitle: 'Astral Chronomancer',
        iconKey: 'star',
      ),

      // -----------------------------------------------------------------------
      // Attribute-Specific High-Difficulty Trees (Lv. 3, 7, 15, 25, 40, 50)
      // -----------------------------------------------------------------------
      // Strength
      Achievement(
        id: 'ach_str_lv3',
        title: 'Iron Frame I',
        description: 'Reach Strength Level 3.',
        rewardTitle: 'Iron Contender',
        iconKey: 'strength',
        category: 'strength',
      ),
      Achievement(
        id: 'ach_str_lv7',
        title: 'Titan Pulse II',
        description: 'Reach Strength Level 7.',
        rewardTitle: 'Crimson Juggernaut',
        iconKey: 'strength',
        category: 'strength',
      ),
      Achievement(
        id: 'ach_str_lv15',
        title: 'Apex Physique III',
        description: 'Reach Strength Level 15.',
        rewardTitle: 'Titan Forged',
        iconKey: 'strength',
        category: 'strength',
      ),
      Achievement(
        id: 'ach_str_lv25',
        title: 'Obsidian Colossus IV',
        description: 'Reach Strength Level 25.',
        rewardTitle: 'Obsidian Titan',
        iconKey: 'flame',
        category: 'strength',
      ),
      Achievement(
        id: 'ach_str_lv40',
        title: 'Unstoppable Force V',
        description: 'Reach Strength Level 40.',
        rewardTitle: 'Colossus Breaker',
        iconKey: 'flame',
        category: 'strength',
      ),
      Achievement(
        id: 'ach_str_lv50',
        title: 'Sovereign of Might VI',
        description: 'Reach Strength Level 50.',
        rewardTitle: 'Monarch of Iron',
        iconKey: 'star',
        category: 'strength',
      ),

      // Intelligence
      Achievement(
        id: 'ach_int_lv3',
        title: 'Arcane Mind I',
        description: 'Reach Intelligence Level 3.',
        rewardTitle: 'Arcane Scholar',
        iconKey: 'intelligence',
        category: 'intelligence',
      ),
      Achievement(
        id: 'ach_int_lv7',
        title: 'Aether Strategist II',
        description: 'Reach Intelligence Level 7.',
        rewardTitle: 'Chronicle Sage',
        iconKey: 'intelligence',
        category: 'intelligence',
      ),
      Achievement(
        id: 'ach_int_lv15',
        title: 'Omniscient Architect III',
        description: 'Reach Intelligence Level 15.',
        rewardTitle: 'Grand Architect',
        iconKey: 'intelligence',
        category: 'intelligence',
      ),
      Achievement(
        id: 'ach_int_lv25',
        title: 'Aether Codex IV',
        description: 'Reach Intelligence Level 25.',
        rewardTitle: 'Chronicle Grandmaster',
        iconKey: 'book',
        category: 'intelligence',
      ),
      Achievement(
        id: 'ach_int_lv40',
        title: 'Astral Polymath V',
        description: 'Reach Intelligence Level 40.',
        rewardTitle: 'Luminous Savant',
        iconKey: 'intelligence',
        category: 'intelligence',
      ),
      Achievement(
        id: 'ach_int_lv50',
        title: 'Sovereign of Mind VI',
        description: 'Reach Intelligence Level 50.',
        rewardTitle: 'Monarch of Wisdom',
        iconKey: 'star',
        category: 'intelligence',
      ),

      // Discipline
      Achievement(
        id: 'ach_disc_lv3',
        title: 'Steadfast Vow I',
        description: 'Reach Discipline Level 3.',
        rewardTitle: 'Iron Sentinel',
        iconKey: 'discipline',
        category: 'discipline',
      ),
      Achievement(
        id: 'ach_disc_lv7',
        title: 'Bastion Will II',
        description: 'Reach Discipline Level 7.',
        rewardTitle: 'Oathbound Knight',
        iconKey: 'discipline',
        category: 'discipline',
      ),
      Achievement(
        id: 'ach_disc_lv15',
        title: 'Unshakeable Law III',
        description: 'Reach Discipline Level 15.',
        rewardTitle: 'Unbroken Warden',
        iconKey: 'discipline',
        category: 'discipline',
      ),
      Achievement(
        id: 'ach_disc_lv25',
        title: 'Monolith Resolve IV',
        description: 'Reach Discipline Level 25.',
        rewardTitle: 'Monolith Arbiter',
        iconKey: 'discipline',
        category: 'discipline',
      ),
      Achievement(
        id: 'ach_disc_lv40',
        title: 'Eternal Order V',
        description: 'Reach Discipline Level 40.',
        rewardTitle: 'Bastion Sovereign',
        iconKey: 'discipline',
        category: 'discipline',
      ),
      Achievement(
        id: 'ach_disc_lv50',
        title: 'Sovereign of Order VI',
        description: 'Reach Discipline Level 50.',
        rewardTitle: 'Monarch of Will',
        iconKey: 'star',
        category: 'discipline',
      ),

      // Soul
      Achievement(
        id: 'ach_soul_lv3',
        title: 'Inner Clarity I',
        description: 'Reach Soul Level 3.',
        rewardTitle: 'Quiet Tempest',
        iconKey: 'soul',
        category: 'soul',
      ),
      Achievement(
        id: 'ach_soul_lv7',
        title: 'Harmonic Spirit II',
        description: 'Reach Soul Level 7.',
        rewardTitle: 'Eclipse Seer',
        iconKey: 'soul',
        category: 'soul',
      ),
      Achievement(
        id: 'ach_soul_lv15',
        title: 'Transcendent Core III',
        description: 'Reach Soul Level 15.',
        rewardTitle: 'Astral Mystic',
        iconKey: 'soul',
        category: 'soul',
      ),
      Achievement(
        id: 'ach_soul_lv25',
        title: 'Lunar Serenity IV',
        description: 'Reach Soul Level 25.',
        rewardTitle: 'Eclipse Transcendent',
        iconKey: 'heart',
        category: 'soul',
      ),
      Achievement(
        id: 'ach_soul_lv40',
        title: 'Radiant Spirit V',
        description: 'Reach Soul Level 40.',
        rewardTitle: 'Celestial Oracle',
        iconKey: 'soul',
        category: 'soul',
      ),
      Achievement(
        id: 'ach_soul_lv50',
        title: 'Sovereign of Spirit VI',
        description: 'Reach Soul Level 50.',
        rewardTitle: 'Monarch of Serenity',
        iconKey: 'star',
        category: 'soul',
      ),

      // Achievement (5th attribute)
      Achievement(
        id: 'ach_ach_lv3',
        title: 'Trailblazer I',
        description: 'Reach Achievement Level 3.',
        rewardTitle: 'Apex Hunter',
        iconKey: 'achievement',
        category: 'achievement',
      ),
      Achievement(
        id: 'ach_ach_lv7',
        title: 'Crowned Victor II',
        description: 'Reach Achievement Level 7.',
        rewardTitle: 'Gilded Champion',
        iconKey: 'achievement',
        category: 'achievement',
      ),
      Achievement(
        id: 'ach_ach_lv15',
        title: 'Living Legend III',
        description: 'Reach Achievement Level 15.',
        rewardTitle: 'Crown Sovereign',
        iconKey: 'achievement',
        category: 'achievement',
      ),
      Achievement(
        id: 'ach_ach_lv25',
        title: 'Apex Banner IV',
        description: 'Reach Achievement Level 25.',
        rewardTitle: 'Apex Conqueror',
        iconKey: 'star',
        category: 'achievement',
      ),
      Achievement(
        id: 'ach_ach_lv40',
        title: 'Zenith Strider V',
        description: 'Reach Achievement Level 40.',
        rewardTitle: 'Mythic Vanguard',
        iconKey: 'achievement',
        category: 'achievement',
      ),
      Achievement(
        id: 'ach_ach_lv50',
        title: 'Sovereign of Triumph VI',
        description: 'Reach Achievement Level 50.',
        rewardTitle: 'Monarch of Glory',
        iconKey: 'star',
        category: 'achievement',
      ),
    ];
  }

  Achievement copyWith({DateTime? unlockedAt}) {
    return Achievement(
      id: id,
      title: title,
      description: description,
      rewardTitle: rewardTitle,
      iconKey: iconKey,
      category: category,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'rewardTitle': rewardTitle,
      'iconKey': iconKey,
      'category': category,
      'unlockedAt': unlockedAt?.toIso8601String(),
    };
  }

  factory Achievement.fromJson(Map<String, dynamic> json) {
    return Achievement(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Achievement',
      description: json['description'] as String? ?? '',
      rewardTitle: json['rewardTitle'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'star',
      category: json['category'] as String? ?? 'general',
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.tryParse(json['unlockedAt'] as String)
          : null,
    );
  }
}
