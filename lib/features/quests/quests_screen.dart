import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/grand_quest.dart';
import '../../../state/app_scope.dart';
import 'widgets/daily_directive_board.dart';
import 'widgets/grand_quest_card.dart';
import 'widgets/grand_quest_form_sheet.dart';

/// Fully functional Grand Quests screen for managing long-term real-life goals
/// divided into milestones with XP rewards and completion bonuses.
class QuestsScreen extends StatefulWidget {
  const QuestsScreen({super.key});

  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
  int _selectedTab = 0;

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

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final activeQuests = controller.activeGrandQuests;
    final completedQuests = controller.completedGrandQuests;
    final claimableDaily = controller.claimableDailyDirectiveCount;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openQuestForm(context),
        backgroundColor: AppColors.electricBlue,
        foregroundColor: AppColors.textPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New Quest',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.4),
        ),
      ),
      body: Container(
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
                    const Text('[ GRAND QUESTS ]',
                        style: AppTypography.systemTag),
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
                              color: AppColors.cyan,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Segmented tab bar
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.abyss.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          _QuestTabButton(
                            label: claimableDaily > 0
                                ? 'Daily ($claimableDaily)'
                                : 'Daily',
                            highlighted: claimableDaily > 0,
                            selected: _selectedTab == 0,
                            onTap: () => setState(() => _selectedTab = 0),
                          ),
                          _QuestTabButton(
                            label: 'Active (${activeQuests.length})',
                            selected: _selectedTab == 1,
                            onTap: () => setState(() => _selectedTab = 1),
                          ),
                          _QuestTabButton(
                            label: 'Cleared',
                            selected: _selectedTab == 2,
                            onTap: () => setState(() => _selectedTab = 2),
                          ),
                          _QuestTabButton(
                            label: 'Blueprints',
                            selected: _selectedTab == 3,
                            onTap: () => setState(() => _selectedTab = 3),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: switch (_selectedTab) {
                  0 => const DailyDirectiveBoard(),
                  1 => _buildQuestList(context, activeQuests, isCompleted: false),
                  2 =>
                    _buildQuestList(context, completedQuests, isCompleted: true),
                  _ => _buildBlueprints(context),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestList(
    BuildContext context,
    List<GrandQuest> quests, {
    required bool isCompleted,
  }) {
    final controller = AppScope.of(context);

    if (quests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.surfaceRpg,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4)),
                ),
                child: Icon(
                  isCompleted ? Icons.emoji_events_outlined : Icons.flag_rounded,
                  size: 28,
                  color: AppColors.cyan,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isCompleted
                    ? 'No cleared Grand Quests yet'
                    : 'No active Grand Quests',
                textAlign: TextAlign.center,
                style: AppTypography.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                isCompleted
                    ? 'Complete every milestone in a Grand Quest to claim its completion bonus XP.'
                    : 'Break a major real-life goal into milestones—or adopt a starter blueprint to begin immediately.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall,
              ),
              if (!isCompleted) ...[
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _openQuestForm(context),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Create Quest'),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(() => _selectedTab = 3),
                      child: const Text('Browse Blueprints'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: quests.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final quest = quests[index];
        return GrandQuestCard(
          quest: quest,
          attribute: controller.attributeById(quest.attributeId),
          onCompleteMilestone: (milestoneId) {
            controller.completeQuestMilestone(
              questId: quest.id,
              milestoneId: milestoneId,
            );
          },
          onEdit: () => _openQuestForm(context, existing: quest),
          onDelete: () => _confirmDelete(context, quest),
        );
      },
    );
  }

  Widget _buildBlueprints(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: _starterBlueprints.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final blueprint = _starterBlueprints[index];
        final totalXp = blueprint.milestones
                .fold<int>(0, (sum, m) => sum + m.xpReward) +
            blueprint.bonusXp;

        return Container(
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
                  onPressed: () => _openQuestForm(context, preset: blueprint),
                  icon: const Icon(Icons.auto_fix_high_rounded, size: 17),
                  label: const Text('ADOPT & CUSTOMIZE'),
                ),
              ),
            ],
          ),
        );
      },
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
    );
  }

  Future<void> _confirmDelete(BuildContext context, GrandQuest quest) async {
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

class _QuestTabButton extends StatelessWidget {
  const _QuestTabButton({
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
