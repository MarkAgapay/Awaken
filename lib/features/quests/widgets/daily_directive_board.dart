import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glow_progress_bar.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../data/models/daily_directive.dart';
import '../../../state/app_scope.dart';

/// Daily System Directive board displaying today's three live objectives
/// and the Full-Clear Bonus reward. Resets each local calendar day with
/// zero XP penalties for missed days.
class DailyDirectiveBoard extends StatelessWidget {
  const DailyDirectiveBoard({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final directive = controller.dailyDirective;
    final claimedCount = directive.items.where((i) => i.isClaimed).length;
    final fullClearReady = controller.isDailyFullClearReady;
    final auraColor = controller.activeAuraColor;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      children: [
        SystemFrame(
          accentColor:
              fullClearReady ? AppColors.warning : auraColor,
          glowIntensity: 0.24,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.bolt_rounded,
                    size: 18,
                    color: fullClearReady ? AppColors.warning : auraColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'DAILY SYSTEM DIRECTIVE',
                      style: AppTypography.systemTag.copyWith(
                        fontSize: 10.5,
                        color: fullClearReady ? AppColors.warning : auraColor,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.abyss.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Text(
                      '$claimedCount / ${directive.items.length} CLAIMED',
                      style: AppTypography.caption.copyWith(
                        fontSize: 9.5,
                        color: AppColors.cyan,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Daily Discipline Protocol',
                style: AppTypography.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                'Complete real-life Tasks, Habits, or Quest Milestones today to fulfill each System directive. Resets daily with zero penalties for missed days.',
                style: AppTypography.bodySmall,
              ),
              const SizedBox(height: 14),

              for (final item in directive.items) ...[
                _DailyItemTile(item: item),
                const SizedBox(height: 10),
              ],

              const SizedBox(height: 4),

              // Full Clear Bonus Chest Panel
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: directive.fullClearClaimed
                      ? AppColors.success.withValues(alpha: 0.1)
                      : fullClearReady
                          ? AppColors.warning.withValues(alpha: 0.14)
                          : AppColors.abyss.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: directive.fullClearClaimed
                        ? AppColors.success.withValues(alpha: 0.5)
                        : fullClearReady
                            ? AppColors.warning.withValues(alpha: 0.8)
                            : AppColors.borderSubtle,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          directive.fullClearClaimed
                              ? Icons.verified_rounded
                              : Icons.workspace_premium_rounded,
                          size: 20,
                          color: directive.fullClearClaimed
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Full-Clear Bonus',
                                style: AppTypography.titleSmall,
                              ),
                              Text(
                                directive.fullClearClaimed
                                    ? 'Today\'s full directive bonus has been claimed.'
                                    : 'Claim all 3 directives to unlock +${directive.fullClearBonusXp} Bonus XP.',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (fullClearReady) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.warning,
                            foregroundColor: AppColors.abyss,
                          ),
                          onPressed: () =>
                              controller.claimDailyFullClearBonus(),
                          icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                          label: Text(
                            'CLAIM +${directive.fullClearBonusXp} FULL-CLEAR XP',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DailyItemTile extends StatelessWidget {
  const _DailyItemTile({required this.item});

  final DailyDirectiveItem item;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final progress = controller.dailyDirectiveProgressFor(item);
    final ratio =
        item.targetValue > 0 ? (progress / item.targetValue).clamp(0.0, 1.0) : 0.0;
    final ready = controller.isDailyItemReadyToClaim(item);
    final attr = controller.attributeByKey(item.rewardAttributeKey);
    final accent = item.isClaimed
        ? AppColors.success
        : (ready ? AppColors.warning : attr.color);

    final unit = item.objectiveType == DailyObjectiveType.xpToday ? 'XP' : '';
    final countLabel = unit.isEmpty
        ? '$progress / ${item.targetValue}'
        : '$progress / ${item.targetValue} $unit';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.abyss.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ready
              ? AppColors.warning.withValues(alpha: 0.75)
              : item.isClaimed
                  ? AppColors.success.withValues(alpha: 0.35)
                  : AppColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: AppTypography.titleSmall.copyWith(
                    color: item.isClaimed
                        ? AppColors.textMuted
                        : AppColors.textPrimary,
                    decoration:
                        item.isClaimed ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (item.isClaimed)
                Text(
                  'CLAIMED',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                )
              else if (ready)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.warning,
                    foregroundColor: AppColors.abyss,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => controller.claimDailyDirectiveItem(item.id),
                  child: Text('CLAIM +${item.rewardXp}'),
                )
              else
                Text(
                  '+${item.rewardXp} XP',
                  style: AppTypography.statValue.copyWith(
                    color: AppColors.iceBlue,
                    fontSize: 11.5,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${attr.name} Bonus',
                style: AppTypography.caption.copyWith(
                  color: attr.color,
                  fontSize: 10.5,
                ),
              ),
              Text(
                countLabel,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          GlowProgressBar(
            progress: ratio,
            color: accent,
            height: 5,
            showGlow: ready,
          ),
        ],
      ),
    );
  }
}
