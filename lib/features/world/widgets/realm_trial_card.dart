import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glow_progress_bar.dart';
import '../../../data/models/character_attribute.dart';
import '../../../data/models/realm_trial.dart';

/// Displays an interactive real-life challenge contract inside a charted World realm.
class RealmTrialCard extends StatelessWidget {
  const RealmTrialCard({
    super.key,
    required this.trial,
    required this.rewardAttribute,
    required this.isRegionCharted,
    required this.onAccept,
    required this.onClaim,
  });

  final RealmTrial trial;
  final CharacterAttribute rewardAttribute;
  final bool isRegionCharted;
  final VoidCallback onAccept;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final accent = trial.isReadyToClaim
        ? AppColors.warning
        : trial.isClaimed
            ? AppColors.success
            : rewardAttribute.color;

    final statusTag = switch (trial.status) {
      RealmTrialStatus.available => isRegionCharted ? 'AVAILABLE' : 'LOCKED',
      RealmTrialStatus.active => 'IN PROGRESS',
      RealmTrialStatus.completed => 'READY TO CLAIM',
      RealmTrialStatus.claimed => 'CONQUERED',
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceRpg.withValues(
          alpha: isRegionCharted ? 0.94 : 0.55,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: trial.isReadyToClaim
              ? AppColors.warning.withValues(alpha: 0.85)
              : trial.isActive
                  ? accent.withValues(alpha: 0.65)
                  : AppColors.borderSubtle,
          width: trial.isReadyToClaim ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  trial.title,
                  style: AppTypography.titleMedium.copyWith(
                    color: isRegionCharted
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusTag,
                  style: AppTypography.caption.copyWith(
                    fontSize: 9.5,
                    color: accent,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(trial.description, style: AppTypography.bodySmall),
          const SizedBox(height: 10),

          // Reward tags
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.electricBlue.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '+${trial.rewardXp} XP (${rewardAttribute.name})',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.iceBlue,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (trial.rewardBadgeId != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Honor Badge Reward',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),

          if (trial.isActive || trial.isReadyToClaim || trial.isClaimed) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  trial.progressLabel,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${(trial.progressRatio * 100).round()}%',
                  style: AppTypography.statValue.copyWith(
                    color: accent,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            GlowProgressBar(
              progress: trial.progressRatio,
              color: accent,
              height: 6,
            ),
          ],

          if (isRegionCharted && (trial.isAvailable || trial.isReadyToClaim)) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: trial.isReadyToClaim
                  ? ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.warning,
                        foregroundColor: AppColors.abyss,
                      ),
                      onPressed: onClaim,
                      icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                      label: const Text('CLAIM TRIAL REWARD'),
                    )
                  : OutlinedButton.icon(
                      onPressed: onAccept,
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('ACCEPT REALM TRIAL'),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
