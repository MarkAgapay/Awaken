import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/activity.dart';
import '../../../data/models/activity_completion.dart';
import '../../../state/app_scope.dart';
import 'widgets/activity_card.dart';
import 'widgets/activity_form_sheet.dart';
import 'widgets/completion_history_tile.dart';
import 'widgets/focus_chamber_sheet.dart';

enum _TasksFilter {
  today,
  all,
  habits,
  tasks,
  completed,
}

enum _TasksSort {
  newest,
  highestXp,
  dueSoon,
  alphabetical,
}

/// Primary productivity screen for creating, searching, sorting, focusing,
/// and completing real-life Habits and Tasks.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  _TasksFilter _filter = _TasksFilter.all;
  _TasksSort _sort = _TasksSort.newest;
  String? _attributeFilterId;
  bool _showSearch = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Activity> _applySortAndSearch(List<Activity> source) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = source.where((a) {
      if (query.isEmpty) return true;
      return a.title.toLowerCase().contains(query) ||
          a.description.toLowerCase().contains(query);
    }).toList();

    switch (_sort) {
      case _TasksSort.newest:
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case _TasksSort.highestXp:
        filtered.sort((a, b) => b.xpReward.compareTo(a.xpReward));
      case _TasksSort.dueSoon:
        filtered.sort((a, b) {
          if (a.dueDate == null && b.dueDate == null) {
            return b.createdAt.compareTo(a.createdAt);
          }
          if (a.dueDate == null) return 1;
          if (b.dueDate == null) return -1;
          return a.dueDate!.compareTo(b.dueDate!);
        });
      case _TasksSort.alphabetical:
        filtered.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final attributes = controller.attributes;
    final activeList = controller.activeActivities;
    final completedTasks = controller.completedTaskActivities;
    final completionLogs = controller.completions;
    final activeTrials = controller.activeRealmTrials;
    final claimableDailyCount = controller.claimableDailyDirectiveCount;

    final todayCount =
        activeList.where((a) => a.isTask || a.isScheduledToday).length;

    final filteredActive = _applySortAndSearch(
      activeList.where((activity) {
        if (_filter == _TasksFilter.today &&
            activity.isHabit &&
            !activity.isScheduledToday) {
          return false;
        }
        if (_filter == _TasksFilter.habits && !activity.isHabit) return false;
        if (_filter == _TasksFilter.tasks && !activity.isTask) return false;
        if (_attributeFilterId != null &&
            activity.attributeId != _attributeFilterId) {
          return false;
        }
        return true;
      }).toList(),
    );

    final filteredCompletedTasks = _applySortAndSearch(
      completedTasks.where((activity) {
        if (_attributeFilterId != null &&
            activity.attributeId != _attributeFilterId) {
          return false;
        }
        return true;
      }).toList(),
    );

    final query = _searchController.text.trim().toLowerCase();
    final filteredLogs = completionLogs.where((log) {
      if (_attributeFilterId != null &&
          log.attributeId != _attributeFilterId) {
        return false;
      }
      if (query.isNotEmpty &&
          !log.activityTitleSnapshot.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openActivityForm(context),
        backgroundColor: AppColors.electricBlue,
        foregroundColor: AppColors.textPrimary,
        elevation: 4,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New Activity',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.4),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Clean Productivity Header + Search & Sort Controls
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tasks & Habits', style: AppTypography.titleLarge),
                        const SizedBox(height: 2),
                        Text(
                          '${activeList.length} active · +${controller.xpEarnedToday} XP earned today',
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Search Activities',
                    onPressed: () {
                      setState(() {
                        _showSearch = !_showSearch;
                        if (!_showSearch) _searchController.clear();
                      });
                    },
                    icon: Icon(
                      _showSearch ? Icons.close_rounded : Icons.search_rounded,
                      size: 20,
                      color:
                          _showSearch ? AppColors.cyan : AppColors.textSecondary,
                    ),
                  ),
                  PopupMenuButton<_TasksSort>(
                    tooltip: 'Sort Activities',
                    icon: Icon(
                      Icons.sort_rounded,
                      size: 20,
                      color: _sort == _TasksSort.newest
                          ? AppColors.textSecondary
                          : AppColors.cyan,
                    ),
                    color: AppColors.surfaceCleanElevated,
                    onSelected: (value) => setState(() => _sort = value),
                    itemBuilder: (_) => [
                      _sortItem(_TasksSort.newest, 'Newest First'),
                      _sortItem(_TasksSort.highestXp, 'Highest XP'),
                      _sortItem(_TasksSort.dueSoon, 'Due Soonest'),
                      _sortItem(_TasksSort.alphabetical, 'Title (A–Z)'),
                    ],
                  ),
                ],
              ),
            ),

            // Toggleable Search Input
            if (_showSearch)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search habits or tasks...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 19),
                    isDense: true,
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                ),
              ),

            // Ready Daily Directive / Active Trial compact alert strip
            if (claimableDailyCount > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        size: 16,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$claimableDailyCount Daily Directive reward${claimableDailyCount > 1 ? 's' : ''} ready to claim in Quests',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (activeTrials.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Builder(
                  builder: (_) {
                    final topTrial = activeTrials.first;
                    final ready = topTrial.isReadyToClaim;
                    final accent = ready ? AppColors.warning : AppColors.cyan;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            ready
                                ? Icons.auto_awesome_rounded
                                : Icons.explore_rounded,
                            size: 16,
                            color: accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              ready
                                  ? '${topTrial.title} complete — claim +${topTrial.rewardXp} XP in World'
                                  : 'Active Trial: ${topTrial.title} (${topTrial.progressLabel})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

            // View filter bar (Today / All Active / Habits / Tasks / Completed)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _FilterTab(
                    label: 'Today',
                    count: todayCount,
                    selected: _filter == _TasksFilter.today,
                    onTap: () => setState(() => _filter = _TasksFilter.today),
                  ),
                  const SizedBox(width: 8),
                  _FilterTab(
                    label: 'All Active',
                    count: activeList.length,
                    selected: _filter == _TasksFilter.all,
                    onTap: () => setState(() => _filter = _TasksFilter.all),
                  ),
                  const SizedBox(width: 8),
                  _FilterTab(
                    label: 'Habits',
                    count: activeList.where((a) => a.isHabit).length,
                    selected: _filter == _TasksFilter.habits,
                    onTap: () => setState(() => _filter = _TasksFilter.habits),
                  ),
                  const SizedBox(width: 8),
                  _FilterTab(
                    label: 'Tasks',
                    count: activeList.where((a) => a.isTask).length,
                    selected: _filter == _TasksFilter.tasks,
                    onTap: () => setState(() => _filter = _TasksFilter.tasks),
                  ),
                  const SizedBox(width: 8),
                  _FilterTab(
                    label: 'Completed',
                    count: completionLogs.length,
                    selected: _filter == _TasksFilter.completed,
                    onTap: () =>
                        setState(() => _filter = _TasksFilter.completed),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // Attribute filter chips
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _AttributeFilterPill(
                    label: 'All Attributes',
                    color: AppColors.cyan,
                    selected: _attributeFilterId == null,
                    onTap: () => setState(() => _attributeFilterId = null),
                  ),
                  for (final attr in attributes) ...[
                    const SizedBox(width: 8),
                    _AttributeFilterPill(
                      label: attr.name,
                      color: attr.color,
                      selected: _attributeFilterId == attr.id,
                      onTap: () => setState(() {
                        _attributeFilterId =
                            _attributeFilterId == attr.id ? null : attr.id;
                      }),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: _filter == _TasksFilter.completed
                  ? _buildCompletedView(
                      context,
                      filteredCompletedTasks,
                      filteredLogs,
                    )
                  : _buildActiveView(context, filteredActive),
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<_TasksSort> _sortItem(_TasksSort value, String label) {
    final selected = _sort == value;
    return PopupMenuItem<_TasksSort>(
      value: value,
      child: Row(
        children: [
          Icon(
            selected ? Icons.check_rounded : Icons.circle_outlined,
            size: 16,
            color: selected ? AppColors.cyan : AppColors.textMuted,
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.cyan : AppColors.textPrimary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveView(BuildContext context, List<Activity> items) {
    final controller = AppScope.of(context);

    if (items.isEmpty) {
      final hasFilter = _attributeFilterId != null ||
          _filter != _TasksFilter.all ||
          _searchController.text.trim().isNotEmpty;
      return _EmptyState(
        icon: Icons.bolt_rounded,
        title: hasFilter
            ? 'No matching objectives'
            : 'No objectives registered yet',
        message: hasFilter
            ? 'Adjust your search or filter, or register a new activity under this category.'
            : 'Create your first Habit or Task to start earning real XP for your Character and Core Attributes.',
        actionLabel: 'Register First Objective',
        onAction: () => _openActivityForm(context),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final activity = items[index];
        final attribute = controller.attributeById(activity.attributeId);
        final isDoneOnce = controller.isDailyOnceCompletedToday(activity);
        final isQuantity = activity.isHabit &&
            activity.trackingRule.mode == TrackingMode.quantityBased;

        final card = ActivityCard(
          activity: activity,
          attribute: attribute,
          completionsToday:
              controller.completionsTodayForActivity(activity.id),
          quantityToday: controller.quantityTodayForActivity(activity.id),
          streakDays: controller.streakDaysForActivity(activity.id),
          isDoneTodayOnce: isDoneOnce,
          onComplete: () => controller.completeActivity(activity.id),
          onLogQuantity: () => _openQuantitySheet(context, activity),
          onStartFocus: () => _openFocusChamber(context, activity),
          onEdit: () => _openActivityForm(context, existing: activity),
          onDelete: () => _confirmDelete(context, activity),
        );

        if (isDoneOnce) return card;

        return Dismissible(
          key: ValueKey('swipe_${activity.id}'),
          direction: DismissDirection.startToEnd,
          dismissThresholds: const {DismissDirection.startToEnd: 0.28},
          confirmDismiss: (_) async {
            if (isQuantity) {
              _openQuantitySheet(context, activity);
            } else {
              await controller.completeActivity(activity.id);
            }
            return false;
          },
          background: Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: attribute.color.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: attribute.color.withValues(alpha: 0.75),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isQuantity
                      ? Icons.add_circle_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  color: attribute.color,
                ),
                const SizedBox(width: 10),
                Text(
                  isQuantity
                      ? 'LOG PROGRESS'
                      : 'COMPLETE (+${activity.xpReward} XP)',
                  style: AppTypography.systemTag.copyWith(
                    color: attribute.color,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          child: card,
        );
      },
    );
  }

  Widget _buildCompletedView(
    BuildContext context,
    List<Activity> completedTasks,
    List<ActivityCompletion> logs,
  ) {
    final controller = AppScope.of(context);

    if (completedTasks.isEmpty && logs.isEmpty) {
      return const _EmptyState(
        icon: Icons.history_rounded,
        title: 'No completed objectives yet',
        message:
            'Completed tasks, Grand Quest milestones, and logged habit entries will be recorded here permanently.',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      children: [
        if (completedTasks.isNotEmpty) ...[
          Text(
            'CLEARED TASKS (${completedTasks.length})',
            style: AppTypography.caption.copyWith(
              letterSpacing: 1.2,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (final task in completedTasks) ...[
            ActivityCard(
              activity: task,
              attribute: controller.attributeById(task.attributeId),
              completionsToday: 0,
              quantityToday: 0,
              streakDays: 0,
              isDoneTodayOnce: false,
              onComplete: () async {},
              onLogQuantity: () {},
              onEdit: () {},
              onReopen: () => controller.reopenCompletedTask(task.id),
              onDelete: () => _confirmDelete(context, task),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
        ],
        if (logs.isNotEmpty) ...[
          Text(
            'XP COMPLETION LOG (${logs.length})',
            style: AppTypography.caption.copyWith(
              letterSpacing: 1.2,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (final log in logs) ...[
            CompletionHistoryTile(
              completion: log,
              attributeColor: controller.attributeById(log.attributeId).color,
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }

  void _openActivityForm(BuildContext context, {Activity? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ActivityFormSheet(existingActivity: existing),
    );
  }

  void _openFocusChamber(BuildContext context, Activity activity) {
    final controller = AppScope.read(context);
    final attribute = controller.attributeById(activity.attributeId);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FocusChamberSheet(
        activity: activity,
        attribute: attribute,
      ),
    );
  }

  void _openQuantitySheet(BuildContext context, Activity activity) {
    final controller = AppScope.read(context);
    final currentQty = controller.quantityTodayForActivity(activity.id);
    final target = (activity.trackingRule.targetCount ?? 10).clamp(1, 100000);
    final unit = (activity.trackingRule.unitLabel?.trim().isNotEmpty == true)
        ? activity.trackingRule.unitLabel!.trim()
        : 'units';
    final remaining = (target - (currentQty % target)).clamp(1, target);
    final qtyController = TextEditingController(text: '$remaining');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('LOG QUANTITY', style: AppTypography.systemTag),
                  const SizedBox(height: 4),
                  Text(activity.title, style: AppTypography.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    'Today: $currentQty / $target $unit (+${activity.xpReward} XP per $target $unit)',
                    style: AppTypography.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final preset in {1, 5, 10, remaining})
                        ActionChip(
                          label: Text(
                            preset == remaining && remaining > 1
                                ? '+$preset (Finish Target)'
                                : '+$preset $unit',
                          ),
                          onPressed: () {
                            qtyController.text = '$preset';
                          },
                          backgroundColor: AppColors.surfaceInput,
                          side: const BorderSide(color: AppColors.borderSubtle),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: qtyController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Amount to add',
                      suffixText: unit,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        final amount =
                            int.tryParse(qtyController.text.trim()) ?? 0;
                        if (amount < 1) return;
                        Navigator.of(sheetContext).pop();
                        await controller.completeActivity(
                          activity.id,
                          quantity: amount,
                        );
                      },
                      child: const Text('LOG PROGRESS'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ).whenComplete(qtyController.dispose);
  }

  Future<void> _confirmDelete(BuildContext context, Activity activity) async {
    final controller = AppScope.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Remove Objective?'),
          content: Text(
            'Remove "${activity.title}"? Any XP you have already earned from this activity will be preserved.',
            style: AppTypography.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('REMOVE'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await controller.deleteActivity(activity.id);
    }
  }
}

class _FilterTab extends StatelessWidget {
  const _FilterTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.electricBlue.withValues(alpha: 0.22)
              : AppColors.surfaceClean,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.cyan : AppColors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                color: selected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: AppTypography.caption.copyWith(
                color: selected ? AppColors.cyan : AppColors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttributeFilterPill extends StatelessWidget {
  const _AttributeFilterPill({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? color.withValues(alpha: 0.8)
                : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            color: selected ? color : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.surfaceClean,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Icon(icon, size: 28, color: AppColors.cyan),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
