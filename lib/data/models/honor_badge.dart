import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Purely cosmetic prestige emblem earned through real-life objectives,
/// streaks, Focus Chamber mastery, and attribute specialization milestones.
class HonorBadge {
  const HonorBadge({
    required this.id,
    required this.name,
    required this.description,
    required this.unlockRequirement,
    required this.iconKey,
    required this.colorHex,
    this.category = 'general',
    this.unlockedAt,
  });

  final String id;
  final String name;
  final String description;
  final String unlockRequirement;
  final String iconKey;
  final int colorHex;

  /// `'general'` or an attribute key (`'strength'`, `'intelligence'`, etc.).
  final String category;
  final DateTime? unlockedAt;

  bool get isUnlocked => unlockedAt != null;
  Color get color => Color(colorHex);

  static List<HonorBadge> catalog() {
    return const [
      // General Mastery Badges
      HonorBadge(
        id: 'badge_gatekeeper',
        name: 'Gatekeeper Crest',
        description: 'Proven resolve at the threshold of your Awakening.',
        unlockRequirement: 'Log 10 total rewarded completions',
        iconKey: 'discipline',
        colorHex: 0xFF00E5FF,
      ),
      HonorBadge(
        id: 'badge_riftbreaker',
        name: 'Riftbreaker Seal',
        description: 'Forged from sustained energy and relentless execution.',
        unlockRequirement: 'Log 50 total rewarded completions',
        iconKey: 'bolt',
        colorHex: AppColors.disciplineHex,
      ),
      HonorBadge(
        id: 'badge_bastion_aegis',
        name: 'Bastion Aegis',
        description: 'Unshaken emblem of enduring multi-month consistency.',
        unlockRequirement: 'Reach Character Level 15',
        iconKey: 'soul',
        colorHex: AppColors.soulHex,
      ),
      HonorBadge(
        id: 'badge_astral_crown',
        name: 'Astral Crown',
        description: 'Celestial sigil earned at the summit of A-Rank mastery.',
        unlockRequirement: 'Reach Character Level 35 (A-Rank Vanguard)',
        iconKey: 'star',
        colorHex: AppColors.achievementHex,
      ),
      HonorBadge(
        id: 'badge_iron_streak',
        name: 'Ember Consistency',
        description: 'Awarded for sustaining a 3-day habit streak.',
        unlockRequirement: 'Reach a 3-day streak on any Habit',
        iconKey: 'flame',
        colorHex: AppColors.strengthHex,
      ),
      HonorBadge(
        id: 'badge_streak_14',
        name: 'Unbroken Flame',
        description: 'Forged by maintaining a 14-day scheduled habit streak.',
        unlockRequirement: 'Reach a 14-day streak on any Habit',
        iconKey: 'flame',
        colorHex: 0xFFFF8A4C,
      ),
      HonorBadge(
        id: 'badge_streak_30',
        name: 'Solar Oath',
        description: 'Rare crest of a 30-day unbroken routine.',
        unlockRequirement: 'Reach a 30-day streak on any Habit',
        iconKey: 'flame',
        colorHex: 0xFFFACC15,
      ),
      HonorBadge(
        id: 'badge_focus_master',
        name: 'Chrono Sigil',
        description: 'Emblem of deep undistracted concentration.',
        unlockRequirement: 'Accumulate 300 minutes in the Focus Chamber',
        iconKey: 'intelligence',
        colorHex: 0xFF22D3A6,
      ),
      HonorBadge(
        id: 'badge_fivefold_crest',
        name: 'Pentagram Sovereign',
        description: 'Awarded for balancing all five Core Attributes to Level 10.',
        unlockRequirement: 'Reach Level 10 in all 5 attributes',
        iconKey: 'target',
        colorHex: 0xFF38BDF8,
      ),

      // Attribute-Specific Build Badges (Lv. 5 & Lv. 20 per Attribute)
      HonorBadge(
        id: 'badge_str_titan',
        name: 'Crimson Titan Sigil',
        description: 'Emblem of dedicated physical mastery and raw power.',
        unlockRequirement: 'Reach Strength Level 5',
        iconKey: 'strength',
        colorHex: AppColors.strengthHex,
        category: 'strength',
      ),
      HonorBadge(
        id: 'badge_str_apex',
        name: 'Colossus Crest',
        description: 'Apex emblem forged at Strength Level 20.',
        unlockRequirement: 'Reach Strength Level 20',
        iconKey: 'flame',
        colorHex: 0xFFFF4D6D,
        category: 'strength',
      ),
      HonorBadge(
        id: 'badge_int_aether',
        name: 'Aether Mind Seal',
        description: 'Mark of relentless study, insight, and creative intellect.',
        unlockRequirement: 'Reach Intelligence Level 5',
        iconKey: 'intelligence',
        colorHex: AppColors.intelligenceHex,
        category: 'intelligence',
      ),
      HonorBadge(
        id: 'badge_int_apex',
        name: 'Omniscient Codex',
        description: 'Apex emblem earned at Intelligence Level 20.',
        unlockRequirement: 'Reach Intelligence Level 20',
        iconKey: 'book',
        colorHex: 0xFF38BDF8,
        category: 'intelligence',
      ),
      HonorBadge(
        id: 'badge_disc_aegis',
        name: 'Aegis of Order',
        description: 'Symbol of unwavering self-control and structured routines.',
        unlockRequirement: 'Reach Discipline Level 5',
        iconKey: 'discipline',
        colorHex: AppColors.disciplineHex,
        category: 'discipline',
      ),
      HonorBadge(
        id: 'badge_disc_apex',
        name: 'Monolith Crest',
        description: 'Apex emblem earned at Discipline Level 20.',
        unlockRequirement: 'Reach Discipline Level 20',
        iconKey: 'discipline',
        colorHex: 0xFF60A5FA,
        category: 'discipline',
      ),
      HonorBadge(
        id: 'badge_soul_lotus',
        name: 'Lotus Resonance',
        description: 'Serene crest earned through deep emotional and personal growth.',
        unlockRequirement: 'Reach Soul Level 5',
        iconKey: 'soul',
        colorHex: AppColors.soulHex,
        category: 'soul',
      ),
      HonorBadge(
        id: 'badge_soul_apex',
        name: 'Celestial Veil Crest',
        description: 'Apex emblem earned at Soul Level 20.',
        unlockRequirement: 'Reach Soul Level 20',
        iconKey: 'heart',
        colorHex: 0xFFF472B6,
        category: 'soul',
      ),
      HonorBadge(
        id: 'badge_ach_laurel',
        name: 'Sovereign Laurel',
        description: 'Prestigious emblem honoring tangible real-world breakthroughs.',
        unlockRequirement: 'Reach Achievement Level 5',
        iconKey: 'achievement',
        colorHex: AppColors.achievementHex,
        category: 'achievement',
      ),
      HonorBadge(
        id: 'badge_ach_apex',
        name: 'Zenith Crown Seal',
        description: 'Apex emblem earned at Achievement Level 20.',
        unlockRequirement: 'Reach Achievement Level 20',
        iconKey: 'star',
        colorHex: 0xFFFACC15,
        category: 'achievement',
      ),
    ];
  }

  HonorBadge copyWith({DateTime? unlockedAt}) {
    return HonorBadge(
      id: id,
      name: name,
      description: description,
      unlockRequirement: unlockRequirement,
      iconKey: iconKey,
      colorHex: colorHex,
      category: category,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'unlockRequirement': unlockRequirement,
      'iconKey': iconKey,
      'colorHex': colorHex,
      'category': category,
      'unlockedAt': unlockedAt?.toIso8601String(),
    };
  }

  factory HonorBadge.fromJson(Map<String, dynamic> json) {
    return HonorBadge(
      id: json['id'] as String? ?? 'badge_unknown',
      name: json['name'] as String? ?? 'Honor Badge',
      description: json['description'] as String? ?? '',
      unlockRequirement: json['unlockRequirement'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'star',
      colorHex:
          (json['colorHex'] as num?)?.toInt() ?? AppColors.cyan.toARGB32(),
      category: json['category'] as String? ?? 'general',
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.tryParse(json['unlockedAt'] as String)
          : null,
    );
  }
}
