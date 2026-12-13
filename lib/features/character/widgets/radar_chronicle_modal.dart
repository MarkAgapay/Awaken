import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/chronicle_entry.dart';
import '../../../state/app_scope.dart';
import 'attribute_radar_card.dart';
import 'system_chronicle_sheet.dart';

enum _ChronicleFilter {
  all,
  xp,
  levels,
  penalties,
}

/// Clean translucent Status Radar & Chronicle modal opened by tapping the
/// central anatomical character model.
///
/// Main tab keeps the 5-Attribute Radar Chart compact at the top and
/// encapsulates the System Chronicle inside a dedicated fixed-max-height
/// container with internal scrolling and category filter chips.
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
  _ChronicleFilter _filter = _ChronicleFilter.all;
  final ScrollController _chronicleScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
  }

  @override
  void dispose() {
    _chronicleScrollController.dispose();
    super.dispose();
  }

  List<ChronicleEntry> _applyFilter(List<ChronicleEntry> entries) {
    return switch (_filter) {
      _ChronicleFilter.all => entries,
      _ChronicleFilter.xp => entries
          .where((e) => e.type == ChronicleEventType.taskCompleted)
          .toList(),
      _ChronicleFilter.levels => entries
          .where(
            (e) =>
                e.type == ChronicleEventType.levelUp ||
                e.type == ChronicleEventType.levelDown ||
                e.type == ChronicleEventType.achievementUnlocked,
          )
          .toList(),
      _ChronicleFilter.penalties => entries
          .where(
            (e) =>
                e.type == ChronicleEventType.penaltyLogged ||
                e.type == ChronicleEventType.levelDown,
          )
          .toList(),
    };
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
    final allChronicle = controller.chronicleEntries;
    final filteredChronicle = _applyFilter(allChronicle);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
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
                color: AppColors.backgroundElevated.withValues(alpha: 0.92),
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
                    padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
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

                  if (_tabIndex == 0)
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Compact 5-Attribute Radar Chart
                            AttributeRadarCard(
                              attributes: attributes,
                              progression: progression,
                              auraColor: auraColor,
                              chartHeight: 178,
                            ),

                            const SizedBox(height: 12),

                            // System Chronicle Header + Filter Chips
                            Row(
                              children: [
                                Icon(
                                  Icons.history_rounded,
                                  size: 14,
                                  color: auraColor,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'SYSTEM CHRONICLE',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.systemTag.copyWith(
                                      fontSize: 10.2,
                                      color: auraColor,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${filteredChronicle.length} LOGS',
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 9.2,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),

                            SizedBox(
                              height: 28,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  _ChronicleFilterPill(
                                    label: 'All',
                                    color: auraColor,
                                    selected: _filter == _ChronicleFilter.all,
                                    onTap: () => setState(
                                      () => _filter = _ChronicleFilter.all,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _ChronicleFilterPill(
                                    label: 'XP',
                                    color: AppColors.cyan,
                                    selected: _filter == _ChronicleFilter.xp,
                                    onTap: () => setState(
                                      () => _filter = _ChronicleFilter.xp,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _ChronicleFilterPill(
                                    label: 'Levels',
                                    color: AppColors.warning,
                                    selected:
                                        _filter == _ChronicleFilter.levels,
                                    onTap: () => setState(
                                      () => _filter = _ChronicleFilter.levels,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _ChronicleFilterPill(
                                    label: 'Penalties',
                                    color: AppColors.penalty,
                                    selected:
                                        _filter == _ChronicleFilter.penalties,
                                    onTap: () => setState(
                                      () =>
                                          _filter = _ChronicleFilter.penalties,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 8),

                            // Dedicated Fixed-Max-Height Internally Scrollable Chronicle Container
                            Container(
                              key: const ValueKey('system_chronicle_scrollbox'),
                              constraints: const BoxConstraints(
                                minHeight: 96,
                                maxHeight: 220,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.abyss.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: auraColor.withValues(alpha: 0.28),
                                ),
                              ),
                              child: filteredChronicle.isEmpty
                                  ? Center(
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Text(
                                          allChronicle.isEmpty
                                              ? 'No events logged yet. Complete objectives or log penalties to populate your Chronicle.'
                                              : 'No matching entries in this filter.',
                                          textAlign: TextAlign.center,
                                          style: AppTypography.bodySmall,
                                        ),
                                      ),
                                    )
                                  : Scrollbar(
                                      controller: _chronicleScrollController,
                                      thumbVisibility:
                                          filteredChronicle.length > 3,
                                      child: ListView.separated(
                                        controller: _chronicleScrollController,
                                        shrinkWrap: true,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 6,
                                        ),
                                        itemCount: filteredChronicle.length,
                                        separatorBuilder: (_, _) =>
                                            const Divider(height: 1),
                                        itemBuilder: (context, index) {
                                          final entry =
                                              filteredChronicle[index];
                                          return _ChronicleEventRow(
                                            entry: entry,
                                            timestampLabel: _formatTimestamp(
                                              entry.timestamp,
                                            ),
                                            attributeColor: entry.attributeId !=
                                                    null
                                                ? controller
                                                    .attributeById(
                                                      entry.attributeId!,
                                                    )
                                                    .color
                                                : auraColor,
                                          );
                                        },
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    const Flexible(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(16, 14, 16, 18),
                        child: SystemChronicleContent(),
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

class _ChronicleFilterPill extends StatelessWidget {
  const _ChronicleFilterPill({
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
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.78) : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            fontSize: 10,
            color: selected ? color : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
          AppColors.penalty,
        ),
      ChronicleEventType.achievementUnlocked => (
          Icons.emoji_events_rounded,
          AppColors.warning,
        ),
      ChronicleEventType.penaltyLogged => (
          Icons.warning_amber_rounded,
          AppColors.penalty,
        ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: tint.withValues(alpha: 0.4)),
            ),
            child: Icon(icon, size: 14, color: tint),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall.copyWith(
                    fontSize: 12.2,
                    color: entry.type == ChronicleEventType.levelDown ||
                            entry.type == ChronicleEventType.penaltyLogged
                        ? AppColors.penalty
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
                      fontSize: 10.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 1.5),
                Text(
                  timestampLabel,
                  style: AppTypography.caption.copyWith(
                    fontSize: 9.2,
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
                fontSize: 10.8,
                color: entry.xpDelta > 0 ? AppColors.cyan : AppColors.penalty,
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
