import 'package:flutter/material.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../data/models/achievement.dart';
import '../../../state/app_scope.dart';

/// Collection screen housing real progression-driven Achievements,
/// equippable Cosmetic Titles, and the Cosmetic Equipment/Badge foundation.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key});

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final achievements = controller.achievements;
    final unlockedCount = achievements.where((a) => a.isUnlocked).length;

    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.rpgBackdropGradient,
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('[ ARCHIVE & RELICS ]',
                      style: AppTypography.systemTag),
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
                          '$unlockedCount / ${achievements.length} UNLOCKED',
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
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: switch (_selectedTab) {
                0 => _buildAchievementsList(achievements),
                1 => _buildTitlesList(context),
                _ => _buildCosmeticsFoundation(),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementsList(List<Achievement> achievements) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: achievements.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = achievements[index];
        final unlocked = item.isUnlocked;
        final accent = unlocked ? AppColors.warning : AppColors.textMuted;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceRpg.withValues(alpha: unlocked ? 0.95 : 0.6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: unlocked
                  ? AppColors.warning.withValues(alpha: 0.55)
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
                            color: unlocked
                                ? AppColors.warning
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(item.description, style: AppTypography.bodySmall),
                    if (item.rewardTitle.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Cosmetic Title: "${item.rewardTitle}"',
                        style: AppTypography.caption.copyWith(
                          color: unlocked
                              ? AppColors.cyan
                              : AppColors.textMuted,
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

    final allTitles = <({String title, bool isUnlocked, String source})>[
      (title: 'The Awakened', isUnlocked: true, source: 'Default Designation'),
      for (final ach in controller.achievements)
        (
          title: ach.rewardTitle,
          isUnlocked: unlocked.contains(ach.rewardTitle),
          source: 'Achievement: ${ach.title}',
        ),
    ];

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

  Widget _buildCosmeticsFoundation() {
    const categories = [
      (
        name: 'Cosmetic Weapons',
        detail: 'Visual relics displayed on your Character status profile.',
        icon: Icons.gavel_rounded,
      ),
      (
        name: 'Attire & Mantles',
        detail: 'Dark-fantasy cloaks and armor cosmetics earned through milestones.',
        icon: Icons.checkroom_rounded,
      ),
      (
        name: 'Resonance Auras',
        detail: 'Custom holographic glow themes and status window particle tints.',
        icon: Icons.flare_rounded,
      ),
      (
        name: 'Honor Badges',
        detail: 'Seasonal and Grand Quest emblems for your profile showcase.',
        icon: Icons.military_tech_rounded,
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        SystemFrame(
          accentColor: AppColors.electricBlue,
          glowIntensity: 0.18,
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PURELY COSMETIC REWARDS',
                style: AppTypography.systemTag,
              ),
              const SizedBox(height: 6),
              Text(
                'All equipment, badges, and visual collectibles are cosmetic-only and never alter XP rates or progression balance. Expanded cosmetic catalogs unlock in upcoming phases.',
                style: AppTypography.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final item in categories) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceRpg.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.electricBlue.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(item.icon, size: 20, color: AppColors.iceBlue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: AppTypography.titleSmall),
                      const SizedBox(height: 2),
                      Text(item.detail, style: AppTypography.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'SOON',
                  style: AppTypography.caption.copyWith(
                    fontSize: 9.5,
                    letterSpacing: 1.0,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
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
              color:
                  selected ? AppColors.textPrimary : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}
