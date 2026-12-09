import 'package:flutter/material.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../data/models/achievement.dart';
import '../../../data/models/cosmetic_item.dart';
import '../../../data/models/honor_badge.dart';
import '../../../state/app_scope.dart';

/// Collection screen housing multi-tier & attribute-build Achievements,
/// equippable Cosmetic Titles, Cosmetic Equipment & Auras, and Honor Badges.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key});

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  int _selectedTab = 0;

  /// `null` = All, `'general'` = General, or an attribute key (`'strength'`, etc.).
  String? _categoryFilter;

  bool _matchesCategory(String category) {
    if (_categoryFilter == null) return true;
    return category == _categoryFilter;
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final attributes = controller.attributes;
    final achievements = controller.achievements;
    final cosmetics = controller.cosmetics;
    final badges = controller.honorBadges;

    final filteredAchievements =
        achievements.where((a) => _matchesCategory(a.category)).toList();
    final filteredCosmetics =
        cosmetics.where((c) => _matchesCategory(c.category)).toList();
    final filteredBadges =
        badges.where((b) => _matchesCategory(b.category)).toList();

    final unlockedAch = achievements.where((a) => a.isUnlocked).length;
    final unlockedCos = cosmetics.where((c) => c.isUnlocked).length;
    final unlockedBadges = badges.where((b) => b.isUnlocked).length;

    final badgeLabel = switch (_selectedTab) {
      0 => '$unlockedAch / ${achievements.length} UNLOCKED',
      1 => '${controller.unlockedTitles.length} UNLOCKED',
      2 => '$unlockedCos / ${cosmetics.length} RELICS',
      _ => '$unlockedBadges / ${badges.length} BADGES',
    };

    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.rpgBackdropGradient,
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '[ ARCHIVE & RELICS ]',
                    style: AppTypography.systemTag,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Collection',
                          style: AppTypography.titleLarge,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceRpg,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: AppColors.cyan.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          badgeLabel,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.cyan,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Sub-navigation segmented selector
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.abyss.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        _SegmentButton(
                          label: 'Achievements',
                          selected: _selectedTab == 0,
                          onTap: () => setState(() => _selectedTab = 0),
                        ),
                        _SegmentButton(
                          label: 'Titles',
                          selected: _selectedTab == 1,
                          onTap: () => setState(() => _selectedTab = 1),
                        ),
                        _SegmentButton(
                          label: 'Cosmetics',
                          selected: _selectedTab == 2,
                          onTap: () => setState(() => _selectedTab = 2),
                        ),
                        _SegmentButton(
                          label: 'Badges',
                          selected: _selectedTab == 3,
                          onTap: () => setState(() => _selectedTab = 3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Build / Attribute path filter pills
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _PathFilterPill(
                    label: 'All Paths',
                    color: AppColors.cyan,
                    selected: _categoryFilter == null,
                    onTap: () => setState(() => _categoryFilter = null),
                  ),
                  const SizedBox(width: 8),
                  _PathFilterPill(
                    label: 'General',
                    color: AppColors.iceBlue,
                    selected: _categoryFilter == 'general',
                    onTap: () => setState(
                      () => _categoryFilter =
                          _categoryFilter == 'general' ? null : 'general',
                    ),
                  ),
                  for (final attr in attributes) ...[
                    const SizedBox(width: 8),
                    _PathFilterPill(
                      label: attr.name,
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

            const SizedBox(height: 10),

            Expanded(
              child: switch (_selectedTab) {
                0 => _buildAchievementsList(context, filteredAchievements),
                1 => _buildTitlesList(context),
                2 => _buildCosmeticsCatalog(context, filteredCosmetics),
                _ => _buildBadgesGrid(filteredBadges),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementsList(
    BuildContext context,
    List<Achievement> achievements,
  ) {
    final controller = AppScope.of(context);

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: achievements.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = achievements[index];
        final unlocked = item.isUnlocked;
        final isBuildSpecific = item.category != 'general';
        final pathColor = isBuildSpecific
            ? controller.attributeByKey(item.category).color
            : AppColors.warning;
        final accent = unlocked ? pathColor : AppColors.textMuted;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceRpg.withValues(alpha: unlocked ? 0.95 : 0.6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: unlocked
                  ? pathColor.withValues(alpha: 0.55)
                  : AppColors.borderSubtle,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: accent.withValues(alpha: unlocked ? 0.65 : 0.25),
                  ),
                ),
                child: Icon(
                  unlocked
                      ? AttributeIcons.resolve(item.iconKey)
                      : Icons.lock_outline_rounded,
                  color: accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: AppTypography.titleMedium.copyWith(
                              color: unlocked
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          unlocked ? 'UNLOCKED' : 'LOCKED',
                          style: AppTypography.caption.copyWith(
                            fontSize: 9.5,
                            letterSpacing: 1.0,
                            fontWeight: FontWeight.w700,
                            color: unlocked ? pathColor : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(item.description, style: AppTypography.bodySmall),
                    if (item.rewardTitle.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Title: "${item.rewardTitle}"',
                        style: AppTypography.caption.copyWith(
                          color: unlocked ? AppColors.cyan : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTitlesList(BuildContext context) {
    final controller = AppScope.of(context);
    final activeTitle = controller.character.activeTitle;
    final unlocked = controller.unlockedTitles;

    final allTitles =
        <({String title, bool isUnlocked, String source, String category})>[
      (
        title: 'The Awakened',
        isUnlocked: true,
        source: 'Default Designation',
        category: 'general',
      ),
      for (final ach in controller.achievements)
        (
          title: ach.rewardTitle,
          isUnlocked: unlocked.contains(ach.rewardTitle),
          source: 'Achievement: ${ach.title}',
          category: ach.category,
        ),
    ].where((entry) => _matchesCategory(entry.category)).toList();

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: allTitles.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final entry = allTitles[index];
        final isEquipped = entry.title == activeTitle;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceRpg.withValues(
              alpha: entry.isUnlocked ? 0.94 : 0.55,
            ),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isEquipped
                  ? AppColors.cyan.withValues(alpha: 0.75)
                  : AppColors.borderSubtle,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isEquipped
                    ? Icons.verified_rounded
                    : (entry.isUnlocked
                        ? Icons.workspace_premium_rounded
                        : Icons.lock_outline_rounded),
                size: 20,
                color: isEquipped
                    ? AppColors.cyan
                    : (entry.isUnlocked
                        ? AppColors.iceBlue
                        : AppColors.textMuted),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: AppTypography.titleMedium.copyWith(
                        color: entry.isUnlocked
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      entry.source,
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              if (entry.isUnlocked)
                isEquipped
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cyan.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'ACTIVE',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.cyan,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      )
                    : TextButton(
                        onPressed: () => controller.equipTitle(entry.title),
                        child: const Text('EQUIP'),
                      ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCosmeticsCatalog(
    BuildContext context,
    List<CosmeticItem> cosmetics,
  ) {
    final controller = AppScope.of(context);
    final equippedNames = {
      for (final slot in controller.equipmentSlots)
        if (slot.hasEquippedItem) slot.type: slot.equippedItemName!,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        SystemFrame(
          accentColor: AppColors.electricBlue,
          glowIntensity: 0.16,
          showCornerAccents: false,
          padding: const EdgeInsets.all(14),
          child: Text(
            'Cosmetic relics dynamically transform your layered Character Avatar on the Character screen — never XP rates or gameplay balance.',
            style: AppTypography.bodySmall,
          ),
        ),
        const SizedBox(height: 12),
        for (final item in cosmetics) ...[
          Builder(
            builder: (_) {
              final unlocked = item.isUnlocked;
              final equipped = equippedNames[item.slotType] == item.name;
              final accent = unlocked ? item.accentColor : AppColors.textMuted;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceRpg.withValues(
                    alpha: unlocked ? 0.94 : 0.58,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: equipped
                        ? accent.withValues(alpha: 0.85)
                        : unlocked
                            ? accent.withValues(alpha: 0.35)
                            : AppColors.borderSubtle,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: accent.withValues(alpha: unlocked ? 0.6 : 0.25),
                        ),
                      ),
                      child: Icon(
                        unlocked
                            ? AttributeIcons.resolve(item.iconKey)
                            : Icons.lock_outline_rounded,
                        size: 21,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.name,
                                  style: AppTypography.titleSmall.copyWith(
                                    color: unlocked
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                item.slotType.name.toUpperCase(),
                                style: AppTypography.caption.copyWith(
                                  fontSize: 9.5,
                                  letterSpacing: 0.9,
                                  color: accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            unlocked
                                ? item.description
                                : 'Requirement: ${item.unlockRequirement}',
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (unlocked)
                      equipped
                          ? TextButton(
                              onPressed: () =>
                                  controller.unequipCosmeticSlot(item.slotType),
                              child: const Text('EQUIPPED'),
                            )
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                backgroundColor:
                                    accent.withValues(alpha: 0.22),
                                side: BorderSide(
                                  color: accent.withValues(alpha: 0.7),
                                ),
                              ),
                              onPressed: () =>
                                  controller.equipCosmetic(item.id),
                              child: const Text('EQUIP'),
                            ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildBadgesGrid(List<HonorBadge> badges) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: badges.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.96,
      ),
      itemBuilder: (context, index) {
        final badge = badges[index];
        final unlocked = badge.isUnlocked;
        final accent = unlocked ? badge.color : AppColors.textMuted;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceRpg.withValues(
              alpha: unlocked ? 0.95 : 0.56,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: unlocked
                  ? accent.withValues(alpha: 0.65)
                  : AppColors.borderSubtle,
            ),
            boxShadow: unlocked
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.16),
                      blurRadius: 14,
                      spreadRadius: -3,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.15),
                  border: Border.all(
                    color: accent.withValues(alpha: unlocked ? 0.8 : 0.3),
                    width: 1.4,
                  ),
                ),
                child: Icon(
                  unlocked
                      ? AttributeIcons.resolve(badge.iconKey)
                      : Icons.lock_outline_rounded,
                  size: 26,
                  color: accent,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                badge.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleSmall.copyWith(
                  color: unlocked
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                unlocked ? badge.description : badge.unlockRequirement,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  fontSize: 10.5,
                  color:
                      unlocked ? AppColors.textSecondary : AppColors.textMuted,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PathFilterPill extends StatelessWidget {
  const _PathFilterPill({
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
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? color.withValues(alpha: 0.8)
                : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            color: selected ? color : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.electricBlue.withValues(alpha: 0.25)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected
                  ? AppColors.cyan.withValues(alpha: 0.65)
                  : Colors.transparent,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: selected ? AppColors.textPrimary : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 11.2,
            ),
          ),
        ),
      ),
    );
  }
}
