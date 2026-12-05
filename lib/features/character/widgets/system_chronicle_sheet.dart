import 'package:flutter/material.dart';

import '../../../core/constants/progression_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glow_progress_bar.dart';
import '../../../state/app_scope.dart';

/// Real-data analytics modal showing 7-day XP cadence, Focus Chamber time,
/// progression stats, and the 6-tier Rank Ascension ladder.
class SystemChronicleSheet extends StatelessWidget {
  const SystemChronicleSheet({super.key});

  static const List<String> _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final days = controller.last7DaysXp;
    final monthDays = controller.last28DaysXp;
    final recentLogs = controller.completions.take(6).toList();
    final maxXp = days.fold<int>(20, (m, d) => d.xp > m ? d.xp : m);
    final maxMonthXp = monthDays.fold<int>(20, (m, d) => d.xp > m ? d.xp : m);
    final activeMonthDays = monthDays.where((d) => d.xp > 0).length;
    final total7dXp = days.fold<int>(0, (sum, d) => sum + d.xp);
    final strongest = controller.strongestAttribute;
    final auraColor = controller.activeAuraColor;
    final level = controller.character.level;
    final currentRank = ProgressionConfig.rankTierForLevel(level);
    final nextRank = ProgressionConfig.nextRankTierForLevel(level);

    final nextRankProgress = nextRank == null
        ? 1.0
        : ((level - currentRank.minLevel) /
                (nextRank.minLevel - currentRank.minLevel))
            .clamp(0.0, 1.0);

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'SYSTEM CHRONICLE',
                style: AppTypography.systemTag.copyWith(color: auraColor),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '7-Day Progression Log',
                      style: AppTypography.titleLarge,
                    ),
                  ),
                  Text(
                    '+$total7dXp XP (7d)',
                    style: AppTypography.statValue.copyWith(color: auraColor),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 7-Day XP Bar Chart
              Container(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                decoration: BoxDecoration(
                  color: AppColors.abyss.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: SizedBox(
                  height: 132,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: days.map((entry) {
                      final ratio = (entry.xp / maxXp).clamp(0.0, 1.0);
                      final isToday = entry == days.last;
                      final barHeight =
                          entry.xp == 0 ? 4.0 : (14.0 + ratio * 74.0);
                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              entry.xp > 0 ? '${entry.xp}' : '',
                              style: AppTypography.caption.copyWith(
                                fontSize: 9.5,
                                color: isToday
                                    ? auraColor
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              width: 18,
                              height: barHeight,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(5),
                                gradient: entry.xp > 0
                                    ? LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          AppColors.electricBlue,
                                          isToday ? auraColor : AppColors.cyan,
                                        ],
                                      )
                                    : null,
                                color: entry.xp == 0
                                    ? AppColors.borderSubtle
                                        .withValues(alpha: 0.6)
                                    : null,
                                boxShadow: entry.xp > 0 && isToday
                                    ? [
                                        BoxShadow(
                                          color:
                                              auraColor.withValues(alpha: 0.45),
                                          blurRadius: 10,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              _weekdays[entry.date.weekday - 1],
                              style: AppTypography.caption.copyWith(
                                fontSize: 10,
                                color: isToday
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted,
                                fontWeight: isToday
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Key Chronicle Metrics Grid
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.35,
                children: [
                  _ChronicleMetricTile(
                    label: 'CLEARED OBJECTIVES',
                    value: '${controller.totalRewardedCompletions}',
                  ),
                  _ChronicleMetricTile(
                    label: 'FOCUS CHAMBER',
                    value: '${controller.totalFocusMinutes} min',
                    accentColor: AppColors.cyan,
                  ),
                  _ChronicleMetricTile(
                    label: 'BEST HABIT STREAK',
                    value: '${controller.bestHabitStreak} days',
                    accentColor: AppColors.warning,
                  ),
                  _ChronicleMetricTile(
                    label: 'DIRECTIVES CLEARED',
                    value: '${controller.dailyDirectivesCleared}',
                    accentColor: AppColors.success,
                  ),
                  _ChronicleMetricTile(
                    label: 'QUESTS CLEARED',
                    value: '${controller.completedGrandQuests.length}',
                  ),
                  _ChronicleMetricTile(
                    label: 'DOMINANT ATTRIBUTE',
                    value: strongest.name,
                    accentColor: strongest.color,
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Rank Ascension Ladder
              Text(
                'RANK ASCENSION LADDER',
                style: AppTypography.systemTag.copyWith(
                  fontSize: 10.5,
                  color: auraColor,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.surfaceRpg,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          currentRank.fullLabel,
                          style: AppTypography.titleSmall.copyWith(
                            color: auraColor,
                          ),
                        ),
                        Text(
                          nextRank != null
                              ? 'Next: ${nextRank.code} at LV. ${nextRank.minLevel}'
                              : 'MAX RANK REACHED',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GlowProgressBar(
                      progress: nextRankProgress,
                      color: auraColor,
                      height: 6,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: ProgressionConfig.rankTiers.map((tier) {
                        final reached = level >= tier.minLevel;
                        final isCurrent = tier.code == currentRank.code;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? auraColor.withValues(alpha: 0.2)
                                : AppColors.abyss.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: isCurrent
                                  ? auraColor
                                  : (reached
                                      ? AppColors.borderSystem
                                      : AppColors.borderSubtle),
                            ),
                          ),
                          child: Text(
                            '${tier.code} · LV.${tier.minLevel}',
                            style: AppTypography.caption.copyWith(
                              fontSize: 10,
                              color: isCurrent
                                  ? auraColor
                                  : (reached
                                      ? AppColors.textPrimary
                                      : AppColors.textMuted),
                              fontWeight:
                                  isCurrent ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 28-Day (4-Week) Consistency Heatmap
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '28-DAY CONSISTENCY HEATMAP',
                    style: AppTypography.systemTag.copyWith(
                      fontSize: 10.5,
                      color: auraColor,
                    ),
                  ),
                  Text(
                    '$activeMonthDays / 28 ACTIVE DAYS',
                    style: AppTypography.caption.copyWith(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.abyss.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: monthDays.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 1.55,
                  ),
                  itemBuilder: (context, index) {
                    final entry = monthDays[index];
                    final isToday = index == monthDays.length - 1;
                    final intensity = entry.xp == 0
                        ? 0.0
                        : (0.28 + (entry.xp / maxMonthXp) * 0.72)
                            .clamp(0.28, 1.0);
                    return Tooltip(
                      message:
                          '${entry.date.month}/${entry.date.day}: ${entry.xp} XP',
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(5),
                          color: entry.xp == 0
                              ? AppColors.surfaceCleanElevated
                                  .withValues(alpha: 0.55)
                              : auraColor.withValues(alpha: intensity),
                          border: Border.all(
                            color: isToday
                                ? AppColors.textPrimary
                                : Colors.transparent,
                            width: isToday ? 1.2 : 0,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              if (recentLogs.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(
                  'RECENT SYSTEM LOG',
                  style: AppTypography.systemTag.copyWith(
                    fontSize: 10.5,
                    color: auraColor,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceRpg,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < recentLogs.length; i++) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: controller
                                      .attributeById(recentLogs[i].attributeId)
                                      .color,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  recentLogs[i].activityTitleSnapshot,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                recentLogs[i].xpAwarded > 0
                                    ? '+${recentLogs[i].xpAwarded} XP'
                                    : '+${recentLogs[i].quantity}',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.cyan,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (i < recentLogs.length - 1)
                          const Divider(height: 1),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('CLOSE'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChronicleMetricTile extends StatelessWidget {
  const _ChronicleMetricTile({
    required this.label,
    required this.value,
    this.accentColor,
  });

  final String label;
  final String value;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceRpg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              fontSize: 9.2,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleSmall.copyWith(
              color: accentColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
