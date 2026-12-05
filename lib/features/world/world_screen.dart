import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../state/app_scope.dart';
import 'widgets/fantasy_realm_map.dart';

/// World destination preparing the 2D dark-fantasy adventure map foundation.
///
/// Clearly communicates development phase while showcasing planned regions,
/// dungeons, obstacles, and level-gated unlockable realms.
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
      category: 'Starting Region',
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
      category: 'Dungeon Gate · Planned',
      requiredLevel: 5,
      description:
          'A sealed rift where future weekly challenges and discipline trials will unfold as your character reaches Level 5.',
      position: Offset(0.68, 0.58),
      icon: Icons.door_sliding_rounded,
      accentColor: AppColors.electricBlue,
    ),
    RealmRegion(
      id: 'region_iron_barrier',
      name: 'Shattered Bastion',
      category: 'World Obstacle · Planned',
      requiredLevel: 10,
      description:
          'An ancient blockade requiring balanced attribute progression to breach and open deeper realm territories.',
      position: Offset(0.32, 0.36),
      icon: Icons.shield_rounded,
      accentColor: Color(AppColors.soulHex),
    ),
    RealmRegion(
      id: 'region_astral_spire',
      name: 'Astral Spire',
      category: 'Unlockable Realm · Planned',
      requiredLevel: 20,
      description:
          'High-tier sanctuary reserved for Ascendant characters. Unlocks rare cosmetic banners and world lore milestones.',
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
    final reachable = level >= _selectedRegion.requiredLevel;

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
                    'Uncharted Territories',
                    style: AppTypography.titleLarge,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.electricBlue.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.electricBlue.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    'FOUNDATION',
                    style: AppTypography.caption.copyWith(
                      fontSize: 10,
                      color: AppColors.iceBlue,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'The 2D illustrated adventure map will expand here in upcoming phases with unlockable territories, dungeon gates, and realm obstacles.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: 16),

            // 2D Illustrated Dark-Fantasy Map Canvas
            FantasyRealmMap(
              regions: _regions,
              selectedRegionId: _selectedRegion.id,
              characterLevel: level,
              onSelectRegion: (region) {
                setState(() => _selectedRegion = region);
              },
            ),

            const SizedBox(height: 16),

            // Selected Region Inspector
            SystemFrame(
              accentColor:
                  reachable ? _selectedRegion.accentColor : AppColors.electricBlue,
              glowIntensity: 0.2,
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
                          color: reachable
                              ? AppColors.success.withValues(alpha: 0.14)
                              : AppColors.abyss,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: reachable
                                ? AppColors.success.withValues(alpha: 0.5)
                                : AppColors.borderSubtle,
                          ),
                        ),
                        child: Text(
                          reachable
                              ? 'LV. ${_selectedRegion.requiredLevel} MET'
                              : 'REQUIRES LV. ${_selectedRegion.requiredLevel}',
                          style: AppTypography.caption.copyWith(
                            fontSize: 10,
                            color: reachable
                                ? AppColors.success
                                : AppColors.textMuted,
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
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.abyss.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Text(
                      'DEVELOPMENT STATUS: Map traversal and dungeon encounters are scheduled for a future phase. Continue completing Tasks and Habits to raise your Character Level (currently LV. $level).',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
