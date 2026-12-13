import 'package:flutter/material.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/character_attribute.dart';
import '../../../state/app_scope.dart';

/// System modal bottom sheet for customizing an attribute's identity.
///
/// Uses progressive disclosure: Name and Accent Color are upfront, while
/// Description, Icon selection, and Reset are grouped inside a collapsible
/// Fine-Tune Appearance accordion.
class CustomizeAttributeSheet extends StatefulWidget {
  const CustomizeAttributeSheet({
    super.key,
    required this.attribute,
  });

  final CharacterAttribute attribute;

  @override
  State<CustomizeAttributeSheet> createState() =>
      _CustomizeAttributeSheetState();
}

class _CustomizeAttributeSheetState extends State<CustomizeAttributeSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late String _selectedIconKey;
  late int _selectedColorHex;
  bool _showFineTune = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.attribute.name);
    _descController = TextEditingController(text: widget.attribute.description);
    _selectedIconKey = widget.attribute.iconKey;
    _selectedColorHex = widget.attribute.colorHex;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final controller = AppScope.read(context);
    await controller.customizeAttribute(
      attributeId: widget.attribute.id,
      name: _nameController.text,
      description: _descController.text,
      iconKey: _selectedIconKey,
      colorHex: _selectedColorHex,
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _resetDefault() async {
    final controller = AppScope.read(context);
    await controller.resetAttributeToDefault(widget.attribute.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Color(_selectedColorHex);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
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
                    'CUSTOMIZE ATTRIBUTE · LV. ${widget.attribute.level}',
                    style: AppTypography.systemTag.copyWith(color: accent),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Attribute Configuration',
                    style: AppTypography.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Customize name, highlight color, and icon across your Status HUD, Tasks, and Radar while preserving all earned XP.',
                    style: AppTypography.bodySmall,
                  ),
                  const SizedBox(height: 16),

                  // Upfront Essential 1: Attribute Name
                  TextFormField(
                    controller: _nameController,
                    maxLength: 22,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Attribute Name',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Name cannot be empty.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),

                  // Upfront Essential 2: Highlight Color
                  Text(
                    'HIGHLIGHT COLOR',
                    style: AppTypography.caption.copyWith(
                      letterSpacing: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: AttributeIcons.colorPalette.map((hex) {
                      final color = Color(hex);
                      final selected = hex == _selectedColorHex;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedColorHex = hex),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color,
                            border: Border.all(
                              color: selected
                                  ? AppColors.textPrimary
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: color.withValues(alpha: 0.65),
                                      blurRadius: 12,
                                    ),
                                  ]
                                : null,
                          ),
                          child: selected
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: AppColors.abyss,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),

                  // Progressive Disclosure: Collapsible Fine-Tune Appearance
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceClean,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: _showFineTune
                            ? accent.withValues(alpha: 0.55)
                            : AppColors.borderSubtle,
                      ),
                    ),
                    child: Column(
                      children: [
                        InkWell(
                          onTap: () =>
                              setState(() => _showFineTune = !_showFineTune),
                          borderRadius: BorderRadius.circular(13),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  AttributeIcons.resolve(_selectedIconKey),
                                  size: 18,
                                  color: accent,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Fine-Tune Appearance',
                                        style: AppTypography.titleSmall,
                                      ),
                                      Text(
                                        'Icon, description & default reset',
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  _showFineTune
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_showFineTune)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Divider(height: 16),
                                TextFormField(
                                  controller: _descController,
                                  maxLength: 72,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    labelText: 'Description',
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'ICON',
                                  style: AppTypography.caption.copyWith(
                                    letterSpacing: 1.2,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: AttributeIcons.registry.entries
                                      .map((entry) {
                                    final selected =
                                        entry.key == _selectedIconKey;
                                    return InkWell(
                                      onTap: () => setState(
                                        () => _selectedIconKey = entry.key,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 150),
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? accent.withValues(alpha: 0.2)
                                              : AppColors.surfaceInput,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: selected
                                                ? accent
                                                : AppColors.borderSubtle,
                                            width: selected ? 1.4 : 1.0,
                                          ),
                                        ),
                                        child: Icon(
                                          entry.value,
                                          size: 20,
                                          color: selected
                                              ? accent
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 12),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: _resetDefault,
                                    icon: const Icon(
                                      Icons.restart_alt_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Reset to Default'),
                                  ),
                                ),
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
                      onPressed: _save,
                      child: const Text('APPLY CONFIGURATION'),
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
