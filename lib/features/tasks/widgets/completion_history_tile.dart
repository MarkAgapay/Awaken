import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/activity.dart';
import '../../../data/models/activity_completion.dart';

/// Displays an immutable completion log record showing earned XP and timestamp.
class CompletionHistoryTile extends StatelessWidget {
  const CompletionHistoryTile({
    super.key,
    required this.completion,
    required this.attributeColor,
  });

  final ActivityCompletion completion;
  final Color attributeColor;

  @override
  Widget build(BuildContext context) {
    final isHabit = completion.activityType == ActivityType.habit;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.surfaceClean,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle.withValues(alpha: 0.75)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: attributeColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              isHabit ? Icons.repeat_rounded : Icons.check_rounded,
              size: 18,
              color: attributeColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  completion.activityTitleSnapshot,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '${completion.attributeNameSnapshot} · ${_formatTimestamp(completion.completedAt)}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            completion.xpAwarded > 0
                ? '+${completion.xpAwarded} XP'
                : '+${completion.quantity} logged',
            style: AppTypography.statValue.copyWith(
              color: completion.xpAwarded > 0
                  ? AppColors.cyan
                  : AppColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    if (isToday) {
      return 'Today $hh:$mm';
    }
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, $hh:$mm';
  }
}
