import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/constants/progression_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/activity.dart';
import '../../../state/app_scope.dart';

/// Modal bottom sheet for creating or editing a Habit or Task, including
/// flexible habit tracking rules (once-daily, multi-completion, quantity-based).
class ActivityFormSheet extends StatefulWidget {
  const ActivityFormSheet({
    super.key,
    this.existingActivity,
  });

  final Activity? existingActivity;

  @override
  State<ActivityFormSheet> createState() => _ActivityFormSheetState();
}

class _ActivityFormSheetState extends State<ActivityFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _xpController;
  late final TextEditingController _targetCountController;
  late final TextEditingController _unitLabelController;

  late ActivityType _selectedType;
  late TrackingMode _selectedTrackingMode;
  DateTime? _selectedDueDate;
  late Set<int> _selectedWeekdays;
  TimeOfDay? _selectedReminderTime;
  String? _selectedAttributeId;
  bool _initialized = false;

  bool get _isEditing => widget.existingActivity != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingActivity;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController =
        TextEditingController(text: existing?.description ?? '');
    _xpController = TextEditingController(
      text: '${existing?.xpReward ?? ProgressionConfig.defaultActivityXp}',
    );
    _selectedType = existing?.type ?? ActivityType.habit;
    _selectedTrackingMode = existing?.trackingRule.mode ??
        TrackingRule.defaultFor(_selectedType).mode;
    _selectedDueDate = existing?.dueDate;
    _selectedWeekdays = Set<int>.from(
      existing?.scheduledWeekdays ?? Activity.allWeekdays,
    );
    if (existing != null && existing.hasReminder) {
      _selectedReminderTime = TimeOfDay(
        hour: existing.reminderHour!,
        minute: existing.reminderMinute!,
      );
    }

    _targetCountController = TextEditingController(
      text: existing?.trackingRule.targetCount != null
          ? '${existing!.trackingRule.targetCount}'
          : (_selectedTrackingMode == TrackingMode.quantityBased ? '20' : ''),
    );
    _unitLabelController = TextEditingController(
      text: existing?.trackingRule.unitLabel ?? 'mins',
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final controller = AppScope.read(context);
      _selectedAttributeId = widget.existingActivity?.attributeId ??
          controller.attributes.first.id;
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _xpController.dispose();
    _targetCountController.dispose();
    _unitLabelController.dispose();
    super.dispose();
  }

  void _onTypeChanged(ActivityType type) {
    setState(() {
      _selectedType = type;
      _selectedTrackingMode = TrackingRule.defaultFor(type).mode;
    });
  }

  void _onTrackingModeChanged(TrackingMode mode) {
    setState(() {
      _selectedTrackingMode = mode;
      if (mode == TrackingMode.quantityBased &&
          _targetCountController.text.trim().isEmpty) {
        _targetCountController.text = '20';
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final controller = AppScope.read(context);
    final xp = int.tryParse(_xpController.text.trim()) ??
        ProgressionConfig.defaultActivityXp;
    final attributeId = _selectedAttributeId ?? controller.attributes.first.id;

    int? targetCount;
    String? unitLabel;
    if (_selectedType == ActivityType.habit) {
      final parsedTarget = int.tryParse(_targetCountController.text.trim());
      if (_selectedTrackingMode == TrackingMode.quantityBased) {
        targetCount = (parsedTarget != null && parsedTarget > 0)
            ? parsedTarget
            : 10;
        final trimmedUnit = _unitLabelController.text.trim();
        unitLabel = trimmedUnit.isNotEmpty ? trimmedUnit : 'units';
      } else if (_selectedTrackingMode == TrackingMode.dailyMultiple &&
          parsedTarget != null &&
          parsedTarget > 0) {
        targetCount = parsedTarget;
      }
    }

    final rule = TrackingRule(
      mode: _selectedType == ActivityType.task
          ? TrackingMode.singleCompletion
          : _selectedTrackingMode,
      targetCount: targetCount,
      unitLabel: unitLabel,
    );

    final sortedDays = _selectedWeekdays.toList()..sort();

    if (_isEditing) {
      await controller.updateActivity(
        activityId: widget.existingActivity!.id,
        title: _titleController.text,
        description: _descriptionController.text,
        type: _selectedType,
        attributeId: attributeId,
        xpReward: xp,
        trackingRule: rule,
        dueDate: _selectedDueDate,
        clearDueDate: _selectedDueDate == null,
        scheduledWeekdays: sortedDays,
        reminderHour: _selectedReminderTime?.hour,
        reminderMinute: _selectedReminderTime?.minute,
        clearReminder: _selectedReminderTime == null,
      );
    } else {
      await controller.createActivity(
        title: _titleController.text,
        description: _descriptionController.text,
        type: _selectedType,
        attributeId: attributeId,
        xpReward: xp,
        trackingRule: rule,
        dueDate: _selectedDueDate,
        scheduledWeekdays: sortedDays,
        reminderHour: _selectedReminderTime?.hour,
        reminderMinute: _selectedReminderTime?.minute,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final attributes = controller.attributes;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Form(
            key: _formKey,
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
                  _isEditing ? 'MODIFY OBJECTIVE' : 'REGISTER OBJECTIVE',
                  style: AppTypography.systemTag,
                ),
                const SizedBox(height: 4),
                Text(
                  _isEditing ? 'Edit Activity' : 'New Habit or Task',
                  style: AppTypography.titleLarge,
                ),
                const SizedBox(height: 16),

                // Type selector (Habit vs Task)
                Row(
                  children: [
                    Expanded(
                      child: _TypeSelectorTile(
                        label: 'Habit',
                        subtitle: 'Recurring routine',
                        icon: Icons.repeat_rounded,
                        selected: _selectedType == ActivityType.habit,
                        onTap: () => _onTypeChanged(ActivityType.habit),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TypeSelectorTile(
                        label: 'Task',
                        subtitle: 'One-time objective',
                        icon: Icons.task_alt_rounded,
                        selected: _selectedType == ActivityType.task,
                        onTap: () => _onTypeChanged(ActivityType.task),
                      ),
                    ),
                  ],
                ),

                // Flexible Habit Tracking Rules
                if (_selectedType == ActivityType.habit) ...[
                  const SizedBox(height: 16),
                  Text(
                    'TRACKING RULE',
                    style: AppTypography.caption.copyWith(
                      letterSpacing: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _TrackingModeChip(
                          label: 'Multi',
                          selected:
                              _selectedTrackingMode == TrackingMode.dailyMultiple,
                          onTap: () =>
                              _onTrackingModeChanged(TrackingMode.dailyMultiple),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _TrackingModeChip(
                          label: 'Once Daily',
                          selected:
                              _selectedTrackingMode == TrackingMode.dailyOnce,
                          onTap: () =>
                              _onTrackingModeChanged(TrackingMode.dailyOnce),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _TrackingModeChip(
                          label: 'Quantity',
                          selected:
                              _selectedTrackingMode == TrackingMode.quantityBased,
                          onTap: () =>
                              _onTrackingModeChanged(TrackingMode.quantityBased),
                        ),
                      ),
                    ],
                  ),
                  if (_selectedTrackingMode == TrackingMode.dailyMultiple) ...[
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _targetCountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Daily Target Count (optional)',
                        hintText: 'Leave blank for open-ended logging',
                      ),
                    ),
                  ],
                  if (_selectedTrackingMode == TrackingMode.quantityBased) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _targetCountController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Daily Target',
                              hintText: 'e.g., 20',
                            ),
                            validator: (val) {
                              if (_selectedType == ActivityType.habit &&
                                  _selectedTrackingMode ==
                                      TrackingMode.quantityBased) {
                                final n = int.tryParse(val?.trim() ?? '');
                                if (n == null || n < 1) {
                                  return 'Min 1';
                                }
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _unitLabelController,
                            decoration: const InputDecoration(
                              labelText: 'Unit',
                              hintText: 'pages, mins, reps',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],

                  // Custom Habit Weekday Schedule
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        'WEEKDAY SCHEDULE',
                        style: AppTypography.caption.copyWith(
                          letterSpacing: 1.2,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => setState(
                          () => _selectedWeekdays = {1, 2, 3, 4, 5, 6, 7},
                        ),
                        child: const Text('Daily', style: TextStyle(fontSize: 12)),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => setState(
                          () => _selectedWeekdays = {1, 2, 3, 4, 5},
                        ),
                        child: const Text('Weekdays', style: TextStyle(fontSize: 12)),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => setState(
                          () => _selectedWeekdays = {6, 7},
                        ),
                        child: const Text('Weekends', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (index) {
                      final weekday = index + 1;
                      const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                      final selected = _selectedWeekdays.contains(weekday);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            if (selected && _selectedWeekdays.length > 1) {
                              _selectedWeekdays.remove(weekday);
                            } else {
                              _selectedWeekdays.add(weekday);
                            }
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected
                                ? AppColors.electricBlue.withValues(alpha: 0.25)
                                : AppColors.surfaceInput,
                            border: Border.all(
                              color: selected
                                  ? AppColors.cyan
                                  : AppColors.borderSubtle,
                              width: selected ? 1.3 : 1.0,
                            ),
                          ),
                          child: Text(
                            letters[index],
                            style: AppTypography.caption.copyWith(
                              color: selected
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],

                // Optional Due Date selector for Tasks
                if (_selectedType == ActivityType.task) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        'DUE DATE (OPTIONAL)',
                        style: AppTypography.caption.copyWith(
                          letterSpacing: 1.2,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      if (_selectedDueDate != null)
                        TextButton(
                          onPressed: () =>
                              setState(() => _selectedDueDate = null),
                          child: const Text('Clear'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        label: const Text('Today'),
                        onPressed: () {
                          final now = DateTime.now();
                          setState(
                            () => _selectedDueDate =
                                DateTime(now.year, now.month, now.day),
                          );
                        },
                        backgroundColor: AppColors.surfaceInput,
                        side: const BorderSide(color: AppColors.borderSubtle),
                      ),
                      ActionChip(
                        label: const Text('Tomorrow'),
                        onPressed: () {
                          final next =
                              DateTime.now().add(const Duration(days: 1));
                          setState(
                            () => _selectedDueDate =
                                DateTime(next.year, next.month, next.day),
                          );
                        },
                        backgroundColor: AppColors.surfaceInput,
                        side: const BorderSide(color: AppColors.borderSubtle),
                      ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.calendar_today_rounded,
                          size: 14,
                        ),
                        label: Text(
                          _selectedDueDate != null
                              ? '${_selectedDueDate!.year}-${_selectedDueDate!.month.toString().padLeft(2, '0')}-${_selectedDueDate!.day.toString().padLeft(2, '0')}'
                              : 'Pick Date',
                        ),
                        onPressed: () async {
                          final now = DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDueDate ?? now,
                            firstDate: DateTime(now.year - 1),
                            lastDate: DateTime(now.year + 5),
                          );
                          if (picked != null) {
                            setState(() => _selectedDueDate = picked);
                          }
                        },
                        backgroundColor: _selectedDueDate != null
                            ? AppColors.electricBlue.withValues(alpha: 0.2)
                            : AppColors.surfaceInput,
                        side: BorderSide(
                          color: _selectedDueDate != null
                              ? AppColors.cyan
                              : AppColors.borderSubtle,
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 16),

                // Title field
                TextFormField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    hintText: 'e.g., 30 min strength training',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a title.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                // Description field
                TextFormField(
                  controller: _descriptionController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    hintText: 'Details or completion criteria',
                  ),
                ),
                const SizedBox(height: 16),

                // Attribute picker
                Text(
                  'ASSIGNED ATTRIBUTE',
                  style: AppTypography.caption.copyWith(
                    letterSpacing: 1.2,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: attributes.map((attr) {
                    final selected = attr.id == _selectedAttributeId;
                    return ChoiceChip(
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _selectedAttributeId = attr.id),
                      avatar: Icon(
                        AttributeIcons.resolve(attr.iconKey),
                        size: 16,
                        color: selected ? attr.color : AppColors.textMuted,
                      ),
                      label: Text(attr.name),
                      backgroundColor: AppColors.surfaceInput,
                      selectedColor: attr.color.withValues(alpha: 0.2),
                      side: BorderSide(
                        color: selected ? attr.color : AppColors.borderSubtle,
                      ),
                      labelStyle: AppTypography.bodySmall.copyWith(
                        color: selected
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // XP Reward input & presets
                Text(
                  _selectedType == ActivityType.habit &&
                          _selectedTrackingMode == TrackingMode.quantityBased
                      ? 'XP REWARD (PER COMPLETED TARGET)'
                      : 'XP REWARD (AWARDED TO ATTRIBUTE & CHARACTER)',
                  style: AppTypography.caption.copyWith(
                    letterSpacing: 1.1,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ProgressionConfig.xpQuickPresets.map((preset) {
                    final isCurrent =
                        int.tryParse(_xpController.text.trim()) == preset;
                    return ActionChip(
                      label: Text('+$preset XP'),
                      onPressed: () {
                        setState(() => _xpController.text = '$preset');
                      },
                      backgroundColor: isCurrent
                          ? AppColors.electricBlue.withValues(alpha: 0.24)
                          : AppColors.surfaceInput,
                      side: BorderSide(
                        color: isCurrent
                            ? AppColors.cyan
                            : AppColors.borderSubtle,
                      ),
                      labelStyle: AppTypography.statValue.copyWith(
                        fontSize: 12,
                        color: isCurrent
                            ? AppColors.cyan
                            : AppColors.textSecondary,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _xpController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Custom XP Amount',
                    suffixText: 'XP',
                  ),
                  validator: (value) {
                    final parsed = int.tryParse(value?.trim() ?? '');
                    if (parsed == null ||
                        parsed < ProgressionConfig.minActivityXp) {
                      return 'Enter at least ${ProgressionConfig.minActivityXp} XP.';
                    }
                    if (parsed > ProgressionConfig.maxActivityXp) {
                      return 'Maximum is ${ProgressionConfig.maxActivityXp} XP.';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Optional Local Reminder Time
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceInput,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selectedReminderTime != null
                          ? AppColors.cyan.withValues(alpha: 0.6)
                          : AppColors.borderSubtle,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _selectedReminderTime != null
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_none_rounded,
                        size: 19,
                        color: _selectedReminderTime != null
                            ? AppColors.cyan
                            : AppColors.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Local Reminder (optional)',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              _selectedReminderTime != null
                                  ? 'Scheduled at ${_selectedReminderTime!.format(context)}'
                                  : 'No reminder set',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      if (_selectedReminderTime != null)
                        IconButton(
                          tooltip: 'Clear reminder',
                          onPressed: () =>
                              setState(() => _selectedReminderTime = null),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                        ),
                      TextButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _selectedReminderTime ??
                                const TimeOfDay(hour: 9, minute: 0),
                          );
                          if (picked != null) {
                            setState(() => _selectedReminderTime = picked);
                          }
                        },
                        child: Text(
                          _selectedReminderTime != null ? 'Change' : 'Set Time',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submit,
                    child: Text(
                      _isEditing ? 'SAVE CHANGES' : 'REGISTER OBJECTIVE',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrackingModeChip extends StatelessWidget {
  const _TrackingModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.electricBlue.withValues(alpha: 0.2)
              : AppColors.surfaceInput,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.cyan : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.bodySmall.copyWith(
            fontSize: 12,
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _TypeSelectorTile extends StatelessWidget {
  const _TypeSelectorTile({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.electricBlue.withValues(alpha: 0.16)
              : AppColors.surfaceInput,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.cyan : AppColors.borderSubtle,
            width: selected ? 1.3 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? AppColors.cyan : AppColors.textMuted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTypography.titleSmall.copyWith(
                      color: selected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(fontSize: 10.5),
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
