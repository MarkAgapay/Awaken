import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/attribute_badge.dart';
import '../../../core/widgets/glow_progress_bar.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../data/models/character_attribute.dart';
import '../../../data/models/grand_quest.dart';

/// Interactive Grand Quest card displaying long-term milestone progression
/// and one-tap milestone completion.
class GrandQuestCard extends StatelessWidget {
  const GrandQuestCard({
    super.key,
    required this.quest,
    required this.attribute,
    required this.onCompleteMilestone,
    required this.onEdit,
    required this.onDelete,
  });

  final GrandQuest quest;
  final CharacterAttribute attribute;
  final ValueChanged<String> onCompleteMilestone;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final accent = quest.isCompleted ? AppColors.warning : attribute.color;

    return SystemFrame(
      accentColor: accent,
      glowIntensity: quest.isCompleted ? 0.28 : 0.2,
      showCornerAccents: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          quest.isCompleted
                              ? '[ GRAND QUEST CLEARED ]'
                              : '[ GRAND QUEST ]',
                          style: AppTypography.systemTag.copyWith(
                            fontSize: 10,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      quest.title,
                      style: AppTypography.titleLarge.copyWith(fontSize: 18),
                    ),
                    if (quest.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(quest.description, style: AppTypography.bodySmall),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  size: 19,
                  color: AppColors.textMuted,
                ),
                color: AppColors.surfaceCleanElevated,
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  if (!quest.isCompleted)
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 17),
                          SizedBox(width: 10),
                          Text('Edit Quest'),
                        ],
                      ),
                    ),
                  const PopupMenuItem(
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
                          'Delete',
                          style: TextStyle(color: AppColors.danger),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Attribute + Bonus XP pills
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              AttributeBadge(
                name: attribute.name,
                iconKey: attribute.iconKey,
                color: attribute.color,
                compact: true,
              ),
              if (quest.bonusXp > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4),
                      width: 0.9,
                    ),
                  ),
                  child: Text(
                    '+${quest.bonusXp} Completion Bonus XP',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),

          // Milestone progress bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'MILESTONES (${quest.completedMilestoneCount} / ${quest.milestones.length})',
                style: AppTypography.caption.copyWith(
                  letterSpacing: 1.1,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${(quest.progressRatio * 100).round()}%',
                style: AppTypography.statValue.copyWith(
                  color: accent,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          GlowProgressBar(
            progress: quest.progressRatio,
            color: accent,
            height: 7,
          ),

          const SizedBox(height: 14),

          // Ordered milestone checklist
          for (var i = 0; i < quest.milestones.length; i++) ...[
            _MilestoneRow(
              index: i + 1,
              milestone: quest.milestones[i],
              accentColor: accent,
              questCompleted: quest.isCompleted,
              onComplete: () => onCompleteMilestone(quest.milestones[i].id),
            ),
            if (i < quest.milestones.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({
    required this.index,
    required this.milestone,
    required this.accentColor,
    required this.questCompleted,
    required this.onComplete,
  });

  final int index;
  final QuestMilestone milestone;
  final Color accentColor;
  final bool questCompleted;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final done = milestone.isCompleted;

    return InkWell(
      onTap: (done || questCompleted) ? null : onComplete,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(
          color: done
              ? accentColor.withValues(alpha: 0.08)
              : AppColors.abyss.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: done
                ? accentColor.withValues(alpha: 0.35)
                : AppColors.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            Icon(
              done
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: done ? AppColors.success : accentColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$index. ${milestone.title}',
                style: AppTypography.bodySmall.copyWith(
                  color: done ? AppColors.textMuted : AppColors.textPrimary,
                  decoration: done ? TextDecoration.lineThrough : null,
                  fontWeight: done ? FontWeight.w400 : FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: done
                    ? AppColors.success.withValues(alpha: 0.14)
                    : AppColors.electricBlue.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                done ? 'DONE' : '+${milestone.xpReward} XP',
                style: AppTypography.caption.copyWith(
                  fontSize: 10.5,
                  color: done ? AppColors.success : AppColors.iceBlue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
