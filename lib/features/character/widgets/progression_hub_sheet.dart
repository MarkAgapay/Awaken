import 'package:flutter/material.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../data/models/achievement.dart';
import '../../../data/models/aura_style.dart';
import '../../../data/models/environment_scene.dart';
import '../../../data/models/honor_badge.dart';
import '../../../state/app_scope.dart';
import 'daily_directive_board.dart';
import 'environment_backdrop.dart';

/// Unified Achievements, Titles, Auras, Scenes, Badges, and Daily Directives
/// modal opened from the Top-Right HUD button.
class ProgressionHubSheet extends StatefulWidget {
  const ProgressionHubSheet({
    super.key,
    this.initialTab = 0,
  });

  final int initialTab;

  @override
  State<ProgressionHubSheet> createState() => _ProgressionHubSheetState();
}

class _ProgressionHubSheetState extends State<ProgressionHubSheet> {
  late int _selectedTab;
  String? _categoryFilter;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
  }

  bool _matchesCategory(String category) {
    if (_categoryFilter == null) return true;
    return category == _categoryFilter;
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final attributes = controller.attributes;
    final achievements = controller.achievements;
    final auras = controller.auras;
    final environments = controller.environments;
    final badges = controller.honorBadges;
    final auraColor = controller.activeAuraColor;
    final claimableDaily = controller.claimableDailyDirectiveCount;

    final filteredAchievements =
        achievements.where((a) => _matchesCategory(a.category)).toList();
    final filteredAuras =
        auras.where((a) => _matchesCategory(a.category)).toList();
    final filteredEnvironments =
        environments.where((e) => _matchesCategory(e.category)).toList();
    final filteredBadges =
        badges.where((b) => _matchesCategory(b.category)).toList();

    final unlockedAch = achievements.where((a) => a.isUnlocked).length;
    final unlockedAuras = auras.where((a) => a.isUnlocked).length;
    final unlockedEnvs = environments.where((e) => e.isUnlocked).length;
    final unlockedBadges = badges.where((b) => b.isUnlocked).length;

    final statusPill = switch (_selectedTab) {
      0 => '$unlockedAch / ${achievements.length}',
      1 => '${controller.unlockedTitles.length} TITLES',
      2 => '$unlockedAuras / ${auras.length} AURAS',
      3 => '$unlockedEnvs / ${environments.length} SCENES',
      4 => '$unlockedBadges / ${badges.length} BADGES',
      _ => claimableDaily > 0 ? '$claimableDaily READY' : 'DAILY',
    };

    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.86,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Column(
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '[ ACHIEVEMENTS & PRESTIGE ]',
                              style: AppTypography.systemTag.copyWith(
                                color: auraColor,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Titles, Auras, Scenes & Milestones',
                              style: AppTypography.titleLarge,
                            ),
                          ],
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
                            color: auraColor.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          statusPill,
                          style: AppTypography.caption.copyWith(
                            color: auraColor,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 6-Tab Segmented Switcher
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.abyss.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        _HubTabButton(
                          label: 'Awards',
                          selected: _selectedTab == 0,
                          accentColor: auraColor,
                          onTap: () => setState(() => _selectedTab = 0),
                        ),
                        _HubTabButton(
                          label: 'Titles',
                          selected: _selectedTab == 1,
                          accentColor: auraColor,
                          onTap: () => setState(() => _selectedTab = 1),
                        ),
                        _HubTabButton(
                          label: 'Auras',
                          selected: _selectedTab == 2,
                          accentColor: auraColor,
                          onTap: () => setState(() => _selectedTab = 2),
                        ),
                        _HubTabButton(
                          label: 'Scenes',
                          selected: _selectedTab == 3,
                          accentColor: auraColor,
                          onTap: () => setState(() => _selectedTab = 3),
                        ),
                        _HubTabButton(
                          label: 'Badges',
                          selected: _selectedTab == 4,
                          accentColor: auraColor,
                          onTap: () => setState(() => _selectedTab = 4),
                        ),
                        _HubTabButton(
                          label: 'Daily',
                          selected: _selectedTab == 5,
                          accentColor: auraColor,
                          showDot: claimableDaily > 0,
                          onTap: () => setState(() => _selectedTab = 5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Attribute-path filter pills (hidden on Daily tab)
            if (_selectedTab != 5) ...[
              SizedBox(
                height: 32,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _FilterPill(
                      label: 'All',
                      color: auraColor,
                      selected: _categoryFilter == null,
                      onTap: () => setState(() => _categoryFilter = null),
                    ),
                    const SizedBox(width: 7),
                    _FilterPill(
                      label: 'General',
                      color: AppColors.iceBlue,
                      selected: _categoryFilter == 'general',
                      onTap: () => setState(
                        () => _categoryFilter =
                            _categoryFilter == 'general' ? null : 'general',
                      ),
                    ),
                    for (final attr in attributes) ...[
                      const SizedBox(width: 7),
                      _FilterPill(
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
            ],

            Expanded(
              child: switch (_selectedTab) {
                0 => _buildAchievementsList(context, filteredAchievements),
                1 => _buildTitlesList(context),
                2 => _buildAurasList(context, filteredAuras),
                3 => _buildEnvironmentsList(context, filteredEnvironments),
                4 => _buildBadgesGrid(filteredBadges),
                _ => const DailyDirectiveBoard(),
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
      separatorBuilder: (_, _) => const SizedBox(height: 9),
      itemBuilder: (context, index) {
        final item = achievements[index];
        final unlocked = item.isUnlocked;
        final isBuildSpecific = item.category != 'general';
        final pathColor = isBuildSpecific
            ? controller.attributeByKey(item.category).color
            : AppColors.warning;
        final accent = unlocked ? pathColor : AppColors.textMuted;

        return Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.surfaceRpg.withValues(alpha: unlocked ? 0.95 : 0.58),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: unlocked
                  ? pathColor.withValues(alpha: 0.55)
                  : AppColors.borderSubtle,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: accent.withValues(alpha: unlocked ? 0.65 : 0.25),
                  ),
                ),
                child: Icon(
                  unlocked
                      ? AttributeIcons.resolve(item.iconKey)
                      : Icons.lock_outline_rounded,
                  color: accent,
                  size: 21,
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
                            style: AppTypography.titleSmall.copyWith(
                              color: unlocked
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5.5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: (unlocked
                                    ? item.rarity.color
                                    : AppColors.textMuted)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: (unlocked
                                      ? item.rarity.color
                                      : AppColors.textMuted)
                                  .withValues(alpha: unlocked ? 0.55 : 0.25),
                            ),
                          ),
                          child: Text(
                            item.rarity.label,
                            style: AppTypography.caption.copyWith(
                              fontSize: 8.5,
                              letterSpacing: 0.6,
                              fontWeight: FontWeight.w800,
                              color: unlocked
                                  ? item.rarity.color
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(item.description, style: AppTypography.bodySmall),
                    if (item.rewardTitle.isNotEmpty) ...[
                      const SizedBox(height: 5),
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

    final allTitles = <({
      String title,
      bool isUnlocked,
      String source,
      String unlockCondition,
      String category,
      TitleRarity rarity,
    })>[
      (
        title: 'The Awakened',
        isUnlocked: true,
        source: 'Default Designation',
        unlockCondition: 'Granted upon Awakening',
        category: 'general',
        rarity: TitleRarity.starter,
      ),
      for (final ach in controller.achievements)
        (
          title: ach.rewardTitle,
          isUnlocked: unlocked.contains(ach.rewardTitle),
          source: ach.title,
          unlockCondition: ach.description,
          category: ach.category,
          rarity: ach.rarity,
        ),
    ].where((entry) => _matchesCategory(entry.category)).toList()
      ..sort((a, b) {
        if (a.title == activeTitle) return -1;
        if (b.title == activeTitle) return 1;
        if (a.isUnlocked != b.isUnlocked) return a.isUnlocked ? -1 : 1;
        return b.rarity.rankOrder.compareTo(a.rarity.rankOrder);
      });

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: allTitles.length,
      separatorBuilder: (_, _) => const SizedBox(height: 9),
      itemBuilder: (context, index) {
        final entry = allTitles[index];
        final isEquipped = entry.title == activeTitle;
        final tierColor = entry.rarity.color;
        final accent = entry.isUnlocked ? tierColor : AppColors.textMuted;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            gradient: entry.isUnlocked && entry.rarity.rankOrder >= 2
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tierColor.withValues(
                        alpha: entry.rarity == TitleRarity.sovereign
                            ? 0.14
                            : 0.09,
                      ),
                      AppColors.surfaceRpg.withValues(alpha: 0.94),
                    ],
                  )
                : null,
            color: entry.isUnlocked && entry.rarity.rankOrder >= 2
                ? null
                : AppColors.surfaceRpg.withValues(
                    alpha: entry.isUnlocked ? 0.94 : 0.55,
                  ),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isEquipped
                  ? tierColor.withValues(alpha: 0.9)
                  : entry.isUnlocked
                      ? tierColor.withValues(
                          alpha: entry.rarity == TitleRarity.starter
                              ? 0.3
                              : 0.55,
                        )
                      : AppColors.borderSubtle,
              width: isEquipped ? 1.3 : 1.0,
            ),
            boxShadow: entry.isUnlocked &&
                    entry.rarity == TitleRarity.sovereign
                ? [
                    BoxShadow(
                      color: tierColor.withValues(alpha: 0.16),
                      blurRadius: 12,
                      spreadRadius: -3,
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Icon(
                isEquipped
                    ? Icons.verified_rounded
                    : (entry.isUnlocked
                        ? entry.rarity.badgeIcon
                        : Icons.lock_outline_rounded),
                size: 20,
                color: accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall.copyWith(
                              color: entry.isUnlocked
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5.5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: accent.withValues(
                                alpha: entry.isUnlocked ? 0.55 : 0.25,
                              ),
                            ),
                          ),
                          child: Text(
                            entry.rarity.label,
                            style: AppTypography.caption.copyWith(
                              fontSize: 8.5,
                              letterSpacing: 0.6,
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${entry.source} · ${entry.unlockCondition}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
                          color: tierColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'ACTIVE',
                          style: AppTypography.caption.copyWith(
                            color: tierColor,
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

  Widget _buildAurasList(BuildContext context, List<AuraStyle> auras) {
    final controller = AppScope.of(context);
    final activeAuraId = controller.activeAura.id;

    return ListView(
      key: const ValueKey('progression_auras_list'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        SystemFrame(
          accentColor: controller.activeAuraColor,
          glowIntensity: 0.14,
          showCornerAccents: false,
          padding: const EdgeInsets.all(12),
          child: Text(
            'Auras transform the radiant energy field and pedestal around your anatomical silhouette — purely cosmetic prestige.',
            style: AppTypography.bodySmall,
          ),
        ),
        const SizedBox(height: 11),
        for (final aura in auras) ...[
          Builder(
            builder: (_) {
              final unlocked = aura.isUnlocked;
              final equipped = aura.id == activeAuraId;
              final accent = unlocked ? aura.accentColor : AppColors.textMuted;

              return Container(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: AppColors.surfaceRpg.withValues(
                    alpha: unlocked ? 0.94 : 0.56,
                  ),
                  borderRadius: BorderRadius.circular(13),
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
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: unlocked
                            ? RadialGradient(
                                colors: [
                                  aura.accentColor.withValues(alpha: 0.36),
                                  aura.secondaryColor.withValues(alpha: 0.12),
                                ],
                              )
                            : null,
                        color: unlocked
                            ? null
                            : AppColors.textMuted.withValues(alpha: 0.14),
                        border: Border.all(
                          color: accent.withValues(alpha: unlocked ? 0.7 : 0.25),
                        ),
                      ),
                      child: Icon(
                        unlocked
                            ? AttributeIcons.resolve(aura.iconKey)
                            : Icons.lock_outline_rounded,
                        size: 20,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            aura.name,
                            style: AppTypography.titleSmall.copyWith(
                              color: unlocked
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            unlocked
                                ? aura.description
                                : 'Unlock: ${aura.unlockRequirement}',
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (unlocked)
                      equipped
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'ACTIVE',
                                style: AppTypography.caption.copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                ),
                              ),
                            )
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                backgroundColor: accent.withValues(alpha: 0.22),
                                side: BorderSide(
                                  color: accent.withValues(alpha: 0.7),
                                ),
                              ),
                              onPressed: () => controller.equipAura(aura.id),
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

  Widget _buildEnvironmentsList(
    BuildContext context,
    List<EnvironmentScene> environments,
  ) {
    final controller = AppScope.of(context);
    final activeEnvId = controller.activeEnvironment.id;

    return ListView(
      key: const ValueKey('progression_scenes_list'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        SystemFrame(
          accentColor: controller.activeEnvironment.accentColor,
          glowIntensity: 0.14,
          showCornerAccents: false,
          padding: const EdgeInsets.all(12),
          child: Text(
            'Environments transform the sanctuary backdrop and atmosphere behind your silhouette on the Character screen. Starters are free; higher realms unlock via Attribute & Rank levels.',
            style: AppTypography.bodySmall,
          ),
        ),
        const SizedBox(height: 11),
        for (final env in environments) ...[
          Builder(
            builder: (_) {
              final unlocked = env.isUnlocked;
              final equipped = env.id == activeEnvId;
              final isAttrCategory = env.category != 'general';
              final pathColor = isAttrCategory
                  ? controller.attributeByKey(env.category).color
                  : env.accentColor;
              final pathLabel = isAttrCategory
                  ? controller.attributeByKey(env.category).name.toUpperCase()
                  : 'GENERAL';
              final accent = unlocked ? pathColor : AppColors.textMuted;

              return Container(
                key: ValueKey('env_card_${env.id}'),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceRpg.withValues(
                    alpha: unlocked ? 0.94 : 0.56,
                  ),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: equipped
                        ? accent.withValues(alpha: 0.85)
                        : unlocked
                            ? accent.withValues(alpha: 0.35)
                            : AppColors.borderSubtle,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(13),
                  onTap: unlocked && !equipped
                      ? () => controller.equipEnvironment(env.id)
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.all(11),
                    child: Row(
                      children: [
                        EnvironmentThumbnail(
                          environment: env,
                          unlocked: unlocked,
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
                                      env.name,
                                      style: AppTypography.titleSmall.copyWith(
                                        color: unlocked
                                            ? AppColors.textPrimary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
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
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.6,
                                        color: accent,
                                      ),
                                    ),
                                  ),
                                  if (env.isStarter)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.success
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(5),
                                        border: Border.all(
                                          color: AppColors.success
                                              .withValues(alpha: 0.4),
                                        ),
                                      ),
                                      child: Text(
                                        'STARTER',
                                        style: AppTypography.caption.copyWith(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.6,
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                unlocked
                                    ? env.description
                                    : 'Unlock: ${env.unlockRequirement}',
                                style: AppTypography.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (unlocked)
                          equipped
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'ACTIVE',
                                    style: AppTypography.caption.copyWith(
                                      color: accent,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10,
                                    ),
                                  ),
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
                                      controller.equipEnvironment(env.id),
                                  child: const Text('EQUIP'),
                                ),
                      ],
                    ),
                  ),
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
        mainAxisSpacing: 11,
        crossAxisSpacing: 11,
        childAspectRatio: 0.96,
      ),
      itemBuilder: (context, index) {
        final badge = badges[index];
        final unlocked = badge.isUnlocked;
        final accent = unlocked ? badge.color : AppColors.textMuted;

        return Container(
          padding: const EdgeInsets.all(13),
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
                width: 48,
                height: 48,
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
                  size: 24,
                  color: accent,
                ),
              ),
              const SizedBox(height: 9),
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
                  fontSize: 10.2,
                  color: unlocked
                      ? AppColors.textSecondary
                      : AppColors.textMuted,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HubTabButton extends StatelessWidget {
  const _HubTabButton({
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
    this.showDot = false,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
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
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppTypography.caption.copyWith(
                      color: selected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 10.3,
                    ),
                  ),
                ),
              ),
              if (showDot) ...[
                const SizedBox(width: 3),
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.warning,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.8) : AppColors.borderSubtle,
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
