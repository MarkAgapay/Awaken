import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/constants/progression_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/activity.dart';
import '../../../state/app_scope.dart';

/// Modal bottom sheet for creating or editing a Habit or Task.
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

  late ActivityType _selectedType;
  late TrackingMode _selectedTrackingMode;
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
    super.dispose();
  }

  void _onTypeChanged(ActivityType type) {
    setState(() {
      _selectedType = type;
      _selectedTrackingMode = TrackingRule.defaultFor(type).mode;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final controller = AppScope.read(context);
    final xp = int.tryParse(_xpController.text.trim()) ??
        ProgressionConfig.defaultActivityXp;
    final attributeId = _selectedAttributeId ?? controller.attributes.first.id;
    final rule = TrackingRule(mode: _selectedTrackingMode);

    if (_isEditing) {
      await controller.updateActivity(
        activityId: widget.existingActivity!.id,
        title: _titleController.text,
        description: _descriptionController.text,
        type: _selectedType,
        attributeId: attributeId,
        xpReward: xp,
        trackingRule: rule,
      );
    } else {
      await controller.createActivity(
        title: _titleController.text,
        description: _descriptionController.text,
        type: _selectedType,
        attributeId: attributeId,
        xpReward: xp,
        trackingRule: rule,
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
                // Drag handle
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
                        color: selected
                            ? attr.color
                            : AppColors.borderSubtle,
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
                  'XP REWARD (AWARDED TO ATTRIBUTE & CHARACTER)',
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
                      return 'Enter an XP reward of at least ${ProgressionConfig.minActivityXp}.';
                    }
                    if (parsed > ProgressionConfig.maxActivityXp) {
                      return 'Maximum XP reward is ${ProgressionConfig.maxActivityXp}.';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                // Submit CTA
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
