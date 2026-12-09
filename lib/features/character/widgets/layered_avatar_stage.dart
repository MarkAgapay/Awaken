import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/cosmetic_item.dart';
import '../../../data/models/system_settings.dart';

/// Layered 2D anime-fantasy character avatar display that dynamically updates
/// across 5 visual layers as Weapon, Attire, Mantle, and Aura cosmetics change.
class LayeredAvatarStage extends StatefulWidget {
  const LayeredAvatarStage({
    super.key,
    required this.auraColor,
    required this.characterLevel,
    required this.settings,
    this.equippedWeapon,
    this.equippedAttire,
    this.equippedMantle,
    this.equippedAura,
  });

  final Color auraColor;
  final int characterLevel;
  final SystemSettings settings;
  final CosmeticItem? equippedWeapon;
  final CosmeticItem? equippedAttire;
  final CosmeticItem? equippedMantle;
  final CosmeticItem? equippedAura;

  @override
  State<LayeredAvatarStage> createState() => _LayeredAvatarStageState();
}

class _LayeredAvatarStageState extends State<LayeredAvatarStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  bool get _animate =>
      widget.settings.visualEffectsEnabled && !widget.settings.reducedMotion;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    if (_animate) _pulseController.repeat();
  }

  @override
  void didUpdateWidget(covariant LayeredAvatarStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_animate && !_pulseController.isAnimating) {
      _pulseController.repeat();
    } else if (!_animate && _pulseController.isAnimating) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 224,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: RadialGradient(
          center: const Alignment(0, -0.05),
          radius: 0.9,
          colors: [
            widget.auraColor.withValues(alpha: 0.16),
            const Color(0xFF0A1428),
            AppColors.abyss,
          ],
        ),
        border: Border.all(
          color: widget.auraColor.withValues(alpha: 0.35),
          width: 1.0,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              return CustomPaint(
                painter: _LayeredHunterPainter(
                  pulse: _animate ? _pulseController.value : 0.25,
                  auraColor: widget.auraColor,
                  characterLevel: widget.characterLevel,
                  weaponId: widget.equippedWeapon?.id,
                  weaponColor: widget.equippedWeapon?.accentColor ?? widget.auraColor,
                  attireId: widget.equippedAttire?.id,
                  attireColor: widget.equippedAttire?.accentColor ?? AppColors.electricBlue,
                  mantleId: widget.equippedMantle?.id,
                  mantleColor: widget.equippedMantle?.accentColor ?? widget.auraColor,
                  hasAura: widget.equippedAura != null,
                ),
                size: Size.infinite,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LayeredHunterPainter extends CustomPainter {
  const _LayeredHunterPainter({
    required this.pulse,
    required this.auraColor,
    required this.characterLevel,
    required this.weaponId,
    required this.weaponColor,
    required this.attireId,
    required this.attireColor,
    required this.mantleId,
    required this.mantleColor,
    required this.hasAura,
  });

  final double pulse;
  final Color auraColor;
  final int characterLevel;
  final String? weaponId;
  final Color weaponColor;
  final String? attireId;
  final Color attireColor;
  final String? mantleId;
  final Color mantleColor;
  final bool hasAura;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final baseY = size.height * 0.87;
    final breath = math.sin(pulse * math.pi * 2);

    // -------------------------------------------------------------------------
    // LAYER 1: Aura & Holographic Floor Pedestal
    // -------------------------------------------------------------------------
    _drawPedestalAndAura(canvas, size, cx, baseY, breath);

    // -------------------------------------------------------------------------
    // LAYER 2: Mantle / Cloak (behind hunter silhouette)
    // -------------------------------------------------------------------------
    if (mantleId != null) {
      _drawMantle(canvas, size, cx, baseY, breath);
    }

    // -------------------------------------------------------------------------
    // LAYER 3: Hunter Silhouette & Equipped Attire
    // -------------------------------------------------------------------------
    _drawHunterAndAttire(canvas, size, cx, baseY, breath);

    // -------------------------------------------------------------------------
    // LAYER 4: Equipped Weapon Silhouette
    // -------------------------------------------------------------------------
    if (weaponId != null) {
      _drawWeapon(canvas, size, cx, baseY, breath);
    }
  }

  void _drawPedestalAndAura(
    Canvas canvas,
    Size size,
    double cx,
    double baseY,
    double breath,
  ) {
    final auraIntensity = hasAura ? 1.0 : 0.35;

    // Pedestal glowing ellipse rings
    final outerRect = Rect.fromCenter(
      center: Offset(cx, baseY),
      width: size.width * 0.72,
      height: 22,
    );
    final innerRect = Rect.fromCenter(
      center: Offset(cx, baseY),
      width: size.width * 0.48,
      height: 13,
    );

    canvas.drawOval(
      outerRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            auraColor.withValues(alpha: 0.3 * auraIntensity),
            Colors.transparent,
          ],
        ).createShader(outerRect),
    );
    canvas.drawOval(
      outerRect,
      Paint()
        ..color = auraColor.withValues(alpha: 0.45 * auraIntensity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawOval(
      innerRect,
      Paint()
        ..color = auraColor.withValues(alpha: 0.75 * auraIntensity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Subtle rising aura pillar + back halo ring when an Aura cosmetic is active
    if (hasAura) {
      final haloRadius = size.width * (0.28 + 0.015 * breath);
      final haloCenter = Offset(cx, size.height * 0.39);

      canvas.drawCircle(
        haloCenter,
        haloRadius,
        Paint()
          ..color = auraColor.withValues(alpha: 0.16 + 0.06 * breath)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      final arcRect = Rect.fromCircle(center: haloCenter, radius: haloRadius * 1.14);
      final sweepStart = pulse * math.pi * 2;
      canvas.drawArc(
        arcRect,
        sweepStart,
        math.pi * 0.45,
        false,
        Paint()
          ..color = auraColor.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawArc(
        arcRect,
        sweepStart + math.pi,
        math.pi * 0.45,
        false,
        Paint()
          ..color = auraColor.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );

      // Rising energy wisps
      final wispPaint = Paint()..color = auraColor.withValues(alpha: 0.5);
      for (var i = 0; i < 4; i++) {
        final phase = (pulse + i * 0.25) % 1.0;
        final xOff = (i.isEven ? -1 : 1) * (18 + i * 7);
        final yPos = baseY - (phase * size.height * 0.65);
        final alpha = (1.0 - phase) * 0.65;
        wispPaint.color = auraColor.withValues(alpha: alpha);
        canvas.drawCircle(Offset(cx + xOff, yPos), 1.8, wispPaint);
      }
    }
  }

  void _drawMantle(
    Canvas canvas,
    Size size,
    double cx,
    double baseY,
    double breath,
  ) {
    final sway = breath * 3.5;
    final shoulderY = size.height * 0.33;
    final wideSpread = mantleId == 'cos_cloak_apex_banner' ||
        mantleId == 'cos_cloak_monolith_cloak';
    final spread = wideSpread ? 46.0 : 38.0;

    final capePath = Path()
      ..moveTo(cx - 20, shoulderY)
      ..quadraticBezierTo(
        cx - spread - 4 + sway,
        size.height * 0.62,
        cx - spread + sway,
        baseY - 6,
      )
      ..quadraticBezierTo(
        cx - 12 + sway * 0.5,
        baseY - 12,
        cx,
        baseY - 4,
      )
      ..quadraticBezierTo(
        cx + 12 + sway * 0.5,
        baseY - 12,
        cx + spread + sway,
        baseY - 6,
      )
      ..quadraticBezierTo(
        cx + spread + 4 + sway,
        size.height * 0.62,
        cx + 20,
        shoulderY,
      )
      ..close();

    canvas.drawPath(
      capePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(AppColors.surfaceRpg, mantleColor, 0.26)!,
            AppColors.abyss.withValues(alpha: 0.94),
          ],
        ).createShader(Rect.fromLTWH(cx - spread, shoulderY, spread * 2, baseY - shoulderY)),
    );

    // Luminous trim edge on the mantle
    canvas.drawPath(
      capePath,
      Paint()
        ..color = mantleColor.withValues(alpha: 0.68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _drawHunterAndAttire(
    Canvas canvas,
    Size size,
    double cx,
    double baseY,
    double breath,
  ) {
    final headCenterY = size.height * 0.22;
    final shoulderY = size.height * 0.33;
    final waistY = size.height * 0.54;
    final kneeY = size.height * 0.72;

    final hasAttire = attireId != null;
    final trimColor = hasAttire ? attireColor : auraColor.withValues(alpha: 0.75);
    final bodyBase = hasAttire
        ? Color.lerp(const Color(0xFF0E1B33), attireColor, 0.16)!
        : const Color(0xFF10192D);

    // Legs / boots silhouette
    final legsPath = Path()
      ..moveTo(cx - 12, waistY)
      ..lineTo(cx - 16, baseY - 2)
      ..lineTo(cx - 5, baseY - 2)
      ..lineTo(cx - 2, kneeY - 6)
      ..lineTo(cx + 2, kneeY - 6)
      ..lineTo(cx + 5, baseY - 2)
      ..lineTo(cx + 16, baseY - 2)
      ..lineTo(cx + 12, waistY)
      ..close();

    canvas.drawPath(legsPath, Paint()..color = const Color(0xFF0B1222));

    // Long coat / torso attire silhouette
    final coatFlair = hasAttire ? 26.0 : 15.0;
    final coatBottom = hasAttire ? baseY - 14 : waistY + 12;
    final torsoPath = Path()
      ..moveTo(cx - 22, shoulderY + 3)
      ..lineTo(cx - 11, shoulderY - 5)
      ..lineTo(cx + 11, shoulderY - 5)
      ..lineTo(cx + 22, shoulderY + 3)
      ..lineTo(cx + 16, waistY)
      ..lineTo(cx + coatFlair, coatBottom)
      ..lineTo(cx + 4, coatBottom - 10)
      ..lineTo(cx, waistY + 6)
      ..lineTo(cx - 4, coatBottom - 10)
      ..lineTo(cx - coatFlair, coatBottom)
      ..lineTo(cx - 16, waistY)
      ..close();

    canvas.drawPath(torsoPath, Paint()..color = bodyBase);
    canvas.drawPath(
      torsoPath,
      Paint()
        ..color = trimColor.withValues(alpha: hasAttire ? 0.8 : 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = hasAttire ? 1.5 : 1.1,
    );

    // Attire-specific shoulder armor / collar accents
    if (attireId == 'cos_armor_warden_platecoat' ||
        attireId == 'cos_armor_sovereign_regalia') {
      final pauldronPaint = Paint()
        ..color = trimColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.fill;
      final pauldronStroke = Paint()
        ..color = trimColor.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;

      final leftPauldron = Path()
        ..moveTo(cx - 27, shoulderY + 8)
        ..quadraticBezierTo(cx - 24, shoulderY - 6, cx - 10, shoulderY - 4)
        ..lineTo(cx - 16, shoulderY + 9)
        ..close();
      final rightPauldron = Path()
        ..moveTo(cx + 27, shoulderY + 8)
        ..quadraticBezierTo(cx + 24, shoulderY - 6, cx + 10, shoulderY - 4)
        ..lineTo(cx + 16, shoulderY + 9)
        ..close();

      canvas.drawPath(leftPauldron, pauldronPaint);
      canvas.drawPath(leftPauldron, pauldronStroke);
      canvas.drawPath(rightPauldron, pauldronPaint);
      canvas.drawPath(rightPauldron, pauldronStroke);
    }

    // Glowing chest energy seam / core rune
    final coreY = shoulderY + 18;
    final corePath = Path()
      ..moveTo(cx, coreY - 6)
      ..lineTo(cx + 5, coreY)
      ..lineTo(cx, coreY + 8)
      ..lineTo(cx - 5, coreY)
      ..close();
    canvas.drawPath(
      corePath,
      Paint()..color = trimColor.withValues(alpha: 0.85),
    );

    // High dark-anime collar behind neck
    final collarPath = Path()
      ..moveTo(cx - 12, shoulderY - 2)
      ..lineTo(cx - 14, headCenterY + 7)
      ..lineTo(cx, shoulderY + 3)
      ..lineTo(cx + 14, headCenterY + 7)
      ..lineTo(cx + 12, shoulderY - 2)
      ..close();
    canvas.drawPath(collarPath, Paint()..color = const Color(0xFF0A1121));
    canvas.drawPath(
      collarPath,
      Paint()
        ..color = trimColor.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Stylized Hunter Head & Spiky Anime Hair Silhouette
    canvas.drawCircle(
      Offset(cx, headCenterY),
      11.5,
      Paint()..color = const Color(0xFF10192D),
    );
    final hairPath = Path()
      ..moveTo(cx - 12, headCenterY + 1)
      ..lineTo(cx - 15, headCenterY - 7)
      ..lineTo(cx - 8, headCenterY - 12)
      ..lineTo(cx - 4, headCenterY - 17)
      ..lineTo(cx + 2, headCenterY - 13)
      ..lineTo(cx + 9, headCenterY - 16)
      ..lineTo(cx + 14, headCenterY - 8)
      ..lineTo(cx + 12, headCenterY + 2)
      ..quadraticBezierTo(cx, headCenterY - 5, cx - 12, headCenterY + 1)
      ..close();
    canvas.drawPath(hairPath, Paint()..color = const Color(0xFF080E1B));
    canvas.drawPath(
      hairPath,
      Paint()
        ..color = auraColor.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Subtle glowing hunter eyes
    final eyeGlow = Paint()
      ..color = auraColor.withValues(alpha: 0.9 + 0.1 * breath);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - 4.2, headCenterY + 1.5),
        width: 4.0,
        height: 1.8,
      ),
      eyeGlow,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + 4.2, headCenterY + 1.5),
        width: 4.0,
        height: 1.8,
      ),
      eyeGlow,
    );
  }

  void _drawWeapon(
    Canvas canvas,
    Size size,
    double cx,
    double baseY,
    double breath,
  ) {
    final floatY = breath * 3.0;
    final stroke = Paint()
      ..color = weaponColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = weaponColor.withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;
    final glow = Paint()
      ..color = weaponColor.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;

    switch (weaponId) {
      case 'cos_weapon_chronicle_grimoire':
        // Floating holographic codex beside the character
        final bookCenter = Offset(cx + 38, size.height * 0.44 + floatY);
        final bookPath = Path()
          ..moveTo(bookCenter.dx - 13, bookCenter.dy - 7)
          ..quadraticBezierTo(
            bookCenter.dx - 5,
            bookCenter.dy - 12,
            bookCenter.dx,
            bookCenter.dy - 6,
          )
          ..quadraticBezierTo(
            bookCenter.dx + 5,
            bookCenter.dy - 12,
            bookCenter.dx + 13,
            bookCenter.dy - 7,
          )
          ..lineTo(bookCenter.dx + 11, bookCenter.dy + 9)
          ..quadraticBezierTo(
            bookCenter.dx + 4,
            bookCenter.dy + 5,
            bookCenter.dx,
            bookCenter.dy + 9,
          )
          ..quadraticBezierTo(
            bookCenter.dx - 4,
            bookCenter.dy + 5,
            bookCenter.dx - 11,
            bookCenter.dy + 9,
          )
          ..close();
        canvas.drawPath(bookPath, glow);
        canvas.drawPath(bookPath, fill);
        canvas.drawPath(bookPath, stroke);
        canvas.drawCircle(
          Offset(bookCenter.dx, bookCenter.dy - 16),
          3.2,
          Paint()..color = weaponColor,
        );

      case 'cos_weapon_titan_greatsword':
        // Colossal forged greatsword angled behind/beside right shoulder
        final blade = Path()
          ..moveTo(cx + 34, size.height * 0.14 + floatY)
          ..lineTo(cx + 42, size.height * 0.24 + floatY)
          ..lineTo(cx + 31, size.height * 0.72 + floatY)
          ..lineTo(cx + 22, size.height * 0.70 + floatY)
          ..lineTo(cx + 28, size.height * 0.23 + floatY)
          ..close();
        canvas.drawPath(blade, glow);
        canvas.drawPath(blade, fill);
        canvas.drawPath(blade, stroke);
        // Crossguard
        canvas.drawLine(
          Offset(cx + 16, size.height * 0.70 + floatY),
          Offset(cx + 38, size.height * 0.73 + floatY),
          stroke,
        );

      case 'cos_weapon_sovereign_lance':
      case 'cos_weapon_sovereign_halberd':
        // Tall ceremonial polearm / halberd
        final top = Offset(cx + 36, size.height * 0.1 + floatY);
        final bottom = Offset(cx + 25, baseY - 6);
        canvas.drawLine(top, bottom, glow);
        canvas.drawLine(top, bottom, stroke);
        final head = Path()
          ..moveTo(top.dx, top.dy - 6)
          ..lineTo(top.dx + 8, top.dy + 16)
          ..lineTo(top.dx - 2, top.dy + 22)
          ..lineTo(top.dx - 9, top.dy + 14)
          ..close();
        canvas.drawPath(head, fill);
        canvas.drawPath(head, stroke);

      default:
        // Cobalt Edge: Sleek twin hunter daggers on both sides
        final rightDagger = Path()
          ..moveTo(cx + 34, size.height * 0.42 + floatY)
          ..lineTo(cx + 40, size.height * 0.56 + floatY)
          ..lineTo(cx + 31, size.height * 0.67 + floatY)
          ..lineTo(cx + 30, size.height * 0.52 + floatY)
          ..close();
        final leftDagger = Path()
          ..moveTo(cx - 34, size.height * 0.44 - floatY)
          ..lineTo(cx - 40, size.height * 0.58 - floatY)
          ..lineTo(cx - 31, size.height * 0.69 - floatY)
          ..lineTo(cx - 30, size.height * 0.54 - floatY)
          ..close();
        canvas.drawPath(rightDagger, glow);
        canvas.drawPath(rightDagger, fill);
        canvas.drawPath(rightDagger, stroke);
        canvas.drawPath(leftDagger, glow);
        canvas.drawPath(leftDagger, fill);
        canvas.drawPath(leftDagger, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _LayeredHunterPainter oldDelegate) {
    return oldDelegate.pulse != pulse ||
        oldDelegate.auraColor != auraColor ||
        oldDelegate.weaponId != weaponId ||
        oldDelegate.attireId != attireId ||
        oldDelegate.mantleId != mantleId ||
        oldDelegate.hasAura != hasAura;
  }
}
