import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../../state/app_scope.dart';

/// Compact Profile Customization sheet designed for minimal scrolling:
/// - Pinned Profile Picture uploader/preview + Character Name input
/// - Searchable, category-filtered, fixed-height internally scrollable Titles list
///   (with active title pinned first)
class EditCharacterDialog extends StatefulWidget {
  const EditCharacterDialog({super.key});

  @override
  State<EditCharacterDialog> createState() => _EditCharacterDialogState();
}

class _EditCharacterDialogState extends State<EditCharacterDialog> {
  final ImagePicker _picker = ImagePicker();
  late TextEditingController _nameController;
  final TextEditingController _searchController = TextEditingController();

  late String _selectedTitle;
  String? _profileImageBase64;
  bool _clearedProfileImage = false;
  bool _isPickingImage = false;
  String? _categoryFilter; // null = All, 'general', or attribute key
  String _searchQuery = '';
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final controller = AppScope.read(context);
      _nameController = TextEditingController(text: controller.character.name);
      _selectedTitle = controller.character.activeTitle;
      _profileImageBase64 = controller.character.profileImageBase64;
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickProfileImage() async {
    if (_isPickingImage) return;
    setState(() => _isPickingImage = true);
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 82,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted || bytes.isEmpty) return;
      setState(() {
        _profileImageBase64 = base64Encode(bytes);
        _clearedProfileImage = false;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open photo library on this device.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingImage = false);
      }
    }
  }

  void _removeProfileImage() {
    setState(() {
      _profileImageBase64 = null;
      _clearedProfileImage = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final auraColor = controller.activeAuraColor;
    final attributes = controller.attributes;
    final unlockedSet = controller.unlockedTitles.toSet();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final entries = <({String title, String source, String category})>[
      (
        title: 'The Awakened',
        source: 'Default Designation',
        category: 'general',
      ),
      for (final ach in controller.achievements)
        if (ach.isUnlocked &&
            ach.rewardTitle.isNotEmpty &&
            unlockedSet.contains(ach.rewardTitle))
          (
            title: ach.rewardTitle,
            source: ach.title,
            category: ach.category,
          ),
    ];

    final seen = <String>{};
    final uniqueEntries = <({String title, String source, String category})>[];
    for (final e in entries) {
      if (seen.add(e.title)) uniqueEntries.add(e);
    }

    final query = _searchQuery.trim().toLowerCase();
    final filteredTitles = uniqueEntries.where((e) {
      if (_categoryFilter != null && e.category != _categoryFilter) {
        return false;
      }
      if (query.isNotEmpty &&
          !e.title.toLowerCase().contains(query) &&
          !e.source.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    filteredTitles.sort((a, b) {
      if (a.title == _selectedTitle) return -1;
      if (b.title == _selectedTitle) return 1;
      return 0;
    });

    final hasPhoto =
        _profileImageBase64 != null && _profileImageBase64!.isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.86,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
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

                // Header: Custom Profile Picture Uploader + Live Designation Preview
                Row(
                  children: [
                    GestureDetector(
                      key: const ValueKey('profile_upload_avatar_button'),
                      onTap: _pickProfileImage,
                      child: ProfileAvatar(
                        name: _nameController.text.isEmpty
                            ? controller.character.name
                            : _nameController.text,
                        imageBase64: _profileImageBase64,
                        accentColor: auraColor,
                        size: 54,
                        showEditOverlay: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SYSTEM · PROFILE',
                            style: AppTypography.systemTag.copyWith(
                              fontSize: 9.5,
                              color: auraColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _selectedTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              InkWell(
                                key: const ValueKey('profile_pick_photo_chip'),
                                onTap: _pickProfileImage,
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: auraColor.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: auraColor.withValues(alpha: 0.6),
                                    ),
                                  ),
                                  child: Text(
                                    _isPickingImage
                                        ? 'Loading...'
                                        : (hasPhoto
                                            ? 'Change Photo'
                                            : 'Upload Photo'),
                                    style: AppTypography.caption.copyWith(
                                      fontSize: 10,
                                      color: auraColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              if (hasPhoto)
                                InkWell(
                                  key: const ValueKey(
                                    'profile_remove_photo_chip',
                                  ),
                                  onTap: _removeProfileImage,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.danger
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.danger
                                            .withValues(alpha: 0.5),
                                      ),
                                    ),
                                    child: Text(
                                      'Remove',
                                      style: AppTypography.caption.copyWith(
                                        fontSize: 10,
                                        color: AppColors.danger,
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
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Compact Character Name Input
                TextField(
                  controller: _nameController,
                  maxLength: 24,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Character Name',
                    hintText: 'Enter your designation',
                    counterText: '',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 11,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Active Title Section Header
                Row(
                  children: [
                    Icon(
                      Icons.workspace_premium_rounded,
                      size: 15,
                      color: auraColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'ACTIVE TITLE (${uniqueEntries.length} UNLOCKED)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.systemTag.copyWith(
                          fontSize: 10,
                          color: auraColor,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Search bar
                TextField(
                  key: const ValueKey('profile_title_search'),
                  controller: _searchController,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Search unlocked titles...',
                    isDense: true,
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    prefixIconConstraints: const BoxConstraints(minWidth: 36),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Category filter pills
                SizedBox(
                  height: 30,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _MiniFilterChip(
                        label: 'All',
                        color: auraColor,
                        selected: _categoryFilter == null,
                        onTap: () => setState(() => _categoryFilter = null),
                      ),
                      const SizedBox(width: 6),
                      _MiniFilterChip(
                        label: 'General',
                        color: AppColors.iceBlue,
                        selected: _categoryFilter == 'general',
                        onTap: () => setState(
                          () => _categoryFilter =
                              _categoryFilter == 'general' ? null : 'general',
                        ),
                      ),
                      for (final attr in attributes) ...[
                        const SizedBox(width: 6),
                        _MiniFilterChip(
                          label: attr.shortCode,
                          color: attr.color,
                          selected: _categoryFilter == attr.key,
                          onTap: () => setState(
                            () => _categoryFilter =
                                _categoryFilter == attr.key ? null : attr.key,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                // Bounded internally scrollable Titles list
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 110,
                    maxHeight: 220,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.abyss.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: filteredTitles.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                'No unlocked titles match your filter.',
                                style: AppTypography.bodySmall,
                              ),
                            ),
                          )
                        : Scrollbar(
                            thumbVisibility: filteredTitles.length > 4,
                            child: ListView.separated(
                              shrinkWrap: true,
                              padding: const EdgeInsets.all(6),
                              itemCount: filteredTitles.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 5),
                              itemBuilder: (context, index) {
                                final item = filteredTitles[index];
                                final selected = item.title == _selectedTitle;
                                return InkWell(
                                  onTap: () => setState(
                                    () => _selectedTitle = item.title,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? auraColor.withValues(alpha: 0.16)
                                          : AppColors.surfaceRpg
                                              .withValues(alpha: 0.72),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: selected
                                            ? auraColor.withValues(alpha: 0.8)
                                            : AppColors.borderSubtle
                                                .withValues(alpha: 0.7),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          selected
                                              ? Icons.verified_rounded
                                              : Icons
                                                  .workspace_premium_outlined,
                                          size: 17,
                                          color: selected
                                              ? auraColor
                                              : AppColors.textMuted,
                                        ),
                                        const SizedBox(width: 9),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.titleSmall
                                                    .copyWith(
                                                  fontSize: 13,
                                                  color: selected
                                                      ? AppColors.textPrimary
                                                      : AppColors.textSecondary,
                                                ),
                                              ),
                                              Text(
                                                item.source,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.caption
                                                    .copyWith(fontSize: 10),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (selected)
                                          Text(
                                            'ACTIVE',
                                            style:
                                                AppTypography.caption.copyWith(
                                              fontSize: 9.5,
                                              color: auraColor,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 14),

                // Pinned Footer Actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('CANCEL'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final name = _nameController.text.trim();
                          if (name.isEmpty) return;
                          await controller.updateCharacterIdentity(
                            name: name,
                            activeTitle: _selectedTitle,
                            profileImageBase64: _profileImageBase64,
                            clearProfileImage: _clearedProfileImage,
                          );
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: const Text('SAVE PROFILE'),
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

class _MiniFilterChip extends StatelessWidget {
  const _MiniFilterChip({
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
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.8) : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            fontSize: 10.5,
            color: selected ? color : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
