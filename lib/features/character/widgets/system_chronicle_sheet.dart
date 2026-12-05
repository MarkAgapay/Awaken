import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../state/app_scope.dart';

/// Real-data analytics modal showing 7-day XP cadence and key progression metrics.
class SystemChronicleSheet extends StatelessWidget {
  const SystemChronicleSheet({super.key});

  static const List<String> _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final days = controller.last7DaysXp;
    final maxXp = days.fold<int>(20, (m, d) => d.xp > m ? d.xp : m);
    final total7dXp = days.fold<int>(0, (sum, d) => sum + d.xp);
    final strongest = controller.strongestAttribute;
    final auraColor = controller.activeAuraColor;

    return SafeArea(
      top: false,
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
                    final barHeight = entry.xp == 0 ? 4.0 : (14.0 + ratio * 74.0);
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
                                  ? AppColors.borderSubtle.withValues(alpha: 0.6)
                                  : null,
                              boxShadow: entry.xp > 0 && isToday
                                  ? [
                                      BoxShadow(
                                        color: auraColor.withValues(alpha: 0.45),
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

            const SizedBox(height: 16),

            // Key Chronicle Metrics Grid
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.25,
              children: [
                _ChronicleMetricTile(
                  label: 'CLEARED OBJECTIVES',
                  value: '${controller.totalRewardedCompletions}',
                ),
                _ChronicleMetricTile(
                  label: 'BEST HABIT STREAK',
                  value: '${controller.bestHabitStreak} days',
                  accentColor: AppColors.warning,
                ),
                _ChronicleMetricTile(
                  label: 'QUESTS CLEARED',
                  value: '${controller.completedGrandQuests.length}',
                  accentColor: AppColors.success,
                ),
                _ChronicleMetricTile(
                  label: 'DOMINANT ATTRIBUTE',
                  value: strongest.name,
                  accentColor: strongest.color,
                ),
              ],
            ),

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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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
              fontSize: 9.5,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 3),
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
