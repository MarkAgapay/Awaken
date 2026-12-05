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

  /// XP required to advance from [level] to [level + 1] for overall Character.
  ///
  /// Early levels feel responsive and rewarding:
  /// Lv 1 -> 2: 100 XP
  /// Lv 2 -> 3: 165 XP
  /// Lv 3 -> 4: 250 XP
  /// Lv 4 -> 5: 355 XP
  static int characterXpForNextLevel(int level) {
    final safeLevel = level < 1 ? 1 : level;
    final step = safeLevel - 1;
    return 100 + (step * 55) + (step * step * 10);
  }

  /// XP required to advance from [level] to [level + 1] for an individual Attribute.
  ///
  /// Lv 1 -> 2: 60 XP
  /// Lv 2 -> 3: 100 XP
  /// Lv 3 -> 4: 150 XP
  /// Lv 4 -> 5: 210 XP
  static int attributeXpForNextLevel(int level) {
    final safeLevel = level < 1 ? 1 : level;
    final step = safeLevel - 1;
    return 60 + (step * 35) + (step * step * 5);
  }

  /// Atmospheric original rank classification derived from Character Level.
  static String rankLabelForLevel(int level) {
    if (level >= 50) return 'S-RANK · SOVEREIGN';
    if (level >= 35) return 'A-RANK · VANGUARD';
    if (level >= 22) return 'B-RANK · ASCENDANT';
    if (level >= 12) return 'C-RANK · WARDEN';
    if (level >= 5) return 'D-RANK · INITIATE';
    return 'E-RANK · AWAKENED';
  }
}
