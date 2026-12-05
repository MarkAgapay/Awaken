import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/system_frame.dart';

class _GrandQuestBlueprint {
  const _GrandQuestBlueprint({
    required this.title,
    required this.attributeLabel,
    required this.accentColor,
    required this.icon,
    required this.summary,
    required this.milestones,
  });

  final String title;
  final String attributeLabel;
  final Color accentColor;
  final IconData icon;
  final String summary;
  final List<String> milestones;
}

/// Grand Quests interface foundation for long-term multi-milestone real-life goals.
class QuestsScreen extends StatelessWidget {
  const QuestsScreen({super.key});

  static const List<_GrandQuestBlueprint> _blueprints = [
    _GrandQuestBlueprint(
      title: 'Arcane Engineer: Learn Programming',
      attributeLabel: 'Intelligence · Achievement',
      accentColor: Color(AppColors.intelligenceHex),
      icon: Icons.code_rounded,
      summary:
          'Break down a major technical discipline into concrete project milestones.',
      milestones: [
        'Complete core language fundamentals',
        'Build and ship first standalone project',
        'Publish a complete portfolio application',
      ],
    ),
    _GrandQuestBlueprint(
      title: 'Iron Vessel: Fitness Transformation',
      attributeLabel: 'Strength · Discipline',
      accentColor: Color(AppColors.strengthHex),
      icon: Icons.fitness_center_rounded,
      summary:
          'Long-horizon physical conditioning structured into measurable benchmarks.',
      milestones: [
        'Establish a 4-week training cadence',
        'Hit progressive endurance & strength targets',
        'Complete a landmark personal athletic event',
      ],
    ),
    _GrandQuestBlueprint(
      title: 'Resonant Craft: Master an Instrument',
      attributeLabel: 'Soul · Discipline',
      accentColor: Color(AppColors.soulHex),
      icon: Icons.music_note_rounded,
      summary:
          'Guided creative mastery combining consistent practice with performance milestones.',
      milestones: [
        'Master foundational scales & rhythm',
        'Perform first full composition from memory',
        'Record an original or advanced recital piece',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.rpgBackdropGradient,
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            const Text('[ GRAND QUESTS ]', style: AppTypography.systemTag),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Long-Term Campaigns',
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
                    'PHASE 2',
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
            const SizedBox(height: 14),

            // Status Banner explaining current foundation state
            SystemFrame(
              accentColor: AppColors.cyan,
              glowIntensity: 0.2,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.flag_rounded,
                        size: 18,
                        color: AppColors.cyan,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'QUEST SYSTEM INITIALIZING',
                        style: AppTypography.systemTag.copyWith(fontSize: 10.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Grand Quests will transform ambitious multi-month goals into structured milestone chains with bonus XP and cosmetic rewards.',
                    style: AppTypography.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'For this foundation build, use the Tasks tab to track daily Habits and Tasks. Below are architectural previews of how Grand Quests will be structured.',
                    style: AppTypography.bodySmall,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Text(
              'QUEST BLUEPRINT PREVIEWS',
              style: AppTypography.caption.copyWith(
                letterSpacing: 1.3,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),

            for (final quest in _blueprints) ...[
              _QuestBlueprintCard(blueprint: quest),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuestBlueprintCard extends StatelessWidget {
  const _QuestBlueprintCard({required this.blueprint});

  final _GrandQuestBlueprint blueprint;

  @override
  Widget build(BuildContext context) {
    final accent = blueprint.accentColor;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surfaceRpg.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accent.withValues(alpha: 0.4)),
                ),
                child: Icon(blueprint.icon, size: 20, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      blueprint.title,
                      style: AppTypography.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      blueprint.attributeLabel,
                      style: AppTypography.caption.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(blueprint.summary, style: AppTypography.bodySmall),
          const SizedBox(height: 12),
          for (var i = 0; i < blueprint.milestones.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.radio_button_unchecked_rounded,
                  size: 15,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Milestone ${i + 1}: ${blueprint.milestones[i]}',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            if (i < blueprint.milestones.length - 1) const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}
