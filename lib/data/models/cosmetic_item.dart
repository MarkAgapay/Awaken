import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'equipment_slot.dart';

/// Unlockable purely cosmetic item for character appearance & status window flair.
class CosmeticItem {
  const CosmeticItem({
    required this.id,
    required this.name,
    required this.slotType,
    required this.description,
    required this.unlockRequirement,
    required this.accentColorHex,
    required this.iconKey,
    this.unlockedAt,
  });

  final String id;
  final String name;
  final EquipmentSlotType slotType;
  final String description;
  final String unlockRequirement;
  final int accentColorHex;
  final String iconKey;
  final DateTime? unlockedAt;

  bool get isUnlocked => unlockedAt != null;
  Color get accentColor => Color(accentColorHex);

  static List<CosmeticItem> catalog({DateTime? initialUnlockTime}) {
    final starterTime = initialUnlockTime ?? DateTime.now();
    return [
      // Starter default Aura (unlocked immediately)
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
      // Unlockable Auras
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
        id: 'cos_aura_violet',
        name: 'Astral Resonance',
        slotType: EquipmentSlotType.aura,
        description: 'Deep arcane violet aura radiating quiet mastery.',
        unlockRequirement: 'Reach Character Level 5',
        accentColorHex: AppColors.soulHex,
        iconKey: 'soul',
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
      // Unlockable Weapons
      const CosmeticItem(
        id: 'cos_weapon_initiate_blade',
        name: 'Cobalt Edge',
        slotType: EquipmentSlotType.weapon,
        description: 'A sleek dark-steel blade etched with glowing blue runes.',
        unlockRequirement: 'Complete your first Objective',
        accentColorHex: AppColors.disciplineHex,
        iconKey: 'strength',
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
      // Unlockable Attire
      const CosmeticItem(
        id: 'cos_armor_obsidian_coat',
        name: 'Obsidian Coat',
        slotType: EquipmentSlotType.armor,
        description: 'Minimalist nocturnal coat woven with silver-blue seams.',
        unlockRequirement: 'Reach Character Level 2',
        accentColorHex: AppColors.intelligenceHex,
        iconKey: 'discipline',
      ),
      // Unlockable Mantles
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
        id: 'cos_cloak_horizon_shroud',
        name: 'Horizon Shroud',
        slotType: EquipmentSlotType.cloak,
        description: 'Rare mantle claimed by explorers breaching beyond the gate.',
        unlockRequirement: 'Discover a second World Realm',
        accentColorHex: 0xFF22D3A6,
        iconKey: 'star',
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
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.tryParse(json['unlockedAt'] as String)
          : null,
    );
  }
}
