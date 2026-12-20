import 'package:flutter/material.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glow_progress_bar.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../data/models/system_trial.dart';
import '../../../state/app_scope.dart';

/// Voluntary System Trials board displaying the currently active Trial (if any),
/// the 3 weekly System-offered Trials, and recent Trial outcomes.
class SystemTrialsBoard extends StatefulWidget {
  const SystemTrialsBoard({super.key});

  @override
  State<SystemTrialsBoard> createState() => _SystemTrialsBoardState();
}

class _SystemTrialsBoardState extends State<SystemTrialsBoard> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final board = controller.trialBoard;
    final activeTrial = board.activeTrial;
    final offers = board.offers;
    final auraColor = controller.activeAuraColor;
    final now = DateTime.now();

    return ListView(
      key: const ValueKey('system_trials_list'),
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
      children: [
        if (activeTrial != null) ...[
          _ActiveTrialCard(
            trial: activeTrial,
            now: now,
            onForfeit: () => _confirmForfeit(context, activeTrial),
          ),
          const SizedBox(height: 14),
        ],

        // Voluntary Trials header banner
        SystemFrame(
          accentColor: activeTrial != null ? AppColors.warning : auraColor,
          glowIntensity: 0.16,
          showCornerAccents: false,
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    size: 16,
                    color: activeTrial != null ? AppColors.warning : auraColor,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '[ VOLUNTARY CHALLENGES ]',
                      style: AppTypography.systemTag.copyWith(
                        fontSize: 10,
                        color:
                            activeTrial != null ? AppColors.warning : auraColor,
                      ),
                    ),
                  ),
                  if (board.trialsCleared > 0 || board.trialsFailed > 0)
                    Text(
                      '${board.trialsCleared}W · ${board.trialsFailed}L',
                      style: AppTypography.caption.copyWith(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                'Choose one optional challenge at a time. Completed slots refresh immediately; failing or forfeiting incurs XP loss, Attribute Fatigue, and Fractured Aura.',
                style: AppTypography.bodySmall,
              ),
              if (activeTrial == null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        board.canRerollAt(now)
                            ? 'Not feeling this lineup? Reroll once every 3 days.'
                            : 'Next board reroll ready in ${board.rerollCooldownLabel(now)}.',
                        style: AppTypography.caption.copyWith(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      key: const ValueKey('reroll_challenges_button'),
                      borderRadius: BorderRadius.circular(8),
                      onTap: board.canRerollAt(now)
                          ? () => controller.rerollChallengeOffers()
                          : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: board.canRerollAt(now)
                              ? AppColors.iceBlue.withValues(alpha: 0.16)
                              : AppColors.abyss.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: board.canRerollAt(now)
                                ? AppColors.iceBlue.withValues(alpha: 0.65)
                                : AppColors.borderSubtle,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              board.canRerollAt(now)
                                  ? Icons.refresh_rounded
                                  : Icons.schedule_rounded,
                              size: 13,
                              color: board.canRerollAt(now)
                                  ? AppColors.iceBlue
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              board.canRerollAt(now)
                                  ? 'REROLL'
                                  : board.rerollCooldownLabel(now).toUpperCase(),
                              style: AppTypography.caption.copyWith(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                                color: board.canRerollAt(now)
                                    ? AppColors.iceBlue
                                    : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 3 Weekly System-Offered Trials
        for (final offer in offers) ...[
          _TrialOfferCard(
            trial: offer,
            hasAnotherActiveTrial:
                activeTrial != null && activeTrial.id != offer.id,
            onAccept: () => _confirmAccept(context, offer),
          ),
          const SizedBox(height: 10),
        ],

        // Recent Trial History
        if (board.history.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'RECENT CHALLENGE RECORD',
            style: AppTypography.systemTag.copyWith(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          for (final entry in board.history.take(5)) ...[
            _TrialHistoryRow(trial: entry),
            const SizedBox(height: 7),
          ],
        ],
      ],
    );
  }

  Future<void> _confirmAccept(BuildContext context, SystemTrial offer) async {
    final controller = AppScope.read(context);
    final attr = controller.attributeById(offer.attributeId);
    final liveDescription =
        offer.objectiveType == TrialObjectiveType.levelGain
            ? 'Increase ${attr.name} from Lv. ${attr.level} to Lv. ${attr.level + offer.targetValue} within ${offer.durationDays} days.'
            : offer.description;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceRpgElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: attr.color.withValues(alpha: 0.6)),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '[ CHALLENGE CONTRACT ]',
                style: AppTypography.systemTag.copyWith(
                  fontSize: 10,
                  color: attr.color,
                ),
              ),
              const SizedBox(height: 4),
              Text(offer.title, style: AppTypography.titleLarge),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(liveDescription, style: AppTypography.bodyMedium),
              const SizedBox(height: 12),
              _ContractDetailRow(
                icon: Icons.timer_outlined,
                color: AppColors.iceBlue,
                label: 'Time Limit',
                value: '${offer.durationDays} Days',
              ),
              const SizedBox(height: 7),
              _ContractDetailRow(
                icon: Icons.workspace_premium_rounded,
                color: AppColors.success,
                label: 'Victory Reward',
                value: '+${offer.rewardXp} Bonus XP (${attr.name} & Character)',
              ),
              const SizedBox(height: 7),
              _ContractDetailRow(
                icon: Icons.warning_amber_rounded,
                color: AppColors.penalty,
                label: 'Failure / Forfeit',
                value: offer.penaltySummary,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('DECLINE'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: attr.color,
                foregroundColor: AppColors.abyss,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('ACCEPT CHALLENGE'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await controller.acceptTrial(offer.id);
      if (mounted && _scrollController.hasClients) {
        await _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  Future<void> _confirmForfeit(BuildContext context, SystemTrial trial) async {
    final controller = AppScope.read(context);
    final attr = controller.attributeById(trial.attributeId);
    final preview = controller.previewTrialPenalty(trial);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceRpgElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppColors.penalty.withValues(alpha: 0.75)),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '[ FORFEIT CHALLENGE ]',
                style: AppTypography.systemTag.copyWith(
                  fontSize: 10,
                  color: AppColors.penalty,
                ),
              ),
              const SizedBox(height: 4),
              Text(trial.title, style: AppTypography.titleLarge),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Abandoning an active challenge immediately triggers the contracted System penalty:',
                style: AppTypography.bodySmall,
              ),
              const SizedBox(height: 12),
              _ContractDetailRow(
                icon: Icons.trending_down_rounded,
                color: AppColors.penalty,
                label: 'XP Deduction',
                value: preview.didAttributeDeLevel
                    ? '-${preview.xpDeducted} XP (${attr.name} Lv.${preview.attributePreviousLevel} → Lv.${preview.attributeNewLevel})'
                    : '-${preview.xpDeducted} XP (${attr.name} & Character)',
              ),
              const SizedBox(height: 7),
              _ContractDetailRow(
                icon: Icons.bolt_rounded,
                color: AppColors.penalty,
                label: 'Attribute Fatigue',
                value: '${attr.name} -50% XP until next completion',
              ),
              const SizedBox(height: 7),
              const _ContractDetailRow(
                icon: Icons.crisis_alert_rounded,
                color: AppColors.penalty,
                label: 'Fractured Aura',
                value: 'Active until your next objective completion',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('KEEP FIGHTING'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.penalty,
                foregroundColor: AppColors.textPrimary,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('CONFIRM FORFEIT'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await controller.forfeitActiveTrial();
    }
  }
}

class _ActiveTrialCard extends StatelessWidget {
  const _ActiveTrialCard({
    required this.trial,
    required this.now,
    required this.onForfeit,
  });

  final SystemTrial trial;
  final DateTime now;
  final VoidCallback onForfeit;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final attr = controller.attributeById(trial.attributeId);
    final progress = controller.trialProgressFor(trial);
    final ratio = controller.trialProgressRatio(trial);
    final remaining = trial.remainingLabel(now);
    final isUrgent = trial.expiresAt != null &&
        trial.expiresAt!.difference(now) <= const Duration(hours: 24);

    final progressUnit = switch (trial.objectiveType) {
      TrialObjectiveType.levelGain => 'LVL',
      TrialObjectiveType.attributeXp => 'XP',
      TrialObjectiveType.attributeCompletions => 'DONE',
    };

    return SystemFrame(
      key: const ValueKey('active_trial_card'),
      accentColor: isUrgent ? AppColors.penalty : attr.color,
      glowIntensity: 0.28,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                AttributeIcons.resolve(attr.iconKey),
                size: 17,
                color: attr.color,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '[ ACTIVE CHALLENGE ]',
                  style: AppTypography.systemTag.copyWith(
                    fontSize: 10,
                    color: attr.color,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isUrgent ? AppColors.penalty : AppColors.warning)
                      .withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: (isUrgent ? AppColors.penalty : AppColors.warning)
                        .withValues(alpha: 0.65),
                  ),
                ),
                child: Text(
                  remaining.toUpperCase(),
                  style: AppTypography.caption.copyWith(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: isUrgent ? AppColors.penalty : AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(trial.title, style: AppTypography.titleLarge),
          const SizedBox(height: 3),
          Text(trial.description, style: AppTypography.bodySmall),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: Text(
                  trial.objectiveRequirementText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: attr.color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$progress / ${trial.targetValue} $progressUnit',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          GlowProgressBar(
            progress: ratio,
            color: attr.color,
            height: 6,
            showGlow: true,
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _StakeChip(
                  label: 'REWARD',
                  value: '+${trial.rewardXp} XP',
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StakeChip(
                  label: 'FAIL PENALTY',
                  value: '-${trial.penaltyXp} XP + Debuffs',
                  color: AppColors.penalty,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('forfeit_active_trial_button'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.penalty,
                side: BorderSide(
                  color: AppColors.penalty.withValues(alpha: 0.65),
                ),
                padding: const EdgeInsets.symmetric(vertical: 9),
              ),
              onPressed: onForfeit,
              icon: const Icon(Icons.flag_outlined, size: 16),
              label: const Text('FORFEIT CHALLENGE'),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrialOfferCard extends StatelessWidget {
  const _TrialOfferCard({
    required this.trial,
    required this.hasAnotherActiveTrial,
    required this.onAccept,
  });

  final SystemTrial trial;
  final bool hasAnotherActiveTrial;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final attr = controller.attributeById(trial.attributeId);
    final accent = trial.isCompleted
        ? AppColors.success
        : (trial.isFailed || trial.isForfeited)
            ? AppColors.penalty
            : attr.color;

    final liveDescription =
        trial.isOffered && trial.objectiveType == TrialObjectiveType.levelGain
            ? 'Increase ${attr.name} from Lv. ${attr.level} to Lv. ${attr.level + trial.targetValue} within ${trial.durationDays} days.'
            : trial.description;

    return Container(
      key: ValueKey('trial_offer_${trial.id}'),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surfaceRpg.withValues(
          alpha: trial.isOffered || trial.isActive ? 0.94 : 0.6,
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: trial.isActive
              ? accent.withValues(alpha: 0.85)
              : trial.isOffered
                  ? accent.withValues(alpha: 0.42)
                  : AppColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accent.withValues(alpha: 0.5)),
                ),
                child: Icon(
                  AttributeIcons.resolve(attr.iconKey),
                  size: 19,
                  color: accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trial.title,
                      style: AppTypography.titleSmall.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 5,
                      runSpacing: 3,
                      children: [
                        _TinyBadge(
                          label: attr.name.toUpperCase(),
                          color: accent,
                        ),
                        if (trial.isGrowthEdge)
                          const _TinyBadge(
                            label: 'GROWTH EDGE',
                            color: AppColors.success,
                          ),
                        _TinyBadge(
                          label: trial.typeBadgeLabel,
                          color: AppColors.iceBlue,
                        ),
                        _TinyBadge(
                          label: '${trial.durationDays} DAYS',
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(liveDescription, style: AppTypography.bodySmall),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reward: +${trial.rewardXp} XP',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Penalty: ${trial.penaltySummary}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.penalty,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (trial.isOffered)
                ElevatedButton(
                  key: ValueKey('accept_trial_${trial.id}'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    backgroundColor: hasAnotherActiveTrial
                        ? AppColors.surfaceClean
                        : accent.withValues(alpha: 0.22),
                    side: BorderSide(
                      color: hasAnotherActiveTrial
                          ? AppColors.borderSubtle
                          : accent.withValues(alpha: 0.75),
                    ),
                  ),
                  onPressed: hasAnotherActiveTrial ? null : onAccept,
                  child: Text(hasAnotherActiveTrial ? 'BUSY' : 'ACCEPT'),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: accent.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    switch (trial.status) {
                      TrialStatus.active => 'ACTIVE',
                      TrialStatus.completed => 'CLEARED',
                      TrialStatus.failed => 'FAILED',
                      TrialStatus.forfeited => 'FORFEITED',
                      TrialStatus.offered => 'OPEN',
                    },
                    style: AppTypography.caption.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 9.5,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrialHistoryRow extends StatelessWidget {
  const _TrialHistoryRow({required this.trial});

  final SystemTrial trial;

  @override
  Widget build(BuildContext context) {
    final isWin = trial.isCompleted;
    final accent = isWin ? AppColors.success : AppColors.penalty;
    final badge = switch (trial.status) {
      TrialStatus.completed => 'CLEARED',
      TrialStatus.forfeited => 'FORFEITED',
      _ => 'FAILED',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.abyss.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.32)),
      ),
      child: Row(
        children: [
          Icon(
            isWin ? Icons.verified_rounded : Icons.cancel_outlined,
            size: 16,
            color: accent,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trial.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall.copyWith(fontSize: 12.2),
                ),
                Text(
                  isWin
                      ? '+${trial.rewardXp} Bonus XP · ${trial.attributeNameSnapshot}'
                      : '-${trial.penaltyXp} XP · ${trial.attributeNameSnapshot}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          _TinyBadge(label: badge, color: accent),
        ],
      ),
    );
  }
}

class _StakeChip extends StatelessWidget {
  const _StakeChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContractDetailRow extends StatelessWidget {
  const _ContractDetailRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: AppTypography.bodySmall,
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: const TextStyle(color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TinyBadge extends StatelessWidget {
  const _TinyBadge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          fontSize: 8.2,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: color,
        ),
      ),
    );
  }
}
