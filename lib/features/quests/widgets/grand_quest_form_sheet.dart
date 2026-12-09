import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/constants/progression_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/grand_quest.dart';
import '../../../state/app_scope.dart';

class QuestDraftPreset {
  const QuestDraftPreset({
    required this.title,
    required this.description,
    required this.attributeKey,
    required this.bonusXp,
    required this.milestones,
  });

  final String title;
  final String description;
  final String attributeKey;
  final int bonusXp;
  final List<({String title, int xpReward})> milestones;
}

class _MilestoneFieldDraft {
  _MilestoneFieldDraft({
    this.existingId,
    this.isCompleted = false,
    this.completedAt,
    required String title,
    required int xpReward,
  })  : titleController = TextEditingController(text: title),
        xpController = TextEditingController(text: '$xpReward');

  final String? existingId;
  final bool isCompleted;
  final DateTime? completedAt;
  final TextEditingController titleController;
  final TextEditingController xpController;

  void dispose() {
    titleController.dispose();
    xpController.dispose();
  }
}

/// Modal bottom sheet to create or edit a long-term [GrandQuest] using
/// progressive disclosure: essential title, attribute, and milestones upfront,
/// with description, bonus XP, and custom per-milestone XP behind Advanced Settings.
class GrandQuestFormSheet extends StatefulWidget {
  const GrandQuestFormSheet({
    super.key,
    this.existingQuest,
    this.preset,
  });

  final GrandQuest? existingQuest;
  final QuestDraftPreset? preset;

  @override
  State<GrandQuestFormSheet> createState() => _GrandQuestFormSheetState();
}

class _GrandQuestFormSheetState extends State<GrandQuestFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late final TextEditingController _bonusXpController;
  late final List<_MilestoneFieldDraft> _milestoneDrafts;

  String? _selectedAttributeId;
  bool _showAdvanced = false;
  bool _initialized = false;

  bool get _isEditing => widget.existingQuest != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingQuest;
    final preset = widget.preset;

    _titleController =
        TextEditingController(text: existing?.title ?? preset?.title ?? '');
    _descController = TextEditingController(
      text: existing?.description ?? preset?.description ?? '',
    );
    _bonusXpController = TextEditingController(
      text: '${existing?.bonusXp ?? preset?.bonusXp ?? 120}',
    );

    if (existing != null) {
      _milestoneDrafts = existing.milestones
          .map(
            (m) => _MilestoneFieldDraft(
              existingId: m.id,
              isCompleted: m.isCompleted,
              completedAt: m.completedAt,
              title: m.title,
              xpReward: m.xpReward,
            ),
          )
          .toList();
      _showAdvanced = existing.description.isNotEmpty;
    } else if (preset != null) {
      _milestoneDrafts = preset.milestones
          .map(
            (m) => _MilestoneFieldDraft(
              title: m.title,
              xpReward: m.xpReward,
            ),
          )
          .toList();
    } else {
      _milestoneDrafts = [
        _MilestoneFieldDraft(title: '', xpReward: 50),
        _MilestoneFieldDraft(title: '', xpReward: 75),
      ];
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final controller = AppScope.read(context);
      if (widget.existingQuest != null) {
        _selectedAttributeId = widget.existingQuest!.attributeId;
      } else if (widget.preset != null) {
        final match = controller.attributes
            .where((a) => a.key == widget.preset!.attributeKey)
            .firstOrNull;
        _selectedAttributeId = match?.id ?? controller.attributes.first.id;
      } else {
        final achAttr = controller.attributes
            .where((a) => a.key == 'achievement')
            .firstOrNull;
        _selectedAttributeId = achAttr?.id ?? controller.attributes.first.id;
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _bonusXpController.dispose();
    for (final draft in _milestoneDrafts) {
      draft.dispose();
    }
    super.dispose();
  }

  void _addMilestone() {
    setState(() {
      _milestoneDrafts.add(_MilestoneFieldDraft(title: '', xpReward: 60));
    });
  }

  void _removeMilestone(int index) {
    if (_milestoneDrafts.length <= 1) return;
    setState(() {
      final removed = _milestoneDrafts.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final validMilestones = _milestoneDrafts
        .where((d) => d.titleController.text.trim().isNotEmpty)
        .toList();
    if (validMilestones.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one milestone.')),
      );
      return;
    }

    final controller = AppScope.read(context);
    final attributeId = _selectedAttributeId ?? controller.attributes.first.id;
    final bonusXp = int.tryParse(_bonusXpController.text.trim()) ?? 120;

    if (_isEditing) {
      final existing = widget.existingQuest!;
      final updatedMilestones = validMilestones.asMap().entries.map((entry) {
        final d = entry.value;
        final xp = (int.tryParse(d.xpController.text.trim()) ?? 50).clamp(
          ProgressionConfig.minActivityXp,
          ProgressionConfig.maxActivityXp,
        );
        return QuestMilestone(
          id: d.existingId ??
              'ms_${DateTime.now().microsecondsSinceEpoch}_${entry.key}',
          title: d.titleController.text.trim(),
          xpReward: xp,
          isCompleted: d.isCompleted,
          completedAt: d.completedAt,
        );
      }).toList();

      await controller.updateGrandQuest(
        questId: existing.id,
        title: _titleController.text,
        description: _descController.text,
        attributeId: attributeId,
        bonusXp: bonusXp,
        milestones: updatedMilestones,
      );
    } else {
      await controller.createGrandQuest(
        title: _titleController.text,
        description: _descController.text,
        attributeId: attributeId,
        bonusXp: bonusXp,
        milestones: validMilestones.map((d) {
          final xp = int.tryParse(d.xpController.text.trim()) ?? 50;
          return (title: d.titleController.text.trim(), xpReward: xp);
        }).toList(),
      );
    }

    if (mounted) Navigator.of(context).pop();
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
                    _isEditing ? 'MODIFY GRAND QUEST' : 'ACCEPT GRAND QUEST',
                    style: AppTypography.systemTag,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isEditing ? 'Edit Grand Quest' : 'New Long-Term Campaign',
                    style: AppTypography.titleLarge,
                  ),
                  const SizedBox(height: 16),

                  // Essential 1: Title
                  TextFormField(
                    controller: _titleController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Grand Quest Title',
                      hintText: 'e.g., Master Flutter & Ship First App',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter a Grand Quest title.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Essential 2: Primary Attribute
                  Text(
                    'PRIMARY ATTRIBUTE',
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

                  // Essential 3: Milestones (map waypoints)
                  Row(
                    children: [
                      Text(
                        'QUEST WAYPOINTS (MILESTONES)',
                        style: AppTypography.caption.copyWith(
                          letterSpacing: 1.2,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _addMilestone,
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  for (var i = 0; i < _milestoneDrafts.length; i++) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: TextFormField(
                            controller: _milestoneDrafts[i].titleController,
                            enabled: !_milestoneDrafts[i].isCompleted,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              labelText: 'Milestone ${i + 1}',
                              hintText: 'Concrete waypoint step',
                            ),
                            validator: (v) {
                              if (i == 0 && (v == null || v.trim().isEmpty)) {
                                return 'Required';
                              }
                              return null;
                            },
                          ),
                        ),
                        if (_showAdvanced) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _milestoneDrafts[i].xpController,
                              enabled: !_milestoneDrafts[i].isCompleted,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: const InputDecoration(
                                labelText: 'XP',
                              ),
                            ),
                          ),
                        ],
                        if (_milestoneDrafts.length > 1 &&
                            !_milestoneDrafts[i].isCompleted)
                          IconButton(
                            onPressed: () => _removeMilestone(i),
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],

                  const SizedBox(height: 6),

                  // Progressive Disclosure: Advanced Quest Settings Accordion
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
                              vertical: 11,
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
                                        'Advanced Quest Settings',
                                        style: AppTypography.titleSmall,
                                      ),
                                      Text(
                                        'Bonus +${_bonusXpController.text.trim().isEmpty ? '120' : _bonusXpController.text.trim()} XP · Custom waypoint XP & notes',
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
                              children: [
                                const Divider(height: 16),
                                TextFormField(
                                  controller: _descController,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  maxLines: 2,
                                  decoration: const InputDecoration(
                                    labelText: 'Description (optional)',
                                    hintText:
                                        'What does achieving this campaign mean?',
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _bonusXpController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'Summit Completion Bonus XP',
                                    suffixText: 'XP',
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submit,
                      child: Text(
                        _isEditing ? 'SAVE QUEST' : 'ACCEPT GRAND QUEST',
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
