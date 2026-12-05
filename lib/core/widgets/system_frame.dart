import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Holographic RPG panel with glowing electric-blue border and subtle
/// geometric corner accents for immersive status and system interfaces.
class SystemFrame extends StatelessWidget {
  const SystemFrame({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.accentColor = AppColors.cyan,
    this.borderRadius = 16,
    this.showCornerAccents = true,
    this.glowIntensity = 0.22,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color accentColor;
  final double borderRadius;
  final bool showCornerAccents;
  final double glowIntensity;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: gradient ?? AppColors.holographicPanelGradient,
        border: Border.all(
          color: accentColor.withValues(alpha: 0.34),
          width: 1.1,
        ),
        boxShadow: [
          if (glowIntensity > 0)
            BoxShadow(
              color: accentColor.withValues(alpha: glowIntensity * 0.45),
              blurRadius: 18,
              spreadRadius: -4,
              offset: const Offset(0, 6),
            ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: CustomPaint(
          foregroundPainter: showCornerAccents
              ? _CornerReticlePainter(
                  color: accentColor.withValues(alpha: 0.72),
                  radius: borderRadius,
                )
              : null,
          child: Stack(
            children: [
              // Subtle top holographic sheen
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 1.5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        accentColor.withValues(alpha: 0.75),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: padding,
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CornerReticlePainter extends CustomPainter {
  const _CornerReticlePainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    const arm = 12.0;
    const inset = 6.0;

    // Top-left bracket
    canvas.drawPath(
      Path()
        ..moveTo(inset, inset + arm)
        ..lineTo(inset, inset)
        ..lineTo(inset + arm, inset),
      paint,
    );

    // Top-right bracket
    canvas.drawPath(
      Path()
        ..moveTo(size.width - inset - arm, inset)
        ..lineTo(size.width - inset, inset)
        ..lineTo(size.width - inset, inset + arm),
      paint,
    );

    // Bottom-left bracket
    canvas.drawPath(
      Path()
        ..moveTo(inset, size.height - inset - arm)
        ..lineTo(inset, size.height - inset)
        ..lineTo(inset + arm, size.height - inset),
      paint,
    );

    // Bottom-right bracket
    canvas.drawPath(
      Path()
        ..moveTo(size.width - inset - arm, size.height - inset)
        ..lineTo(size.width - inset, size.height - inset)
        ..lineTo(size.width - inset, size.height - inset - arm),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerReticlePainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
