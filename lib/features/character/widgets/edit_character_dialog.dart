import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../../data/models/achievement.dart';
import '../../../data/models/environment_scene.dart';
import '../../../state/app_scope.dart';
import 'environment_backdrop.dart';

class _TitleOption {
  const _TitleOption({
    required this.title,
    required this.milestoneName,
    required this.unlockCondition,
    required this.category,
    required this.rarity,
    required this.isUnlocked,
  });

  final String title;
  final String milestoneName;
  final String unlockCondition;
  final String category;
  final TitleRarity rarity;
  final bool isUnlocked;
}

/// Compact Profile Customization sheet designed for minimal scrolling:
/// - Pinned Profile Picture uploader + Character Name input
/// - 2-tab switcher (`Titles` | `Scenes`) for designation and sanctuary backdrop
/// - Search input + `Unlocked Only` toggle + category filter pills
/// - Bounded internally scrollable 2-column Title Grid or Environment Scenes list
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
  late String _selectedEnvironmentId;
  int _selectedTab = 0; // 0 = Titles, 1 = Scenes
  String? _profileImageBase64;
  bool _clearedProfileImage = false;
  bool _isPickingImage = false;
  bool _unlockedOnly = true;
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
      _selectedEnvironmentId = controller.activeEnvironment.id;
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

    final rawOptions = <_TitleOption>[
      const _TitleOption(
        title: 'The Awakened',
        milestoneName: 'Default Designation',
        unlockCondition: 'Granted upon Awakening',
        category: 'general',
        rarity: TitleRarity.starter,
        isUnlocked: true,
      ),
      for (final ach in controller.achievements)
        if (ach.rewardTitle.isNotEmpty)
          _TitleOption(
            title: ach.rewardTitle,
            milestoneName: ach.title,
            unlockCondition: ach.description,
            category: ach.category,
            rarity: ach.rarity,
            isUnlocked:
                ach.isUnlocked || unlockedSet.contains(ach.rewardTitle),
          ),
    ];

    // Deduplicate by title name
    final seen = <String>{};
    final allOptions = <_TitleOption>[];
    for (final opt in rawOptions) {
      if (seen.add(opt.title)) allOptions.add(opt);
    }

    final unlockedTotal = allOptions.where((o) => o.isUnlocked).length;

    final environments = controller.environments;
    final unlockedScenesTotal = environments.where((e) => e.isUnlocked).length;
    final filteredEnvironments = environments.where((env) {
      if (_categoryFilter != null && env.category != _categoryFilter) {
        return false;
      }
      return true;
    }).toList();

    final query = _searchQuery.trim().toLowerCase();
    final filteredTitles = allOptions.where((opt) {
      if (_unlockedOnly && !opt.isUnlocked) return false;
      if (_categoryFilter != null && opt.category != _categoryFilter) {
        return false;
      }
      if (query.isNotEmpty &&
          !opt.title.toLowerCase().contains(query) &&
          !opt.milestoneName.toLowerCase().contains(query) &&
          !opt.unlockCondition.toLowerCase().contains(query) &&
          !opt.rarity.label.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    // Sort: Active first -> Unlocked before Locked -> Highest rarity first
    filteredTitles.sort((a, b) {
      if (a.title == _selectedTitle) return -1;
      if (b.title == _selectedTitle) return 1;
      if (a.isUnlocked != b.isUnlocked) return a.isUnlocked ? -1 : 1;
      return b.rarity.rankOrder.compareTo(a.rarity.rankOrder);
    });

    final hasPhoto =
        _profileImageBase64 != null && _profileImageBase64!.isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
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
                const SizedBox(height: 10),

                // Header: Custom Profile Picture + Compact Name Row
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
                        size: 50,
                        showEditOverlay: true,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'SYSTEM · PROFILE',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.systemTag.copyWith(
                                    fontSize: 9.5,
                                    color: auraColor,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Close',
                                onPressed: () => Navigator.of(context).pop(),
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 19,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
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
                  ],
                ),

                const SizedBox(height: 10),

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
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // 2-Tab Segmented Switcher (Titles | Scenes)
                Container(
                  padding: const EdgeInsets.all(3.5),
                  decoration: BoxDecoration(
                    color: AppColors.abyss.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      _ProfileSectionTab(
                        key: const ValueKey('profile_tab_titles'),
                        label: 'Titles',
                        countLabel: '$unlockedTotal',
                        selected: _selectedTab == 0,
                        accentColor: auraColor,
                        onTap: () => setState(() => _selectedTab = 0),
                      ),
                      const SizedBox(width: 4),
                      _ProfileSectionTab(
                        key: const ValueKey('profile_tab_scenes'),
                        label: 'Scenes',
                        countLabel: '$unlockedScenesTotal/${environments.length}',
                        selected: _selectedTab == 1,
                        accentColor: auraColor,
                        onTap: () => setState(() => _selectedTab = 1),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 9),

                // Search + Unlocked Only Toggle Row (Titles tab only)
                if (_selectedTab == 0) ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('profile_title_search'),
                          controller: _searchController,
                          onChanged: (v) => setState(() => _searchQuery = v),
                          decoration: InputDecoration(
                            hintText: 'Search titles ($unlockedTotal unlocked)...',
                            isDense: true,
                            prefixIcon:
                                const Icon(Icons.search_rounded, size: 17),
                            prefixIconConstraints:
                                const BoxConstraints(minWidth: 34),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        key: const ValueKey('profile_unlocked_only_toggle'),
                        onTap: () =>
                            setState(() => _unlockedOnly = !_unlockedOnly),
                        borderRadius: BorderRadius.circular(10),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _unlockedOnly
                                ? auraColor.withValues(alpha: 0.16)
                                : AppColors.surfaceInput,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _unlockedOnly
                                  ? auraColor.withValues(alpha: 0.72)
                                  : AppColors.borderSubtle,
                            ),
                          ),
                          child: Text(
                            _unlockedOnly ? 'Unlocked' : 'All Tiers',
                            style: AppTypography.caption.copyWith(
                              fontSize: 10.5,
                              color: _unlockedOnly
                                  ? auraColor
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                ],

                // Category Filter Pills
                SizedBox(
                  height: 28,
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

                // Bounded Internally Scrollable Titles Grid or Sanctuary Scenes List
                Flexible(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: 112,
                      maxHeight: _selectedTab == 0 ? 250 : 295,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.abyss.withValues(alpha: 0.68),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: _selectedTab == 0
                          ? (filteredTitles.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Text(
                                      _unlockedOnly
                                          ? 'No unlocked titles match. Tap "Unlocked" to view locked milestones.'
                                          : 'No titles match your filter.',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.bodySmall,
                                    ),
                                  ),
                                )
                              : Scrollbar(
                                  thumbVisibility: filteredTitles.length > 4,
                                  child: GridView.builder(
                                    shrinkWrap: true,
                                    padding: const EdgeInsets.all(7),
                                    itemCount: filteredTitles.length,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      mainAxisSpacing: 7,
                                      crossAxisSpacing: 7,
                                      childAspectRatio: 1.52,
                                    ),
                                    itemBuilder: (context, index) {
                                      final item = filteredTitles[index];
                                      final isSelected =
                                          item.title == _selectedTitle;
                                      return _TitleGridTile(
                                        option: item,
                                        isSelected: isSelected,
                                        onTap: item.isUnlocked
                                            ? () => setState(
                                                  () => _selectedTitle =
                                                      item.title,
                                                )
                                            : null,
                                      );
                                    },
                                  ),
                                ))
                          : _buildScenesList(
                              context,
                              filteredEnvironments,
                            ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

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
                            activeEnvironmentId: _selectedEnvironmentId,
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

  Widget _buildScenesList(
    BuildContext context,
    List<EnvironmentScene> environments,
  ) {
    final controller = AppScope.of(context);

    if (environments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'No environments match this category.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall,
          ),
        ),
      );
    }

    return Scrollbar(
      thumbVisibility: environments.length > 3,
      child: ListView.separated(
        key: const ValueKey('profile_scenes_list'),
        padding: const EdgeInsets.all(8),
        itemCount: environments.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final env = environments[index];
          final unlocked = env.isUnlocked;
          final isSelected = env.id == _selectedEnvironmentId;
          final isAttrCategory = env.category != 'general';
          final pathColor = isAttrCategory
              ? controller.attributeByKey(env.category).color
              : env.accentColor;
          final pathLabel = isAttrCategory
              ? controller.attributeByKey(env.category).name.toUpperCase()
              : 'GENERAL';
          final accent = unlocked ? pathColor : AppColors.textMuted;

          return InkWell(
            key: ValueKey('env_card_${env.id}'),
            borderRadius: BorderRadius.circular(11),
            onTap: unlocked
                ? () => setState(() => _selectedEnvironmentId = env.id)
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.surfaceRpg.withValues(
                  alpha: unlocked ? (isSelected ? 0.98 : 0.86) : 0.48,
                ),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: isSelected
                      ? accent
                      : unlocked
                          ? accent.withValues(alpha: 0.32)
                          : AppColors.borderSubtle.withValues(alpha: 0.6),
                  width: isSelected ? 1.4 : 1.0,
                ),
              ),
              child: Row(
                children: [
                  EnvironmentThumbnail(
                    environment: env,
                    unlocked: unlocked,
                    width: 52,
                    height: 70,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                env.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.titleSmall.copyWith(
                                  fontSize: 13,
                                  color: unlocked
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Icons.verified_rounded,
                                size: 15,
                                color: accent,
                              )
                            else if (!unlocked)
                              const Icon(
                                Icons.lock_outline_rounded,
                                size: 14,
                                color: AppColors.textMuted,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 5,
                          runSpacing: 3,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5.5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: accent.withValues(
                                    alpha: unlocked ? 0.45 : 0.25,
                                  ),
                                ),
                              ),
                              child: Text(
                                pathLabel,
                                style: AppTypography.caption.copyWith(
                                  fontSize: 8.2,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.55,
                                  color: accent,
                                ),
                              ),
                            ),
                            if (env.isStarter)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5.5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.success.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: AppColors.success
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  'STARTER',
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 8.2,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.55,
                                    color: AppColors.success,
                                  ),
                                ),
                              ),
                            if (isSelected)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5.5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  'ACTIVE',
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 8.2,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.55,
                                    color: accent,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          unlocked
                              ? env.description
                              : 'Unlock: ${env.unlockRequirement}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            fontSize: 10.2,
                            color: unlocked
                                ? AppColors.textSecondary
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProfileSectionTab extends StatelessWidget {
  const _ProfileSectionTab({
    super.key,
    required this.label,
    required this.countLabel,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final String countLabel;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
          decoration: BoxDecoration(
            color: selected
                ? accentColor.withValues(alpha: 0.2)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? accentColor.withValues(alpha: 0.72)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  fontSize: 11.2,
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(width: 5),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1),
                decoration: BoxDecoration(
                  color: (selected ? accentColor : AppColors.textMuted)
                      .withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  countLabel,
                  style: AppTypography.caption.copyWith(
                    fontSize: 9.2,
                    color: selected ? accentColor : AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleGridTile extends StatelessWidget {
  const _TitleGridTile({
    required this.option,
    required this.isSelected,
    this.onTap,
  });

  final _TitleOption option;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tier = option.rarity;
    final tierColor = tier.color;
    final unlocked = option.isUnlocked;
    final isHighTier = tier.rankOrder >= 2;

    final borderColor = !unlocked
        ? AppColors.borderSubtle.withValues(alpha: 0.55)
        : isSelected
            ? tierColor
            : tierColor.withValues(
                alpha: tier == TitleRarity.starter ? 0.3 : 0.55,
              );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.fromLTRB(9, 7, 9, 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          gradient: unlocked && (isHighTier || isSelected)
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    tierColor.withValues(
                      alpha: isSelected
                          ? 0.22
                          : (tier == TitleRarity.sovereign ? 0.14 : 0.09),
                    ),
                    AppColors.surfaceRpg.withValues(alpha: 0.92),
                  ],
                )
              : null,
          color: unlocked && (isHighTier || isSelected)
              ? null
              : AppColors.surfaceRpg.withValues(alpha: unlocked ? 0.8 : 0.45),
          border: Border.all(
            color: borderColor,
            width: isSelected ? 1.4 : 1.0,
          ),
          boxShadow: unlocked &&
                  (tier == TitleRarity.sovereign || (isSelected && isHighTier))
              ? [
                  BoxShadow(
                    color: tierColor.withValues(
                      alpha: isSelected ? 0.24 : 0.14,
                    ),
                    blurRadius: 10,
                    spreadRadius: -3,
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: _RarityPill(
                    rarity: tier,
                    muted: !unlocked,
                  ),
                ),
                const SizedBox(width: 4),
                if (!unlocked)
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 13,
                    color: AppColors.textMuted,
                  )
                else if (isSelected)
                  Icon(
                    Icons.verified_rounded,
                    size: 14,
                    color: tierColor,
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              option.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.titleSmall.copyWith(
                fontSize: 12.2,
                fontWeight: FontWeight.w700,
                color: unlocked ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Expanded(
              child: Text(
                option.unlockCondition,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  fontSize: 9.4,
                  height: 1.2,
                  color: unlocked
                      ? AppColors.textSecondary
                      : AppColors.textMuted.withValues(alpha: 0.8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RarityPill extends StatelessWidget {
  const _RarityPill({
    required this.rarity,
    this.muted = false,
  });

  final TitleRarity rarity;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final color = muted ? AppColors.textMuted : rarity.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: muted ? 0.1 : 0.16),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: muted ? 0.25 : 0.55)),
      ),
      child: Text(
        rarity.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.caption.copyWith(
          fontSize: 8.3,
          letterSpacing: 0.6,
          fontWeight: FontWeight.w800,
          color: color,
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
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
            fontSize: 10,
            color: selected ? color : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
