import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Purely cosmetic prestige emblem earned through World Trials, Quests,
/// and consistent real-life dedication.
class HonorBadge {
  const HonorBadge({
    required this.id,
    required this.name,
    required this.description,
    required this.unlockRequirement,
    required this.iconKey,
    required this.colorHex,
    this.unlockedAt,
  });

  final String id;
  final String name;
  final String description;
  final String unlockRequirement;
  final String iconKey;
  final int colorHex;
  final DateTime? unlockedAt;

  bool get isUnlocked => unlockedAt != null;
  Color get color => Color(colorHex);

  static List<HonorBadge> catalog() {
    return const [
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
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.tryParse(json['unlockedAt'] as String)
          : null,
    );
  }
}
