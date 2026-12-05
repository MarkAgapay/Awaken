import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glow_progress_bar.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../data/models/character_profile.dart';

/// Primary RPG status header displaying character emblem, identity, rank,
/// overall level, and Character XP progress bar.
class CharacterHeaderCard extends StatelessWidget {
  const CharacterHeaderCard({
    super.key,
    required this.character,
    required this.rankLabel,
    required this.xpToNextLevel,
    required this.progressRatio,
    required this.xpEarnedToday,
    required this.completionsToday,
    required this.auraColor,
    required this.onEditIdentity,
  });

  final CharacterProfile character;
  final String rankLabel;
  final int xpToNextLevel;
  final double progressRatio;
  final int xpEarnedToday;
  final int completionsToday;
  final Color auraColor;
  final VoidCallback onEditIdentity;

  @override
  Widget build(BuildContext context) {
    return SystemFrame(
      accentColor: auraColor,
      glowIntensity: 0.34,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top identity row
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Original glowing avatar crest supporting selectable crest styles
              GestureDetector(
                onTap: onEditIdentity,
                child: _CharacterAvatarEmblem(
                  auraColor: auraColor,
                  styleKey: character.avatarStyleKey,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            character.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleLarge.copyWith(
                              fontSize: 20,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: onEditIdentity,
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    // Active Title pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.electricBlue.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.cyan.withValues(alpha: 0.42),
                          width: 0.85,
                        ),
                      ),
                      child: Text(
                        character.activeTitle.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSystem,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      rankLabel,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Prominent Character Level display
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.abyss.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.cyan.withValues(alpha: 0.5),
                    width: 1.1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.electricBlue.withValues(alpha: 0.25),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'LEVEL',
                      style: AppTypography.systemTag.copyWith(
                        fontSize: 9,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${character.level}',
                      style: AppTypography.levelNumber.copyWith(
                        fontSize: 30,
                        shadows: [
                          Shadow(
                            color: AppColors.cyan.withValues(alpha: 0.6),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Overall XP Progress Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'CHARACTER EXPERIENCE',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${character.currentXp} / $xpToNextLevel XP',
                style: AppTypography.statValue.copyWith(
                  color: AppColors.cyan,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GlowProgressBar(
            progress: progressRatio,
            color: AppColors.cyan,
            secondaryColor: AppColors.electricBlue,
            height: 10,
          ),

          const SizedBox(height: 14),

          // Compact metrics strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.abyss.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderSubtle.withValues(alpha: 0.7)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _MiniMetric(
                    label: 'TOTAL XP',
                    value: '${character.totalXp}',
                  ),
                ),
                Container(
                  width: 1,
                  height: 24,
                  color: AppColors.borderSubtle,
                ),
                Expanded(
                  child: _MiniMetric(
                    label: 'TODAY XP',
                    value: '+$xpEarnedToday',
                    valueColor: xpEarnedToday > 0
                        ? AppColors.cyan
                        : AppColors.textSecondary,
                  ),
                ),
                Container(
                  width: 1,
                  height: 24,
                  color: AppColors.borderSubtle,
                ),
                Expanded(
                  child: _MiniMetric(
                    label: 'CLEARED TODAY',
                    value: '$completionsToday',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(
            fontSize: 9.5,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.statValue.copyWith(
            color: valueColor ?? AppColors.textPrimary,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }
}

/// Original geometric rune-crested avatar emblem reflecting active Aura & crest style.
class _CharacterAvatarEmblem extends StatelessWidget {
  const _CharacterAvatarEmblem({
    required this.auraColor,
    required this.styleKey,
  });

  final Color auraColor;
  final String styleKey;

  @override
  Widget build(BuildContext context) {
    final centerIcon = switch (styleKey) {
      'arcane_diamond' => Icons.auto_awesome_rounded,
      'vanguard_shield' => Icons.shield_rounded,
      'astral_crown' => Icons.workspace_premium_rounded,
      _ => Icons.person_rounded,
    };

    return SizedBox(
      width: 66,
      height: 66,
      child: CustomPaint(
        painter: _AvatarCrestPainter(
          auraColor: auraColor,
          styleKey: styleKey,
        ),
        child: Center(
          child: Icon(
            centerIcon,
            size: 30,
            color: auraColor,
          ),
        ),
      ),
    );
  }
}

class _AvatarCrestPainter extends CustomPainter {
  const _AvatarCrestPainter({
    required this.auraColor,
    required this.styleKey,
  });

  final Color auraColor;
  final String styleKey;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.46;

    final path = switch (styleKey) {
      'arcane_diamond' => _buildPolygon(center, radius, 4, -math.pi / 2),
      'vanguard_shield' => _buildShield(size),
      'astral_crown' => _buildPolygon(center, radius, 8, -math.pi / 8),
      _ => _buildPolygon(center, radius, 6, -math.pi / 2),
    };

    final fillPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          auraColor.withValues(alpha: 0.3),
          AppColors.surfaceRpg,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    final strokePaint = Paint()
      ..color = auraColor.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);
  }

  Path _buildPolygon(Offset center, double radius, int sides, double offset) {
    final p = Path();
    for (var i = 0; i < sides; i++) {
      final angle = ((math.pi * 2 / sides) * i) + offset;
      final pt = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    return p;
  }

  Path _buildShield(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.5, h * 0.06)
      ..lineTo(w * 0.9, h * 0.22)
      ..lineTo(w * 0.84, h * 0.62)
      ..quadraticBezierTo(w * 0.68, h * 0.86, w * 0.5, h * 0.94)
      ..quadraticBezierTo(w * 0.32, h * 0.86, w * 0.16, h * 0.62)
      ..lineTo(w * 0.1, h * 0.22)
      ..close();
  }

  @override
  bool shouldRepaint(covariant _AvatarCrestPainter oldDelegate) =>
      oldDelegate.auraColor != auraColor || oldDelegate.styleKey != styleKey;
}
