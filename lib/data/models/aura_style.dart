import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Visual energy motif rendered behind and around the anatomical silhouette.
enum AuraPattern {
  spark,
  ember,
  astral,
  sovereign,
  orbital,
  bastion,
  eclipse,
  zenith,
}

/// Purely cosmetic character Aura unlocked through real-life progression.
///
/// Replaces legacy physical equipment items by folding all creative themes
/// into radiant energy styles around the anatomical silhouette.
class AuraStyle {
  const AuraStyle({
    required this.id,
    required this.name,
    required this.description,
    required this.unlockRequirement,
    required this.accentColorHex,
    required this.secondaryColorHex,
    required this.iconKey,
    this.pattern = AuraPattern.spark,
    this.category = 'general',
    this.unlockedAt,
  });

  static const String defaultAuraId = 'aura_azure_spark';

  final String id;
  final String name;
  final String description;
  final String unlockRequirement;
  final int accentColorHex;
  final int secondaryColorHex;
  final String iconKey;
  final AuraPattern pattern;

  /// `'general'` or an attribute key (`'strength'`, `'intelligence'`, etc.).
  final String category;
  final DateTime? unlockedAt;

  bool get isUnlocked => unlockedAt != null;
  Color get accentColor => Color(accentColorHex);
  Color get secondaryColor => Color(secondaryColorHex);

  static List<AuraStyle> catalog({DateTime? initialUnlockTime}) {
    final starterTime = initialUnlockTime ?? DateTime.now();
    return [
      // -----------------------------------------------------------------------
      // General Progression Auras (including evolved themes from legacy gear)
      // -----------------------------------------------------------------------
      AuraStyle(
        id: defaultAuraId,
        name: 'Azure Spark',
        description: 'Standard electric-cyan Awakening resonance.',
        unlockRequirement: 'Default Starter Aura',
        accentColorHex: 0xFF00E5FF,
        secondaryColorHex: 0xFF2E8BFF,
        iconKey: 'bolt',
        pattern: AuraPattern.spark,
        unlockedAt: starterTime,
      ),
      const AuraStyle(
        id: 'aura_cobalt_edge',
        name: 'Cobalt Edge Resonance',
        description: 'Sharp cobalt kinetic arcs pulsing from your first triumph.',
        unlockRequirement: 'Complete your first objective',
        accentColorHex: AppColors.disciplineHex,
        secondaryColorHex: 0xFF00E5FF,
        iconKey: 'bolt',
        pattern: AuraPattern.spark,
      ),
      const AuraStyle(
        id: 'aura_ember_pulse',
        name: 'Ember Pulse Aura',
        description: 'Crimson kinetic glow forged through relentless effort.',
        unlockRequirement: 'Raise any Attribute to Level 2',
        accentColorHex: AppColors.strengthHex,
        secondaryColorHex: 0xFFFF8A4C,
        iconKey: 'flame',
        pattern: AuraPattern.ember,
      ),
      const AuraStyle(
        id: 'aura_obsidian_nocturne',
        name: 'Obsidian Nocturne',
        description: 'Sleek silver-blue nocturnal mist circling an awakened frame.',
        unlockRequirement: 'Reach Character Level 2',
        accentColorHex: 0xFF38BDF8,
        secondaryColorHex: 0xFF1E3A8A,
        iconKey: 'discipline',
        pattern: AuraPattern.eclipse,
      ),
      const AuraStyle(
        id: 'aura_riftwalker_drift',
        name: 'Riftwalker Drift',
        description: 'Flowing dimensional currents honoring unbroken consistency.',
        unlockRequirement: 'Log 5 total completions',
        accentColorHex: 0xFF38BDF8,
        secondaryColorHex: 0xFF6366F1,
        iconKey: 'compass',
        pattern: AuraPattern.orbital,
      ),
      const AuraStyle(
        id: 'aura_astral_resonance',
        name: 'Astral Resonance',
        description: 'Deep arcane violet halo radiating quiet D-Rank mastery.',
        unlockRequirement: 'Reach Character Level 5',
        accentColorHex: AppColors.soulHex,
        secondaryColorHex: 0xFF6366F1,
        iconKey: 'soul',
        pattern: AuraPattern.astral,
      ),
      const AuraStyle(
        id: 'aura_horizon_emerald',
        name: 'Horizon Shroud Aura',
        description: 'Luminous emerald currents claimed by persistent challengers.',
        unlockRequirement: 'Log 25 total completions',
        accentColorHex: 0xFF22D3A6,
        secondaryColorHex: 0xFF00D4FF,
        iconKey: 'star',
        pattern: AuraPattern.orbital,
      ),
      const AuraStyle(
        id: 'aura_sovereign_gold',
        name: 'Sovereign Gold Aura',
        description: 'Radiant golden resonance earned through a Daily Directive Full Clear.',
        unlockRequirement: 'Complete a Daily Directive Full Clear',
        accentColorHex: AppColors.achievementHex,
        secondaryColorHex: 0xFFFDE047,
        iconKey: 'achievement',
        pattern: AuraPattern.sovereign,
      ),
      const AuraStyle(
        id: 'aura_vanguard_radiance',
        name: 'Vanguard Radiance',
        description: 'Ceremonial azure-gold energy spire marking C-Rank Warden ascent.',
        unlockRequirement: 'Reach Character Level 12 (C-Rank Warden)',
        accentColorHex: 0xFF60A5FA,
        secondaryColorHex: AppColors.achievementHex,
        iconKey: 'target',
        pattern: AuraPattern.bastion,
      ),
      const AuraStyle(
        id: 'aura_sovereign_regalia',
        name: 'Sovereign Regalia Halo',
        description: 'Royal obsidian-and-gold double halo of B-Rank Ascendants.',
        unlockRequirement: 'Reach Character Level 22 (B-Rank Ascendant)',
        accentColorHex: 0xFFF5B841,
        secondaryColorHex: 0xFF818CF8,
        iconKey: 'star',
        pattern: AuraPattern.sovereign,
      ),
      const AuraStyle(
        id: 'aura_monarch_zenith',
        name: 'Monarch Zenith Aura',
        description: 'Transcendent twin-ring S-Rank Sovereign energy storm.',
        unlockRequirement: 'Reach Character Level 50 (S-Rank Sovereign)',
        accentColorHex: 0xFF00E5FF,
        secondaryColorHex: 0xFFF5B841,
        iconKey: 'star',
        pattern: AuraPattern.zenith,
      ),

      // -----------------------------------------------------------------------
      // Attribute-Specific Build Auras (Lv. 5, Lv. 10, Lv. 25 per Attribute)
      // -----------------------------------------------------------------------
      // Strength
      const AuraStyle(
        id: 'aura_str_obsidian_kinetic',
        name: 'Obsidian Kinetic Surge',
        description: 'Forged crimson shock-lines radiating raw physical power.',
        unlockRequirement: 'Reach Strength Level 5',
        accentColorHex: AppColors.strengthHex,
        secondaryColorHex: 0xFFFF8A4C,
        iconKey: 'strength',
        pattern: AuraPattern.ember,
        category: 'strength',
      ),
      const AuraStyle(
        id: 'aura_str_titan_flare',
        name: 'Titan Flare Aura',
        description: 'Blazing ember vortex exclusive to Strength-focused builds.',
        unlockRequirement: 'Reach Strength Level 10',
        accentColorHex: 0xFFFF8A4C,
        secondaryColorHex: AppColors.strengthHex,
        iconKey: 'flame',
        pattern: AuraPattern.ember,
        category: 'strength',
      ),
      const AuraStyle(
        id: 'aura_str_colossus_nova',
        name: 'Colossus Nova Aura',
        description: 'Blinding solar-crimson corona of an unstoppable physique.',
        unlockRequirement: 'Reach Strength Level 25',
        accentColorHex: 0xFFFF4D6D,
        secondaryColorHex: 0xFFFBBF24,
        iconKey: 'flame',
        pattern: AuraPattern.zenith,
        category: 'strength',
      ),

      // Intelligence
      const AuraStyle(
        id: 'aura_int_chronicle_sigils',
        name: 'Chronicle Sigil Orbit',
        description: 'Holographic arcane rings orbiting your silhouette in cyan geometry.',
        unlockRequirement: 'Reach Intelligence Level 5',
        accentColorHex: AppColors.intelligenceHex,
        secondaryColorHex: 0xFF38BDF8,
        iconKey: 'book',
        pattern: AuraPattern.orbital,
        category: 'intelligence',
      ),
      const AuraStyle(
        id: 'aura_int_aether_circuit',
        name: 'Aether Sage Field',
        description: 'Luminous scholar matrix pulsing with hyper-focused clarity.',
        unlockRequirement: 'Reach Intelligence Level 10',
        accentColorHex: 0xFF38BDF8,
        secondaryColorHex: 0xFF818CF8,
        iconKey: 'intelligence',
        pattern: AuraPattern.astral,
        category: 'intelligence',
      ),
      const AuraStyle(
        id: 'aura_int_omniscient_lattice',
        name: 'Omniscient Lattice Aura',
        description: 'Crystalline neural halo woven from relentless mastery of mind.',
        unlockRequirement: 'Reach Intelligence Level 25',
        accentColorHex: 0xFF00F0FF,
        secondaryColorHex: 0xFFA77BFF,
        iconKey: 'intelligence',
        pattern: AuraPattern.zenith,
        category: 'intelligence',
      ),

      // Discipline
      const AuraStyle(
        id: 'aura_disc_warden_bastion',
        name: 'Warden Bastion Field',
        description: 'Structured cobalt shield-rings symbolizing unyielding habits.',
        unlockRequirement: 'Reach Discipline Level 5',
        accentColorHex: AppColors.disciplineHex,
        secondaryColorHex: 0xFF38BDF8,
        iconKey: 'discipline',
        pattern: AuraPattern.bastion,
        category: 'discipline',
      ),
      const AuraStyle(
        id: 'aura_disc_monolith_pulse',
        name: 'Monolith Sentinel Aura',
        description: 'Steadfast sapphire monolith aura of iron self-control.',
        unlockRequirement: 'Reach Discipline Level 10',
        accentColorHex: 0xFF60A5FA,
        secondaryColorHex: 0xFF1D4ED8,
        iconKey: 'discipline',
        pattern: AuraPattern.bastion,
        category: 'discipline',
      ),
      const AuraStyle(
        id: 'aura_disc_absolute_law',
        name: 'Absolute Law Aura',
        description: 'Precision geometric meridian field earned through long-term order.',
        unlockRequirement: 'Reach Discipline Level 25',
        accentColorHex: 0xFF3B82F6,
        secondaryColorHex: 0xFF00E5FF,
        iconKey: 'discipline',
        pattern: AuraPattern.zenith,
        category: 'discipline',
      ),

      // Soul
      const AuraStyle(
        id: 'aura_soul_eclipse_veil',
        name: 'Eclipse Veil Aura',
        description: 'Ethereal violet corona drifting around masters of inner calm.',
        unlockRequirement: 'Reach Soul Level 5',
        accentColorHex: AppColors.soulHex,
        secondaryColorHex: 0xFFF472B6,
        iconKey: 'soul',
        pattern: AuraPattern.eclipse,
        category: 'soul',
      ),
      const AuraStyle(
        id: 'aura_soul_lunar_serenity',
        name: 'Lunar Serenity Aura',
        description: 'Tranquil amethyst-rose halo radiating deep emotional clarity.',
        unlockRequirement: 'Reach Soul Level 10',
        accentColorHex: 0xFFF472B6,
        secondaryColorHex: AppColors.soulHex,
        iconKey: 'heart',
        pattern: AuraPattern.astral,
        category: 'soul',
      ),
      const AuraStyle(
        id: 'aura_soul_celestial_lotus',
        name: 'Celestial Lotus Aura',
        description: 'Luminous prismatic violet bloom of transcendent inner balance.',
        unlockRequirement: 'Reach Soul Level 25',
        accentColorHex: 0xFFC084FC,
        secondaryColorHex: 0xFF22D3A6,
        iconKey: 'soul',
        pattern: AuraPattern.zenith,
        category: 'soul',
      ),

      // Achievement (5th attribute)
      const AuraStyle(
        id: 'aura_ach_gilded_spire',
        name: 'Gilded Vanguard Aura',
        description: 'Golden beacon illuminating relentless real-world breakthroughs.',
        unlockRequirement: 'Reach Achievement Level 5',
        accentColorHex: AppColors.achievementHex,
        secondaryColorHex: 0xFFFF8A4C,
        iconKey: 'achievement',
        pattern: AuraPattern.sovereign,
        category: 'achievement',
      ),
      const AuraStyle(
        id: 'aura_ach_apex_sovereign',
        name: 'Apex Sovereign Aura',
        description: 'Ceremonial gold-trimmed halo signifying pinnacle accomplishments.',
        unlockRequirement: 'Reach Achievement Level 10',
        accentColorHex: 0xFFFBBF24,
        secondaryColorHex: 0xFFFDE68A,
        iconKey: 'star',
        pattern: AuraPattern.sovereign,
        category: 'achievement',
      ),
      const AuraStyle(
        id: 'aura_ach_mythic_zenith',
        name: 'Mythic Zenith Aura',
        description: 'Crown-tier astral gold brilliance of a living legend.',
        unlockRequirement: 'Reach Achievement Level 25',
        accentColorHex: 0xFFFACC15,
        secondaryColorHex: 0xFF00E5FF,
        iconKey: 'star',
        pattern: AuraPattern.zenith,
        category: 'achievement',
      ),
    ];
  }

  /// Maps legacy v1–v7 cosmetic IDs/names to their modern Aura equivalents.
  static String? migrateLegacyId(String legacyId) {
    return switch (legacyId) {
      'cos_aura_azure' => defaultAuraId,
      'cos_weapon_initiate_blade' => 'aura_cobalt_edge',
      'cos_aura_crimson' => 'aura_ember_pulse',
      'cos_armor_obsidian_coat' => 'aura_obsidian_nocturne',
      'cos_cloak_rift_mantle' => 'aura_riftwalker_drift',
      'cos_aura_violet' => 'aura_astral_resonance',
      'cos_cloak_horizon_shroud' => 'aura_horizon_emerald',
      'cos_aura_sovereign_gold' => 'aura_sovereign_gold',
      'cos_weapon_sovereign_lance' => 'aura_vanguard_radiance',
      'cos_armor_sovereign_regalia' => 'aura_sovereign_regalia',
      'cos_weapon_titan_greatsword' => 'aura_str_obsidian_kinetic',
      'cos_aura_berserker_flare' => 'aura_str_titan_flare',
      'cos_weapon_chronicle_grimoire' => 'aura_int_chronicle_sigils',
      'cos_armor_sage_trenchcoat' => 'aura_int_aether_circuit',
      'cos_armor_warden_platecoat' => 'aura_disc_warden_bastion',
      'cos_cloak_monolith_cloak' => 'aura_disc_monolith_pulse',
      'cos_cloak_eclipse_shroud' => 'aura_soul_eclipse_veil',
      'cos_aura_lunar_serenity' => 'aura_soul_lunar_serenity',
      'cos_weapon_sovereign_halberd' => 'aura_ach_gilded_spire',
      'cos_cloak_apex_banner' => 'aura_ach_apex_sovereign',
      _ => null,
    };
  }

  AuraStyle copyWith({DateTime? unlockedAt}) {
    return AuraStyle(
      id: id,
      name: name,
      description: description,
      unlockRequirement: unlockRequirement,
      accentColorHex: accentColorHex,
      secondaryColorHex: secondaryColorHex,
      iconKey: iconKey,
      pattern: pattern,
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
      'accentColorHex': accentColorHex,
      'secondaryColorHex': secondaryColorHex,
      'iconKey': iconKey,
      'pattern': pattern.name,
      'category': category,
      'unlockedAt': unlockedAt?.toIso8601String(),
    };
  }

  factory AuraStyle.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] as String? ?? defaultAuraId;
    final resolvedId = migrateLegacyId(rawId) ?? rawId;
    final pattern = AuraPattern.values.firstWhere(
      (p) => p.name == json['pattern'],
      orElse: () => AuraPattern.spark,
    );
    return AuraStyle(
      id: resolvedId,
      name: json['name'] as String? ?? 'Aura',
      description: json['description'] as String? ?? '',
      unlockRequirement: json['unlockRequirement'] as String? ?? '',
      accentColorHex:
          (json['accentColorHex'] as num?)?.toInt() ?? AppColors.cyan.toARGB32(),
      secondaryColorHex: (json['secondaryColorHex'] as num?)?.toInt() ??
          AppColors.electricBlue.toARGB32(),
      iconKey: json['iconKey'] as String? ?? 'bolt',
      pattern: pattern,
      category: json['category'] as String? ?? 'general',
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.tryParse(json['unlockedAt'] as String)
          : null,
    );
  }
}
