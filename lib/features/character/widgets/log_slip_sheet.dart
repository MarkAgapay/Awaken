import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/progression_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/activity.dart';
import '../../../data/models/character_attribute.dart';
import '../../../state/app_scope.dart';

/// Confirmation & impact-preview modal for logging a manual slip penalty
/// (Attribute XP Loss with real De-Leveling + Stacked 1.5× Fractured Aura).
///
/// Supports both:
/// - **Attribute-level quick slip** (from Stage 1 floating pill `−` button,
///   optionally linking to one of that attribute's tasks)
/// - **Task-specific slip** (from Stage 2 task row `−` button or overflow menu)
class LogSlipSheet extends StatefulWidget {
  const LogSlipSheet({
    super.key,
    required this.attribute,
    this.activity,
  });

  final CharacterAttribute attribute;
  final Activity? activity;

  @override
  State<LogSlipSheet> createState() => _LogSlipSheetState();
}

class _LogSlipSheetState extends State<LogSlipSheet> {
  static const List<int> _xpPresets = [10, 20, 35, 50];

  late final TextEditingController _xpController;
  late final TextEditingController _reasonController;
  Activity? _selectedActivity;

  @override
  void initState() {
    super.initState();
    _selectedActivity = widget.activity;
    final initialXp = widget.activity?.penaltyXp ??
        widget.activity?.xpReward ??
        ProgressionConfig.defaultActivityXp;
    _xpController = TextEditingController(text: '$initialXp');
    _reasonController = TextEditingController(
      text: widget.activity?.title ?? '',
    );
  }

  @override
  void dispose() {
    _xpController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  int get _baseXp {
    final parsed = int.tryParse(_xpController.text.trim());
    if (parsed == null || parsed < 1) return ProgressionConfig.defaultActivityXp;
    return parsed.clamp(
      ProgressionConfig.minActivityXp,
      ProgressionConfig.maxActivityXp,
    );
  }

  Future<void> _confirmPenalty() async {
    final controller = AppScope.read(context);
    final selectedAct = _selectedActivity;

    if (selectedAct != null &&
        selectedAct.penaltyType != PenaltyType.none &&
        selectedAct.penaltyType != PenaltyType.xpLoss) {
      await controller.logActivityPenalty(selectedAct.id);
    } else if (selectedAct != null) {
      await controller.logActivityPenalty(
        selectedAct.id,
        overrideType: PenaltyType.xpLoss,
        overrideXp: _baseXp,
      );
    } else {
      await controller.logDirectAttributePenalty(
        attributeId: widget.attribute.id,
        baseXp: _baseXp,
        reason: _reasonController.text,
      );
    }

    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final attr = controller.attributeById(widget.attribute.id);
    final attrTasks = controller.activeActivitiesForAttribute(attr.id);
    final preview = controller.previewXpPenalty(
      attributeId: attr.id,
      baseXp: _baseXp,
    );
    final deduction = preview.deduction;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final isNonXpTaskPenalty = _selectedActivity != null &&
        _selectedActivity!.penaltyType != PenaltyType.none &&
        _selectedActivity!.penaltyType != PenaltyType.xpLoss;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.86,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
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
                const SizedBox(height: 12),

                Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: AppColors.penalty,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'PENALTY PROTOCOL · ${attr.name.toUpperCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.systemTag.copyWith(
                          color: AppColors.penalty,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(false),
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _selectedActivity != null
                      ? 'Log Penalty: ${_selectedActivity!.title}'
                      : 'Log Manual Penalty',
                  style: AppTypography.titleLarge,
                ),
                const SizedBox(height: 10),

                // Escalating Slips / Fractured Aura Status Banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: (preview.willFractureAura
                            ? AppColors.penalty
                            : AppColors.warning)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (preview.willFractureAura
                              ? AppColors.penalty
                              : AppColors.warning)
                          .withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        preview.willFractureAura
                            ? Icons.local_fire_department_rounded
                            : Icons.info_outline_rounded,
                        size: 17,
                        color: preview.willFractureAura
                            ? AppColors.penalty
                            : AppColors.warning,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          preview.willFractureAura
                              ? 'Consecutive Penalty #${preview.nextSlipCount}: Escalates XP loss to 1.5× and activates Fractured Aura (unstable flicker) until you complete a task.'
                              : '1st Penalty (1.0× base penalty). A 2nd consecutive penalty without completing a task escalates to 1.5× XP loss & Fractured Aura.',
                          style: AppTypography.caption.copyWith(
                            fontSize: 10.8,
                            color: AppColors.textPrimary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Optional task picker when triggered from Stage 1 attribute pill
                if (widget.activity == null && attrTasks.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'TARGET OBJECTIVE (OPTIONAL)',
                    style: AppTypography.caption.copyWith(
                      letterSpacing: 1.0,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          label: const Text('Direct Penalty'),
                          selected: _selectedActivity == null,
                          onSelected: (_) {
                            setState(() {
                              _selectedActivity = null;
                              _reasonController.clear();
                            });
                          },
                          backgroundColor: AppColors.surfaceInput,
                          selectedColor:
                              AppColors.penalty.withValues(alpha: 0.2),
                          side: BorderSide(
                            color: _selectedActivity == null
                                ? AppColors.penalty
                                : AppColors.borderSubtle,
                          ),
                        ),
                        for (final task in attrTasks) ...[
                          const SizedBox(width: 7),
                          ChoiceChip(
                            label: Text(
                              task.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            selected: _selectedActivity?.id == task.id,
                            onSelected: (_) {
                              setState(() {
                                _selectedActivity = task;
                                _xpController.text = '${task.penaltyXp}';
                                _reasonController.text = task.title;
                              });
                            },
                            backgroundColor: AppColors.surfaceInput,
                            selectedColor:
                                AppColors.penalty.withValues(alpha: 0.2),
                            side: BorderSide(
                              color: _selectedActivity?.id == task.id
                                  ? AppColors.penalty
                                  : AppColors.borderSubtle,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                if (!isNonXpTaskPenalty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'BASE XP DEDUCTION',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            letterSpacing: 1.0,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          preview.multiplier > 1.0
                              ? '-$_baseXp × 1.5 = -${preview.effectiveXp} XP'
                              : '-${preview.effectiveXp} XP',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.statValue.copyWith(
                            fontSize: 12,
                            color: AppColors.penalty,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: _xpPresets.map((preset) {
                      final active = _baseXp == preset;
                      return ActionChip(
                        label: Text('-$preset XP'),
                        onPressed: () =>
                            setState(() => _xpController.text = '$preset'),
                        backgroundColor: active
                            ? AppColors.penalty.withValues(alpha: 0.22)
                            : AppColors.surfaceInput,
                        side: BorderSide(
                          color: active
                              ? AppColors.penalty
                              : AppColors.borderSubtle,
                        ),
                        labelStyle: AppTypography.statValue.copyWith(
                          fontSize: 11.5,
                          color: active
                              ? AppColors.penalty
                              : AppColors.textSecondary,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _xpController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Custom XP',
                            suffixText: 'XP',
                            isDense: true,
                          ),
                        ),
                      ),
                      if (widget.activity == null) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _reasonController,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Note (optional)',
                              hintText: 'e.g., Skipped workout',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],

                const SizedBox(height: 14),

                // Live Impact Preview Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.abyss.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: AppColors.penalty.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'IMPACT PREVIEW',
                        style: AppTypography.caption.copyWith(
                          fontSize: 9.8,
                          letterSpacing: 1.1,
                          color: AppColors.penalty,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (isNonXpTaskPenalty) ...[
                        Text(
                          _selectedActivity!.penaltyType ==
                                  PenaltyType.attributeFatigue
                              ? '${attr.name} will be Fatigued (dimmed glow & 50% XP on next completion).'
                              : 'Active streak will reset to 0 (best streak record stays saved).',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ] else ...[
                        _PreviewRow(
                          label: attr.name,
                          value: deduction.didAttributeDeLevel
                              ? 'LV. ${deduction.attributePreviousLevel} → LV. ${deduction.attributeNewLevel} (De-level)'
                              : 'LV. ${deduction.attributeNewLevel} · ${deduction.updatedAttribute.currentXp} XP',
                          highlightDanger: deduction.didAttributeDeLevel,
                        ),
                        const SizedBox(height: 4),
                        _PreviewRow(
                          label: controller.character.name,
                          value: deduction.didCharacterDeLevel
                              ? 'LV. ${deduction.characterPreviousLevel} → LV. ${deduction.characterNewLevel}${deduction.didRankDrop ? ' (${deduction.newRankCode})' : ''}'
                              : 'LV. ${deduction.characterNewLevel} · ${deduction.updatedCharacter.currentXp} XP',
                          highlightDanger: deduction.didCharacterDeLevel,
                        ),
                        if (deduction.didAttributeDeLevel ||
                            deduction.didCharacterDeLevel) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Anatomical glow & aura density will dim proportionally.',
                            style: AppTypography.caption.copyWith(
                              fontSize: 10,
                              color: AppColors.penalty,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('CANCEL'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        key: const ValueKey('confirm_slip_penalty_button'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              AppColors.penalty.withValues(alpha: 0.22),
                          side: const BorderSide(color: AppColors.penalty),
                        ),
                        onPressed: _confirmPenalty,
                        child: Text(
                          isNonXpTaskPenalty
                              ? 'CONFIRM PENALTY'
                              : 'LOG -${preview.effectiveXp} XP',
                          style: const TextStyle(
                            color: AppColors.penalty,
                            fontWeight: FontWeight.w700,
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
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    required this.label,
    required this.value,
    required this.highlightDanger,
  });

  final String label;
  final String value;
  final bool highlightDanger;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: AppTypography.caption.copyWith(
              color: highlightDanger ? AppColors.penalty : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
