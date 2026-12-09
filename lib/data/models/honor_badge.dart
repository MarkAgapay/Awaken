import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Purely cosmetic prestige emblem earned through World Trials, Quests,
/// streaks, and attribute-specific specialization trees.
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
      // World & General Mastery Badges
      HonorBadge(
        id: 'badge_gatekeeper',
        name: 'Gatekeeper Crest',
        description: 'Proven resolve at the threshold of the Awakening Gate.',
        unlockRequirement: 'Clear the Trial of Initiation in World',
        iconKey: 'discipline',
        colorHex: 0xFF00E5FF,
      ),
      HonorBadge(
        id: 'badge_riftbreaker',
        name: 'Riftbreaker Seal',
        description: 'Forged from sustained energy inside the Obsidian Rift.',
        unlockRequirement: 'Clear the Rift Surge Contract in World',
        iconKey: 'bolt',
        colorHex: AppColors.disciplineHex,
      ),
      HonorBadge(
        id: 'badge_bastion_aegis',
        name: 'Bastion Aegis',
        description: 'Unshaken emblem of those who breached the Shattered Bastion.',
        unlockRequirement: 'Clear the Bastion Endurance Siege in World',
        iconKey: 'soul',
        colorHex: AppColors.soulHex,
      ),
      HonorBadge(
        id: 'badge_astral_crown',
        name: 'Astral Crown',
        description: 'Celestial sigil earned at the summit of the Astral Spire.',
        unlockRequirement: 'Clear the Ascendant Spire Trial in World',
        iconKey: 'star',
        colorHex: AppColors.achievementHex,
      ),
      HonorBadge(
        id: 'badge_campaign_star',
        name: 'Grand Victor Sigil',
        description: 'Commemorates completing a full multi-milestone Grand Quest.',
        unlockRequirement: 'Complete any Grand Quest campaign',
        iconKey: 'target',
        colorHex: 0xFF22D3A6,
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

      // Attribute-Specific Build Badges (Lv. 5 per Attribute)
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
        id: 'badge_int_aether',
        name: 'Aether Mind Seal',
        description: 'Mark of relentless study, insight, and creative intellect.',
        unlockRequirement: 'Reach Intelligence Level 5',
        iconKey: 'intelligence',
        colorHex: AppColors.intelligenceHex,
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
        id: 'badge_soul_lotus',
        name: 'Lotus Resonance',
        description: 'Serene crest earned through deep emotional and personal growth.',
        unlockRequirement: 'Reach Soul Level 5',
        iconKey: 'soul',
        colorHex: AppColors.soulHex,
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
