import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../state/app_scope.dart';

/// System modal for renaming the character, selecting a geometric crest style,
/// and equipping an unlocked title.
class EditCharacterDialog extends StatefulWidget {
  const EditCharacterDialog({super.key});

  @override
  State<EditCharacterDialog> createState() => _EditCharacterDialogState();
}

class _EditCharacterDialogState extends State<EditCharacterDialog> {
  static const List<({String key, String label, IconData icon})> _crestStyles = [
    (key: 'sentinel_crest', label: 'Hex Sentinel', icon: Icons.person_rounded),
    (key: 'arcane_diamond', label: 'Arcane Diamond', icon: Icons.auto_awesome_rounded),
    (key: 'vanguard_shield', label: 'Vanguard Shield', icon: Icons.shield_rounded),
    (key: 'astral_crown', label: 'Astral Crown', icon: Icons.workspace_premium_rounded),
  ];

  late TextEditingController _nameController;
  late String _selectedTitle;
  late String _selectedCrest;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final controller = AppScope.read(context);
      _nameController = TextEditingController(text: controller.character.name);
      _selectedTitle = controller.character.activeTitle;
      _selectedCrest = controller.character.avatarStyleKey;
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final titles = controller.unlockedTitles;

    return AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('SYSTEM · IDENTITY', style: AppTypography.systemTag),
          const SizedBox(height: 6),
          Text('Edit Character Profile', style: AppTypography.titleLarge),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              maxLength: 24,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Character Name',
                hintText: 'Enter your designation',
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'AVATAR CREST',
              style: AppTypography.caption.copyWith(
                letterSpacing: 1.2,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _crestStyles.map((style) {
                final selected = style.key == _selectedCrest;
                return ChoiceChip(
                  avatar: Icon(
                    style.icon,
                    size: 16,
                    color: selected ? AppColors.cyan : AppColors.textMuted,
                  ),
                  label: Text(style.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedCrest = style.key),
                  selectedColor: AppColors.electricBlue.withValues(alpha: 0.28),
                  backgroundColor: AppColors.abyss,
                  side: BorderSide(
                    color: selected ? AppColors.cyan : AppColors.borderSubtle,
                  ),
                  labelStyle: AppTypography.bodySmall.copyWith(
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text(
              'ACTIVE TITLE',
              style: AppTypography.caption.copyWith(
                letterSpacing: 1.2,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: titles.map((title) {
                final selected = title == _selectedTitle;
                return ChoiceChip(
                  label: Text(title),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedTitle = title),
                  selectedColor: AppColors.electricBlue.withValues(alpha: 0.28),
                  backgroundColor: AppColors.abyss,
                  side: BorderSide(
                    color: selected ? AppColors.cyan : AppColors.borderSubtle,
                  ),
                  labelStyle: AppTypography.bodySmall.copyWith(
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CANCEL'),
        ),
        ElevatedButton(
          onPressed: () async {
            final name = _nameController.text.trim();
            if (name.isEmpty) return;
            await controller.updateCharacterIdentity(
              name: name,
              activeTitle: _selectedTitle,
              avatarStyleKey: _selectedCrest,
            );
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('CONFIRM'),
        ),
      ],
    );
  }
}
