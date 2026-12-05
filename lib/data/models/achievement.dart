/// Tracks cosmetic achievements and unlocked titles derived from real progress.
class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.rewardTitle,
    required this.iconKey,
    this.unlockedAt,
  });

  final String id;
  final String title;
  final String description;
  final String rewardTitle;
  final String iconKey;
  final DateTime? unlockedAt;

  bool get isUnlocked => unlockedAt != null;

  static List<Achievement> defaults() {
    return const [
      Achievement(
        id: 'ach_first_completion',
        title: 'First Awakening',
        description: 'Complete your first registered objective.',
        rewardTitle: 'Initiate of Resolve',
        iconKey: 'bolt',
      ),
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
        id: 'ach_five_completions',
        title: 'Relentless Momentum',
        description: 'Log 5 total activity completions.',
        rewardTitle: 'Unbroken Will',
        iconKey: 'flame',
      ),
      Achievement(
        id: 'ach_char_lv5',
        title: 'Ascendant Aura',
        description: 'Reach Character Level 5 and unlock D-Rank status.',
        rewardTitle: 'D-Rank Vanguard',
        iconKey: 'soul',
      ),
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
        id: 'ach_focus_initiate',
        title: 'Deep Resonance',
        description: 'Complete a Focus Chamber session.',
        rewardTitle: 'Focused Mind',
        iconKey: 'intelligence',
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
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.tryParse(json['unlockedAt'] as String)
          : null,
    );
  }
}
