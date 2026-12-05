class RankTier {
  const RankTier({
    required this.code,
    required this.title,
    required this.minLevel,
  });

  final String code;
  final String title;
  final int minLevel;

  String get fullLabel => '$code · $title';
}

/// Centralized progression curves and tuning constants.
///
/// Adjust these formulas in one place to rebalance the entire application's
/// character and attribute leveling cadence without touching screens or models.
abstract final class ProgressionConfig {
  static const int startingLevel = 1;
  static const int minActivityXp = 1;
  static const int maxActivityXp = 10000;
  static const int defaultActivityXp = 20;

  static const List<int> xpQuickPresets = [10, 20, 35, 50, 100];

  static const List<RankTier> rankTiers = [
    RankTier(code: 'E-RANK', title: 'AWAKENED', minLevel: 1),
    RankTier(code: 'D-RANK', title: 'INITIATE', minLevel: 5),
    RankTier(code: 'C-RANK', title: 'WARDEN', minLevel: 12),
    RankTier(code: 'B-RANK', title: 'ASCENDANT', minLevel: 22),
    RankTier(code: 'A-RANK', title: 'VANGUARD', minLevel: 35),
    RankTier(code: 'S-RANK', title: 'SOVEREIGN', minLevel: 50),
  ];

  /// XP required to advance from [level] to [level + 1] for overall Character.
  static int characterXpForNextLevel(int level) {
    final safeLevel = level < 1 ? 1 : level;
    final step = safeLevel - 1;
    return 100 + (step * 55) + (step * step * 10);
  }

  /// XP required to advance from [level] to [level + 1] for an individual Attribute.
  static int attributeXpForNextLevel(int level) {
    final safeLevel = level < 1 ? 1 : level;
    final step = safeLevel - 1;
    return 60 + (step * 35) + (step * step * 5);
  }

  static RankTier rankTierForLevel(int level) {
    for (var i = rankTiers.length - 1; i >= 0; i--) {
      if (level >= rankTiers[i].minLevel) return rankTiers[i];
    }
    return rankTiers.first;
  }

  static RankTier? nextRankTierForLevel(int level) {
    for (final tier in rankTiers) {
      if (tier.minLevel > level) return tier;
    }
    return null;
  }

  static String rankLabelForLevel(int level) {
    return rankTierForLevel(level).fullLabel;
  }
}
