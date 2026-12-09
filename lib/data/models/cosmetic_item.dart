import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'equipment_slot.dart';

/// Unlockable purely cosmetic item for the layered character avatar & status window.
class CosmeticItem {
  const CosmeticItem({
    required this.id,
    required this.name,
    required this.slotType,
    required this.description,
    required this.unlockRequirement,
    required this.accentColorHex,
    required this.iconKey,
    this.category = 'general',
    this.unlockedAt,
  });

  final String id;
  final String name;
  final EquipmentSlotType slotType;
  final String description;
  final String unlockRequirement;
  final int accentColorHex;
  final String iconKey;

  /// `'general'` or an attribute key (`'strength'`, `'intelligence'`, etc.).
  final String category;
  final DateTime? unlockedAt;

  bool get isUnlocked => unlockedAt != null;
  Color get accentColor => Color(accentColorHex);

  static List<CosmeticItem> catalog({DateTime? initialUnlockTime}) {
    final starterTime = initialUnlockTime ?? DateTime.now();
    return [
      // -----------------------------------------------------------------------
      // Starter & General Progression Cosmetics
      // -----------------------------------------------------------------------
      CosmeticItem(
        id: 'cos_aura_azure',
        name: 'Azure Spark',
        slotType: EquipmentSlotType.aura,
        description: 'Standard electric-cyan Awakening resonance.',
        unlockRequirement: 'Default Starter Aura',
        accentColorHex: 0xFF00E5FF,
        iconKey: 'bolt',
        unlockedAt: starterTime,
      ),
      const CosmeticItem(
        id: 'cos_weapon_initiate_blade',
        name: 'Cobalt Edge',
        slotType: EquipmentSlotType.weapon,
        description: 'A sleek dark-steel twin blade etched with glowing blue runes.',
        unlockRequirement: 'Complete your first Objective',
        accentColorHex: AppColors.disciplineHex,
        iconKey: 'strength',
      ),
      const CosmeticItem(
        id: 'cos_armor_obsidian_coat',
        name: 'Obsidian Coat',
        slotType: EquipmentSlotType.armor,
        description: 'Minimalist nocturnal trenchcoat woven with silver-blue seams.',
        unlockRequirement: 'Reach Character Level 2',
        accentColorHex: AppColors.intelligenceHex,
        iconKey: 'discipline',
      ),
      const CosmeticItem(
        id: 'cos_aura_crimson',
        name: 'Ember Pulse Aura',
        slotType: EquipmentSlotType.aura,
        description: 'Crimson kinetic glow forged through relentless effort.',
        unlockRequirement: 'Raise any Attribute to Level 2',
        accentColorHex: AppColors.strengthHex,
        iconKey: 'flame',
      ),
      const CosmeticItem(
        id: 'cos_cloak_rift_mantle',
        name: 'Riftwalker Mantle',
        slotType: EquipmentSlotType.cloak,
        description: 'Flowing shadow mantle symbolizing unbroken consistency.',
        unlockRequirement: 'Log 5 total completions',
        accentColorHex: 0xFF38BDF8,
        iconKey: 'compass',
      ),
      const CosmeticItem(
        id: 'cos_aura_violet',
        name: 'Astral Resonance',
        slotType: EquipmentSlotType.aura,
        description: 'Deep arcane violet aura radiating quiet mastery.',
        unlockRequirement: 'Reach Character Level 5',
        accentColorHex: AppColors.soulHex,
        iconKey: 'soul',
      ),
      const CosmeticItem(
        id: 'cos_weapon_sovereign_lance',
        name: 'Vanguard Relic',
        slotType: EquipmentSlotType.weapon,
        description: 'Ceremonial energy lance awarded for long-term resolve.',
        unlockRequirement: 'Complete 1 Grand Quest',
        accentColorHex: AppColors.achievementHex,
        iconKey: 'achievement',
      ),
      const CosmeticItem(
        id: 'cos_cloak_horizon_shroud',
        name: 'Horizon Shroud',
        slotType: EquipmentSlotType.cloak,
        description: 'Rare emerald-trimmed mantle claimed by world explorers.',
        unlockRequirement: 'Discover a second World Realm',
        accentColorHex: 0xFF22D3A6,
        iconKey: 'star',
      ),
      const CosmeticItem(
        id: 'cos_aura_sovereign_gold',
        name: 'Sovereign Gold Aura',
        slotType: EquipmentSlotType.aura,
        description: 'Radiant golden resonance earned through complete daily mastery.',
        unlockRequirement: 'Complete a Daily Directive Full Clear',
        accentColorHex: AppColors.achievementHex,
        iconKey: 'achievement',
      ),
      const CosmeticItem(
        id: 'cos_armor_sovereign_regalia',
        name: 'Sovereign Regalia',
        slotType: EquipmentSlotType.armor,
        description: 'High-collar ceremonial armor plated in midnight obsidian and gold.',
        unlockRequirement: 'Reach Character Level 22 (B-Rank Ascendant)',
        accentColorHex: AppColors.achievementHex,
        iconKey: 'star',
      ),

      // -----------------------------------------------------------------------
      // Attribute-Specific Build Cosmetics (Lv. 5 & Lv. 10 per Attribute)
      // -----------------------------------------------------------------------
      // Strength Build
      const CosmeticItem(
        id: 'cos_weapon_titan_greatsword',
        name: 'Obsidian Greatsword',
        slotType: EquipmentSlotType.weapon,
        description: 'Colossal forged blade pulsing with crimson kinetic lines.',
        unlockRequirement: 'Reach Strength Level 5',
        accentColorHex: AppColors.strengthHex,
        iconKey: 'strength',
        category: 'strength',
      ),
      const CosmeticItem(
        id: 'cos_aura_berserker_flare',
        name: 'Titan Flare Aura',
        slotType: EquipmentSlotType.aura,
        description: 'Blazing ember vortex exclusive to Strength-focused builds.',
        unlockRequirement: 'Reach Strength Level 10',
        accentColorHex: 0xFFFF8A4C,
        iconKey: 'flame',
        category: 'strength',
      ),

      // Intelligence Build
      const CosmeticItem(
        id: 'cos_weapon_chronicle_grimoire',
        name: 'Chronicle Grimoire',
        slotType: EquipmentSlotType.weapon,
        description: 'Floating holographic codex orbiting your silhouette in cyan sigils.',
        unlockRequirement: 'Reach Intelligence Level 5',
        accentColorHex: AppColors.intelligenceHex,
        iconKey: 'book',
        category: 'intelligence',
      ),
      const CosmeticItem(
        id: 'cos_armor_sage_trenchcoat',
        name: 'Aether Sage Coat',
        slotType: EquipmentSlotType.armor,
        description: 'High-tech scholar coat lined with luminous circuit embroidery.',
        unlockRequirement: 'Reach Intelligence Level 10',
        accentColorHex: 0xFF38BDF8,
        iconKey: 'intelligence',
        category: 'intelligence',
      ),

      // Discipline Build
      const CosmeticItem(
        id: 'cos_armor_warden_platecoat',
        name: 'Warden Platecoat',
        slotType: EquipmentSlotType.armor,
        description: 'Structured cobalt shoulder armor and fortified guard coat.',
        unlockRequirement: 'Reach Discipline Level 5',
        accentColorHex: AppColors.disciplineHex,
        iconKey: 'discipline',
        category: 'discipline',
      ),
      const CosmeticItem(
        id: 'cos_cloak_monolith_cloak',
        name: 'Monolith Mantle',
        slotType: EquipmentSlotType.cloak,
        description: 'Heavy sentinel drape awarded for unyielding consistency.',
        unlockRequirement: 'Reach Discipline Level 10',
        accentColorHex: 0xFF60A5FA,
        iconKey: 'discipline',
        category: 'discipline',
      ),

      // Soul Build
      const CosmeticItem(
        id: 'cos_cloak_eclipse_shroud',
        name: 'Eclipse Shroud',
        slotType: EquipmentSlotType.cloak,
        description: 'Ethereal violet veil drifting behind masters of inner calm.',
        unlockRequirement: 'Reach Soul Level 5',
        accentColorHex: AppColors.soulHex,
        iconKey: 'soul',
        category: 'soul',
      ),
      const CosmeticItem(
        id: 'cos_aura_lunar_serenity',
        name: 'Lunar Serenity Aura',
        slotType: EquipmentSlotType.aura,
        description: 'Tranquil amethyst-rose halo radiating deep clarity.',
        unlockRequirement: 'Reach Soul Level 10',
        accentColorHex: 0xFFF472B6,
        iconKey: 'heart',
        category: 'soul',
      ),

      // Achievement Build
      const CosmeticItem(
        id: 'cos_weapon_sovereign_halberd',
        name: 'Sovereign Halberd',
        slotType: EquipmentSlotType.weapon,
        description: 'Gilded polearm carried by relentless goal conquerors.',
        unlockRequirement: 'Reach Achievement Level 5',
        accentColorHex: AppColors.achievementHex,
        iconKey: 'achievement',
        category: 'achievement',
      ),
      const CosmeticItem(
        id: 'cos_cloak_apex_banner',
        name: 'Apex Sovereign Cape',
        slotType: EquipmentSlotType.cloak,
        description: 'Ceremonial gold-trimmed war cloak signifying pinnacle accomplishments.',
        unlockRequirement: 'Reach Achievement Level 10',
        accentColorHex: 0xFFFBBF24,
        iconKey: 'star',
        category: 'achievement',
      ),
    ];
  }

  CosmeticItem copyWith({DateTime? unlockedAt}) {
    return CosmeticItem(
      id: id,
      name: name,
      slotType: slotType,
      description: description,
      unlockRequirement: unlockRequirement,
      accentColorHex: accentColorHex,
      iconKey: iconKey,
      category: category,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'slotType': slotType.name,
      'description': description,
      'unlockRequirement': unlockRequirement,
      'accentColorHex': accentColorHex,
      'iconKey': iconKey,
      'category': category,
      'unlockedAt': unlockedAt?.toIso8601String(),
    };
  }

  factory CosmeticItem.fromJson(Map<String, dynamic> json) {
    final slotType = EquipmentSlotType.values.firstWhere(
      (t) => t.name == json['slotType'],
      orElse: () => EquipmentSlotType.aura,
    );
    return CosmeticItem(
      id: json['id'] as String? ?? 'cos_unknown',
      name: json['name'] as String? ?? 'Cosmetic',
      slotType: slotType,
      description: json['description'] as String? ?? '',
      unlockRequirement: json['unlockRequirement'] as String? ?? '',
      accentColorHex:
          (json['accentColorHex'] as num?)?.toInt() ?? AppColors.cyan.toARGB32(),
      iconKey: json['iconKey'] as String? ?? 'star',
      category: json['category'] as String? ?? 'general',
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.tryParse(json['unlockedAt'] as String)
          : null,
    );
  }
}
