import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../data/models/character_attribute.dart';
import '../../../domain/services/progression_service.dart';

/// Iconic anime-RPG pentagon radar chart visualizing the player's balance
/// across all five Core Attributes.
class AttributeRadarCard extends StatelessWidget {
  const AttributeRadarCard({
    super.key,
    required this.attributes,
    required this.progression,
    required this.auraColor,
    this.chartHeight = 205,
  });

  final List<CharacterAttribute> attributes;
  final ProgressionService progression;
  final Color auraColor;
  final double chartHeight;

  @override
  Widget build(BuildContext context) {
    if (attributes.length < 3) return const SizedBox.shrink();

    // Compute normalized power scores so growth is immediately visible from Lv. 1
    final scores = attributes.map((attr) {
      final ratio = progression.attributeProgressRatio(attr);
      return (attr.level - 1) + ratio;
    }).toList();

    final maxScore = scores.fold<double>(
      1.0,
      (prev, s) => s > prev ? s : prev,
    );
    final normalized = scores
        .map((s) => (0.18 + (s / maxScore) * 0.82).clamp(0.18, 1.0))
        .toList();

    return SystemFrame(
      accentColor: auraColor,
      glowIntensity: 0.16,
      showCornerAccents: false,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.radar_rounded, size: 16, color: auraColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'ATTRIBUTE RESONANCE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.systemTag.copyWith(
                    fontSize: 10.5,
                    color: auraColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'BALANCE',
                style: AppTypography.caption.copyWith(
                  fontSize: 9.5,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: chartHeight,
            width: double.infinity,
            child: CustomPaint(
              painter: _AttributeRadarPainter(
                attributes: attributes,
                normalizedValues: normalized,
                auraColor: auraColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttributeRadarPainter extends CustomPainter {
  const _AttributeRadarPainter({
    required this.attributes,
    required this.normalizedValues,
    required this.auraColor,
  });

  final List<CharacterAttribute> attributes;
  final List<double> normalizedValues;
  final Color auraColor;

  @override
  void paint(Canvas canvas, Size size) {
    final count = attributes.length;
    final center = Offset(size.width / 2, size.height / 2 + 4);
    final radius = math.min(size.width, size.height) * 0.34;
    final stepAngle = (math.pi * 2) / count;
    const startAngle = -math.pi / 2;

    // Concentric pentagon web rings
    final webPaint = Paint()
      ..color = AppColors.borderSubtle.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    for (final ring in [0.33, 0.66, 1.0]) {
      final path = Path();
      for (var i = 0; i < count; i++) {
        final angle = startAngle + stepAngle * i;
        final pt = Offset(
          center.dx + radius * ring * math.cos(angle),
          center.dy + radius * ring * math.sin(angle),
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, webPaint);
    }

    // Radial axis spokes
    for (var i = 0; i < count; i++) {
      final angle = startAngle + stepAngle * i;
      final outer = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      canvas.drawLine(center, outer, webPaint);
    }

    // Filled player stat polygon
    final statPath = Path();
    final vertexPoints = <Offset>[];
    for (var i = 0; i < count; i++) {
      final angle = startAngle + stepAngle * i;
      final r = radius * normalizedValues[i];
      final pt = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      vertexPoints.add(pt);
      if (i == 0) {
        statPath.moveTo(pt.dx, pt.dy);
      } else {
        statPath.lineTo(pt.dx, pt.dy);
      }
    }
    statPath.close();

    final fillPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          auraColor.withValues(alpha: 0.42),
          AppColors.electricBlue.withValues(alpha: 0.16),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    final strokePaint = Paint()
      ..color = auraColor.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    canvas.drawPath(statPath, fillPaint);
    canvas.drawPath(statPath, strokePaint);

    // Colored vertex nodes + outer attribute labels
    for (var i = 0; i < count; i++) {
      final attr = attributes[i];
      final nodePt = vertexPoints[i];
      canvas.drawCircle(
        nodePt,
        4.0,
        Paint()..color = attr.color,
      );
      canvas.drawCircle(
        nodePt,
        4.0,
        Paint()
          ..color = AppColors.textPrimary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );

      final angle = startAngle + stepAngle * i;
      final labelRadius = radius + 24;
      final labelCenter = Offset(
        center.dx + labelRadius * math.cos(angle),
        center.dy + labelRadius * math.sin(angle),
      );

      final shortName = attr.name.length > 11
          ? '${attr.name.substring(0, 10)}…'
          : attr.name;

      final tp = TextPainter(
        text: TextSpan(
          text: '$shortName\nLV.${attr.level}',
          style: AppTypography.caption.copyWith(
            fontSize: 10,
            height: 1.2,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 88);

      tp.paint(
        canvas,
        Offset(
          labelCenter.dx - tp.width / 2,
          labelCenter.dy - tp.height / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AttributeRadarPainter oldDelegate) {
    return oldDelegate.auraColor != auraColor ||
        oldDelegate.normalizedValues != normalizedValues ||
        oldDelegate.attributes != attributes;
  }
}
