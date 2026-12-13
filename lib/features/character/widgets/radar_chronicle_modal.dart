import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/chronicle_entry.dart';
import '../../../state/app_scope.dart';
import 'attribute_radar_card.dart';
import 'system_chronicle_sheet.dart';

/// Clean translucent Status Radar & Chronicle modal opened by tapping the
/// central anatomical character model.
///
/// Main tab displays the 5-Attribute Radar Chart alongside the timestamped
/// System Chronicle activity log (level-ups, level-downs, unlocked titles /
/// achievements, completed tasks, and logged penalties).
class RadarChronicleModal extends StatefulWidget {
  const RadarChronicleModal({
    super.key,
    this.initialTab = 0,
  });

  final int initialTab;

  @override
  State<RadarChronicleModal> createState() => _RadarChronicleModalState();
}

class _RadarChronicleModalState extends State<RadarChronicleModal> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = dt.year == yesterday.year &&
        dt.month == yesterday.month &&
        dt.day == yesterday.day;

    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$h:$m $period';

    if (isToday) return 'Today · $timeStr';
    if (isYesterday) return 'Yesterday · $timeStr';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day} · $timeStr';
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final auraColor = controller.activeAuraColor;
    final attributes = controller.attributes;
    final progression = controller.progression;
    final chronicle = controller.chronicleEntries;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.84,
          maxWidth: 460,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.backgroundElevated.withValues(alpha: 0.90),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: auraColor.withValues(alpha: 0.55),
                  width: 1.15,
                ),
                boxShadow: [
                  BoxShadow(
                    color: auraColor.withValues(alpha: 0.18),
                    blurRadius: 24,
                    spreadRadius: -6,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header & Switcher
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: AppColors.abyss.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: Row(
                              children: [
                                _SwitchTab(
                                  label: 'Radar & Log',
                                  icon: Icons.radar_rounded,
                                  selected: _tabIndex == 0,
                                  accentColor: auraColor,
                                  onTap: () => setState(() => _tabIndex = 0),
                                ),
                                _SwitchTab(
                                  label: 'Analytics',
                                  icon: Icons.bar_chart_rounded,
                                  selected: _tabIndex == 1,
                                  accentColor: auraColor,
                                  onTap: () => setState(() => _tabIndex = 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1),

                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                      child: _tabIndex == 0
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 5-Attribute Radar Chart
                                AttributeRadarCard(
                                  attributes: attributes,
                                  progression: progression,
                                  auraColor: auraColor,
                                ),

                                const SizedBox(height: 16),

                                // System Chronicle / Activity Log Header
                                Row(
                                  children: [
                                    Icon(
                                      Icons.history_rounded,
                                      size: 15,
                                      color: auraColor,
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Text(
                                        'SYSTEM CHRONICLE',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.systemTag.copyWith(
                                          fontSize: 10.5,
                                          color: auraColor,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${chronicle.length} EVENTS',
                                      style: AppTypography.caption.copyWith(
                                        fontSize: 9.5,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),

                                if (chronicle.isEmpty)
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceRpg
                                          .withValues(alpha: 0.72),
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                    child: Text(
                                      'No events logged yet. Complete objectives, level up, or log penalties to populate your Chronicle.',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.bodySmall,
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceRpg
                                          .withValues(alpha: 0.85),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        for (var i = 0;
                                            i < chronicle.take(20).length;
                                            i++) ...[
                                          _ChronicleEventRow(
                                            entry: chronicle[i],
                                            timestampLabel: _formatTimestamp(
                                              chronicle[i].timestamp,
                                            ),
                                            attributeColor: chronicle[i]
                                                        .attributeId !=
                                                    null
                                                ? controller
                                                    .attributeById(
                                                      chronicle[i].attributeId!,
                                                    )
                                                    .color
                                                : auraColor,
                                          ),
                                          if (i <
                                              chronicle.take(20).length - 1)
                                            const Divider(height: 1),
                                        ],
                                      ],
                                    ),
                                  ),
                              ],
                            )
                          : const SystemChronicleContent(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChronicleEventRow extends StatelessWidget {
  const _ChronicleEventRow({
    required this.entry,
    required this.timestampLabel,
    required this.attributeColor,
  });

  final ChronicleEntry entry;
  final String timestampLabel;
  final Color attributeColor;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color tint) = switch (entry.type) {
      ChronicleEventType.taskCompleted => (
          Icons.check_circle_outline_rounded,
          attributeColor,
        ),
      ChronicleEventType.levelUp => (
          Icons.arrow_circle_up_rounded,
          AppColors.cyan,
        ),
      ChronicleEventType.levelDown => (
          Icons.arrow_circle_down_rounded,
          AppColors.danger,
        ),
      ChronicleEventType.achievementUnlocked => (
          Icons.emoji_events_rounded,
          AppColors.warning,
        ),
      ChronicleEventType.penaltyLogged => (
          Icons.warning_amber_rounded,
          AppColors.danger,
        ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: tint.withValues(alpha: 0.4)),
            ),
            child: Icon(icon, size: 15, color: tint),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall.copyWith(
                    fontSize: 12.5,
                    color: entry.type == ChronicleEventType.levelDown ||
                            entry.type == ChronicleEventType.penaltyLogged
                        ? AppColors.danger
                        : AppColors.textPrimary,
                  ),
                ),
                if (entry.detail.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    entry.detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  timestampLabel,
                  style: AppTypography.caption.copyWith(
                    fontSize: 9.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (entry.xpDelta != 0) ...[
            const SizedBox(width: 6),
            Text(
              entry.xpDelta > 0 ? '+${entry.xpDelta} XP' : '${entry.xpDelta} XP',
              style: AppTypography.statValue.copyWith(
                fontSize: 11,
                color: entry.xpDelta > 0 ? AppColors.cyan : AppColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SwitchTab extends StatelessWidget {
  const _SwitchTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? accentColor.withValues(alpha: 0.2)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? accentColor.withValues(alpha: 0.7)
                  : Colors.transparent,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: selected ? accentColor : AppColors.textMuted,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: selected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
