import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/character_attribute.dart';
import '../../../data/models/grand_quest.dart';

/// Dynamic 2D dark-fantasy map canvas that visualizes an active [GrandQuest]'s
/// milestones as interactive waypoints along a winding expedition path, ending
/// at a Summit Landmark representing the quest's completion bonus.
class GrandQuestMap extends StatelessWidget {
  const GrandQuestMap({
    super.key,
    required this.quest,
    required this.attribute,
    required this.selectedNodeIndex,
    required this.onSelectNode,
  });

  final GrandQuest quest;
  final CharacterAttribute attribute;

  /// Index `0..milestones.length - 1` represents a milestone;
  /// `milestones.length` represents the final Summit Landmark node.
  final int selectedNodeIndex;
  final ValueChanged<int> onSelectNode;

  /// Generates clean, well-spaced serpentine coordinates from bottom-left
  /// toward top-right so 1 to 10+ milestones always fit cleanly inside the map.
  static List<Offset> computeNodePositions(int totalNodes) {
    if (totalNodes <= 1) return const [Offset(0.5, 0.5)];
    if (totalNodes == 2) {
      return const [Offset(0.28, 0.70), Offset(0.72, 0.28)];
    }
    if (totalNodes == 3) {
      return const [
        Offset(0.24, 0.74),
        Offset(0.64, 0.50),
        Offset(0.38, 0.22),
      ];
    }
    if (totalNodes == 4) {
      return const [
        Offset(0.22, 0.76),
        Offset(0.68, 0.60),
        Offset(0.30, 0.40),
        Offset(0.74, 0.22),
      ];
    }

    return List.generate(totalNodes, (i) {
      final t = i / (totalNodes - 1);
      final y = 0.78 - (t * 0.56);
      // Serpentine horizontal weave between 0.22 and 0.78
      final wave = math.sin(t * math.pi * 2.2 - math.pi / 2);
      final x = (0.50 + wave * 0.28).clamp(0.20, 0.80);
      return Offset(x, y);
    });
  }

  @override
  Widget build(BuildContext context) {
    final milestones = quest.milestones;
    final totalNodes = milestones.length + 1; // milestones + Summit Bonus node
    final positions = computeNodePositions(totalNodes);
    final nextActiveIndex = milestones.indexWhere((m) => !m.isCompleted);
    final accent = quest.isCompleted ? AppColors.warning : attribute.color;

    return AspectRatio(
      aspectRatio: 1.06,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: accent.withValues(alpha: 0.42),
            width: 1.15,
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.16),
              blurRadius: 22,
              spreadRadius: -4,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final height = constraints.maxHeight;

              return Stack(
                children: [
                  // Illustrated dark-fantasy backdrop
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/world_realm_map.jpg',
                      fit: BoxFit.cover,
                    ),
                  ),

                  // Atmospheric dark vignette
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, 0),
                          radius: 0.95,
                          colors: [
                            AppColors.abyss.withValues(alpha: 0.25),
                            AppColors.abyss.withValues(alpha: 0.62),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Dynamic serpentine quest trail connecting milestones
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _QuestTrailPainter(
                        positions: positions,
                        completedCount: quest.completedMilestoneCount,
                        questCompleted: quest.isCompleted,
                        accentColor: accent,
                      ),
                    ),
                  ),

                  // Top-left campaign progress pill
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.abyss.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        '${quest.completedMilestoneCount}/${milestones.length} WAYPOINTS · ${(quest.progressRatio * 100).round()}%',
                        style: AppTypography.caption.copyWith(
                          fontSize: 9.5,
                          letterSpacing: 0.9,
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),

                  // Interactive Milestone & Summit Nodes
                  for (var i = 0; i < totalNodes; i++)
                    Builder(
                      builder: (_) {
                        final pos = positions[i];
                        final isSummit = i == milestones.length;
                        final isDone = isSummit
                            ? quest.isCompleted
                            : milestones[i].isCompleted;
                        final isCurrent = !isSummit && i == nextActiveIndex;
                        final isSelected = i == selectedNodeIndex;
                        final shortLabel = isSummit
                            ? 'Summit (+${quest.bonusXp})'
                            : 'M${i + 1}';

                        return Positioned(
                          left: (pos.dx * width) - 26,
                          top: (pos.dy * height) - 24,
                          child: _WaypointPin(
                            index: i,
                            label: shortLabel,
                            isSummit: isSummit,
                            isDone: isDone,
                            isCurrent: isCurrent,
                            isSelected: isSelected,
                            accentColor: accent,
                            onTap: () => onSelectNode(i),
                          ),
                        );
                      },
                    ),

                  // Bottom legend strip
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.abyss.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: AppColors.borderSubtle.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'TAP ANY WAYPOINT TO INSPECT OR COMPLETE',
                            style: AppTypography.caption.copyWith(
                              fontSize: 9.2,
                              letterSpacing: 0.8,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            attribute.name.toUpperCase(),
                            style: AppTypography.caption.copyWith(
                              fontSize: 9.2,
                              letterSpacing: 0.9,
                              color: attribute.color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WaypointPin extends StatelessWidget {
  const _WaypointPin({
    required this.index,
    required this.label,
    required this.isSummit,
    required this.isDone,
    required this.isCurrent,
    required this.isSelected,
    required this.accentColor,
    required this.onTap,
  });

  final int index;
  final String label;
  final bool isSummit;
  final bool isDone;
  final bool isCurrent;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final nodeColor = isDone
        ? AppColors.success
        : (isSummit
            ? AppColors.warning
            : (isCurrent ? accentColor : AppColors.textMuted));

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: isSelected ? 46 : (isCurrent || isSummit ? 42 : 36),
            height: isSelected ? 46 : (isCurrent || isSummit ? 42 : 36),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceRpg.withValues(alpha: 0.94),
              border: Border.all(
                color: isSelected
                    ? AppColors.cyan
                    : nodeColor.withValues(
                        alpha: isDone || isCurrent || isSummit ? 0.9 : 0.45,
                      ),
                width: isSelected ? 2.2 : (isCurrent ? 1.8 : 1.3),
              ),
              boxShadow: [
                if (isSelected || isCurrent || isDone)
                  BoxShadow(
                    color: (isSelected ? AppColors.cyan : nodeColor)
                        .withValues(alpha: isSelected ? 0.6 : 0.35),
                    blurRadius: isSelected ? 18 : 12,
                  ),
              ],
            ),
            child: Center(
              child: isDone
                  ? const Icon(
                      Icons.check_rounded,
                      size: 20,
                      color: AppColors.success,
                    )
                  : isSummit
                      ? Icon(
                          Icons.emoji_events_rounded,
                          size: 20,
                          color: nodeColor,
                        )
                      : Text(
                          '${index + 1}',
                          style: AppTypography.statValue.copyWith(
                            fontSize: 13,
                            color: isCurrent
                                ? accentColor
                                : AppColors.textSecondary,
                          ),
                        ),
            ),
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
            decoration: BoxDecoration(
              color: AppColors.abyss.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: isSelected
                    ? AppColors.cyan.withValues(alpha: 0.7)
                    : AppColors.borderSubtle,
                width: 0.7,
              ),
            ),
            child: Text(
              label,
              style: AppTypography.caption.copyWith(
                fontSize: 9.2,
                color: isSelected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestTrailPainter extends CustomPainter {
  const _QuestTrailPainter({
    required this.positions,
    required this.completedCount,
    required this.questCompleted,
    required this.accentColor,
  });

  final List<Offset> positions;
  final int completedCount;
  final bool questCompleted;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < positions.length - 1; i++) {
      final p1 = Offset(
        positions[i].dx * size.width,
        positions[i].dy * size.height,
      );
      final p2 = Offset(
        positions[i + 1].dx * size.width,
        positions[i + 1].dy * size.height,
      );

      final segmentLit = questCompleted || i < completedCount;
      final color = segmentLit ? accentColor : AppColors.textMuted;

      final control = Offset(
        (p1.dx + p2.dx) / 2,
        ((p1.dy + p2.dy) / 2) - 14,
      );
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..quadraticBezierTo(control.dx, control.dy, p2.dx, p2.dy);

      if (segmentLit) {
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withValues(alpha: 0.3)
            ..strokeWidth = 6.5
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round,
        );
      }

      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: segmentLit ? 0.88 : 0.38)
          ..strokeWidth = segmentLit ? 2.4 : 1.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _QuestTrailPainter oldDelegate) {
    return oldDelegate.completedCount != completedCount ||
        oldDelegate.questCompleted != questCompleted ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.positions.length != positions.length;
  }
}
