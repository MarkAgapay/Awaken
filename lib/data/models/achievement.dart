/// Tracks cosmetic achievements and unlocked titles derived from real progress,
/// including multi-tier milestones and attribute-specific build paths.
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
        rewardTitle: 'D-Rank Vanguard',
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
      // Quests, World, Daily Directives & Focus Multi-Tier Milestones
      // -----------------------------------------------------------------------
      Achievement(
        id: 'ach_first_milestone',
        title: 'Pathfinder',
        description: 'Complete your first Grand Quest milestone.',
        rewardTitle: 'Quest Pathfinder',
        iconKey: 'compass',
      ),
      Achievement(
        id: 'ach_first_quest',
        title: 'Campaign Victor',
        description: 'Complete an entire Grand Quest campaign.',
        rewardTitle: 'Grand Challenger',
        iconKey: 'target',
      ),
      Achievement(
        id: 'ach_three_quests',
        title: 'Conqueror of Paths',
        description: 'Complete 3 Grand Quest campaigns.',
        rewardTitle: 'Campaign Master',
        iconKey: 'target',
      ),
      Achievement(
        id: 'ach_ten_quests',
        title: 'Legend of Ten Summits',
        description: 'Complete 10 Grand Quest campaigns.',
        rewardTitle: 'Summit Sovereign',
        iconKey: 'achievement',
      ),
      Achievement(
        id: 'ach_realm_explorer',
        title: 'Beyond the Gate',
        description: 'Discover a new territory on the World Realm chart.',
        rewardTitle: 'Rift Explorer',
        iconKey: 'star',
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

      // -----------------------------------------------------------------------
      // Attribute-Specific Build Trees (Lv. 3, Lv. 7, Lv. 15)
      // -----------------------------------------------------------------------
      // Strength Build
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

      // Intelligence Build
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

      // Discipline Build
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

      // Soul Build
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

      // Achievement Build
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
