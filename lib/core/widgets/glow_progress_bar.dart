import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Smoothly animated XP progress bar with luminous accent glow.
class GlowProgressBar extends StatelessWidget {
  const GlowProgressBar({
    super.key,
    required this.progress,
    this.color = AppColors.cyan,
    this.secondaryColor,
    this.height = 8,
    this.showGlow = true,
    this.duration = const Duration(milliseconds: 520),
  });

  final double progress;
  final Color color;
  final Color? secondaryColor;
  final double height;
  final bool showGlow;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final startColor = secondaryColor ?? Color.lerp(color, AppColors.electricBlue, 0.35)!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : 200.0;
        return Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.abyss.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(height),
            border: Border.all(
              color: color.withValues(alpha: 0.22),
              width: 0.8,
            ),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: clamped),
              duration: duration,
              curve: Curves.easeOutCubic,
              builder: (context, animatedValue, _) {
                final fillWidth = maxWidth * animatedValue;
                if (fillWidth <= 0.5) {
                  return const SizedBox.shrink();
                }
                return Container(
                  width: fillWidth,
                  height: height,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(height),
                    gradient: LinearGradient(
                      colors: [startColor, color],
                    ),
                    boxShadow: showGlow
                        ? [
                            BoxShadow(
                              color: color.withValues(alpha: 0.55),
                              blurRadius: 10,
                              spreadRadius: -1,
                            ),
                          ]
                        : null,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
