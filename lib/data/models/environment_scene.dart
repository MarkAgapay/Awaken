import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Identifies the visual environment scene rendered behind the anatomical stage.
enum EnvironmentSceneKind {
  awakeningVoid,
  quietForest,
  studyRoom,
  ironGym,
  stoneCourtyard,
  cityOverlook,
  moonlitWaterfall,
  midnightLibrary,
  shadowDojo,
  rainyShrine,
  hallOfHonors,
  astralSpire,
}

/// Atmospheric particle behavior paired with an [EnvironmentScene].
enum EnvironmentParticleStyle {
  energy,
  fireflies,
  dust,
  embers,
  mist,
  rain,
  goldenMotes,
  astral,
  cityBokeh,
}

/// Purely cosmetic background environment rendered on [CharacterScreen].
///
/// Mirrors [AuraStyle] progression patterns: 6 free starter vibes (Awakening
/// Void plus one starter per core attribute) and 6 tiered unlockable scenes
/// earned via Attribute Level 5 milestones and Character Rank progression.
class EnvironmentScene {
  const EnvironmentScene({
    required this.id,
    required this.name,
    required this.description,
    required this.unlockRequirement,
    required this.sceneKind,
    required this.particleStyle,
    required this.accentColorHex,
    required this.secondaryColorHex,
    required this.backdropColorHexes,
    this.category = 'general',
    this.isStarter = false,
    this.assetPath,
    this.unlockedAt,
  });

  static const String defaultEnvironmentId = 'env_awakening_void';

  final String id;
  final String name;
  final String description;
  final String unlockRequirement;
  final EnvironmentSceneKind sceneKind;
  final EnvironmentParticleStyle particleStyle;
  final int accentColorHex;
  final int secondaryColorHex;
  final List<int> backdropColorHexes;

  /// `'general'` or an attribute key (`'strength'`, `'intelligence'`, etc.).
  final String category;
  final bool isStarter;

  /// Optional bundled image asset path (e.g. `assets/environments/...`).
  /// When null or unavailable, the procedural atmospheric scene painter renders.
  final String? assetPath;
  final DateTime? unlockedAt;

  bool get isUnlocked => isStarter || unlockedAt != null;
  Color get accentColor => Color(accentColorHex);
  Color get secondaryColor => Color(secondaryColorHex);
  List<Color> get backdropColors =>
      backdropColorHexes.map(Color.new).toList(growable: false);

  IconData get iconData => switch (sceneKind) {
        EnvironmentSceneKind.awakeningVoid => Icons.nights_stay_rounded,
        EnvironmentSceneKind.quietForest => Icons.forest_rounded,
        EnvironmentSceneKind.studyRoom => Icons.desk_rounded,
        EnvironmentSceneKind.ironGym => Icons.fitness_center_rounded,
        EnvironmentSceneKind.stoneCourtyard => Icons.grid_view_rounded,
        EnvironmentSceneKind.cityOverlook => Icons.location_city_rounded,
        EnvironmentSceneKind.moonlitWaterfall => Icons.water_drop_rounded,
        EnvironmentSceneKind.midnightLibrary => Icons.local_library_rounded,
        EnvironmentSceneKind.shadowDojo => Icons.local_fire_department_rounded,
        EnvironmentSceneKind.rainyShrine => Icons.temple_buddhist_rounded,
        EnvironmentSceneKind.hallOfHonors => Icons.account_balance_rounded,
        EnvironmentSceneKind.astralSpire => Icons.auto_awesome_rounded,
      };

  static List<EnvironmentScene> catalog({DateTime? initialUnlockTime}) {
    final starterTime = initialUnlockTime ?? DateTime.now();
    return [
      // -----------------------------------------------------------------------
      // Free Starters (Unlocked at Lv. 1)
      // -----------------------------------------------------------------------
      EnvironmentScene(
        id: defaultEnvironmentId,
        name: 'Awakening Void',
        description: 'Pure obsidian System backdrop focused on your silhouette.',
        unlockRequirement: 'Default Starter Environment',
        sceneKind: EnvironmentSceneKind.awakeningVoid,
        particleStyle: EnvironmentParticleStyle.energy,
        accentColorHex: 0xFF00E5FF,
        secondaryColorHex: 0xFF2E8BFF,
        backdropColorHexes: const [0xFF0A152C, 0xFF060B17, 0xFF04070F],
        category: 'general',
        isStarter: true,
        unlockedAt: starterTime,
      ),
      EnvironmentScene(
        id: 'env_quiet_forest',
        name: 'Quiet Forest',
        description: 'Twilight pine clearing with soft moonlight and drifting fireflies.',
        unlockRequirement: 'Free Starter Environment',
        sceneKind: EnvironmentSceneKind.quietForest,
        particleStyle: EnvironmentParticleStyle.fireflies,
        accentColorHex: 0xFF6EE7B7,
        secondaryColorHex: AppColors.soulHex,
        backdropColorHexes: const [0xFF081B1D, 0xFF07131A, 0xFF040910],
        category: 'soul',
        isStarter: true,
        assetPath: 'assets/environments/quiet_forest.jpg',
        unlockedAt: starterTime,
      ),
      EnvironmentScene(
        id: 'env_study_room',
        name: 'Study Room',
        description: 'Late-night rain-streaked desk sanctuary lit by quiet lamp glow.',
        unlockRequirement: 'Free Starter Environment',
        sceneKind: EnvironmentSceneKind.studyRoom,
        particleStyle: EnvironmentParticleStyle.dust,
        accentColorHex: AppColors.intelligenceHex,
        secondaryColorHex: 0xFFF5B841,
        backdropColorHexes: const [0xFF0D172B, 0xFF091121, 0xFF050811],
        category: 'intelligence',
        isStarter: true,
        assetPath: 'assets/environments/study_room.jpg',
        unlockedAt: starterTime,
      ),
      EnvironmentScene(
        id: 'env_iron_gym',
        name: 'Iron Gym',
        description: 'Dimly lit steel training floor under sharp overhead spotlights.',
        unlockRequirement: 'Free Starter Environment',
        sceneKind: EnvironmentSceneKind.ironGym,
        particleStyle: EnvironmentParticleStyle.embers,
        accentColorHex: AppColors.strengthHex,
        secondaryColorHex: 0xFF64748B,
        backdropColorHexes: const [0xFF1A0F16, 0xFF100B13, 0xFF06070C],
        category: 'strength',
        isStarter: true,
        assetPath: 'assets/environments/iron_gym.jpg',
        unlockedAt: starterTime,
      ),
      EnvironmentScene(
        id: 'env_stone_courtyard',
        name: 'Stone Courtyard',
        description: 'Austere moonlit slate courtyard forged for silent consistency.',
        unlockRequirement: 'Free Starter Environment',
        sceneKind: EnvironmentSceneKind.stoneCourtyard,
        particleStyle: EnvironmentParticleStyle.mist,
        accentColorHex: AppColors.disciplineHex,
        secondaryColorHex: 0xFF93C5FD,
        backdropColorHexes: const [0xFF0B1528, 0xFF080F1D, 0xFF040812],
        category: 'discipline',
        isStarter: true,
        assetPath: 'assets/environments/stone_courtyard.jpg',
        unlockedAt: starterTime,
      ),
      EnvironmentScene(
        id: 'env_city_overlook',
        name: 'City Overlook',
        description: 'High-rise midnight balcony overlooking a glowing skyline.',
        unlockRequirement: 'Free Starter Environment',
        sceneKind: EnvironmentSceneKind.cityOverlook,
        particleStyle: EnvironmentParticleStyle.cityBokeh,
        accentColorHex: AppColors.achievementHex,
        secondaryColorHex: 0xFF38BDF8,
        backdropColorHexes: const [0xFF0F1830, 0xFF091022, 0xFF050812],
        category: 'achievement',
        isStarter: true,
        assetPath: 'assets/environments/city_overlook.jpg',
        unlockedAt: starterTime,
      ),

      // -----------------------------------------------------------------------
      // Tiered Attribute & Rank Unlocks
      // -----------------------------------------------------------------------
      const EnvironmentScene(
        id: 'env_moonlit_waterfall',
        name: 'Moonlit Waterfall',
        description: 'Nocturnal obsidian falls veiled in silvery-violet rising mist.',
        unlockRequirement: 'Reach Soul Level 5',
        sceneKind: EnvironmentSceneKind.moonlitWaterfall,
        particleStyle: EnvironmentParticleStyle.mist,
        accentColorHex: AppColors.soulHex,
        secondaryColorHex: 0xFF38BDF8,
        backdropColorHexes: [0xFF121231, 0xFF0A0D22, 0xFF040712],
        category: 'soul',
        assetPath: 'assets/environments/moonlit_waterfall.jpg',
      ),
      const EnvironmentScene(
        id: 'env_midnight_library',
        name: 'Midnight Library',
        description: 'Soaring arcane archive illuminated by cyan cathedral arches.',
        unlockRequirement: 'Reach Intelligence Level 5',
        sceneKind: EnvironmentSceneKind.midnightLibrary,
        particleStyle: EnvironmentParticleStyle.dust,
        accentColorHex: AppColors.intelligenceHex,
        secondaryColorHex: 0xFF818CF8,
        backdropColorHexes: [0xFF0C1832, 0xFF081023, 0xFF040814],
        category: 'intelligence',
        assetPath: 'assets/environments/midnight_library.jpg',
      ),
      const EnvironmentScene(
        id: 'env_shadow_dojo',
        name: 'Shadow Dojo',
        description: 'Timber martial hall glowing with crimson lantern embers.',
        unlockRequirement: 'Reach Strength Level 5',
        sceneKind: EnvironmentSceneKind.shadowDojo,
        particleStyle: EnvironmentParticleStyle.embers,
        accentColorHex: AppColors.strengthHex,
        secondaryColorHex: 0xFFFF8A4C,
        backdropColorHexes: [0xFF1F0D14, 0xFF13090E, 0xFF07050A],
        category: 'strength',
        assetPath: 'assets/environments/shadow_dojo.jpg',
      ),
      const EnvironmentScene(
        id: 'env_rainy_shrine',
        name: 'Rainy Shrine',
        description: 'Mist-wrapped mountain torii path swept by steady midnight rain.',
        unlockRequirement: 'Reach Discipline Level 5',
        sceneKind: EnvironmentSceneKind.rainyShrine,
        particleStyle: EnvironmentParticleStyle.rain,
        accentColorHex: AppColors.disciplineHex,
        secondaryColorHex: 0xFF38BDF8,
        backdropColorHexes: [0xFF08172B, 0xFF061020, 0xFF030712],
        category: 'discipline',
        assetPath: 'assets/environments/rainy_shrine.jpg',
      ),
      const EnvironmentScene(
        id: 'env_hall_of_honors',
        name: 'Hall of Honors',
        description: 'Obsidian marble sanctuary lined with gilded ceremonial pillars.',
        unlockRequirement: 'Reach Achievement Level 5',
        sceneKind: EnvironmentSceneKind.hallOfHonors,
        particleStyle: EnvironmentParticleStyle.goldenMotes,
        accentColorHex: AppColors.achievementHex,
        secondaryColorHex: 0xFFFDE68A,
        backdropColorHexes: [0xFF1B160C, 0xFF110E0A, 0xFF070609],
        category: 'achievement',
        assetPath: 'assets/environments/hall_of_honors.jpg',
      ),
      const EnvironmentScene(
        id: 'env_astral_spire',
        name: 'Astral Sovereign Spire',
        description: 'Floating obsidian terrace beneath electric-cyan and gold auroras.',
        unlockRequirement: 'Reach Character Level 12 (C-Rank Warden)',
        sceneKind: EnvironmentSceneKind.astralSpire,
        particleStyle: EnvironmentParticleStyle.astral,
        accentColorHex: 0xFF00E5FF,
        secondaryColorHex: AppColors.achievementHex,
        backdropColorHexes: [0xFF0D1433, 0xFF080E24, 0xFF040612],
        category: 'general',
        assetPath: 'assets/environments/astral_spire.jpg',
      ),
    ];
  }

  EnvironmentScene copyWith({
    DateTime? unlockedAt,
    String? assetPath,
  }) {
    return EnvironmentScene(
      id: id,
      name: name,
      description: description,
      unlockRequirement: unlockRequirement,
      sceneKind: sceneKind,
      particleStyle: particleStyle,
      accentColorHex: accentColorHex,
      secondaryColorHex: secondaryColorHex,
      backdropColorHexes: backdropColorHexes,
      category: category,
      isStarter: isStarter,
      assetPath: assetPath ?? this.assetPath,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'unlockRequirement': unlockRequirement,
      'sceneKind': sceneKind.name,
      'particleStyle': particleStyle.name,
      'accentColorHex': accentColorHex,
      'secondaryColorHex': secondaryColorHex,
      'backdropColorHexes': backdropColorHexes,
      'category': category,
      'isStarter': isStarter,
      'assetPath': assetPath,
      'unlockedAt': unlockedAt?.toIso8601String(),
    };
  }

  factory EnvironmentScene.fromJson(Map<String, dynamic> json) {
    final sceneKind = EnvironmentSceneKind.values.firstWhere(
      (k) => k.name == json['sceneKind'],
      orElse: () => EnvironmentSceneKind.awakeningVoid,
    );
    final particleStyle = EnvironmentParticleStyle.values.firstWhere(
      (p) => p.name == json['particleStyle'],
      orElse: () => EnvironmentParticleStyle.energy,
    );
    final rawColors = (json['backdropColorHexes'] as List<dynamic>?)
            ?.whereType<num>()
            .map((e) => e.toInt())
            .toList() ??
        const [0xFF0A152C, 0xFF060B17, 0xFF04070F];

    return EnvironmentScene(
      id: json['id'] as String? ?? defaultEnvironmentId,
      name: json['name'] as String? ?? 'Awakening Void',
      description: json['description'] as String? ?? '',
      unlockRequirement: json['unlockRequirement'] as String? ?? '',
      sceneKind: sceneKind,
      particleStyle: particleStyle,
      accentColorHex:
          (json['accentColorHex'] as num?)?.toInt() ?? AppColors.cyan.toARGB32(),
      secondaryColorHex: (json['secondaryColorHex'] as num?)?.toInt() ??
          AppColors.electricBlue.toARGB32(),
      backdropColorHexes:
          rawColors.length >= 2 ? rawColors : const [0xFF0A152C, 0xFF04070F],
      category: json['category'] as String? ?? 'general',
      isStarter: json['isStarter'] as bool? ?? false,
      assetPath: json['assetPath'] as String?,
      unlockedAt: json['unlockedAt'] != null
          ? DateTime.tryParse(json['unlockedAt'] as String)
          : null,
    );
  }
}
