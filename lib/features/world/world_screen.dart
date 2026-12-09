import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/attribute_badge.dart';
import '../../../core/widgets/glow_progress_bar.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../data/models/grand_quest.dart';
import '../../../state/app_scope.dart';
import '../quests/widgets/daily_directive_board.dart';
import '../quests/widgets/grand_quest_card.dart';
import '../quests/widgets/grand_quest_form_sheet.dart';
import 'widgets/fantasy_realm_map.dart';
import 'widgets/grand_quest_map.dart';
import 'widgets/realm_trial_card.dart';

/// Unified World & Grand Quest hub merging campaign map visualization,
/// Daily System Directives, Realm Trials, and Quest Blueprints/Archive.
class WorldScreen extends StatefulWidget {
  const WorldScreen({super.key});

  @override
  State<WorldScreen> createState() => _WorldScreenState();
}

class _WorldScreenState extends State<WorldScreen> {
  static const List<RealmRegion> _regions = [
    RealmRegion(
      id: 'region_sanctuary',
      name: 'Awakening Gate',
      category: 'Starting Territory',
      requiredLevel: 1,
      description:
          'The threshold where every Awakened begins. Real-life consistency builds the power needed to cross beyond the barrier.',
      position: Offset(0.24, 0.72),
      icon: Icons.castle_rounded,
      accentColor: AppColors.cyan,
    ),
    RealmRegion(
      id: 'region_obsidian_rift',
      name: 'Obsidian Rift',
      category: 'Dungeon Gate',
      requiredLevel: 3,
      description:
          'A crackling rift beyond the outer wall. Charting this territory opens higher-yield surge contracts for active challengers.',
      position: Offset(0.68, 0.58),
      icon: Icons.door_sliding_rounded,
      accentColor: AppColors.electricBlue,
    ),
    RealmRegion(
      id: 'region_iron_barrier',
      name: 'Shattered Bastion',
      category: 'World Obstacle',
      requiredLevel: 7,
      description:
          'An ancient blockade requiring sustained character progression to breach and conquer its endurance siege.',
      position: Offset(0.32, 0.36),
      icon: Icons.shield_rounded,
      accentColor: Color(AppColors.soulHex),
    ),
    RealmRegion(
      id: 'region_astral_spire',
      name: 'Astral Spire',
      category: 'High-Tier Sanctuary',
      requiredLevel: 15,
      description:
          'A towering celestial citadel reserved for Ascendant characters who have proven enduring discipline across real life.',
      position: Offset(0.72, 0.22),
      icon: Icons.auto_awesome_rounded,
      accentColor: AppColors.warning,
    ),
  ];

  static const List<QuestDraftPreset> _starterBlueprints = [
    QuestDraftPreset(
      title: 'Arcane Engineer: Learn Programming',
      description:
          'Master a programming language through progressive real-world projects.',
      attributeKey: 'intelligence',
      bonusXp: 150,
      milestones: [
        (title: 'Complete core language fundamentals', xpReward: 50),
        (title: 'Build and test a small utility app', xpReward: 75),
        (title: 'Ship a complete standalone portfolio project', xpReward: 100),
      ],
    ),
    QuestDraftPreset(
      title: 'Iron Vessel: Fitness Transformation',
      description:
          'Build lasting strength and endurance across structured conditioning phases.',
      attributeKey: 'strength',
      bonusXp: 150,
      milestones: [
        (title: 'Complete 4 consecutive weeks of training', xpReward: 60),
        (title: 'Hit a new personal endurance or strength record', xpReward: 80),
        (title: 'Finish a landmark athletic challenge', xpReward: 100),
      ],
    ),
    QuestDraftPreset(
      title: 'Resonant Craft: Master an Instrument',
      description:
          'Combine daily practice with concrete musical performance milestones.',
      attributeKey: 'soul',
      bonusXp: 120,
      milestones: [
        (title: 'Master foundational scales and timing', xpReward: 50),
        (title: 'Perform a full piece smoothly from memory', xpReward: 75),
        (title: 'Record an original or recital performance', xpReward: 90),
      ],
    ),
  ];

  /// 0 = Quest Map, 1 = Daily Directives, 2 = Realm Trials, 3 = Library (Blueprints & Cleared)
  int _selectedMode = 0;
  String? _selectedQuestId;
  int _selectedWaypointIndex = 0;
  RealmRegion _selectedRegion = _regions.first;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final activeQuests = controller.activeGrandQuests;
    final completedQuests = controller.completedGrandQuests;
    final claimableDaily = controller.claimableDailyDirectiveCount;
    final readyTrials =
        controller.realmTrials.where((t) => t.isReadyToClaim).length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: _selectedMode == 0 || _selectedMode == 3
          ? FloatingActionButton.extended(
              onPressed: () => _openQuestForm(context),
              backgroundColor: AppColors.electricBlue,
              foregroundColor: AppColors.textPrimary,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'New Quest',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            )
          : null,
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.rpgBackdropGradient,
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Unified Header & Mode Switcher
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '[ WORLD & GRAND QUESTS ]',
                      style: AppTypography.systemTag,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            switch (_selectedMode) {
                              0 => 'Grand Quest Map',
                              1 => 'Daily Directives',
                              2 => 'Realm Trials',
                              _ => 'Quest Library',
                            },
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
                            '${activeQuests.length} ACTIVE',
                            style: AppTypography.caption.copyWith(
                              fontSize: 10,
                              color: AppColors.cyan,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.abyss.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          _WorldModeTab(
                            label: 'Quest Map',
                            selected: _selectedMode == 0,
                            onTap: () => setState(() => _selectedMode = 0),
                          ),
                          _WorldModeTab(
                            label: claimableDaily > 0
                                ? 'Daily ($claimableDaily)'
                                : 'Daily',
                            highlighted: claimableDaily > 0,
                            selected: _selectedMode == 1,
                            onTap: () => setState(() => _selectedMode = 1),
                          ),
                          _WorldModeTab(
                            label: readyTrials > 0
                                ? 'Trials ($readyTrials)'
                                : 'Trials',
                            highlighted: readyTrials > 0,
                            selected: _selectedMode == 2,
                            onTap: () => setState(() => _selectedMode = 2),
                          ),
                          _WorldModeTab(
                            label: 'Library',
                            selected: _selectedMode == 3,
                            onTap: () => setState(() => _selectedMode = 3),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: switch (_selectedMode) {
                  0 => _buildGrandQuestMapView(context, activeQuests),
                  1 => const DailyDirectiveBoard(),
                  2 => _buildRealmTrialsView(context),
                  _ => _buildLibraryView(context, completedQuests),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 0. Unified Grand Quest Map View
  // ---------------------------------------------------------------------------

  Widget _buildGrandQuestMapView(
    BuildContext context,
    List<GrandQuest> activeQuests,
  ) {
    final controller = AppScope.of(context);

    if (activeQuests.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          // Illustrated map preview banner with guided CTA
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                AspectRatio(
                  aspectRatio: 1.45,
                  child: Image.asset(
                    'assets/images/world_realm_map.jpg',
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.abyss.withValues(alpha: 0.35),
                          AppColors.abyss.withValues(alpha: 0.88),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '[ UNCHARTED CAMPAIGN ]',
                          style: AppTypography.systemTag,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Start a Grand Quest to Chart Your Map',
                          style: AppTypography.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Every milestone of your active Grand Quest dynamically appears as a glowing waypoint along this realm map.',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _openQuestForm(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('CREATE QUEST'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _selectedMode = 3),
                  icon: const Icon(Icons.auto_fix_high_rounded, size: 17),
                  label: const Text('BLUEPRINTS'),
                ),
              ),
            ],
          ),
        ],
      );
    }

    // Resolve active selected Grand Quest safely
    final selectedQuest = activeQuests.firstWhere(
      (q) => q.id == _selectedQuestId,
      orElse: () => activeQuests.first,
    );
    final attribute = controller.attributeById(selectedQuest.attributeId);
    final totalNodes = selectedQuest.milestones.length + 1;
    final safeNodeIndex = _selectedWaypointIndex.clamp(0, totalNodes - 1);
    final isSummitSelected = safeNodeIndex == selectedQuest.milestones.length;
    final selectedMilestone =
        isSummitSelected ? null : selectedQuest.milestones[safeNodeIndex];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        // Active Grand Quest switcher strip
        if (activeQuests.length > 1) ...[
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: activeQuests.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final q = activeQuests[index];
                final qAttr = controller.attributeById(q.attributeId);
                final isCurrent = q.id == selectedQuest.id;
                return InkWell(
                  onTap: () {
                    final nextPending =
                        q.milestones.indexWhere((m) => !m.isCompleted);
                    setState(() {
                      _selectedQuestId = q.id;
                      _selectedWaypointIndex =
                          nextPending == -1 ? q.milestones.length : nextPending;
                    });
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? qAttr.color.withValues(alpha: 0.2)
                          : AppColors.surfaceRpg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isCurrent
                            ? qAttr.color
                            : AppColors.borderSubtle,
                      ),
                    ),
                    child: Text(
                      q.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: isCurrent
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                        fontWeight:
                            isCurrent ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Active Grand Quest Header Bar
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selectedQuest.title,
                    style: AppTypography.titleLarge.copyWith(fontSize: 18),
                  ),
                  if (selectedQuest.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      selectedQuest.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(
                Icons.more_vert_rounded,
                size: 20,
                color: AppColors.textSecondary,
              ),
              color: AppColors.surfaceCleanElevated,
              onSelected: (value) {
                if (value == 'edit') {
                  _openQuestForm(context, existing: selectedQuest);
                } else if (value == 'delete') {
                  _confirmDeleteQuest(context, selectedQuest);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 17),
                      SizedBox(width: 10),
                      Text('Edit Quest'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 17,
                        color: AppColors.danger,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Delete Quest',
                        style: TextStyle(color: AppColors.danger),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Dynamic Grand Quest Map Canvas
        GrandQuestMap(
          quest: selectedQuest,
          attribute: attribute,
          selectedNodeIndex: safeNodeIndex,
          onSelectNode: (nodeIdx) =>
              setState(() => _selectedWaypointIndex = nodeIdx),
        ),

        const SizedBox(height: 14),

        // Selected Waypoint Inspector Card (Complete Milestone directly from map!)
        SystemFrame(
          accentColor: isSummitSelected ? AppColors.warning : attribute.color,
          glowIntensity: 0.22,
          padding: const EdgeInsets.all(15),
          child: isSummitSelected
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.emoji_events_rounded,
                          size: 18,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'QUEST SUMMIT · COMPLETION BONUS',
                          style: AppTypography.systemTag.copyWith(
                            fontSize: 10,
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '+${selectedQuest.bonusXp} Bonus XP Summit Reward',
                      style: AppTypography.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Complete all ${selectedQuest.milestones.length} waypoints along this campaign trail to conquer "${selectedQuest.title}" and automatically claim the summit bonus.',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    GlowProgressBar(
                      progress: selectedQuest.progressRatio,
                      color: AppColors.warning,
                      height: 6,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'WAYPOINT ${safeNodeIndex + 1} OF ${selectedQuest.milestones.length}',
                          style: AppTypography.systemTag.copyWith(
                            fontSize: 10,
                            color: selectedMilestone!.isCompleted
                                ? AppColors.success
                                : attribute.color,
                          ),
                        ),
                        const Spacer(),
                        AttributeBadge(
                          name: '+${selectedMilestone.xpReward} XP',
                          iconKey: attribute.iconKey,
                          color: attribute.color,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      selectedMilestone.title,
                      style: AppTypography.titleMedium.copyWith(
                        decoration: selectedMilestone.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (selectedMilestone.isCompleted)
                      Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 17,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Waypoint cleared — XP acquired.',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                attribute.color.withValues(alpha: 0.24),
                            side: BorderSide(
                              color: attribute.color.withValues(alpha: 0.8),
                            ),
                          ),
                          onPressed: () async {
                            await controller.completeQuestMilestone(
                              questId: selectedQuest.id,
                              milestoneId: selectedMilestone.id,
                            );
                            if (mounted &&
                                safeNodeIndex + 1 < totalNodes) {
                              setState(
                                () => _selectedWaypointIndex = safeNodeIndex + 1,
                              );
                            }
                          },
                          icon: const Icon(Icons.flag_rounded, size: 18),
                          label: Text(
                            'COMPLETE WAYPOINT (+${selectedMilestone.xpReward} XP)',
                          ),
                        ),
                      ),
                  ],
                ),
        ),

        const SizedBox(height: 16),

        // Quick Full Waypoint List beneath the map
        Text(
          'ALL CAMPAIGN WAYPOINTS',
          style: AppTypography.caption.copyWith(
            letterSpacing: 1.2,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < selectedQuest.milestones.length; i++) ...[
          Builder(
            builder: (_) {
              final ms = selectedQuest.milestones[i];
              final selected = i == safeNodeIndex;
              return InkWell(
                onTap: () => setState(() => _selectedWaypointIndex = i),
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? attribute.color.withValues(alpha: 0.12)
                        : AppColors.surfaceRpg.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: selected
                          ? attribute.color.withValues(alpha: 0.7)
                          : AppColors.borderSubtle,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        ms.isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 18,
                        color:
                            ms.isCompleted ? AppColors.success : attribute.color,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${i + 1}. ${ms.title}',
                          style: AppTypography.bodySmall.copyWith(
                            color: ms.isCompleted
                                ? AppColors.textMuted
                                : AppColors.textPrimary,
                            decoration: ms.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        ms.isCompleted ? 'DONE' : '+${ms.xpReward} XP',
                        style: AppTypography.caption.copyWith(
                          color: ms.isCompleted
                              ? AppColors.success
                              : AppColors.iceBlue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Realm Trials & Level-Gated Territory Charting
  // ---------------------------------------------------------------------------

  Widget _buildRealmTrialsView(BuildContext context) {
    final controller = AppScope.of(context);
    final level = controller.character.level;
    final discoveredIds = controller.discoveredRegionIds;
    final isDiscovered = discoveredIds.contains(_selectedRegion.id);
    final reachable = level >= _selectedRegion.requiredLevel;
    final regionTrials = controller.trialsForRegion(_selectedRegion.id);

    final alertRegionIds = <String>{
      for (final r in _regions)
        if (!discoveredIds.contains(r.id) && level >= r.requiredLevel) r.id,
      for (final t in controller.realmTrials)
        if (t.isReadyToClaim) t.regionId,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      children: [
        FantasyRealmMap(
          regions: _regions,
          selectedRegionId: _selectedRegion.id,
          characterLevel: level,
          discoveredRegionIds: discoveredIds,
          alertRegionIds: alertRegionIds,
          onSelectRegion: (region) {
            setState(() => _selectedRegion = region);
          },
        ),
        const SizedBox(height: 16),
        SystemFrame(
          accentColor: isDiscovered
              ? _selectedRegion.accentColor
              : (reachable ? AppColors.warning : AppColors.electricBlue),
          glowIntensity: 0.22,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _selectedRegion.icon,
                    size: 20,
                    color: _selectedRegion.accentColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _selectedRegion.category.toUpperCase(),
                      style: AppTypography.systemTag.copyWith(
                        fontSize: 10,
                        color: _selectedRegion.accentColor,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isDiscovered
                          ? AppColors.success.withValues(alpha: 0.14)
                          : reachable
                              ? AppColors.warning.withValues(alpha: 0.16)
                              : AppColors.abyss,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isDiscovered
                            ? AppColors.success.withValues(alpha: 0.5)
                            : reachable
                                ? AppColors.warning.withValues(alpha: 0.6)
                                : AppColors.borderSubtle,
                      ),
                    ),
                    child: Text(
                      isDiscovered
                          ? 'CHARTED'
                          : (reachable
                              ? 'READY TO CHART'
                              : 'REQUIRES LV. ${_selectedRegion.requiredLevel}'),
                      style: AppTypography.caption.copyWith(
                        fontSize: 10,
                        color: isDiscovered
                            ? AppColors.success
                            : (reachable
                                ? AppColors.warning
                                : AppColors.textMuted),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(_selectedRegion.name, style: AppTypography.titleLarge),
              const SizedBox(height: 6),
              Text(_selectedRegion.description, style: AppTypography.bodyMedium),
              if (!isDiscovered) ...[
                const SizedBox(height: 14),
                if (reachable)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        controller.discoverWorldRegion(
                          regionId: _selectedRegion.id,
                          regionName: _selectedRegion.name,
                          requiredLevel: _selectedRegion.requiredLevel,
                        );
                      },
                      icon: const Icon(Icons.explore_rounded, size: 18),
                      label: Text('CHART ${_selectedRegion.name.toUpperCase()}'),
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.abyss.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Text(
                      'LOCKED: Reach Character Level ${_selectedRegion.requiredLevel} (currently LV. $level) to chart this territory.',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (regionTrials.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            'REALM TRIALS · ${_selectedRegion.name.toUpperCase()}',
            style: AppTypography.systemTag.copyWith(
              fontSize: 10.5,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          for (final trial in regionTrials) ...[
            RealmTrialCard(
              trial: trial,
              rewardAttribute:
                  controller.attributeByKey(trial.rewardAttributeKey),
              isRegionCharted: isDiscovered,
              onAccept: () => controller.acceptRealmTrial(trial.id),
              onClaim: () => controller.claimRealmTrialReward(trial.id),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 3. Library (Starter Blueprints & Cleared Grand Quests)
  // ---------------------------------------------------------------------------

  Widget _buildLibraryView(
    BuildContext context,
    List<GrandQuest> completedQuests,
  ) {
    final controller = AppScope.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        Text(
          'STARTER QUEST BLUEPRINTS',
          style: AppTypography.caption.copyWith(
            letterSpacing: 1.2,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        for (final blueprint in _starterBlueprints) ...[
          Builder(
            builder: (_) {
              final totalXp = blueprint.milestones
                      .fold<int>(0, (sum, m) => sum + m.xpReward) +
                  blueprint.bonusXp;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: AppColors.surfaceRpg.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.electricBlue.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            blueprint.title,
                            style: AppTypography.titleMedium,
                          ),
                        ),
                        Text(
                          '+$totalXp XP',
                          style: AppTypography.statValue.copyWith(
                            color: AppColors.cyan,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(blueprint.description, style: AppTypography.bodySmall),
                    const SizedBox(height: 10),
                    for (var i = 0; i < blueprint.milestones.length; i++) ...[
                      Text(
                        '${i + 1}. ${blueprint.milestones[i].title} (+${blueprint.milestones[i].xpReward} XP)',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          _openQuestForm(context, preset: blueprint);
                        },
                        icon: const Icon(Icons.auto_fix_high_rounded, size: 17),
                        label: const Text('ADOPT & CHART ON MAP'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
        if (completedQuests.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'CLEARED GRAND QUESTS (${completedQuests.length})',
            style: AppTypography.caption.copyWith(
              letterSpacing: 1.2,
              color: AppColors.warning,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          for (final quest in completedQuests) ...[
            GrandQuestCard(
              quest: quest,
              attribute: controller.attributeById(quest.attributeId),
              onCompleteMilestone: (_) {},
              onEdit: () {},
              onDelete: () => _confirmDeleteQuest(context, quest),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ],
    );
  }

  void _openQuestForm(
    BuildContext context, {
    GrandQuest? existing,
    QuestDraftPreset? preset,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => GrandQuestFormSheet(
        existingQuest: existing,
        preset: preset,
      ),
    ).then((_) {
      if (mounted && preset != null) {
        setState(() => _selectedMode = 0);
      }
    });
  }

  Future<void> _confirmDeleteQuest(
    BuildContext context,
    GrandQuest quest,
  ) async {
    final controller = AppScope.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Remove Grand Quest?'),
          content: Text(
            'Remove "${quest.title}"? All XP earned from completed milestones will be retained.',
            style: AppTypography.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('REMOVE'),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      await controller.deleteGrandQuest(quest.id);
    }
  }
}

class _WorldModeTab extends StatelessWidget {
  const _WorldModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
    this.highlighted = false,
  });

  final String label;
  final bool selected;
  final bool highlighted;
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(
              color: selected
                  ? AppColors.textPrimary
                  : (highlighted
                      ? AppColors.warning
                      : AppColors.textSecondary),
              fontWeight:
                  (selected || highlighted) ? FontWeight.w700 : FontWeight.w500,
              fontSize: 11.2,
            ),
          ),
        ),
      ),
    );
  }
}
