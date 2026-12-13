import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/constants/progression_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/activity.dart';
import '../../../state/app_scope.dart';

/// Modal bottom sheet for creating or editing a Habit or Task using progressive
/// disclosure: essential fields upfront, granular rules inside a collapsible
/// Advanced Options panel with sensible defaults pre-selected.
class ActivityFormSheet extends StatefulWidget {
  const ActivityFormSheet({
    super.key,
    this.existingActivity,
    this.initialAttributeId,
  });

  final Activity? existingActivity;
  final String? initialAttributeId;

  @override
  State<ActivityFormSheet> createState() => _ActivityFormSheetState();
}

class _ActivityFormSheetState extends State<ActivityFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _xpController;
  late final TextEditingController _penaltyXpController;
  late final TextEditingController _targetCountController;
  late final TextEditingController _unitLabelController;

  late ActivityType _selectedType;
  late TrackingMode _selectedTrackingMode;
  late PenaltyType _selectedPenaltyType;
  DateTime? _selectedDueDate;
  late Set<int> _selectedWeekdays;
  TimeOfDay? _selectedReminderTime;
  String? _selectedAttributeId;
  bool _showAdvanced = false;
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
    _penaltyXpController = TextEditingController(
      text: '${existing?.penaltyXp ?? ProgressionConfig.defaultActivityXp}',
    );
    _selectedType = existing?.type ?? ActivityType.habit;
    _selectedTrackingMode = existing?.trackingRule.mode ??
        TrackingRule.defaultFor(_selectedType).mode;
    _selectedPenaltyType = existing?.penaltyType ?? PenaltyType.none;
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

    // Auto-expand Advanced Options only when editing an item that uses them
    if (existing != null) {
      final hasCustomRule = existing.isHabit &&
          (existing.trackingRule.mode != TrackingMode.dailyMultiple ||
              existing.trackingRule.targetCount != null ||
              !existing.isScheduledEveryDay);
      final hasExtraFields = existing.description.isNotEmpty ||
          existing.dueDate != null ||
          existing.hasReminder ||
          existing.hasPenalty ||
          !ProgressionConfig.xpQuickPresets.contains(existing.xpReward);
      _showAdvanced = hasCustomRule || hasExtraFields;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final controller = AppScope.read(context);
      _selectedAttributeId = widget.existingActivity?.attributeId ??
          widget.initialAttributeId ??
          controller.attributes.first.id;
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _xpController.dispose();
    _penaltyXpController.dispose();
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

  String _advancedSummary(BuildContext context) {
    final parts = <String>[];
    if (_selectedType == ActivityType.habit) {
      final modeLabel = switch (_selectedTrackingMode) {
        TrackingMode.dailyOnce => 'Once Daily',
        TrackingMode.quantityBased =>
          '${_targetCountController.text.trim().isEmpty ? '20' : _targetCountController.text.trim()} ${_unitLabelController.text.trim().isEmpty ? 'units' : _unitLabelController.text.trim()}',
        _ => 'Multi',
      };
      parts.add(modeLabel);
      if (_selectedWeekdays.length >= 7) {
        parts.add('Daily');
      } else if (_selectedWeekdays.length == 5 &&
          _selectedWeekdays.containsAll({1, 2, 3, 4, 5})) {
        parts.add('Weekdays');
      } else if (_selectedWeekdays.length == 2 &&
          _selectedWeekdays.containsAll({6, 7})) {
        parts.add('Weekends');
      } else {
        parts.add('${_selectedWeekdays.length}d/wk');
      }
    } else if (_selectedDueDate != null) {
      parts.add(
        'Due ${_selectedDueDate!.month}/${_selectedDueDate!.day}',
      );
    } else {
      parts.add('No due date');
    }

    if (_selectedReminderTime != null) {
      parts.add(_selectedReminderTime!.format(context));
    }
    if (_selectedPenaltyType != PenaltyType.none) {
      parts.add(_selectedPenaltyType.shortLabel);
    }
    return parts.join(' · ');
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

    final penaltyXp = int.tryParse(_penaltyXpController.text.trim()) ??
        ProgressionConfig.defaultActivityXp;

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
        penaltyType: _selectedPenaltyType,
        penaltyXp: penaltyXp,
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
        penaltyType: _selectedPenaltyType,
        penaltyXp: penaltyXp,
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
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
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

                  // 1. Essential: Type selector (Habit vs Task)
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
                  const SizedBox(height: 14),

                  // 2. Essential: Title field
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
                  const SizedBox(height: 16),

                  // 3. Essential: Assigned Attribute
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

                  // 4. Essential: Quick XP Reward Presets
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'XP REWARD',
                          style: AppTypography.caption.copyWith(
                            letterSpacing: 1.2,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Text(
                        '+${_xpController.text.trim().isEmpty ? ProgressionConfig.defaultActivityXp : _xpController.text.trim()} XP',
                        style: AppTypography.statValue.copyWith(
                          color: AppColors.cyan,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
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

                  const SizedBox(height: 14),

                  // 4b. Upfront Slip Penalty Discoverability Row
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceClean,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _selectedPenaltyType != PenaltyType.none
                            ? AppColors.penalty.withValues(alpha: 0.55)
                            : AppColors.borderSubtle,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.remove_circle_outline_rounded,
                          size: 17,
                          color: _selectedPenaltyType != PenaltyType.none
                              ? AppColors.penalty
                              : AppColors.textMuted,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _showAdvanced = true),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Penalty Rule: ${_selectedPenaltyType == PenaltyType.xpLoss ? '-${_penaltyXpController.text.trim().isEmpty ? ProgressionConfig.defaultActivityXp : _penaltyXpController.text.trim()} XP' : _selectedPenaltyType.shortLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.titleSmall.copyWith(
                                    fontSize: 12.5,
                                    color:
                                        _selectedPenaltyType != PenaltyType.none
                                            ? AppColors.penalty
                                            : AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Optional de-leveling & 1.5× Fractured Aura on penalties',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 10,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () {
                            setState(() {
                              _selectedPenaltyType =
                                  _selectedPenaltyType == PenaltyType.none
                                      ? PenaltyType.xpLoss
                                      : PenaltyType.none;
                              if (_selectedPenaltyType != PenaltyType.none) {
                                _showAdvanced = true;
                              }
                            });
                          },
                          child: Text(
                            _selectedPenaltyType == PenaltyType.none
                                ? 'ENABLE'
                                : 'CLEAR',
                            style: TextStyle(
                              fontSize: 11,
                              color: _selectedPenaltyType == PenaltyType.none
                                  ? AppColors.cyan
                                  : AppColors.penalty,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 5. Progressive Disclosure: Collapsible Advanced Options Accordion
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceClean,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: _showAdvanced
                            ? AppColors.cyan.withValues(alpha: 0.45)
                            : AppColors.borderSubtle,
                      ),
                    ),
                    child: Column(
                      children: [
                        InkWell(
                          onTap: () =>
                              setState(() => _showAdvanced = !_showAdvanced),
                          borderRadius: BorderRadius.circular(13),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  size: 18,
                                  color: _showAdvanced
                                      ? AppColors.cyan
                                      : AppColors.textSecondary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Advanced Options',
                                        style: AppTypography.titleSmall,
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        _advancedSummary(context),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  _showAdvanced
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_showAdvanced)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Divider(height: 16),

                                // Description
                                TextFormField(
                                  controller: _descriptionController,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  maxLines: 2,
                                  decoration: const InputDecoration(
                                    labelText: 'Description (optional)',
                                    hintText: 'Details or completion criteria',
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Custom XP Amount
                                TextFormField(
                                  controller: _xpController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'Custom XP Amount',
                                    suffixText: 'XP',
                                  ),
                                  validator: (value) {
                                    final parsed =
                                        int.tryParse(value?.trim() ?? '');
                                    if (parsed == null ||
                                        parsed <
                                            ProgressionConfig.minActivityXp) {
                                      return 'Enter at least ${ProgressionConfig.minActivityXp} XP.';
                                    }
                                    if (parsed >
                                        ProgressionConfig.maxActivityXp) {
                                      return 'Maximum is ${ProgressionConfig.maxActivityXp} XP.';
                                    }
                                    return null;
                                  },
                                ),

                                // Habit-specific Tracking Rules & Weekday Schedule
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
                                          selected: _selectedTrackingMode ==
                                              TrackingMode.dailyMultiple,
                                          onTap: () => _onTrackingModeChanged(
                                            TrackingMode.dailyMultiple,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _TrackingModeChip(
                                          label: 'Once Daily',
                                          selected: _selectedTrackingMode ==
                                              TrackingMode.dailyOnce,
                                          onTap: () => _onTrackingModeChanged(
                                            TrackingMode.dailyOnce,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _TrackingModeChip(
                                          label: 'Quantity',
                                          selected: _selectedTrackingMode ==
                                              TrackingMode.quantityBased,
                                          onTap: () => _onTrackingModeChanged(
                                            TrackingMode.quantityBased,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_selectedTrackingMode ==
                                      TrackingMode.dailyMultiple) ...[
                                    const SizedBox(height: 10),
                                    TextFormField(
                                      controller: _targetCountController,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                      ],
                                      decoration: const InputDecoration(
                                        labelText:
                                            'Daily Target Count (optional)',
                                        hintText:
                                            'Leave blank for open-ended logging',
                                      ),
                                    ),
                                  ],
                                  if (_selectedTrackingMode ==
                                      TrackingMode.quantityBased) ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextFormField(
                                            controller: _targetCountController,
                                            keyboardType: TextInputType.number,
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                            ],
                                            decoration: const InputDecoration(
                                              labelText: 'Daily Target',
                                              hintText: 'e.g., 20',
                                            ),
                                            validator: (val) {
                                              if (_selectedType ==
                                                      ActivityType.habit &&
                                                  _selectedTrackingMode ==
                                                      TrackingMode
                                                          .quantityBased) {
                                                final n = int.tryParse(
                                                  val?.trim() ?? '',
                                                );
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

                                  // Responsive Weekday Schedule (overflow-proof!)
                                  const SizedBox(height: 16),
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      Text(
                                        'WEEKDAY SCHEDULE',
                                        style: AppTypography.caption.copyWith(
                                          letterSpacing: 1.2,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      Wrap(
                                        spacing: 4,
                                        children: [
                                          _SchedulePresetButton(
                                            label: 'Daily',
                                            onTap: () => setState(
                                              () => _selectedWeekdays = {
                                                1, 2, 3, 4, 5, 6, 7,
                                              },
                                            ),
                                          ),
                                          _SchedulePresetButton(
                                            label: 'Weekdays',
                                            onTap: () => setState(
                                              () => _selectedWeekdays = {
                                                1, 2, 3, 4, 5,
                                              },
                                            ),
                                          ),
                                          _SchedulePresetButton(
                                            label: 'Weekends',
                                            onTap: () => setState(
                                              () => _selectedWeekdays = {6, 7},
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: List.generate(7, (index) {
                                      final weekday = index + 1;
                                      const letters = [
                                        'M', 'T', 'W', 'T', 'F', 'S', 'S',
                                      ];
                                      final selected =
                                          _selectedWeekdays.contains(weekday);
                                      return Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 2,
                                          ),
                                          child: GestureDetector(
                                            onTap: () {
                                              setState(() {
                                                if (selected &&
                                                    _selectedWeekdays.length >
                                                        1) {
                                                  _selectedWeekdays
                                                      .remove(weekday);
                                                } else {
                                                  _selectedWeekdays
                                                      .add(weekday);
                                                }
                                              });
                                            },
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 150,
                                              ),
                                              height: 36,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: selected
                                                    ? AppColors.electricBlue
                                                        .withValues(alpha: 0.25)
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
                                                style: AppTypography.caption
                                                    .copyWith(
                                                  color: selected
                                                      ? AppColors.textPrimary
                                                      : AppColors.textMuted,
                                                  fontWeight: selected
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ],

                                // Task-specific Due Date
                                if (_selectedType == ActivityType.task) ...[
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'DUE DATE (OPTIONAL)',
                                          style: AppTypography.caption.copyWith(
                                            letterSpacing: 1.2,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                      if (_selectedDueDate != null)
                                        TextButton(
                                          onPressed: () => setState(
                                            () => _selectedDueDate = null,
                                          ),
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
                                            () => _selectedDueDate = DateTime(
                                              now.year,
                                              now.month,
                                              now.day,
                                            ),
                                          );
                                        },
                                        backgroundColor: AppColors.surfaceInput,
                                        side: const BorderSide(
                                          color: AppColors.borderSubtle,
                                        ),
                                      ),
                                      ActionChip(
                                        label: const Text('Tomorrow'),
                                        onPressed: () {
                                          final next = DateTime.now()
                                              .add(const Duration(days: 1));
                                          setState(
                                            () => _selectedDueDate = DateTime(
                                              next.year,
                                              next.month,
                                              next.day,
                                            ),
                                          );
                                        },
                                        backgroundColor: AppColors.surfaceInput,
                                        side: const BorderSide(
                                          color: AppColors.borderSubtle,
                                        ),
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
                                            initialDate:
                                                _selectedDueDate ?? now,
                                            firstDate: DateTime(now.year - 1),
                                            lastDate: DateTime(now.year + 5),
                                          );
                                          if (picked != null) {
                                            setState(
                                              () => _selectedDueDate = picked,
                                            );
                                          }
                                        },
                                        backgroundColor:
                                            _selectedDueDate != null
                                                ? AppColors.electricBlue
                                                    .withValues(alpha: 0.2)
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

                                const SizedBox(height: 14),

                                // Local Reminder Time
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
                                          ? AppColors.cyan
                                              .withValues(alpha: 0.6)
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
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Local Reminder',
                                              style: AppTypography.bodySmall
                                                  .copyWith(
                                                color: AppColors.textPrimary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              _selectedReminderTime != null
                                                  ? _selectedReminderTime!
                                                      .format(context)
                                                  : 'None',
                                              style: AppTypography.caption,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (_selectedReminderTime != null)
                                        IconButton(
                                          tooltip: 'Clear reminder',
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () => setState(
                                            () => _selectedReminderTime = null,
                                          ),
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
                                            initialTime:
                                                _selectedReminderTime ??
                                                    const TimeOfDay(
                                                      hour: 9,
                                                      minute: 0,
                                                    ),
                                          );
                                          if (picked != null) {
                                            setState(
                                              () => _selectedReminderTime =
                                                  picked,
                                            );
                                          }
                                        },
                                        child: Text(
                                          _selectedReminderTime != null
                                              ? 'Change'
                                              : 'Set Time',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 16),

                                // Optional Manual Penalty Rule
                                Text(
                                  'MANUAL PENALTY (OPTIONAL)',
                                  style: AppTypography.caption.copyWith(
                                    letterSpacing: 1.1,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Trigger manually via Penalty Mode (−) if you miss this objective.',
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 10.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 7,
                                  runSpacing: 7,
                                  children: PenaltyType.values.map((pType) {
                                    final selected =
                                        _selectedPenaltyType == pType;
                                    final activeColor = pType == PenaltyType.none
                                        ? AppColors.cyan
                                        : AppColors.penalty;
                                    return ChoiceChip(
                                      label: Text(pType.label),
                                      selected: selected,
                                      onSelected: (_) => setState(
                                        () => _selectedPenaltyType = pType,
                                      ),
                                      backgroundColor: AppColors.surfaceInput,
                                      selectedColor:
                                          activeColor.withValues(alpha: 0.2),
                                      side: BorderSide(
                                        color: selected
                                            ? activeColor
                                            : AppColors.borderSubtle,
                                      ),
                                      labelStyle: AppTypography.caption.copyWith(
                                        color: selected
                                            ? AppColors.textPrimary
                                            : AppColors.textSecondary,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    );
                                  }).toList(),
                                ),
                                if (_selectedPenaltyType ==
                                    PenaltyType.xpLoss) ...[
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    controller: _penaltyXpController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: const InputDecoration(
                                      labelText:
                                          'Penalty XP Loss (allows de-leveling)',
                                      suffixText: 'XP',
                                    ),
                                    validator: (val) {
                                      if (_selectedPenaltyType !=
                                          PenaltyType.xpLoss) {
                                        return null;
                                      }
                                      final parsed =
                                          int.tryParse(val?.trim() ?? '');
                                      if (parsed == null || parsed < 1) {
                                        return 'Enter at least 1 XP.';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ],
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
      ),
    );
  }
}

class _SchedulePresetButton extends StatelessWidget {
  const _SchedulePresetButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: onTap,
      child: Text(label, style: const TextStyle(fontSize: 12)),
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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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
