import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/attribute_badge.dart';
import '../../../data/models/activity.dart';
import '../../../data/models/character_attribute.dart';

/// Clean, scannable productivity card for a Habit or Task with a clear
/// completion control, attribute pill, XP reward indicator, and quick actions.
class ActivityCard extends StatefulWidget {
  const ActivityCard({
    super.key,
    required this.activity,
    required this.attribute,
    required this.completionsToday,
    required this.onComplete,
    required this.onEdit,
    required this.onDelete,
  });

  final Activity activity;
  final CharacterAttribute attribute;
  final int completionsToday;
  final Future<void> Function() onComplete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends State<ActivityCard> {
  bool _justCompleted = false;

  Future<void> _handleComplete() async {
    if (widget.activity.isCompleted) return;
    setState(() => _justCompleted = true);
    await widget.onComplete();
    if (!mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 420));
    if (mounted) {
      setState(() => _justCompleted = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activity = widget.activity;
    final attr = widget.attribute;
    final accent = attr.color;
    final isCompletedTask = activity.isCompleted;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      decoration: BoxDecoration(
        color: _justCompleted
            ? accent.withValues(alpha: 0.14)
            : AppColors.surfaceClean,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _justCompleted
              ? accent.withValues(alpha: 0.85)
              : isCompletedTask
                  ? AppColors.borderSubtle.withValues(alpha: 0.6)
                  : AppColors.borderSubtle,
          width: _justCompleted ? 1.4 : 1.0,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Subtle vertical attribute bar
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: isCompletedTask
                    ? accent.withValues(alpha: 0.35)
                    : accent,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(14),
                ),
              ),
            ),

            // Main content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title row + menu
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  _TypeTag(type: activity.type),
                                  if (activity.isHabit &&
                                      widget.completionsToday > 0) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      '· ${widget.completionsToday}× today',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                activity.title,
                                style: AppTypography.titleMedium.copyWith(
                                  decoration: isCompletedTask
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: isCompletedTask
                                      ? AppColors.textMuted
                                      : AppColors.textPrimary,
                                ),
                              ),
                              if (activity.description.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  activity.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: isCompletedTask
                                        ? AppColors.textMuted
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.more_vert_rounded,
                            size: 19,
                            color: AppColors.textMuted,
                          ),
                          color: AppColors.surfaceCleanElevated,
                          onSelected: (value) {
                            if (value == 'edit') widget.onEdit();
                            if (value == 'delete') widget.onDelete();
                          },
                          itemBuilder: (_) => [
                            if (!isCompletedTask)
                              const PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_outlined, size: 17),
                                    SizedBox(width: 10),
                                    Text('Edit'),
                                  ],
                                ),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    size: 17,
                                    color: AppColors.danger,
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    'Delete',
                                    style: TextStyle(color: AppColors.danger),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 11),

                    // Footer metadata + Complete button
                    Row(
                      children: [
                        AttributeBadge(
                          name: attr.name,
                          iconKey: attr.iconKey,
                          color: accent,
                          compact: true,
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.electricBlue.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.electricBlue.withValues(alpha: 0.35),
                              width: 0.9,
                            ),
                          ),
                          child: Text(
                            '+${activity.xpReward} XP',
                            style: AppTypography.statValue.copyWith(
                              fontSize: 11.5,
                              color: AppColors.iceBlue,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (!isCompletedTask)
                          _CompleteButton(
                            accentColor: accent,
                            isHabit: activity.isHabit,
                            flashing: _justCompleted,
                            onTap: _handleComplete,
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 15,
                                  color: AppColors.success,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Cleared',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeTag extends StatelessWidget {
  const _TypeTag({required this.type});

  final ActivityType type;

  @override
  Widget build(BuildContext context) {
    final isHabit = type == ActivityType.habit;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isHabit ? Icons.repeat_rounded : Icons.task_alt_rounded,
          size: 12.5,
          color: isHabit ? AppColors.cyan : AppColors.textMuted,
        ),
        const SizedBox(width: 4),
        Text(
          isHabit ? 'HABIT' : 'TASK',
          style: AppTypography.caption.copyWith(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: isHabit ? AppColors.cyan : AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _CompleteButton extends StatelessWidget {
  const _CompleteButton({
    required this.accentColor,
    required this.isHabit,
    required this.flashing,
    required this.onTap,
  });

  final Color accentColor;
  final bool isHabit;
  final bool flashing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: flashing
          ? accentColor
          : accentColor.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.7),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                flashing
                    ? Icons.auto_awesome_rounded
                    : (isHabit ? Icons.add_task_rounded : Icons.check_rounded),
                size: 16,
                color: flashing ? AppColors.abyss : AppColors.textPrimary,
              ),
              const SizedBox(width: 5),
              Text(
                flashing
                    ? 'XP+'
                    : (isHabit ? 'Log' : 'Complete'),
                style: AppTypography.caption.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: flashing ? AppColors.abyss : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
