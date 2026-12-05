import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../state/app_scope.dart';
import 'widgets/fantasy_realm_map.dart';
import 'widgets/realm_trial_card.dart';

/// World destination showcasing the 2D dark-fantasy realm chart, level-gated
/// territory discovery, and interactive real-life Realm Trials.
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

  RealmRegion _selectedRegion = _regions.first;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final level = controller.character.level;
    final discoveredIds = controller.discoveredRegionIds;
    final isDiscovered = discoveredIds.contains(_selectedRegion.id);
    final reachable = level >= _selectedRegion.requiredLevel;
    final regionTrials = controller.trialsForRegion(_selectedRegion.id);

    // Highlight nodes that are ready to chart or have a ready-to-claim trial
    final alertRegionIds = <String>{
      for (final r in _regions)
        if (!discoveredIds.contains(r.id) && level >= r.requiredLevel) r.id,
      for (final t in controller.realmTrials)
        if (t.isReadyToClaim) t.regionId,
    };

    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.rpgBackdropGradient,
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            const Text('[ WORLD REALM ]', style: AppTypography.systemTag),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Territories & Trials',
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
                    '${discoveredIds.length} / ${_regions.length} CHARTED',
                    style: AppTypography.caption.copyWith(
                      fontSize: 10,
                      color: AppColors.cyan,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Chart territories as your Character Level grows and accept Realm Trials driven by your real-life accomplishments.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: 16),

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

            // Selected Region Inspector + Chart action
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
                  Text(
                    _selectedRegion.name,
                    style: AppTypography.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _selectedRegion.description,
                    style: AppTypography.bodyMedium,
                  ),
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
                          label: Text(
                            'CHART ${_selectedRegion.name.toUpperCase()}',
                          ),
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
                          'LOCKED: Reach Character Level ${_selectedRegion.requiredLevel} (currently LV. $level) to chart this territory and unlock its trials.',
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
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 3,
                    height: 14,
                    decoration: BoxDecoration(
                      color: _selectedRegion.accentColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'REALM TRIALS · ${_selectedRegion.name.toUpperCase()}',
                    style: AppTypography.systemTag.copyWith(
                      fontSize: 10.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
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
        ),
      ),
    );
  }
}
