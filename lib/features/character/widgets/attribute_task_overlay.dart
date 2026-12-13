import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glow_progress_bar.dart';
import '../../../data/models/activity.dart';
import '../../../data/models/character_attribute.dart';
import '../../../state/app_scope.dart';

/// Two-stage interactive overlay anchored right above the 5-attribute footer dock:
/// - **Phase 1 (Mode Selection & Inspect):** Compact floating HUD pill with
///   attribute name, level, mini XP bar, a `+ / −` mode toggle (`+` reward mode
///   selected by default), `Tasks (count)` button, and quick Add Task button.
/// - **Phase 2 (Task Selection Drawer):** Translucent holographic System drawer.
///   In `+` (Reward) mode, displays completion checkboxes on the left; switching
///   to `−` (Penalty) mode transitions directly to this task list with hazard
///   minus (`−`) indicators replacing the left checkboxes so specific tasks can
///   be penalized.
class AttributeTaskOverlay extends StatefulWidget {
  const AttributeTaskOverlay({
    super.key,
    required this.attribute,
    required this.isExpanded,
    required this.isPenaltyMode,
    required this.isShockwaveFading,
    required this.onModeChanged,
    required this.onExpandDrawer,
    required this.onCollapseDrawer,
    required this.onQuickCreateTask,
    required this.onQuickLogSlip,
    required this.onCustomizeAttribute,
    required this.onCompleteActivity,
    required this.onLogPenalty,
    required this.onLogQuantity,
    required this.onEditActivity,
    required this.onDeleteActivity,
    required this.onStartFocus,
    required this.onReopenTask,
  });

  final CharacterAttribute attribute;
  final bool isExpanded;
  final bool isPenaltyMode;
  final bool isShockwaveFading;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback onExpandDrawer;
  final VoidCallback onCollapseDrawer;
  final VoidCallback onQuickCreateTask;
  final VoidCallback onQuickLogSlip;
  final VoidCallback onCustomizeAttribute;
  final Future<void> Function(Activity activity) onCompleteActivity;
  final Future<void> Function(Activity activity) onLogPenalty;
  final ValueChanged<Activity> onLogQuantity;
  final ValueChanged<Activity> onEditActivity;
  final ValueChanged<Activity> onDeleteActivity;
  final ValueChanged<Activity> onStartFocus;
  final ValueChanged<Activity> onReopenTask;

  @override
  State<AttributeTaskOverlay> createState() => _AttributeTaskOverlayState();
}

class _AttributeTaskOverlayState extends State<AttributeTaskOverlay> {
  bool _showCompleted = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.08),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: widget.isExpanded
          ? _buildStage2Drawer(context)
          : _buildStage1Pill(context),
    );
  }

  Widget _buildStage1Pill(BuildContext context) {
    final controller = AppScope.of(context);
    final attr = widget.attribute;
    final accent = widget.isPenaltyMode ? AppColors.penalty : attr.color;
    final activeTasks = controller.activeActivitiesForAttribute(attr.id);
    final progress = controller.progression.attributeProgressRatio(attr);
    final xpToNext = controller.progression.attributeXpToNextLevel(attr.level);

    return Padding(
      key: ValueKey('stage1_pill_${attr.id}'),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceRpg.withValues(alpha: 0.86),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: accent.withValues(alpha: 0.6),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.2),
                  blurRadius: 18,
                  spreadRadius: -4,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Row: Attribute Icon + Name/Level + Phase 1 (+ / −) Mode Toggle
                Row(
                  children: [
                    InkWell(
                      onTap: widget.onCustomizeAttribute,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: attr.color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: attr.color.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Icon(
                          AttributeIcons.resolve(attr.iconKey),
                          size: 18,
                          color: attr.color,
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.onCustomizeAttribute,
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                attr.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.titleSmall.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'LV.${attr.level}',
                              style: AppTypography.statValue.copyWith(
                                fontSize: 11.5,
                                color: attr.color,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.edit_outlined,
                              size: 12,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Phase 1 Explicit (+ Reward / − Penalty) Mode Toggle
                    _ModeTogglePill(
                      isPenaltyMode: widget.isPenaltyMode,
                      rewardAccent: attr.color,
                      rewardKey: const ValueKey('stage1_mode_reward'),
                      penaltyKey: const ValueKey('stage1_mode_penalty'),
                      onChanged: widget.onModeChanged,
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Bottom Row: Mini XP Bar + Tasks (count) + Quick New Task button
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GlowProgressBar(
                            progress: progress,
                            color: attr.color,
                            height: 4.5,
                            showGlow: true,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            attr.isFatigued
                                ? '${attr.currentXp} / $xpToNext XP · FATIGUED (-50%)'
                                : '${attr.currentXp} / $xpToNext XP',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              fontSize: 9.5,
                              color: attr.isFatigued
                                  ? AppColors.penalty
                                  : AppColors.textSecondary,
                              fontWeight: attr.isFatigued
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: attr.color.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(9),
                      child: InkWell(
                        key: const ValueKey('stage1_tasks_button'),
                        onTap: widget.onExpandDrawer,
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: attr.color.withValues(alpha: 0.65),
                            ),
                          ),
                          child: Text(
                            'Tasks (${activeTasks.length})',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Quick create-task button
                    Material(
                      color: attr.color,
                      borderRadius: BorderRadius.circular(9),
                      child: InkWell(
                        key: const ValueKey('stage1_add_button'),
                        onTap: widget.onQuickCreateTask,
                        borderRadius: BorderRadius.circular(9),
                        child: const Tooltip(
                          message: 'New Task',
                          child: SizedBox(
                            width: 30,
                            height: 30,
                            child: Icon(
                              Icons.add_task_rounded,
                              size: 16,
                              color: AppColors.abyss,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStage2Drawer(BuildContext context) {
    final controller = AppScope.of(context);
    final attr = widget.attribute;
    final penaltyMode = widget.isPenaltyMode;
    final accent = penaltyMode ? AppColors.penalty : attr.color;
    final activeTasks = controller.activeActivitiesForAttribute(attr.id);
    final completedTasks = controller.completedActivitiesForAttribute(attr.id);
    final progress = controller.progression.attributeProgressRatio(attr);
    final xpToNext = controller.progression.attributeXpToNextLevel(attr.level);
    final maxHeight = MediaQuery.of(context).size.height * 0.56;

    return IgnorePointer(
      key: ValueKey('stage2_drawer_${attr.id}'),
      ignoring: widget.isShockwaveFading,
      child: AnimatedOpacity(
        opacity: widget.isShockwaveFading ? 0.10 : 1.0,
        duration: Duration(
          milliseconds: widget.isShockwaveFading ? 180 : 300,
        ),
        curve: Curves.easeInOut,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceRpg.withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.62),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.2),
                        blurRadius: 24,
                        spreadRadius: -6,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Drawer Header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              onTap: widget.onCollapseDrawer,
                              child: Container(
                                width: 38,
                                height: 3.5,
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: accent.withValues(alpha: 0.55),
                                    ),
                                  ),
                                  child: Icon(
                                    AttributeIcons.resolve(attr.iconKey),
                                    size: 18,
                                    color: accent,
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              attr.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.titleMedium
                                                  .copyWith(fontSize: 14.5),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'LV.${attr.level}',
                                            style: AppTypography.statValue
                                                .copyWith(
                                              color: accent,
                                              fontSize: 11.5,
                                            ),
                                          ),
                                          if (attr.isFatigued) ...[
                                            const SizedBox(width: 5),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 4,
                                                vertical: 1,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.penalty
                                                    .withValues(alpha: 0.16),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                                border: Border.all(
                                                  color: AppColors.penalty
                                                      .withValues(alpha: 0.55),
                                                ),
                                              ),
                                              child: Text(
                                                'FATIGUED',
                                                style: AppTypography.caption
                                                    .copyWith(
                                                  fontSize: 8.2,
                                                  color: AppColors.penalty,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: GlowProgressBar(
                                              progress: progress,
                                              color: accent,
                                              height: 4.5,
                                            ),
                                          ),
                                          const SizedBox(width: 7),
                                          Text(
                                            '${attr.currentXp}/$xpToNext',
                                            style:
                                                AppTypography.caption.copyWith(
                                              fontSize: 9.8,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),

                                // Live (+ Reward / − Penalty) Mode Toggle inside Phase 2
                                _ModeTogglePill(
                                  isPenaltyMode: penaltyMode,
                                  rewardAccent: attr.color,
                                  rewardKey:
                                      const ValueKey('stage2_mode_reward'),
                                  penaltyKey:
                                      const ValueKey('stage2_mode_penalty'),
                                  compact: true,
                                  onChanged: widget.onModeChanged,
                                ),
                                const SizedBox(width: 4),

                                if (!penaltyMode)
                                  Material(
                                    color: attr.color,
                                    borderRadius: BorderRadius.circular(9),
                                    child: InkWell(
                                      key: const ValueKey('stage2_add_button'),
                                      onTap: widget.onQuickCreateTask,
                                      borderRadius: BorderRadius.circular(9),
                                      child: const Tooltip(
                                        message: 'New Task',
                                        child: SizedBox(
                                          width: 30,
                                          height: 30,
                                          child: Icon(
                                            Icons.add_rounded,
                                            size: 18,
                                            color: AppColors.abyss,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                IconButton(
                                  key: const ValueKey('stage2_collapse_button'),
                                  tooltip: 'Collapse Drawer',
                                  onPressed: widget.onCollapseDrawer,
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.all(4),
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 21,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Penalty Mode active status banner
                      if (penaltyMode)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.penalty.withValues(alpha: 0.14),
                            border: Border(
                              top: BorderSide(
                                color: AppColors.penalty.withValues(alpha: 0.34),
                              ),
                              bottom: BorderSide(
                                color: AppColors.penalty.withValues(alpha: 0.34),
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                size: 14,
                                color: AppColors.penalty,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  controller.consecutiveSlips >= 1
                                      ? 'PENALTY MODE (1.5× FRACTURED) · Tap − on a task to penalize'
                                      : 'PENALTY MODE · Tap − on a task to apply penalty',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 10,
                                    color: AppColors.penalty,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: widget.onQuickLogSlip,
                                child: const Text(
                                  'Direct Penalty',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.penalty,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Divider(
                          height: 1,
                          color: accent.withValues(alpha: 0.22),
                        ),

                      // Scrollable Task Checklist
                      Flexible(
                        child: activeTasks.isEmpty && completedTasks.isEmpty
                            ? _buildEmptyState(accent, attr.name, penaltyMode)
                            : ListView(
                                shrinkWrap: true,
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  10,
                                  12,
                                  12,
                                ),
                                children: [
                                  if (activeTasks.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      child: Center(
                                        child: Text(
                                          penaltyMode
                                              ? 'No active ${attr.name} objectives. Use "Direct Penalty" above to log a penalty.'
                                              : 'All active ${attr.name} objectives cleared.',
                                          textAlign: TextAlign.center,
                                          style: AppTypography.bodySmall,
                                        ),
                                      ),
                                    ),
                                  for (final activity in activeTasks) ...[
                                    _DrawerTaskTile(
                                      activity: activity,
                                      attribute: attr,
                                      isPenaltyMode: penaltyMode,
                                      completionsToday: controller
                                          .completionsTodayForActivity(
                                        activity.id,
                                      ),
                                      quantityToday: controller
                                          .quantityTodayForActivity(
                                        activity.id,
                                      ),
                                      streakDays: controller
                                          .streakDaysForActivity(activity.id),
                                      isDoneTodayOnce: controller
                                          .isDailyOnceCompletedToday(activity),
                                      onComplete: () =>
                                          widget.onCompleteActivity(activity),
                                      onLogPenalty: () =>
                                          widget.onLogPenalty(activity),
                                      onLogQuantity: () =>
                                          widget.onLogQuantity(activity),
                                      onEdit: () =>
                                          widget.onEditActivity(activity),
                                      onDelete: () =>
                                          widget.onDeleteActivity(activity),
                                      onStartFocus: () =>
                                          widget.onStartFocus(activity),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  if (!penaltyMode &&
                                      completedTasks.isNotEmpty) ...[
                                    InkWell(
                                      onTap: () => setState(
                                        () => _showCompleted = !_showCompleted,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 6,
                                        ),
                                        child: Row(
                                          children: [
                                            Text(
                                              'COMPLETED (${completedTasks.length})',
                                              style: AppTypography.caption
                                                  .copyWith(
                                                letterSpacing: 1.1,
                                                color: AppColors.textMuted,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Icon(
                                              _showCompleted
                                                  ? Icons
                                                      .keyboard_arrow_up_rounded
                                                  : Icons
                                                      .keyboard_arrow_down_rounded,
                                              size: 16,
                                              color: AppColors.textMuted,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (_showCompleted)
                                      for (final done in completedTasks) ...[
                                        _DrawerTaskTile(
                                          activity: done,
                                          attribute: attr,
                                          isPenaltyMode: false,
                                          completionsToday: 0,
                                          quantityToday: 0,
                                          streakDays: 0,
                                          isDoneTodayOnce: false,
                                          onComplete: () async {},
                                          onLogQuantity: () {},
                                          onEdit: () =>
                                              widget.onEditActivity(done),
                                          onDelete: () =>
                                              widget.onDeleteActivity(done),
                                          onReopen: () =>
                                              widget.onReopenTask(done),
                                        ),
                                        const SizedBox(height: 8),
                                      ],
                                  ],
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(Color accent, String attrName, bool penaltyMode) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            penaltyMode ? Icons.warning_amber_rounded : Icons.task_alt_rounded,
            size: 32,
            color: accent.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 8),
          Text(
            penaltyMode
                ? 'No $attrName Tasks to Penalize'
                : 'No $attrName Objectives Yet',
            style: AppTypography.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            penaltyMode
                ? 'Log a direct $attrName XP penalty or add a new objective first.'
                : 'Register a habit or task to begin charging this attribute.',
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: accent.withValues(alpha: 0.2),
              side: BorderSide(color: accent.withValues(alpha: 0.75)),
            ),
            onPressed:
                penaltyMode ? widget.onQuickLogSlip : widget.onQuickCreateTask,
            icon: Icon(
              penaltyMode ? Icons.remove_rounded : Icons.add_rounded,
              size: 17,
              color: penaltyMode ? AppColors.penalty : null,
            ),
            label: Text(
              penaltyMode
                  ? 'LOG DIRECT $attrName PENALTY'.toUpperCase()
                  : 'ADD $attrName TASK'.toUpperCase(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sleek `+` (Reward/Completion) / `−` (Penalty) segmented mode toggle shared
/// cleanly across Phase 1 (Floating Pill) and Phase 2 (Task Drawer).
class _ModeTogglePill extends StatelessWidget {
  const _ModeTogglePill({
    required this.isPenaltyMode,
    required this.rewardAccent,
    required this.rewardKey,
    required this.penaltyKey,
    required this.onChanged,
    this.compact = false,
  });

  final bool isPenaltyMode;
  final Color rewardAccent;
  final Key rewardKey;
  final Key penaltyKey;
  final ValueChanged<bool> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final btnSize = compact ? 28.0 : 31.0;

    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: AppColors.abyss.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: (isPenaltyMode ? AppColors.penalty : rewardAccent)
              .withValues(alpha: 0.48),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // '+' Reward / Completion Mode (selected by default)
          Material(
            color: !isPenaltyMode
                ? rewardAccent.withValues(alpha: 0.26)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(7.5),
            child: InkWell(
              key: rewardKey,
              onTap: () => onChanged(false),
              borderRadius: BorderRadius.circular(7.5),
              child: Tooltip(
                message: 'Completion / Reward Mode (+)',
                child: Container(
                  width: btnSize,
                  height: btnSize,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7.5),
                    border: Border.all(
                      color: !isPenaltyMode
                          ? rewardAccent.withValues(alpha: 0.85)
                          : Colors.transparent,
                    ),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: compact ? 16 : 18,
                    color: !isPenaltyMode ? rewardAccent : AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 2),
          // '−' Penalty Mode (transitions to Phase 2 with minus indicators)
          Material(
            color: isPenaltyMode
                ? AppColors.penalty.withValues(alpha: 0.28)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(7.5),
            child: InkWell(
              key: penaltyKey,
              onTap: () => onChanged(true),
              borderRadius: BorderRadius.circular(7.5),
              child: Tooltip(
                message: 'Penalty Mode (−)',
                child: Container(
                  width: btnSize,
                  height: btnSize,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7.5),
                    border: Border.all(
                      color: isPenaltyMode
                          ? AppColors.penalty.withValues(alpha: 0.92)
                          : Colors.transparent,
                    ),
                  ),
                  child: Icon(
                    Icons.remove_rounded,
                    size: compact ? 16 : 18,
                    color: isPenaltyMode
                        ? AppColors.penalty
                        : AppColors.penalty.withValues(alpha: 0.72),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact checklist row inside the translucent Phase 2 task drawer.
///
/// In Reward mode (`!isPenaltyMode`), shows a left completion checkbox (`✓`).
/// In Penalty mode (`isPenaltyMode`), replaces the left checkbox with a crimson
/// minus (`−`) indicator so the user can pick specific tasks to penalize.
class _DrawerTaskTile extends StatelessWidget {
  const _DrawerTaskTile({
    required this.activity,
    required this.attribute,
    required this.isPenaltyMode,
    required this.completionsToday,
    required this.quantityToday,
    required this.streakDays,
    required this.isDoneTodayOnce,
    required this.onComplete,
    this.onLogPenalty,
    required this.onLogQuantity,
    required this.onEdit,
    required this.onDelete,
    this.onStartFocus,
    this.onReopen,
  });

  final Activity activity;
  final CharacterAttribute attribute;
  final bool isPenaltyMode;
  final int completionsToday;
  final int quantityToday;
  final int streakDays;
  final bool isDoneTodayOnce;
  final Future<void> Function() onComplete;
  final Future<void> Function()? onLogPenalty;
  final VoidCallback onLogQuantity;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onStartFocus;
  final VoidCallback? onReopen;

  @override
  Widget build(BuildContext context) {
    final accent = isPenaltyMode ? AppColors.penalty : attribute.color;
    final isCompletedTask = activity.isCompleted;
    final isLockedDone = !isPenaltyMode && (isCompletedTask || isDoneTodayOnce);
    final rule = activity.trackingRule;
    final isQuantity =
        activity.isHabit && rule.mode == TrackingMode.quantityBased;
    final isMultiWithTarget = activity.isHabit &&
        rule.mode == TrackingMode.dailyMultiple &&
        (rule.targetCount ?? 0) > 0;
    final target = rule.targetCount ?? 1;
    final unit = (rule.unitLabel?.trim().isNotEmpty == true)
        ? rule.unitLabel!.trim()
        : 'units';

    double? progress;
    String? progressLabel;
    if (isQuantity) {
      progress = (quantityToday / target).clamp(0.0, 1.0);
      progressLabel = '$quantityToday / $target $unit';
    } else if (isMultiWithTarget) {
      progress = (completionsToday / target).clamp(0.0, 1.0);
      progressLabel = '$completionsToday / $target today';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 4, 9),
      decoration: BoxDecoration(
        color: isPenaltyMode
            ? AppColors.penalty.withValues(alpha: 0.08)
            : AppColors.abyss.withValues(alpha: isLockedDone ? 0.45 : 0.72),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isLockedDone
              ? AppColors.borderSubtle.withValues(alpha: 0.45)
              : accent.withValues(alpha: isPenaltyMode ? 0.45 : 0.28),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Left Action Indicator:
              // - Penalty Mode: Crimson Minus (−) indicator replacing checkbox
              // - Reward Mode: Standard Completion Checkbox (✓ / +)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  key: ValueKey(
                    isPenaltyMode
                        ? 'task_penalty_${activity.id}'
                        : 'task_check_${activity.id}',
                  ),
                  onTap: isPenaltyMode
                      ? () => onLogPenalty?.call()
                      : (isLockedDone
                          ? null
                          : () {
                              if (isQuantity) {
                                onLogQuantity();
                              } else {
                                onComplete();
                              }
                            }),
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isPenaltyMode
                          ? AppColors.penalty.withValues(alpha: 0.18)
                          : (isLockedDone
                              ? AppColors.success.withValues(alpha: 0.2)
                              : attribute.color.withValues(alpha: 0.14)),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: isPenaltyMode
                            ? AppColors.penalty
                            : (isLockedDone
                                ? AppColors.success
                                : attribute.color.withValues(alpha: 0.8)),
                        width: 1.4,
                      ),
                    ),
                    child: Icon(
                      isPenaltyMode
                          ? Icons.remove_rounded
                          : (isLockedDone
                              ? Icons.check_rounded
                              : (isQuantity
                                  ? Icons.add_rounded
                                  : Icons.check_rounded)),
                      size: 16,
                      color: isPenaltyMode
                          ? AppColors.penalty
                          : (isLockedDone
                              ? AppColors.success
                              : attribute.color.withValues(alpha: 0.85)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Task title + compact metadata badges
              Expanded(
                child: InkWell(
                  onTap: isPenaltyMode ? () => onLogPenalty?.call() : null,
                  borderRadius: BorderRadius.circular(6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          fontSize: 13.5,
                          decoration: isCompletedTask
                              ? TextDecoration.lineThrough
                              : null,
                          color: isLockedDone
                              ? AppColors.textMuted
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 6,
                        runSpacing: 3,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            isPenaltyMode
                                ? '-${activity.penaltyXp} XP penalty'
                                : '+${activity.xpReward} XP',
                            style: AppTypography.statValue.copyWith(
                              fontSize: 10.5,
                              color: isPenaltyMode
                                  ? AppColors.penalty
                                  : AppColors.cyan,
                            ),
                          ),
                          Text(
                            activity.isHabit ? '· Habit' : '· Task',
                            style: AppTypography.caption.copyWith(
                              fontSize: 10,
                              color: AppColors.textMuted,
                            ),
                          ),
                          if (!isPenaltyMode &&
                              activity.isHabit &&
                              !isQuantity &&
                              !isMultiWithTarget &&
                              completionsToday > 0)
                            Text(
                              '· $completionsToday× today',
                              style: AppTypography.caption.copyWith(
                                fontSize: 10,
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          if (activity.isHabit && streakDays >= 2)
                            Text(
                              '🔥 ${streakDays}d',
                              style: AppTypography.caption.copyWith(
                                fontSize: 10,
                                color: AppColors.warning,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          if (!isPenaltyMode &&
                              activity.isHabit &&
                              !activity.isScheduledEveryDay)
                            Text(
                              '· ${activity.scheduleSummary}',
                              style: AppTypography.caption.copyWith(
                                fontSize: 9.8,
                                color: AppColors.iceBlue,
                              ),
                            ),
                          if (!isPenaltyMode &&
                              !isCompletedTask &&
                              activity.hasReminder)
                            Text(
                              '· ${activity.formattedReminderTime!}',
                              style: AppTypography.caption.copyWith(
                                fontSize: 9.8,
                                color: AppColors.cyan,
                              ),
                            ),
                          if (!isPenaltyMode && isDoneTodayOnce)
                            Text(
                              '· Done Today',
                              style: AppTypography.caption.copyWith(
                                fontSize: 10,
                                color: AppColors.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Quick Focus Chamber button (Reward mode only)
              if (!isPenaltyMode && !isLockedDone && onStartFocus != null)
                IconButton(
                  tooltip: 'Focus Chamber',
                  onPressed: onStartFocus,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(),
                  icon: const Icon(
                    Icons.timer_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),

              // Overflow menu (Focus & Log Penalty hidden in Penalty Mode)
              PopupMenuButton<String>(
                key: ValueKey('task_menu_${activity.id}'),
                icon: const Icon(
                  Icons.more_vert_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
                padding: EdgeInsets.zero,
                color: AppColors.surfaceCleanElevated,
                onSelected: (value) {
                  if (value == 'focus') onStartFocus?.call();
                  if (value == 'penalty') onLogPenalty?.call();
                  if (value == 'edit') onEdit();
                  if (value == 'reopen') onReopen?.call();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  if (!isPenaltyMode && !isLockedDone && onStartFocus != null)
                    const PopupMenuItem(
                      value: 'focus',
                      child: Row(
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 17,
                            color: AppColors.cyan,
                          ),
                          SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              'Focus Chamber',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (!isPenaltyMode && !isCompletedTask && onLogPenalty != null)
                    PopupMenuItem(
                      value: 'penalty',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.remove_circle_outline_rounded,
                            size: 17,
                            color: AppColors.penalty,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              activity.hasPenalty
                                  ? 'Log Penalty (${activity.penaltyType.shortLabel})'
                                  : 'Log Penalty',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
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
                  if (isCompletedTask && onReopen != null)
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

          if (!isPenaltyMode && progress != null && progressLabel != null) ...[
            const SizedBox(height: 7),
            Padding(
              padding: const EdgeInsets.only(left: 38, right: 8),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        progressLabel,
                        style: AppTypography.caption.copyWith(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: AppTypography.caption.copyWith(
                          fontSize: 10,
                          color: attribute.color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  GlowProgressBar(
                    progress: progress,
                    color: progress >= 1.0 ? AppColors.success : attribute.color,
                    height: 4,
                    showGlow: false,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
