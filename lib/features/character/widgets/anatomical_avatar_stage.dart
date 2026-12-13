import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/aura_style.dart';
import '../../../data/models/character_attribute.dart';
import '../../../data/models/system_settings.dart';

/// Maps a [CharacterAttribute] to one of the 5 anatomical body-region slots:
/// - `0`: Strength (muscles / arms / upper torso)
/// - `1`: Intelligence (brain / head / neural halo)
/// - `2`: Discipline (spine / skeletal frame)
/// - `3`: Soul (chest / heart core)
/// - `4`: 5th Attribute / Achievement (legs / stride / outer aura)
int anatomicalSlotForAttribute(CharacterAttribute attribute) {
  return switch (attribute.key) {
    'strength' => 0,
    'intelligence' => 1,
    'discipline' => 2,
    'soul' => 3,
    'achievement' => 4,
    _ => attribute.sortOrder.clamp(0, 4),
  };
}

/// Centered, full-height portrait anatomical character silhouette with active
/// Aura effects, dynamic per-attribute body-region illumination, and a
/// task-completion energy shockwave pulse.
class AnatomicalAvatarStage extends StatefulWidget {
  const AnatomicalAvatarStage({
    super.key,
    required this.activeAura,
    required this.characterLevel,
    required this.settings,
    this.selectedAttribute,
    this.shockwaveTrigger = 0,
    this.shockwaveColor,
    this.shockwaveSlot,
  });

  final AuraStyle activeAura;
  final int characterLevel;
  final SystemSettings settings;
  final CharacterAttribute? selectedAttribute;

  /// Monotonically increasing counter that fires the completion shockwave pulse.
  final int shockwaveTrigger;
  final Color? shockwaveColor;
  final int? shockwaveSlot;

  @override
  State<AnatomicalAvatarStage> createState() => _AnatomicalAvatarStageState();
}

class _AnatomicalAvatarStageState extends State<AnatomicalAvatarStage>
    with TickerProviderStateMixin {
  late final AnimationController _ambientController;
  late final AnimationController _highlightController;
  late final AnimationController _shockwaveController;

  int? _displayedSlot;
  Color _displayedColor = AppColors.cyan;

  bool get _animateAmbient =>
      widget.settings.visualEffectsEnabled && !widget.settings.reducedMotion;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4500),
    );
    if (_animateAmbient) {
      _ambientController.repeat();
    }

    _highlightController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: widget.selectedAttribute != null ? 1.0 : 0.0,
    );
    if (widget.selectedAttribute != null) {
      _displayedSlot = anatomicalSlotForAttribute(widget.selectedAttribute!);
      _displayedColor = widget.selectedAttribute!.color;
    }

    _shockwaveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
  }

  @override
  void didUpdateWidget(covariant AnatomicalAvatarStage oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Sync ambient animation setting
    if (_animateAmbient && !_ambientController.isAnimating) {
      _ambientController.repeat();
    } else if (!_animateAmbient && _ambientController.isAnimating) {
      _ambientController.stop();
    }

    // Smoothly transition anatomical highlight region
    final nextAttr = widget.selectedAttribute;
    if (nextAttr != null) {
      final nextSlot = anatomicalSlotForAttribute(nextAttr);
      final changedRegion =
          nextSlot != _displayedSlot || nextAttr.color != _displayedColor;
      _displayedSlot = nextSlot;
      _displayedColor = nextAttr.color;
      if (changedRegion) {
        _highlightController.forward(from: 0.25);
      } else if (_highlightController.status != AnimationStatus.completed &&
          _highlightController.status != AnimationStatus.forward) {
        _highlightController.forward();
      }
    } else if (oldWidget.selectedAttribute != null) {
      _highlightController.reverse();
    }

    // Fire completion shockwave surge when triggered
    if (widget.shockwaveTrigger != oldWidget.shockwaveTrigger &&
        widget.shockwaveTrigger > 0) {
      if (widget.shockwaveSlot != null) {
        _displayedSlot = widget.shockwaveSlot;
      }
      if (widget.shockwaveColor != null) {
        _displayedColor = widget.shockwaveColor!;
      }
      _shockwaveController.duration = widget.settings.reducedMotion
          ? const Duration(milliseconds: 700)
          : const Duration(milliseconds: 1450);
      _shockwaveController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _highlightController.dispose();
    _shockwaveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final merged = Listenable.merge([
      _ambientController,
      _highlightController,
      _shockwaveController,
    ]);

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: merged,
        builder: (context, _) {
          final highlightIntensity =
              Curves.easeOutCubic.transform(_highlightController.value);
          final shockwaveProgress = _shockwaveController.isAnimating ||
                  _shockwaveController.value > 0 &&
                      _shockwaveController.value < 1
              ? _shockwaveController.value
              : 0.0;

          return CustomPaint(
            painter: _AnatomicalCharacterPainter(
              pulse: _animateAmbient ? _ambientController.value : 0.2,
              aura: widget.activeAura,
              characterLevel: widget.characterLevel,
              highlightedSlot: _displayedSlot,
              highlightColor: _displayedColor,
              highlightIntensity: highlightIntensity,
              shockwaveSlot: widget.shockwaveSlot ?? _displayedSlot,
              shockwaveColor: widget.shockwaveColor ?? _displayedColor,
              shockwaveProgress: shockwaveProgress,
              effectsEnabled: widget.settings.visualEffectsEnabled,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _AnatomicalCharacterPainter extends CustomPainter {
  const _AnatomicalCharacterPainter({
    required this.pulse,
    required this.aura,
    required this.characterLevel,
    required this.highlightedSlot,
    required this.highlightColor,
    required this.highlightIntensity,
    required this.shockwaveSlot,
    required this.shockwaveColor,
    required this.shockwaveProgress,
    required this.effectsEnabled,
  });

  final double pulse;
  final AuraStyle aura;
  final int characterLevel;
  final int? highlightedSlot;
  final Color highlightColor;
  final double highlightIntensity;
  final int? shockwaveSlot;
  final Color shockwaveColor;
  final double shockwaveProgress;
  final bool effectsEnabled;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final cx = size.width / 2;
    // Scale character height smoothly within available portrait stage
    final figHeight = math.min(size.height * 0.78, size.width * 1.48);
    final topY = (size.height - figHeight) * 0.44;
    final baseY = topY + figHeight;
    final unit = figHeight / 100.0; // Normalized 0..100 anatomical coordinate scale
    final breath = math.sin(pulse * math.pi * 2);

    // Compute shockwave surge envelope (fast peak at 0.22, glowing sustain, fade out)
    final double shockSurge;
    if (shockwaveProgress <= 0 || shockwaveProgress >= 1) {
      shockSurge = 0.0;
    } else if (shockwaveProgress < 0.22) {
      shockSurge = Curves.easeOut.transform(shockwaveProgress / 0.22);
    } else {
      shockSurge =
          1.0 - Curves.easeInOut.transform((shockwaveProgress - 0.22) / 0.78);
    }

    // Active focal tint blends Aura with highlighted attribute subtly
    final activeTint = highlightIntensity > 0.01
        ? Color.lerp(aura.accentColor, highlightColor, 0.35 * highlightIntensity)!
        : aura.accentColor;

    // -------------------------------------------------------------------------
    // LAYER 1: Pedestal & Active Aura Field
    // -------------------------------------------------------------------------
    _drawPedestalAndAura(
      canvas,
      size,
      cx,
      topY,
      baseY,
      unit,
      breath,
      activeTint,
      shockSurge,
    );

    // -------------------------------------------------------------------------
    // LAYER 2: Full-Height Anatomical Silhouette Base & Blueprint Meridians
    // -------------------------------------------------------------------------
    final bodyPath = _buildAnatomicalBodyPath(cx, topY, unit);
    _drawSilhouetteBase(canvas, bodyPath, cx, topY, baseY, unit, activeTint);

    // -------------------------------------------------------------------------
    // LAYER 3: Dynamic Body-Region Attribute Highlight Layer
    // -------------------------------------------------------------------------
    final effectiveSlot = shockSurge > 0.05
        ? (shockwaveSlot ?? highlightedSlot)
        : highlightedSlot;
    final effectiveColor = shockSurge > 0.05 ? shockwaveColor : highlightColor;
    final effectiveIntensity =
        math.max(highlightIntensity, shockSurge).clamp(0.0, 1.0);

    if (effectiveSlot != null && effectiveIntensity > 0.01) {
      _drawAnatomicalRegionHighlight(
        canvas: canvas,
        bodyPath: bodyPath,
        cx: cx,
        topY: topY,
        unit: unit,
        slot: effectiveSlot,
        color: effectiveColor,
        intensity: effectiveIntensity,
        surge: shockSurge,
        breath: breath,
      );
    }

    // -------------------------------------------------------------------------
    // LAYER 4: Completion Energy Shockwave Ripple & Upward Surge
    // -------------------------------------------------------------------------
    if (shockSurge > 0.01 && effectiveSlot != null) {
      _drawCompletionShockwave(
        canvas: canvas,
        cx: cx,
        topY: topY,
        baseY: baseY,
        unit: unit,
        slot: effectiveSlot,
        color: shockwaveColor,
        progress: shockwaveProgress,
        surge: shockSurge,
      );
    }
  }

  void _drawPedestalAndAura(
    Canvas canvas,
    Size size,
    double cx,
    double topY,
    double baseY,
    double unit,
    double breath,
    Color tint,
    double shockSurge,
  ) {
    final primary = aura.accentColor;
    final secondary = aura.secondaryColor;
    final centerStage = Offset(cx, topY + unit * 44);
    final auraRadius = unit * (36 + 1.8 * breath + shockSurge * 8);

    // Ambient radial backdrop aura glow
    canvas.drawCircle(
      centerStage,
      auraRadius * 1.45,
      Paint()
        ..shader = RadialGradient(
          colors: [
            primary.withValues(alpha: 0.17 + shockSurge * 0.14),
            secondary.withValues(alpha: 0.06 + shockSurge * 0.05),
            Colors.transparent,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(
          Rect.fromCircle(center: centerStage, radius: auraRadius * 1.45),
        ),
    );

    // Holographic floor pedestal rings
    final pedY = baseY + unit * 1.2;
    final outerRect = Rect.fromCenter(
      center: Offset(cx, pedY),
      width: unit * 56,
      height: unit * 8.5,
    );
    final innerRect = Rect.fromCenter(
      center: Offset(cx, pedY),
      width: unit * 36,
      height: unit * 5.2,
    );

    canvas.drawOval(
      outerRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            tint.withValues(alpha: 0.34 + shockSurge * 0.2),
            Colors.transparent,
          ],
        ).createShader(outerRect),
    );
    canvas.drawOval(
      outerRect,
      Paint()
        ..color = primary.withValues(alpha: 0.42 + shockSurge * 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawOval(
      innerRect,
      Paint()
        ..color = tint.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    if (!effectsEnabled) return;

    // Pattern-specific Aura Geometry behind the silhouette
    final haloCenter = Offset(cx, topY + unit * 38);
    final haloRadius = unit * (24 + 1.1 * breath);
    final sweep = pulse * math.pi * 2;

    switch (aura.pattern) {
      case AuraPattern.spark:
        _drawDualArcs(canvas, haloCenter, haloRadius, sweep, primary, secondary);

      case AuraPattern.ember:
        _drawDualArcs(canvas, haloCenter, haloRadius * 0.94, sweep, primary, secondary);
        // Rising kinetic ember chevrons on either side
        final chevronPaint = Paint()
          ..color = primary.withValues(alpha: 0.32 + 0.15 * breath)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 3; i++) {
          final p = (pulse + i * 0.33) % 1.0;
          final y = baseY - p * unit * 72;
          final alpha = (1.0 - p) * 0.55;
          chevronPaint.color = primary.withValues(alpha: alpha);
          final spread = unit * (18 + i * 3.5);
          canvas.drawLine(
            Offset(cx - spread, y + 6),
            Offset(cx - spread + 5, y),
            chevronPaint,
          );
          canvas.drawLine(
            Offset(cx + spread, y + 6),
            Offset(cx + spread - 5, y),
            chevronPaint,
          );
        }

      case AuraPattern.astral:
        canvas.drawCircle(
          haloCenter,
          haloRadius * 1.08,
          Paint()
            ..color = primary.withValues(alpha: 0.22)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        // Orbiting celestial stars
        for (var i = 0; i < 6; i++) {
          final angle = sweep + (i * math.pi / 3);
          final pt = Offset(
            haloCenter.dx + haloRadius * 1.08 * math.cos(angle),
            haloCenter.dy + haloRadius * 1.08 * math.sin(angle),
          );
          canvas.drawCircle(
            pt,
            i.isEven ? 2.4 : 1.6,
            Paint()..color = (i.isEven ? primary : secondary).withValues(alpha: 0.78),
          );
        }

      case AuraPattern.sovereign:
        canvas.drawCircle(
          haloCenter,
          haloRadius * 1.05,
          Paint()
            ..color = primary.withValues(alpha: 0.32)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        canvas.drawCircle(
          haloCenter,
          haloRadius * 1.18,
          Paint()
            ..color = secondary.withValues(alpha: 0.22)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        _drawDualArcs(canvas, haloCenter, haloRadius * 1.18, -sweep, primary, secondary);

      case AuraPattern.orbital:
        for (final tilt in [-0.36, 0.36]) {
          canvas.save();
          canvas.translate(haloCenter.dx, haloCenter.dy);
          canvas.rotate(tilt);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: haloRadius * 2.5,
              height: haloRadius * 0.85,
            ),
            Paint()
              ..color = primary.withValues(alpha: 0.32)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2,
          );
          final orbAngle = sweep * (tilt > 0 ? 1 : -1);
          canvas.drawCircle(
            Offset(
              haloRadius * 1.25 * math.cos(orbAngle),
              haloRadius * 0.425 * math.sin(orbAngle),
            ),
            2.6,
            Paint()..color = secondary.withValues(alpha: 0.9),
          );
          canvas.restore();
        }

      case AuraPattern.bastion:
        // Hexagonal geometric shield field
        final hexPath = Path();
        for (var i = 0; i < 6; i++) {
          final a = -math.pi / 2 + i * (math.pi / 3);
          final pt = Offset(
            haloCenter.dx + haloRadius * 1.12 * math.cos(a),
            haloCenter.dy + haloRadius * 1.12 * math.sin(a),
          );
          if (i == 0) {
            hexPath.moveTo(pt.dx, pt.dy);
          } else {
            hexPath.lineTo(pt.dx, pt.dy);
          }
        }
        hexPath.close();
        canvas.drawPath(
          hexPath,
          Paint()
            ..color = primary.withValues(alpha: 0.28 + 0.08 * breath)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        _drawDualArcs(canvas, haloCenter, haloRadius * 0.9, sweep, primary, secondary);

      case AuraPattern.eclipse:
        canvas.drawCircle(
          haloCenter,
          haloRadius * 1.02,
          Paint()
            ..color = primary.withValues(alpha: 0.28)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawCircle(
          haloCenter,
          haloRadius * 1.02,
          Paint()
            ..color = secondary.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );

      case AuraPattern.zenith:
        _drawDualArcs(canvas, haloCenter, haloRadius * 1.02, sweep, primary, secondary);
        _drawDualArcs(canvas, haloCenter, haloRadius * 1.22, -sweep * 1.3, secondary, primary);
    }

    // Subtle rising aura motes
    final wispPaint = Paint();
    for (var i = 0; i < 6; i++) {
      final phase = (pulse + i * 0.166) % 1.0;
      final side = i.isEven ? -1.0 : 1.0;
      final xOff = side * unit * (14 + (i % 3) * 7.5 + math.sin(phase * math.pi * 2) * 2.5);
      final yPos = baseY - phase * unit * 84;
      final alpha = math.sin(phase * math.pi) * 0.58;
      wispPaint.color = (i.isEven ? primary : secondary).withValues(alpha: alpha);
      canvas.drawCircle(Offset(cx + xOff, yPos), 1.8, wispPaint);
    }
  }

  void _drawDualArcs(
    Canvas canvas,
    Offset center,
    double radius,
    double sweepStart,
    Color primary,
    Color secondary,
  ) {
    canvas.drawCircle(
      center,
      radius * 0.92,
      Paint()
        ..color = primary.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      sweepStart,
      math.pi * 0.44,
      false,
      Paint()
        ..color = primary.withValues(alpha: 0.58)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      rect,
      sweepStart + math.pi,
      math.pi * 0.44,
      false,
      Paint()
        ..color = secondary.withValues(alpha: 0.52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  /// Builds a clean, athletic, symmetric full-body anatomical silhouette path.
  Path _buildAnatomicalBodyPath(double cx, double topY, double u) {
    final p = Path();
    // Start at top of crown (y = 3.5u)
    p.moveTo(cx, topY + 3.5 * u);
    // Right side of head & jawline
    p.cubicTo(
      cx + 5.8 * u, topY + 3.5 * u,
      cx + 6.4 * u, topY + 10.0 * u,
      cx + 4.4 * u, topY + 14.2 * u,
    );
    p.quadraticBezierTo(cx + 3.0 * u, topY + 16.0 * u, cx + 2.8 * u, topY + 17.5 * u);
    // Right neck -> trapezius -> shoulder
    p.quadraticBezierTo(cx + 3.4 * u, topY + 19.8 * u, cx + 9.2 * u, topY + 21.0 * u);
    p.quadraticBezierTo(cx + 14.2 * u, topY + 21.8 * u, cx + 15.6 * u, topY + 26.2 * u);
    // Right outer arm (deltoid -> bicep -> forearm -> hand)
    p.cubicTo(
      cx + 17.2 * u, topY + 32.5 * u,
      cx + 18.8 * u, topY + 40.5 * u,
      cx + 21.0 * u, topY + 48.0 * u,
    );
    // Right hand
    p.quadraticBezierTo(cx + 22.4 * u, topY + 52.8 * u, cx + 20.4 * u, topY + 55.2 * u);
    p.quadraticBezierTo(cx + 18.5 * u, topY + 55.5 * u, cx + 17.6 * u, topY + 52.2 * u);
    // Right inner forearm -> inner bicep -> armpit
    p.cubicTo(
      cx + 15.4 * u, topY + 44.5 * u,
      cx + 13.4 * u, topY + 37.0 * u,
      cx + 11.4 * u, topY + 30.8 * u,
    );
    // Right lat / torso taper -> waist -> hip
    p.cubicTo(
      cx + 10.6 * u, topY + 38.0 * u,
      cx + 8.6 * u, topY + 43.5 * u,
      cx + 9.4 * u, topY + 49.5 * u,
    );
    // Right outer thigh -> knee -> calf -> ankle -> foot
    p.cubicTo(
      cx + 11.5 * u, topY + 58.0 * u,
      cx + 11.0 * u, topY + 67.5 * u,
      cx + 9.8 * u, topY + 74.5 * u,
    );
    p.cubicTo(
      cx + 11.2 * u, topY + 81.5 * u,
      cx + 10.6 * u, topY + 89.5 * u,
      cx + 9.8 * u, topY + 95.8 * u,
    );
    // Right foot
    p.quadraticBezierTo(cx + 12.2 * u, topY + 98.4 * u, cx + 10.2 * u, topY + 99.6 * u);
    p.lineTo(cx + 5.2 * u, topY + 99.6 * u);
    p.quadraticBezierTo(cx + 4.4 * u, topY + 98.2 * u, cx + 5.0 * u, topY + 95.5 * u);
    // Right inner calf -> knee -> inner thigh -> pelvis
    p.cubicTo(
      cx + 4.6 * u, topY + 87.0 * u,
      cx + 4.2 * u, topY + 79.0 * u,
      cx + 4.4 * u, topY + 73.0 * u,
    );
    p.cubicTo(
      cx + 3.4 * u, topY + 66.5 * u,
      cx + 2.2 * u, topY + 59.0 * u,
      cx + 0.8 * u, topY + 55.2 * u,
    );
    // Pelvis arch to left inner thigh
    p.lineTo(cx - 0.8 * u, topY + 55.2 * u);
    p.cubicTo(
      cx - 2.2 * u, topY + 59.0 * u,
      cx - 3.4 * u, topY + 66.5 * u,
      cx - 4.4 * u, topY + 73.0 * u,
    );
    p.cubicTo(
      cx - 4.2 * u, topY + 79.0 * u,
      cx - 4.6 * u, topY + 87.0 * u,
      cx - 5.0 * u, topY + 95.5 * u,
    );
    // Left foot
    p.quadraticBezierTo(cx - 4.4 * u, topY + 98.2 * u, cx - 5.2 * u, topY + 99.6 * u);
    p.lineTo(cx - 10.2 * u, topY + 99.6 * u);
    p.quadraticBezierTo(cx - 12.2 * u, topY + 98.4 * u, cx - 9.8 * u, topY + 95.8 * u);
    // Left outer calf -> knee -> outer thigh
    p.cubicTo(
      cx - 10.6 * u, topY + 89.5 * u,
      cx - 11.2 * u, topY + 81.5 * u,
      cx - 9.8 * u, topY + 74.5 * u,
    );
    p.cubicTo(
      cx - 11.0 * u, topY + 67.5 * u,
      cx - 11.5 * u, topY + 58.0 * u,
      cx - 9.4 * u, topY + 49.5 * u,
    );
    // Left hip -> waist -> lat -> armpit
    p.cubicTo(
      cx - 8.6 * u, topY + 43.5 * u,
      cx - 10.6 * u, topY + 38.0 * u,
      cx - 11.4 * u, topY + 30.8 * u,
    );
    // Left inner arm -> hand
    p.cubicTo(
      cx - 13.4 * u, topY + 37.0 * u,
      cx - 15.4 * u, topY + 44.5 * u,
      cx - 17.6 * u, topY + 52.2 * u,
    );
    p.quadraticBezierTo(cx - 18.5 * u, topY + 55.5 * u, cx - 20.4 * u, topY + 55.2 * u);
    p.quadraticBezierTo(cx - 22.4 * u, topY + 52.8 * u, cx - 21.0 * u, topY + 48.0 * u);
    // Left outer arm -> shoulder -> neck
    p.cubicTo(
      cx - 18.8 * u, topY + 40.5 * u,
      cx - 17.2 * u, topY + 32.5 * u,
      cx - 15.6 * u, topY + 26.2 * u,
    );
    p.quadraticBezierTo(cx - 14.2 * u, topY + 21.8 * u, cx - 9.2 * u, topY + 21.0 * u);
    p.quadraticBezierTo(cx - 3.4 * u, topY + 19.8 * u, cx - 2.8 * u, topY + 17.5 * u);
    // Left jawline -> head crown
    p.quadraticBezierTo(cx - 3.0 * u, topY + 16.0 * u, cx - 4.4 * u, topY + 14.2 * u);
    p.cubicTo(
      cx - 6.4 * u, topY + 10.0 * u,
      cx - 5.8 * u, topY + 3.5 * u,
      cx, topY + 3.5 * u,
    );
    p.close();
    return p;
  }

  void _drawSilhouetteBase(
    Canvas canvas,
    Path bodyPath,
    double cx,
    double topY,
    double baseY,
    double u,
    Color tint,
  ) {
    // Deep holographic obsidian fill with subtle vertical sheen
    final fillRect = Rect.fromLTWH(cx - 24 * u, topY, 48 * u, baseY - topY);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(const Color(0xFF0E1B34), tint, 0.14)!,
            const Color(0xFF0A1326),
            const Color(0xFF070E1D),
          ],
        ).createShader(fillRect),
    );

    // Subtle internal anatomical blueprint meridians (clipped to body silhouette)
    canvas.save();
    canvas.clipPath(bodyPath);

    final meridianPaint = Paint()
      ..color = tint.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    // Central axis line
    canvas.drawLine(
      Offset(cx, topY + 16 * u),
      Offset(cx, topY + 55 * u),
      meridianPaint,
    );
    // Clavicle line
    canvas.drawLine(
      Offset(cx - 12 * u, topY + 23.5 * u),
      Offset(cx + 12 * u, topY + 23.5 * u),
      meridianPaint,
    );
    // Torso ribcage & abdominal guide arcs
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx, topY + 30 * u),
        width: 17 * u,
        height: 9 * u,
      ),
      0.15,
      math.pi - 0.3,
      false,
      meridianPaint,
    );
    canvas.drawLine(
      Offset(cx - 8 * u, topY + 48 * u),
      Offset(cx + 8 * u, topY + 48 * u),
      meridianPaint,
    );
    // Leg meridian lines
    canvas.drawLine(
      Offset(cx - 6.8 * u, topY + 54 * u),
      Offset(cx - 7.5 * u, topY + 95 * u),
      meridianPaint,
    );
    canvas.drawLine(
      Offset(cx + 6.8 * u, topY + 54 * u),
      Offset(cx + 7.5 * u, topY + 95 * u),
      meridianPaint,
    );

    canvas.restore();

    // Crisp outer silhouette rim
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = tint.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = tint.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25,
    );
  }

  void _drawAnatomicalRegionHighlight({
    required Canvas canvas,
    required Path bodyPath,
    required double cx,
    required double topY,
    required double unit,
    required int slot,
    required Color color,
    required double intensity,
    required double surge,
    required double breath,
  }) {
    final boost = (intensity + surge * 0.65).clamp(0.0, 1.5);
    final pulseFactor = 0.88 + 0.12 * breath;

    Paint bloomPaint(double radius, double alpha) => Paint()
      ..color = color.withValues(alpha: (alpha * boost * pulseFactor).clamp(0.0, 1.0))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius);

    Paint linePaint(double width, double alpha) => Paint()
      ..color = color.withValues(alpha: (alpha * boost).clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final u = unit;

    switch (slot) {
      case 0:
        // STRENGTH -> Shoulders, arms (deltoids/biceps/forearms), pectorals & upper core
        canvas.save();
        canvas.clipPath(bodyPath);

        // Upper-body muscular radial glows
        final regions = [
          Offset(cx - 12.5 * u, topY + 26 * u), // Left shoulder
          Offset(cx + 12.5 * u, topY + 26 * u), // Right shoulder
          Offset(cx - 15.8 * u, topY + 37 * u), // Left arm
          Offset(cx + 15.8 * u, topY + 37 * u), // Right arm
          Offset(cx, topY + 31 * u), // Chest & core
          Offset(cx, topY + 41 * u), // Core abs
        ];
        for (var i = 0; i < regions.length; i++) {
          final r = (i < 2 ? 9.5 : (i < 4 ? 8.2 : 10.5)) * u;
          canvas.drawCircle(
            regions[i],
            r,
            Paint()
              ..shader = RadialGradient(
                colors: [
                  color.withValues(alpha: (0.62 * boost).clamp(0.0, 0.92)),
                  color.withValues(alpha: (0.18 * boost).clamp(0.0, 0.45)),
                  Colors.transparent,
                ],
              ).createShader(Rect.fromCircle(center: regions[i], radius: r)),
          );
        }

        // Crisp muscular energy fibers along arms & pectorals
        for (final s in [-1.0, 1.0]) {
          final armFiber = Path()
            ..moveTo(cx + s * 6.5 * u, topY + 23.5 * u)
            ..quadraticBezierTo(
              cx + s * 13.5 * u,
              topY + 25.5 * u,
              cx + s * 15.2 * u,
              topY + 34.5 * u,
            )
            ..quadraticBezierTo(
              cx + s * 17.5 * u,
              topY + 43.0 * u,
              cx + s * 19.2 * u,
              topY + 51.0 * u,
            );
          canvas.drawPath(armFiber, linePaint(3.2, 0.38)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
          canvas.drawPath(armFiber, linePaint(1.5, 0.95));

          // Pectoral contour
          final pec = Path()
            ..moveTo(cx + s * 1.2 * u, topY + 26.5 * u)
            ..quadraticBezierTo(
              cx + s * 8.2 * u,
              topY + 26.5 * u,
              cx + s * 9.5 * u,
              topY + 31.5 * u,
            )
            ..quadraticBezierTo(
              cx + s * 5.2 * u,
              topY + 34.0 * u,
              cx + s * 1.2 * u,
              topY + 32.5 * u,
            );
          canvas.drawPath(pec, linePaint(1.3, 0.85));
        }

        // Core ab segments
        for (var row = 0; row < 3; row++) {
          final y = topY + (36.5 + row * 3.8) * u;
          canvas.drawLine(
            Offset(cx - 4.2 * u, y),
            Offset(cx + 4.2 * u, y),
            linePaint(1.1, 0.65),
          );
        }
        canvas.restore();

      case 1:
        // INTELLIGENCE -> Brain / head + neural halo
        final headCenter = Offset(cx, topY + 9.2 * u);
        canvas.drawCircle(
          headCenter,
          13.5 * u,
          Paint()
            ..shader = RadialGradient(
              colors: [
                color.withValues(alpha: (0.58 * boost).clamp(0.0, 0.9)),
                color.withValues(alpha: (0.14 * boost).clamp(0.0, 0.35)),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: headCenter, radius: 13.5 * u)),
        );

        canvas.save();
        canvas.clipPath(bodyPath);
        // Illuminated cranium core
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, topY + 8.5 * u),
            width: 10.5 * u,
            height: 8.6 * u,
          ),
          bloomPaint(5, 0.65),
        );
        // Dual brain hemisphere neural arcs
        for (final s in [-1.0, 1.0]) {
          final hemi = Path()
            ..moveTo(cx + s * 0.6 * u, topY + 5.6 * u)
            ..cubicTo(
              cx + s * 4.4 * u, topY + 5.2 * u,
              cx + s * 4.6 * u, topY + 10.4 * u,
              cx + s * 0.8 * u, topY + 11.2 * u,
            );
          canvas.drawPath(hemi, linePaint(1.4, 0.95));
        }
        canvas.restore();

        // Subtle neural halo ring & synaptic nodes orbiting crown
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, topY + 5.2 * u),
            width: 18 * u,
            height: 4.5 * u,
          ),
          linePaint(1.3, 0.72),
        );
        for (var i = 0; i < 4; i++) {
          final a = pulse * math.pi * 2 + i * (math.pi / 2);
          final node = Offset(
            cx + 9 * u * math.cos(a),
            topY + 5.2 * u + 2.25 * u * math.sin(a),
          );
          canvas.drawCircle(
            node,
            2.1,
            Paint()..color = color.withValues(alpha: (0.9 * boost).clamp(0.0, 1.0)),
          );
        }

      case 2:
        // DISCIPLINE -> Spine / central skeletal frame
        final spineTop = Offset(cx, topY + 17.5 * u);
        final spineBottom = Offset(cx, topY + 53.5 * u);

        // Soft vertical energy aura along the spine
        canvas.drawLine(
          spineTop,
          spineBottom,
          Paint()
            ..color = color.withValues(alpha: (0.48 * boost).clamp(0.0, 0.9))
            ..strokeWidth = 9.0 * u * 0.35
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        );

        // Crisp central spinal column
        canvas.drawLine(spineTop, spineBottom, linePaint(2.0, 0.95));

        // Glowing vertebrae diamonds
        for (var i = 0; i < 8; i++) {
          final vy = topY + (20.0 + i * 4.4) * u;
          final w = (i == 1 || i == 2 ? 2.4 : 1.9) * u;
          final diamond = Path()
            ..moveTo(cx, vy - 1.4 * u)
            ..lineTo(cx + w, vy)
            ..lineTo(cx, vy + 1.4 * u)
            ..lineTo(cx - w, vy)
            ..close();
          canvas.drawPath(
            diamond,
            Paint()
              ..color = color.withValues(alpha: (0.85 * boost).clamp(0.0, 1.0)),
          );
        }

        // Shoulder & pelvic structural frame cross-bars
        canvas.drawLine(
          Offset(cx - 11.5 * u, topY + 23.0 * u),
          Offset(cx + 11.5 * u, topY + 23.0 * u),
          linePaint(1.6, 0.85),
        );
        final pelvis = Path()
          ..moveTo(cx - 8.2 * u, topY + 49.5 * u)
          ..lineTo(cx, topY + 53.8 * u)
          ..lineTo(cx + 8.2 * u, topY + 49.5 * u);
        canvas.drawPath(pelvis, linePaint(1.6, 0.85));

      case 3:
        // SOUL -> Chest / heart core resonance
        final coreCenter = Offset(cx, topY + 30.8 * u);
        final coreRadius = 15.0 * u;

        canvas.drawCircle(
          coreCenter,
          coreRadius,
          Paint()
            ..shader = RadialGradient(
              colors: [
                color.withValues(alpha: (0.72 * boost).clamp(0.0, 0.95)),
                color.withValues(alpha: (0.24 * boost).clamp(0.0, 0.5)),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: coreCenter, radius: coreRadius)),
        );

        // Inner radiant spirit diamond + concentric pulse rings
        final ringR = (5.4 + 0.7 * breath) * u;
        canvas.drawCircle(coreCenter, ringR, linePaint(1.4, 0.85));
        canvas.drawCircle(coreCenter, ringR * 1.55, linePaint(1.0, 0.45));

        final crystal = Path()
          ..moveTo(coreCenter.dx, coreCenter.dy - 4.4 * u)
          ..lineTo(coreCenter.dx + 3.2 * u, coreCenter.dy)
          ..lineTo(coreCenter.dx, coreCenter.dy + 5.0 * u)
          ..lineTo(coreCenter.dx - 3.2 * u, coreCenter.dy)
          ..close();
        canvas.drawPath(crystal, bloomPaint(6, 0.85));
        canvas.drawPath(
          crystal,
          Paint()
            ..color = Colors.white.withValues(alpha: (0.85 * boost).clamp(0.0, 1.0)),
        );

      default:
        // 5TH ATTRIBUTE (ACHIEVEMENT) -> Legs / stride + kinetic outer aura shell
        canvas.save();
        canvas.clipPath(bodyPath);
        for (final s in [-1.0, 1.0]) {
          final thighCenter = Offset(cx + s * 6.8 * u, topY + 66 * u);
          final calfCenter = Offset(cx + s * 7.4 * u, topY + 84 * u);
          for (final pt in [thighCenter, calfCenter]) {
            canvas.drawCircle(
              pt,
              10.5 * u,
              Paint()
                ..shader = RadialGradient(
                  colors: [
                    color.withValues(alpha: (0.62 * boost).clamp(0.0, 0.92)),
                    color.withValues(alpha: (0.18 * boost).clamp(0.0, 0.42)),
                    Colors.transparent,
                  ],
                ).createShader(Rect.fromCircle(center: pt, radius: 10.5 * u)),
            );
          }

          final legEnergy = Path()
            ..moveTo(cx + s * 6.2 * u, topY + 54 * u)
            ..quadraticBezierTo(
              cx + s * 8.2 * u,
              topY + 66 * u,
              cx + s * 7.2 * u,
              topY + 75 * u,
            )
            ..quadraticBezierTo(
              cx + s * 8.4 * u,
              topY + 85 * u,
              cx + s * 7.5 * u,
              topY + 97 * u,
            );
          canvas.drawPath(legEnergy, linePaint(3.0, 0.4)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
          canvas.drawPath(legEnergy, linePaint(1.5, 0.95));
        }
        canvas.restore();

        // Luminous outer aura outline enveloping the entire character
        canvas.drawPath(
          bodyPath,
          Paint()
            ..color = color.withValues(alpha: (0.52 * boost * pulseFactor).clamp(0.0, 0.9))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5.5
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
        );
        canvas.drawPath(
          bodyPath,
          linePaint(1.6, 0.88),
        );
    }
  }

  Offset _focalPointForSlot(double cx, double topY, double u, int slot) {
    return switch (slot) {
      0 => Offset(cx, topY + 31 * u), // Strength: upper torso / arms
      1 => Offset(cx, topY + 9 * u), // Intelligence: head / brain
      2 => Offset(cx, topY + 35 * u), // Discipline: spine center
      3 => Offset(cx, topY + 31 * u), // Soul: chest core
      _ => Offset(cx, topY + 72 * u), // 5th: legs / stride
    };
  }

  void _drawCompletionShockwave({
    required Canvas canvas,
    required double cx,
    required double topY,
    required double baseY,
    required double unit,
    required int slot,
    required Color color,
    required double progress,
    required double surge,
  }) {
    final focal = _focalPointForSlot(cx, topY, unit, slot);

    // Primary expanding radial shockwave ring
    final ring1Progress = Curves.easeOutCubic.transform(progress);
    final ring1Radius = unit * (6 + ring1Progress * 46);
    final ring1Alpha = ((1.0 - ring1Progress) * 0.92).clamp(0.0, 1.0);

    canvas.drawCircle(
      focal,
      ring1Radius,
      Paint()
        ..color = color.withValues(alpha: ring1Alpha * 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.0 * (1.0 - ring1Progress * 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(
      focal,
      ring1Radius,
      Paint()
        ..color = Colors.white.withValues(alpha: ring1Alpha * 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * (1.0 - ring1Progress * 0.5),
    );

    // Secondary delayed echo ring
    if (progress > 0.16) {
      final ring2Progress =
          Curves.easeOutCubic.transform(((progress - 0.16) / 0.84).clamp(0.0, 1.0));
      final ring2Radius = unit * (4 + ring2Progress * 36);
      final ring2Alpha = ((1.0 - ring2Progress) * 0.72).clamp(0.0, 1.0);
      canvas.drawCircle(
        focal,
        ring2Radius,
        Paint()
          ..color = color.withValues(alpha: ring2Alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }

    // Core flash bloom at the illuminated region
    canvas.drawCircle(
      focal,
      unit * (14 + surge * 8),
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: surge * 0.42),
            color.withValues(alpha: surge * 0.5),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: focal, radius: unit * (14 + surge * 8)),
        ),
    );

    // Upward energy surge streaks around the silhouette
    final streakPaint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.8;
    for (var i = 0; i < 6; i++) {
      final offsetRatio = (i - 2.5) / 2.5; // -1 .. +1
      final x = cx + offsetRatio * unit * 22;
      final startY = baseY - (progress * unit * 78) - (i % 3) * unit * 6;
      final len = unit * (10 + surge * 8);
      streakPaint.color = color.withValues(alpha: (surge * 0.68).clamp(0.0, 1.0));
      canvas.drawLine(
        Offset(x, startY),
        Offset(x, startY - len),
        streakPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AnatomicalCharacterPainter oldDelegate) {
    return oldDelegate.pulse != pulse ||
        oldDelegate.aura.id != aura.id ||
        oldDelegate.highlightedSlot != highlightedSlot ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.highlightIntensity != highlightIntensity ||
        oldDelegate.shockwaveSlot != shockwaveSlot ||
        oldDelegate.shockwaveColor != shockwaveColor ||
        oldDelegate.shockwaveProgress != shockwaveProgress ||
        oldDelegate.effectsEnabled != effectsEnabled;
  }
}
