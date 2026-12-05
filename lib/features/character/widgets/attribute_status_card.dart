import 'package:flutter/material.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glow_progress_bar.dart';
import '../../../data/models/character_attribute.dart';

/// Displays an individual character attribute with its icon, level, XP bar,
/// and progression emphasis when leveled up.
class AttributeStatusCard extends StatelessWidget {
  const AttributeStatusCard({
    super.key,
    required this.attribute,
    required this.xpToNextLevel,
    required this.progressRatio,
    this.isHighlighted = false,
    this.onTap,
  });

  final CharacterAttribute attribute;
  final int xpToNextLevel;
  final double progressRatio;
  final bool isHighlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = attribute.color;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceRpg.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isHighlighted
              ? accent.withValues(alpha: 0.9)
              : accent.withValues(alpha: 0.28),
          width: isHighlighted ? 1.6 : 1.0,
        ),
        boxShadow: [
          if (isHighlighted)
            BoxShadow(
              color: accent.withValues(alpha: 0.35),
              blurRadius: 18,
              spreadRadius: -2,
            ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.32),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Glowing attribute icon emblem
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.45),
                    width: 1,
                  ),
                ),
                child: Icon(
                  AttributeIcons.resolve(attribute.iconKey),
                  color: accent,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attribute.name,
                      style: AppTypography.titleMedium.copyWith(
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      attribute.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Individual Attribute Level badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.abyss.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: accent.withValues(alpha: 0.45)),
                ),
                child: Text(
                  'LV. ${attribute.level}',
                  style: AppTypography.statValue.copyWith(
                    color: accent,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GlowProgressBar(
            progress: progressRatio,
            color: accent,
            secondaryColor: accent.withValues(alpha: 0.65),
            height: 7,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${attribute.currentXp} / $xpToNextLevel XP',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                'TOTAL ${attribute.totalXp} XP',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 10.5,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
        ],
      ),
        ),
      ),
    );
  }
}
