import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../state/app_scope.dart';

/// Compact Profile Customization sheet designed for zero excessive scrolling:
/// - Pinned Character Name input + live preview badge
/// - Segmented `Titles` | `Crests` tabs
/// - Search input + category filter pills + fixed-height internally scrollable
///   title selector (with active title pinned first)
/// - Compact 2×2 Crest selector grid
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
  final TextEditingController _searchController = TextEditingController();
  late String _selectedTitle;
  late String _selectedCrest;
  int _selectedTab = 0; // 0 = Titles, 1 = Crests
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
      _selectedCrest = controller.character.avatarStyleKey;
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final auraColor = controller.activeAuraColor;
    final attributes = controller.attributes;
    final unlockedSet = controller.unlockedTitles.toSet();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    // Build searchable, categorized unlocked title entries with active pinned first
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

    // Deduplicate while preserving order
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

    // Pin currently selected title to the very top for fast visibility
    filteredTitles.sort((a, b) {
      if (a.title == _selectedTitle) return -1;
      if (b.title == _selectedTitle) return 1;
      return 0;
    });

    final selectedCrestMeta = _crestStyles.firstWhere(
      (c) => c.key == _selectedCrest,
      orElse: () => _crestStyles.first,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.84,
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

                // Header + Live Preview Badge
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: auraColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: auraColor.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Icon(
                        selectedCrestMeta.icon,
                        size: 20,
                        color: auraColor,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SYSTEM · IDENTITY',
                            style: AppTypography.systemTag.copyWith(
                              fontSize: 9.5,
                              color: auraColor,
                            ),
                          ),
                          Text(
                            _selectedTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall.copyWith(
                              color: AppColors.textPrimary,
                            ),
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

                // Segmented Switcher: Titles | Crests
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.abyss.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      _ProfileTabButton(
                        key: const ValueKey('profile_tab_titles'),
                        label: 'Titles (${uniqueEntries.length})',
                        icon: Icons.workspace_premium_rounded,
                        selected: _selectedTab == 0,
                        accentColor: auraColor,
                        onTap: () => setState(() => _selectedTab = 0),
                      ),
                      _ProfileTabButton(
                        key: const ValueKey('profile_tab_crests'),
                        label: 'Crests',
                        icon: Icons.shield_outlined,
                        selected: _selectedTab == 1,
                        accentColor: auraColor,
                        onTap: () => setState(() => _selectedTab = 1),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Tab Body (zero outer page scrolling!)
                if (_selectedTab == 0) ...[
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
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppTypography
                                                      .titleSmall
                                                      .copyWith(
                                                    fontSize: 13,
                                                    color: selected
                                                        ? AppColors.textPrimary
                                                        : AppColors
                                                            .textSecondary,
                                                  ),
                                                ),
                                                Text(
                                                  item.source,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppTypography.caption
                                                      .copyWith(fontSize: 10),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (selected)
                                            Text(
                                              'ACTIVE',
                                              style: AppTypography.caption
                                                  .copyWith(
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
                ] else ...[
                  // Compact 2×2 Crest Grid (zero scrolling needed)
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.35,
                    children: _crestStyles.map((style) {
                      final selected = style.key == _selectedCrest;
                      return InkWell(
                        onTap: () =>
                            setState(() => _selectedCrest = style.key),
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          decoration: BoxDecoration(
                            color: selected
                                ? auraColor.withValues(alpha: 0.18)
                                : AppColors.abyss.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? auraColor
                                  : AppColors.borderSubtle,
                              width: selected ? 1.3 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                style.icon,
                                size: 20,
                                color: selected
                                    ? auraColor
                                    : AppColors.textMuted,
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  style.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 11.5,
                                    color: selected
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],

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
                            avatarStyleKey: _selectedCrest,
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

class _ProfileTabButton extends StatelessWidget {
  const _ProfileTabButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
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
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: selected
                ? accentColor.withValues(alpha: 0.2)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? accentColor.withValues(alpha: 0.7)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? accentColor : AppColors.textMuted,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
