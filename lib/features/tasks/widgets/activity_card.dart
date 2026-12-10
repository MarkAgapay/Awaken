import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/attribute_badge.dart';
import '../../../core/widgets/glow_progress_bar.dart';
import '../../../data/models/activity.dart';
import '../../../data/models/character_attribute.dart';

/// Clean, scannable productivity card supporting Tasks and flexible Habits
/// (once-daily, multi-completion with optional target, and quantity-based).
class ActivityCard extends StatefulWidget {
  const ActivityCard({
    super.key,
    required this.activity,
    required this.attribute,
    required this.completionsToday,
    required this.quantityToday,
    required this.streakDays,
    required this.isDoneTodayOnce,
    required this.onComplete,
    required this.onLogQuantity,
    required this.onEdit,
    required this.onDelete,
    this.onStartFocus,
    this.onReopen,
  });

  final Activity activity;
  final CharacterAttribute attribute;
  final int completionsToday;
  final int quantityToday;
  final int streakDays;
  final bool isDoneTodayOnce;
  final Future<void> Function() onComplete;
  final VoidCallback onLogQuantity;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onStartFocus;
  final VoidCallback? onReopen;

  @override
  State<ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends State<ActivityCard> {
  bool _justCompleted = false;

  Future<void> _handleActionTap() async {
    final activity = widget.activity;
    if (activity.isCompleted || widget.isDoneTodayOnce) return;

    if (activity.isHabit &&
        activity.trackingRule.mode == TrackingMode.quantityBased) {
      widget.onLogQuantity();
      return;
    }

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
    final rule = activity.trackingRule;
    final isQuantity =
        activity.isHabit && rule.mode == TrackingMode.quantityBased;
    final isMultiWithTarget = activity.isHabit &&
        rule.mode == TrackingMode.dailyMultiple &&
        (rule.targetCount ?? 0) > 0;

    final int target = rule.targetCount ?? 1;
    final String unit = (rule.unitLabel?.trim().isNotEmpty == true)
        ? rule.unitLabel!.trim()
        : 'units';

    double? dailyProgress;
    String? progressCaption;
    if (isQuantity) {
      dailyProgress = (widget.quantityToday / target).clamp(0.0, 1.0);
      progressCaption = '${widget.quantityToday} / $target $unit today';
    } else if (isMultiWithTarget) {
      dailyProgress = (widget.completionsToday / target).clamp(0.0, 1.0);
      progressCaption = '${widget.completionsToday} / $target today';
    }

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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: ColoredBox(
                color: isCompletedTask
                    ? accent.withValues(alpha: 0.35)
                    : accent,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 7,
                                runSpacing: 4,
                                children: [
                                  _TypeTag(
                                    type: activity.type,
                                    rule: rule,
                                  ),
                                  if (activity.isHabit &&
                                      !isQuantity &&
                                      !isMultiWithTarget &&
                                      widget.completionsToday > 0)
                                    Text(
                                      '· ${widget.completionsToday}× today',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  if (activity.isHabit && widget.streakDays >= 2)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.warning
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.local_fire_department_rounded,
                                            size: 11,
                                            color: AppColors.warning,
                                          ),
                                          const SizedBox(width: 2),
                                          Text(
                                            '${widget.streakDays}d',
                                            style: AppTypography.caption.copyWith(
                                              fontSize: 10,
                                              color: AppColors.warning,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (activity.isTask &&
                                      !isCompletedTask &&
                                      activity.dueDate != null)
                                    _DueDateChip(dueDate: activity.dueDate!),
                                  if (activity.isHabit &&
                                      !activity.isScheduledEveryDay)
                                    _ScheduleChip(
                                      label: activity.isScheduledToday
                                          ? activity.scheduleSummary
                                          : 'Rest Day · ${activity.scheduleSummary}',
                                      isRestDay: !activity.isScheduledToday,
                                    ),
                                  if (!isCompletedTask && activity.hasReminder)
                                    _ReminderChip(
                                      timeLabel:
                                          activity.formattedReminderTime!,
                                    ),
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
                            if (value == 'focus') widget.onStartFocus?.call();
                            if (value == 'edit') widget.onEdit();
                            if (value == 'reopen') widget.onReopen?.call();
                            if (value == 'delete') widget.onDelete();
                          },
                          itemBuilder: (_) => [
                            if (!isCompletedTask && widget.onStartFocus != null)
                              const PopupMenuItem(
                                value: 'focus',
                                child: Row(
                                  children: [
                                    Icon(Icons.timer_outlined, size: 17, color: AppColors.cyan),
                                    SizedBox(width: 10),
                                    Text('Focus Chamber'),
                                  ],
                                ),
                              ),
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
                            if (isCompletedTask && widget.onReopen != null)
                              const PopupMenuItem(
                                value: 'reopen',
                                child: Row(
                                  children: [
                                    Icon(Icons.replay_rounded, size: 17),
                                    SizedBox(width: 10),
                                    Text('Re-open Task'),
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

                    // Optional daily progress bar for quantity or target-count habits
                    if (dailyProgress != null && progressCaption != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              progressCaption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption.copyWith(
                                color: dailyProgress >= 1.0
                                    ? AppColors.success
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${(dailyProgress * 100).round()}%',
                            style: AppTypography.caption.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      GlowProgressBar(
                        progress: dailyProgress,
                        color: dailyProgress >= 1.0 ? AppColors.success : accent,
                        height: 5,
                        showGlow: false,
                      ),
                    ],

                    const SizedBox(height: 11),

                    // Footer metadata + Action button
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              AttributeBadge(
                                name: attr.name,
                                iconKey: attr.iconKey,
                                color: accent,
                                compact: true,
                                flexible: true,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.electricBlue
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: AppColors.electricBlue
                                        .withValues(alpha: 0.35),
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
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (!isCompletedTask &&
                            !widget.isDoneTodayOnce &&
                            widget.onStartFocus != null) ...[
                          IconButton(
                            tooltip: 'Start Focus Session',
                            onPressed: widget.onStartFocus,
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.all(6),
                            constraints: const BoxConstraints(),
                            style: IconButton.styleFrom(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(
                              Icons.timer_outlined,
                              size: 19,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                        if (isCompletedTask)
                          const _DoneBadge(label: 'Cleared')
                        else if (widget.isDoneTodayOnce)
                          const _DoneBadge(label: 'Done Today')
                        else
                          _CompleteButton(
                            accentColor: accent,
                            label: _justCompleted
                                ? 'XP+'
                                : (isQuantity
                                    ? 'Add'
                                    : (activity.isHabit ? 'Log' : 'Complete')),
                            icon: _justCompleted
                                ? Icons.auto_awesome_rounded
                                : (isQuantity
                                    ? Icons.add_rounded
                                    : (activity.isHabit
                                        ? Icons.add_task_rounded
                                        : Icons.check_rounded)),
                            flashing: _justCompleted,
                            onTap: _handleActionTap,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DueDateChip extends StatelessWidget {
  const _DueDateChip({required this.dueDate});

  final DateTime dueDate;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final diff = dueDay.difference(today).inDays;

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    final label = switch (diff) {
      < 0 => 'Due ${months[dueDay.month - 1]} ${dueDay.day}',
      0 => 'Due Today',
      1 => 'Tomorrow',
      _ => '${months[dueDay.month - 1]} ${dueDay.day}',
    };
    final chipColor = diff <= 0 ? AppColors.warning : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_outlined, size: 10.5, color: chipColor),
          const SizedBox(width: 3),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              fontSize: 10,
              color: chipColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleChip extends StatelessWidget {
  const _ScheduleChip({
    required this.label,
    required this.isRestDay,
  });

  final String label;
  final bool isRestDay;

  @override
  Widget build(BuildContext context) {
    final color = isRestDay ? AppColors.textMuted : AppColors.iceBlue;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          fontSize: 9.8,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ReminderChip extends StatelessWidget {
  const _ReminderChip({required this.timeLabel});

  final String timeLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: AppColors.cyan.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.notifications_active_outlined,
            size: 10,
            color: AppColors.cyan,
          ),
          const SizedBox(width: 3),
          Text(
            timeLabel,
            style: AppTypography.caption.copyWith(
              fontSize: 9.8,
              color: AppColors.cyan,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DoneBadge extends StatelessWidget {
  const _DoneBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.success,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeTag extends StatelessWidget {
  const _TypeTag({required this.type, required this.rule});

  final ActivityType type;
  final TrackingRule rule;

  @override
  Widget build(BuildContext context) {
    final isHabit = type == ActivityType.habit;
    final label = !isHabit
        ? 'TASK'
        : switch (rule.mode) {
            TrackingMode.dailyOnce => 'DAILY HABIT',
            TrackingMode.quantityBased => 'QUANTITY HABIT',
            _ => 'HABIT',
          };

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
          label,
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
    required this.label,
    required this.icon,
    required this.flashing,
    required this.onTap,
  });

  final Color accentColor;
  final String label;
  final IconData icon;
  final bool flashing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: flashing ? accentColor : accentColor.withValues(alpha: 0.18),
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
                icon,
                size: 16,
                color: flashing ? AppColors.abyss : AppColors.textPrimary,
              ),
              const SizedBox(width: 5),
              Text(
                label,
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
