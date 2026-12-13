import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/progression_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/aura_style.dart';
import '../../../data/models/character_attribute.dart';
import '../../../data/models/system_settings.dart';
import 'anatomical_body_geometry.dart';

/// Maps a [CharacterAttribute] to one of the 5 anatomical body-region slots:
/// - `0`: Strength (pectorals, deltoids, arms, abdominal core)
/// - `1`: Intelligence (cranial neural lattice & glowing eyes)
/// - `2`: Discipline (spinal column, central axis & posture frame)
/// - `3`: Soul (central chest/heart core reactor & inner spirit channels)
/// - `4`: 5th Attribute (quadriceps, calves & lower-body kinetic lines)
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

/// Immutable seed data for one slot in the pre-allocated rising aura particle pool.
class _ParticleSeed {
  const _ParticleSeed({
    required this.xSpread,
    required this.phaseOffset,
    required this.speed,
    required this.swayAmp,
    required this.swayFreq,
    required this.radius,
    required this.streakLength,
    required this.useSecondary,
  });

  final double xSpread; // Normalized -1.0 .. 1.0 horizontal spread
  final double phaseOffset; // 0.0 .. 1.0
  final double speed; // Multiplier on rise rate
  final double swayAmp; // Horizontal sine sway in normalized units
  final double swayFreq; // Cycles per rise
  final double radius; // Base dot radius
  final double streakLength; // Vertical energy tail length
  final bool useSecondary;
}

/// High-detail procedural anatomical System character stage with:
/// - Locked aspect-ratio symmetrical athletic vector figure (3 isolated layers)
/// - Internal skeletal & meridian energy network scaling with attribute levels
/// - 5 distinct anatomical highlight zones with multi-pass bloom & selection dimming
/// - Continuous breathing idle loop & rank-scaled procedural rising aura particles
/// - Meridian-traveling task-completion shockwave & upward ember burst
class AnatomicalAvatarStage extends StatefulWidget {
  const AnatomicalAvatarStage({
    super.key,
    required this.activeAura,
    required this.characterLevel,
    required this.attributes,
    required this.settings,
    this.selectedAttribute,
    this.shockwaveTrigger = 0,
    this.shockwaveColor,
    this.shockwaveSlot,
    this.penaltyTrigger = 0,
    this.penaltySlot,
    this.isAuraFractured = false,
    this.onCharacterTap,
  });

  static const int maxAmbientParticles = 42;
  static const int minAmbientParticles = 6;

  /// Monotonic sqrt-weighted attribute luminosity factor (`0.12` at Lv. 1 -> `1.0` at Lv. 30+)
  /// so both early level-ups and de-leveling visibly change zone brightness.
  static double attributeGlowFactor(int level) {
    final safe = level < 1 ? 1 : level;
    final norm = ((safe - 1) / 29.0).clamp(0.0, 1.0);
    return 0.12 + math.sqrt(norm) * 0.88;
  }

  /// Overall character aura power factor (`0.0` at Lv. 1 -> `1.0` at Lv. 50+)
  /// combining rank tier and sqrt-weighted character level.
  static double characterPowerScale(int characterLevel) {
    final safe = characterLevel < 1 ? 1 : characterLevel;
    final current = ProgressionConfig.rankTierForLevel(safe);
    final idx = ProgressionConfig.rankTiers.indexWhere(
      (t) => t.code == current.code,
    );
    final rankRatio = ((idx < 0 ? 0 : idx) / 5.0).clamp(0.0, 1.0);
    final levelRatio = math.sqrt(((safe - 1) / 49.0).clamp(0.0, 1.0));
    return (rankRatio * 0.45 + levelRatio * 0.55).clamp(0.0, 1.0);
  }

  /// Active rising ambient particle count derived from [characterLevel].
  static int ambientParticleCount(int characterLevel) {
    final scale = characterPowerScale(characterLevel);
    return (minAmbientParticles +
            (scale * (maxAmbientParticles - minAmbientParticles)).round())
        .clamp(minAmbientParticles, maxAmbientParticles);
  }

  final AuraStyle activeAura;
  final int characterLevel;
  final List<CharacterAttribute> attributes;
  final SystemSettings settings;
  final CharacterAttribute? selectedAttribute;

  /// Monotonically increasing counter that fires the meridian shockwave & ember burst.
  final int shockwaveTrigger;
  final Color? shockwaveColor;
  final int? shockwaveSlot;

  /// Monotonically increasing counter that fires the red penalty flicker/dim pulse.
  final int penaltyTrigger;
  final int? penaltySlot;

  /// When true (after 2+ consecutive slips), ambient aura particles & rim
  /// flicker crimson until the player completes a task to stabilize.
  final bool isAuraFractured;

  /// Called when the user taps directly on the centered anatomical figure.
  final VoidCallback? onCharacterTap;

  @override
  State<AnatomicalAvatarStage> createState() => _AnatomicalAvatarStageState();
}

class _AnatomicalAvatarStageState extends State<AnatomicalAvatarStage>
    with TickerProviderStateMixin {
  static const int _maxAmbientParticles =
      AnatomicalAvatarStage.maxAmbientParticles;
  static const int _burstParticleCount = 18;

  late final List<_ParticleSeed> _ambientPool;
  late final List<_ParticleSeed> _burstPool;

  late final AnimationController _ambientController;
  late final AnimationController _selectionController;
  late final AnimationController _shockwaveController;
  late final AnimationController _penaltyController;

  AnatomicalBodyGeometry? _cachedGeometry;
  int? _displayedSlot;
  Color _displayedColor = AppColors.cyan;
  int? _activePenaltySlot;

  bool get _animateAmbient =>
      widget.settings.visualEffectsEnabled && !widget.settings.reducedMotion;

  @override
  void initState() {
    super.initState();

    // Pre-allocate deterministic particle pools once (zero per-frame allocations)
    final rng = math.Random(1337);
    _ambientPool = List.generate(_maxAmbientParticles, (i) {
      return _ParticleSeed(
        xSpread: (rng.nextDouble() * 2.0) - 1.0,
        phaseOffset: (i / _maxAmbientParticles + rng.nextDouble() * 0.08) % 1.0,
        speed: 0.72 + rng.nextDouble() * 0.65,
        swayAmp: 1.5 + rng.nextDouble() * 4.0,
        swayFreq: 1.0 + rng.nextDouble() * 1.4,
        radius: 1.2 + rng.nextDouble() * 1.7,
        streakLength: 4.0 + rng.nextDouble() * 9.0,
        useSecondary: i % 3 == 0,
      );
    });

    final burstRng = math.Random(7331);
    _burstPool = List.generate(_burstParticleCount, (i) {
      return _ParticleSeed(
        xSpread: (burstRng.nextDouble() * 2.0) - 1.0,
        phaseOffset: burstRng.nextDouble() * 0.16,
        speed: 0.9 + burstRng.nextDouble() * 0.85,
        swayAmp: 2.0 + burstRng.nextDouble() * 5.0,
        swayFreq: 1.5 + burstRng.nextDouble() * 1.5,
        radius: 1.6 + burstRng.nextDouble() * 1.8,
        streakLength: 10.0 + burstRng.nextDouble() * 14.0,
        useSecondary: i.isOdd,
      );
    });

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
    if (_animateAmbient) {
      _ambientController.repeat();
    }

    _selectionController = AnimationController(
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

    _penaltyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didUpdateWidget(covariant AnatomicalAvatarStage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (_animateAmbient && !_ambientController.isAnimating) {
      _ambientController.repeat();
    } else if (!_animateAmbient && _ambientController.isAnimating) {
      _ambientController.stop();
    }

    final nextAttr = widget.selectedAttribute;
    if (nextAttr != null) {
      final nextSlot = anatomicalSlotForAttribute(nextAttr);
      final changed =
          nextSlot != _displayedSlot || nextAttr.color != _displayedColor;
      _displayedSlot = nextSlot;
      _displayedColor = nextAttr.color;
      if (changed) {
        _selectionController.forward(from: 0.25);
      } else if (_selectionController.status != AnimationStatus.completed &&
          _selectionController.status != AnimationStatus.forward) {
        _selectionController.forward();
      }
    } else if (oldWidget.selectedAttribute != null) {
      _selectionController.reverse();
    }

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

    if (widget.penaltyTrigger != oldWidget.penaltyTrigger &&
        widget.penaltyTrigger > 0) {
      _activePenaltySlot = widget.penaltySlot ?? _displayedSlot;
      _penaltyController.duration = widget.settings.reducedMotion
          ? const Duration(milliseconds: 450)
          : const Duration(milliseconds: 900);
      _penaltyController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _selectionController.dispose();
    _shockwaveController.dispose();
    _penaltyController.dispose();
    super.dispose();
  }

  AnatomicalBodyGeometry _geometryFor(Size figureSize) {
    final existing = _cachedGeometry;
    if (existing != null && existing.size == figureSize) {
      return existing;
    }
    final built = AnatomicalBodyGeometry.forSize(figureSize);
    _cachedGeometry = built;
    return built;
  }

  @override
  Widget build(BuildContext context) {
    final merged = Listenable.merge([
      _ambientController,
      _selectionController,
      _shockwaveController,
      _penaltyController,
    ]);

    // Map attributes cleanly by anatomical slot (0..4)
    final slotAttributes = <int, CharacterAttribute>{};
    for (final attr in widget.attributes) {
      slotAttributes[anatomicalSlotForAttribute(attr)] = attr;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final stageW = constraints.maxWidth;
        final stageH = constraints.maxHeight;
        if (stageW <= 0 || stageH <= 0) return const SizedBox.shrink();

        // Compute locked 0.56 aspect-ratio dimensions for the symmetrical figure
        const figureAspect = 0.56;
        double figW = stageH * figureAspect;
        double figH = stageH;
        if (figW > stageW) {
          figW = stageW;
          figH = figW / figureAspect;
        }
        final figureSize = Size(figW, figH);
        final geometry = _geometryFor(figureSize);

        return AnimatedBuilder(
          animation: merged,
          builder: (context, _) {
            final cycle = _animateAmbient ? _ambientController.value : 0.22;
            final selectionMix =
                Curves.easeOutCubic.transform(_selectionController.value);
            final shockwaveProgress = (_shockwaveController.isAnimating ||
                    (_shockwaveController.value > 0 &&
                        _shockwaveController.value < 1))
                ? _shockwaveController.value
                : 0.0;
            final penaltyProgress = (_penaltyController.isAnimating ||
                    (_penaltyController.value > 0 &&
                        _penaltyController.value < 1))
                ? _penaltyController.value
                : 0.0;

            return Stack(
              alignment: Alignment.center,
              children: [
                // Background Layer (Full-bleed Aura Pedestal + Rising Particle Pool)
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _AuraAndParticlesPainter(
                        cycle: cycle,
                        aura: widget.activeAura,
                        characterLevel: widget.characterLevel,
                        figureSize: figureSize,
                        geometry: geometry,
                        selectedColor: _displayedColor,
                        selectionMix: selectionMix,
                        shockwaveSlot: widget.shockwaveSlot ?? _displayedSlot,
                        shockwaveColor: widget.shockwaveColor ?? _displayedColor,
                        shockwaveProgress: shockwaveProgress,
                        penaltyProgress: penaltyProgress,
                        isAuraFractured: widget.isAuraFractured,
                        ambientPool: _ambientPool,
                        burstPool: _burstPool,
                        effectsEnabled: widget.settings.visualEffectsEnabled,
                        animateParticles: _animateAmbient,
                      ),
                    ),
                  ),
                ),

                // Foreground Layer (Locked Aspect-Ratio Symmetrical Vector Figure + Tap Hitbox)
                GestureDetector(
                  key: const ValueKey('anatomical_character_hitbox'),
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onCharacterTap,
                  child: RepaintBoundary(
                    child: SizedBox(
                      width: figW,
                      height: figH,
                      child: CustomPaint(
                        painter: _AnatomicalFigurePainter(
                          cycle: cycle,
                          aura: widget.activeAura,
                          characterLevel: widget.characterLevel,
                          geometry: geometry,
                          slotAttributes: slotAttributes,
                          selectedSlot: _displayedSlot,
                          selectedColor: _displayedColor,
                          selectionMix: selectionMix,
                          shockwaveSlot: widget.shockwaveSlot ?? _displayedSlot,
                          shockwaveColor:
                              widget.shockwaveColor ?? _displayedColor,
                          shockwaveProgress: shockwaveProgress,
                          penaltySlot: _activePenaltySlot ?? _displayedSlot,
                          penaltyProgress: penaltyProgress,
                          isAuraFractured: widget.isAuraFractured,
                          effectsEnabled: widget.settings.visualEffectsEnabled,
                          animateBreath: _animateAmbient,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Background layer rendering the holographic pedestal, active Aura geometry,
/// rank-scaled rising ember/wisp particles, and completion particle burst.
class _AuraAndParticlesPainter extends CustomPainter {
  const _AuraAndParticlesPainter({
    required this.cycle,
    required this.aura,
    required this.characterLevel,
    required this.figureSize,
    required this.geometry,
    required this.selectedColor,
    required this.selectionMix,
    required this.shockwaveSlot,
    required this.shockwaveColor,
    required this.shockwaveProgress,
    required this.penaltyProgress,
    required this.isAuraFractured,
    required this.ambientPool,
    required this.burstPool,
    required this.effectsEnabled,
    required this.animateParticles,
  });

  final double cycle;
  final AuraStyle aura;
  final int characterLevel;
  final Size figureSize;
  final AnatomicalBodyGeometry geometry;
  final Color selectedColor;
  final double selectionMix;
  final int? shockwaveSlot;
  final Color shockwaveColor;
  final double shockwaveProgress;
  final double penaltyProgress;
  final bool isAuraFractured;
  final List<_ParticleSeed> ambientPool;
  final List<_ParticleSeed> burstPool;
  final bool effectsEnabled;
  final bool animateParticles;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final cx = size.width * 0.5;
    final figOffsetY = (size.height - figureSize.height) * 0.5;
    final topY = figOffsetY + geometry.topY;
    final baseY = figOffsetY + geometry.baseY;
    final u = geometry.unit;
    final breath = math.sin(cycle * math.pi * 2);

    final powerScale =
        AnatomicalAvatarStage.characterPowerScale(characterLevel);
    final penaltyDim = penaltyProgress > 0 && penaltyProgress < 1
        ? (1.0 - math.sin(penaltyProgress * math.pi) * 0.45)
        : 1.0;

    // Shockwave envelope
    final double shockSurge;
    if (shockwaveProgress <= 0 || shockwaveProgress >= 1) {
      shockSurge = 0.0;
    } else if (shockwaveProgress < 0.22) {
      shockSurge = Curves.easeOut.transform(shockwaveProgress / 0.22);
    } else {
      shockSurge =
          1.0 - Curves.easeInOut.transform((shockwaveProgress - 0.22) / 0.78);
    }

    // Shift aura primary tint smoothly toward the selected attribute color,
    // or flicker hazard crimson-amber when Fractured Aura is active from consecutive penalties.
    var primary = selectionMix > 0.01
        ? Color.lerp(aura.accentColor, selectedColor, 0.52 * selectionMix)!
        : aura.accentColor;
    var secondary = selectionMix > 0.01
        ? Color.lerp(aura.secondaryColor, selectedColor, 0.32 * selectionMix)!
        : aura.secondaryColor;

    final fractureFlicker = isAuraFractured
        ? (0.55 + 0.45 * math.sin(cycle * math.pi * 12).abs())
        : 0.0;
    if (isAuraFractured) {
      primary = Color.lerp(primary, AppColors.penalty, 0.65 * fractureFlicker)!;
      secondary = Color.lerp(secondary, AppColors.penaltyDeep, 0.72)!;
    }

    final stageCenter = Offset(cx, topY + u * 44);
    final backdropRadius = u * (38 + powerScale * 12 + 1.8 * breath + shockSurge * 9);

    // 1. Ambient atmospheric radial aura glow
    canvas.drawCircle(
      stageCenter,
      backdropRadius * 1.45,
      Paint()
        ..shader = RadialGradient(
          colors: [
            primary.withValues(alpha: 0.14 + powerScale * 0.14 + shockSurge * 0.14),
            secondary.withValues(alpha: 0.05 + powerScale * 0.06 + shockSurge * 0.05),
            Colors.transparent,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(
          Rect.fromCircle(center: stageCenter, radius: backdropRadius * 1.45),
        ),
    );

    // 2. Grounded holographic floor pedestal rings
    final pedY = baseY + u * 0.8;
    final outerRect = Rect.fromCenter(
      center: Offset(cx, pedY),
      width: u * (54 + powerScale * 10),
      height: u * 8.2,
    );
    final innerRect = Rect.fromCenter(
      center: Offset(cx, pedY),
      width: u * 35,
      height: u * 5.0,
    );

    canvas.drawOval(
      outerRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            primary.withValues(alpha: 0.30 + powerScale * 0.18 + shockSurge * 0.2),
            Colors.transparent,
          ],
        ).createShader(outerRect),
    );
    canvas.drawOval(
      outerRect,
      Paint()
        ..color = primary.withValues(alpha: 0.40 + powerScale * 0.25 + shockSurge * 0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25,
    );
    canvas.drawOval(
      innerRect,
      Paint()
        ..color = secondary.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    if (!effectsEnabled) return;

    // 3. Pattern-specific Aura Halo Geometry
    final haloCenter = Offset(cx, topY + u * 36);
    final haloRadius = u * (24 + powerScale * 4.5 + 1.0 * breath);
    final sweep = cycle * math.pi * 2;
    _drawAuraMotif(
      canvas: canvas,
      center: haloCenter,
      radius: haloRadius,
      sweep: sweep,
      breath: breath,
      baseY: baseY,
      u: u,
      primary: primary,
      secondary: secondary,
      powerScale: powerScale,
    );

    // 4. Rank-scaled Rising Procedural Aura Particle Pool (zero allocations)
    final activeCount =
        AnatomicalAvatarStage.ambientParticleCount(characterLevel);
    final speedMultiplier = 0.78 + powerScale * 0.82;
    final particlePaint = Paint()..strokeCap = StrokeCap.round;

    for (var i = 0; i < activeCount; i++) {
      final seed = ambientPool[i];
      final rawPhase = animateParticles
          ? (seed.phaseOffset + cycle * seed.speed * speedMultiplier) % 1.0
          : seed.phaseOffset;
      final fade = math.sin(rawPhase * math.pi).clamp(0.0, 1.0);
      final xBase = cx + seed.xSpread * u * (26 + powerScale * 10);
      final xSway =
          math.sin(rawPhase * math.pi * 2 * seed.swayFreq + i) * seed.swayAmp;
      final px = xBase + xSway;
      final py = baseY - (rawPhase * u * 94);

      final color = isAuraFractured && (i.isEven || fractureFlicker > 0.7)
          ? Color.lerp(
              seed.useSecondary ? secondary : primary,
              AppColors.penalty,
              0.78,
            )!
          : (seed.useSecondary ? secondary : primary);
      final alpha =
          (fade * (0.28 + powerScale * 0.56) * penaltyDim).clamp(0.0, 0.94);

      // Lightweight energy wisp tail (no per-particle blur for 60 FPS)
      particlePaint
        ..color = color.withValues(alpha: alpha * 0.42)
        ..strokeWidth = seed.radius * 0.95;
      canvas.drawLine(
        Offset(px, py),
        Offset(px, py + seed.streakLength * (0.7 + powerScale * 0.6)),
        particlePaint,
      );

      // Soft outer halo dot + crisp bright ember core
      canvas.drawCircle(
        Offset(px, py),
        seed.radius * 1.9,
        Paint()..color = color.withValues(alpha: alpha * 0.24),
      );
      canvas.drawCircle(
        Offset(px, py),
        seed.radius,
        Paint()..color = Color.lerp(color, Colors.white, 0.45)!.withValues(alpha: alpha),
      );
    }

    // 5. Task-Completion Upward Ember Burst from Active Zone
    if (shockwaveProgress > 0 && shockwaveProgress < 1) {
      final localFocal =
          geometry.focalPointsBySlot[shockwaveSlot ?? 3] ?? geometry.soulCoreCenter;
      final burstOrigin = Offset(
        cx + (localFocal.dx - geometry.cx),
        figOffsetY + localFocal.dy,
      );

      for (var i = 0; i < burstPool.length; i++) {
        final seed = burstPool[i];
        final localT =
            ((shockwaveProgress - seed.phaseOffset) / (1.0 - seed.phaseOffset))
                .clamp(0.0, 1.0);
        if (localT <= 0 || localT >= 1) continue;

        final ease = Curves.easeOutCubic.transform(localT);
        final alpha = ((1.0 - localT) * 0.95).clamp(0.0, 1.0);
        final px = burstOrigin.dx +
            seed.xSpread * u * (8 + ease * 24) +
            math.sin(localT * math.pi * 2) * seed.swayAmp * 0.5;
        final py = burstOrigin.dy - ease * u * (24 + seed.speed * 34);

        final burstColor = seed.useSecondary
            ? Color.lerp(shockwaveColor, Colors.white, 0.35)!
            : shockwaveColor;

        particlePaint
          ..color = burstColor.withValues(alpha: alpha * 0.52)
          ..strokeWidth = seed.radius * 0.9;
        canvas.drawLine(
          Offset(px, py),
          Offset(px, py + seed.streakLength * (1.0 - localT * 0.5)),
          particlePaint,
        );
        canvas.drawCircle(
          Offset(px, py),
          seed.radius * 1.1,
          Paint()..color = Colors.white.withValues(alpha: alpha * 0.9),
        );
      }
    }
  }

  void _drawAuraMotif({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double sweep,
    required double breath,
    required double baseY,
    required double u,
    required Color primary,
    required Color secondary,
    required double powerScale,
  }) {
    final alphaBoost = 0.72 + powerScale * 0.38;

    void drawDualArcs(double r, double startAngle, Color c1, Color c2) {
      canvas.drawCircle(
        center,
        r * 0.92,
        Paint()
          ..color = c1.withValues(alpha: (0.14 * alphaBoost).clamp(0.0, 0.45))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      final rect = Rect.fromCircle(center: center, radius: r);
      canvas.drawArc(
        rect,
        startAngle,
        math.pi * 0.46,
        false,
        Paint()
          ..color = c1.withValues(alpha: (0.55 * alphaBoost).clamp(0.0, 0.9))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawArc(
        rect,
        startAngle + math.pi,
        math.pi * 0.46,
        false,
        Paint()
          ..color = c2.withValues(alpha: (0.50 * alphaBoost).clamp(0.0, 0.9))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..strokeCap = StrokeCap.round,
      );
    }

    switch (aura.pattern) {
      case AuraPattern.spark:
        drawDualArcs(radius, sweep, primary, secondary);
      case AuraPattern.ember:
        drawDualArcs(radius * 0.94, sweep, primary, secondary);
        final chevronPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 3; i++) {
          final p = (cycle + i * 0.33) % 1.0;
          final y = baseY - p * u * 72;
          chevronPaint.color =
              primary.withValues(alpha: ((1.0 - p) * 0.55 * alphaBoost).clamp(0.0, 0.85));
          final spread = u * (19 + i * 3.5);
          canvas.drawLine(
            Offset(center.dx - spread, y + 6),
            Offset(center.dx - spread + 5, y),
            chevronPaint,
          );
          canvas.drawLine(
            Offset(center.dx + spread, y + 6),
            Offset(center.dx + spread - 5, y),
            chevronPaint,
          );
        }
      case AuraPattern.astral:
        canvas.drawCircle(
          center,
          radius * 1.08,
          Paint()
            ..color = primary.withValues(alpha: 0.24)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        for (var i = 0; i < 6; i++) {
          final a = sweep + i * (math.pi / 3);
          canvas.drawCircle(
            Offset(
              center.dx + radius * 1.08 * math.cos(a),
              center.dy + radius * 1.08 * math.sin(a),
            ),
            i.isEven ? 2.4 : 1.6,
            Paint()..color = (i.isEven ? primary : secondary).withValues(alpha: 0.8),
          );
        }
      case AuraPattern.sovereign:
        canvas.drawCircle(
          center,
          radius * 1.04,
          Paint()
            ..color = primary.withValues(alpha: 0.32)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        drawDualArcs(radius * 1.18, -sweep, primary, secondary);
      case AuraPattern.orbital:
        for (final tilt in [-0.36, 0.36]) {
          canvas.save();
          canvas.translate(center.dx, center.dy);
          canvas.rotate(tilt);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: radius * 2.5,
              height: radius * 0.82,
            ),
            Paint()
              ..color = primary.withValues(alpha: 0.32)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2,
          );
          final orbA = sweep * (tilt > 0 ? 1 : -1);
          canvas.drawCircle(
            Offset(radius * 1.25 * math.cos(orbA), radius * 0.41 * math.sin(orbA)),
            2.5,
            Paint()..color = secondary.withValues(alpha: 0.9),
          );
          canvas.restore();
        }
      case AuraPattern.bastion:
        final hex = Path();
        for (var i = 0; i < 6; i++) {
          final a = -math.pi / 2 + i * (math.pi / 3);
          final pt = Offset(
            center.dx + radius * 1.12 * math.cos(a),
            center.dy + radius * 1.12 * math.sin(a),
          );
          if (i == 0) {
            hex.moveTo(pt.dx, pt.dy);
          } else {
            hex.lineTo(pt.dx, pt.dy);
          }
        }
        hex.close();
        canvas.drawPath(
          hex,
          Paint()
            ..color = primary.withValues(alpha: 0.28 + 0.08 * breath)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        drawDualArcs(radius * 0.9, sweep, primary, secondary);
      case AuraPattern.eclipse:
        canvas.drawCircle(
          center,
          radius * 1.02,
          Paint()
            ..color = primary.withValues(alpha: 0.30)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawCircle(
          center,
          radius * 1.02,
          Paint()
            ..color = secondary.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
      case AuraPattern.zenith:
        drawDualArcs(radius * 1.0, sweep, primary, secondary);
        drawDualArcs(radius * 1.22, -sweep * 1.25, secondary, primary);
    }
  }

  @override
  bool shouldRepaint(covariant _AuraAndParticlesPainter oldDelegate) {
    return oldDelegate.cycle != cycle ||
        oldDelegate.aura.id != aura.id ||
        oldDelegate.characterLevel != characterLevel ||
        oldDelegate.selectionMix != selectionMix ||
        oldDelegate.selectedColor != selectedColor ||
        oldDelegate.shockwaveProgress != shockwaveProgress ||
        oldDelegate.penaltyProgress != penaltyProgress ||
        oldDelegate.isAuraFractured != isAuraFractured ||
        oldDelegate.effectsEnabled != effectsEnabled;
  }
}

/// Foreground layer rendering the 3 stacked anatomical vector layers inside the
/// locked aspect-ratio canvas with breathing motion, level-scaled conduits,
/// attribute zone illumination, fatigue dimming, penalty flicker, and shockwave.
class _AnatomicalFigurePainter extends CustomPainter {
  const _AnatomicalFigurePainter({
    required this.cycle,
    required this.aura,
    required this.characterLevel,
    required this.geometry,
    required this.slotAttributes,
    required this.selectedSlot,
    required this.selectedColor,
    required this.selectionMix,
    required this.shockwaveSlot,
    required this.shockwaveColor,
    required this.shockwaveProgress,
    required this.penaltySlot,
    required this.penaltyProgress,
    required this.isAuraFractured,
    required this.effectsEnabled,
    required this.animateBreath,
  });

  final double cycle;
  final AuraStyle aura;
  final int characterLevel;
  final AnatomicalBodyGeometry geometry;
  final Map<int, CharacterAttribute> slotAttributes;
  final int? selectedSlot;
  final Color selectedColor;
  final double selectionMix;
  final int? shockwaveSlot;
  final Color shockwaveColor;
  final double shockwaveProgress;
  final int? penaltySlot;
  final double penaltyProgress;
  final bool isAuraFractured;
  final bool effectsEnabled;
  final bool animateBreath;

  double _levelScale(int level) =>
      AnatomicalAvatarStage.attributeGlowFactor(level);

  int _levelForSlot(int slot) => slotAttributes[slot]?.level ?? 1;

  bool _isFatiguedSlot(int slot) => slotAttributes[slot]?.isFatigued ?? false;

  Color _colorForSlot(int slot) {
    final attr = slotAttributes[slot];
    if (attr != null) return attr.color;
    return switch (slot) {
      0 => const Color(AppColors.strengthHex),
      1 => const Color(AppColors.intelligenceHex),
      2 => const Color(AppColors.disciplineHex),
      3 => const Color(AppColors.soulHex),
      _ => const Color(AppColors.achievementHex),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    final u = g.unit;
    final breath = animateBreath ? math.sin(cycle * math.pi * 2) : 0.0;
    final pulse = 0.86 + 0.14 * breath;

    // Shockwave surge envelope
    final double shockSurge;
    if (shockwaveProgress <= 0 || shockwaveProgress >= 1) {
      shockSurge = 0.0;
    } else if (shockwaveProgress < 0.24) {
      shockSurge = Curves.easeOut.transform(shockwaveProgress / 0.24);
    } else {
      shockSurge =
          1.0 - Curves.easeInOut.transform((shockwaveProgress - 0.24) / 0.76);
    }

    // Active tint blends Aura with selected attribute subtly (or hazard tone when fractured)
    var activeRimTint = selectionMix > 0.01
        ? Color.lerp(aura.accentColor, selectedColor, 0.42 * selectionMix)!
        : aura.accentColor;
    if (isAuraFractured) {
      final fracPulse = 0.45 + 0.45 * math.sin(cycle * math.pi * 10).abs();
      activeRimTint =
          Color.lerp(activeRimTint, AppColors.penalty, 0.62 * fracPulse)!;
    }

    // Average attribute level drives baseline meridian network vitality
    final avgLevel = slotAttributes.isEmpty
        ? 1.0
        : slotAttributes.values.fold<int>(0, (s, a) => s + a.level) /
            slotAttributes.length;
    final maxAttrLevel = slotAttributes.isEmpty
        ? 1
        : slotAttributes.values.fold<int>(
            1,
            (m, a) => a.level > m ? a.level : m,
          );
    final avgMeridianScale = _levelScale(avgLevel.round());

    // Apply subtle living breathing transform anchored at the feet/pedestal
    canvas.save();
    if (animateBreath) {
      final scaleX = 1.0 + 0.011 * breath;
      final scaleY = 1.0 + 0.008 * breath;
      canvas.translate(g.cx, g.baseY);
      canvas.scale(scaleX, scaleY);
      canvas.translate(-g.cx, -g.baseY);
    }

    // =========================================================================
    // LAYER 1: Outer Silhouette & Level-Scaled Rim Glow
    // =========================================================================
    final powerScale =
        AnatomicalAvatarStage.characterPowerScale(characterLevel);
    _paintLayer1Silhouette(canvas, g, activeRimTint, powerScale, shockSurge);

    // =========================================================================
    // LAYER 2: Internal Skeletal & Meridian Energy Network
    // =========================================================================
    _paintLayer2Meridians(
      canvas: canvas,
      g: g,
      tint: activeRimTint,
      avgScale: avgMeridianScale,
      maxLevel: maxAttrLevel,
      pulse: pulse,
      selectionDim: 1.0 - 0.35 * selectionMix,
    );

    // =========================================================================
    // LAYER 3: All 5 Distinct Anatomical Attribute Highlight Zones
    // =========================================================================
    final penaltyActive = penaltyProgress > 0 && penaltyProgress < 1;
    final penaltyEnvelope =
        penaltyActive ? math.sin(penaltyProgress * math.pi) : 0.0;
    final penaltyFlicker = penaltyActive
        ? (0.5 + 0.5 * math.sin(penaltyProgress * math.pi * 7)).clamp(0.0, 1.0)
        : 0.0;

    for (var slot = 0; slot < 5; slot++) {
      final attrLevel = _levelForSlot(slot);
      final fatigued = _isFatiguedSlot(slot);
      var color = _colorForSlot(slot);
      if (fatigued) {
        color = Color.lerp(color, const Color(0xFF7C5A66), 0.38)!;
      }
      final levelScale = _levelScale(attrLevel);

      final isSelected = selectedSlot == slot && selectionMix > 0.01;
      final isShockTarget = shockwaveSlot == slot && shockSurge > 0.01;
      final isPenaltyTarget = penaltyActive && penaltySlot == slot;

      // Selection ramps chosen zone to full luminous intensity while dimming others
      double intensity;
      if (isSelected) {
        intensity = (levelScale * 0.48 + (1.0 - levelScale * 0.48) * selectionMix)
            .clamp(0.0, 1.0);
      } else {
        final dimFactor = 1.0 - 0.68 * selectionMix;
        intensity = (levelScale * 0.68 * dimFactor).clamp(0.05, 0.85);
      }
      if (fatigued) {
        intensity *= 0.38;
      }
      if (isPenaltyTarget) {
        color = Color.lerp(color, AppColors.penalty, 0.72 * penaltyEnvelope)!;
        intensity = (intensity * (1.0 - 0.45 * penaltyEnvelope)) +
            (0.45 * penaltyFlicker * penaltyEnvelope);
      }
      if (isShockTarget) {
        intensity = math.max(intensity, 0.85 + shockSurge * 0.45);
      }

      _paintAttributeZone(
        canvas: canvas,
        g: g,
        slot: slot,
        color: color,
        attrLevel: attrLevel,
        intensity: intensity,
        isFocused: isSelected || isShockTarget || isPenaltyTarget,
        surge: isShockTarget ? shockSurge : 0.0,
        pulse: pulse,
      );
    }

    // Brief hazard-amber penalty pulse ring on penalized body region
    if (penaltyActive && penaltySlot != null) {
      final focal = g.focalPointsBySlot[penaltySlot!] ?? g.soulCoreCenter;
      final flickerAlpha =
          (penaltyEnvelope * (0.35 + 0.55 * penaltyFlicker)).clamp(0.0, 0.85);
      final r = u * (10 + penaltyProgress * 16);
      canvas.drawCircle(
        focal,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.penalty.withValues(alpha: flickerAlpha * 0.48),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: focal, radius: r)),
      );
      canvas.drawCircle(
        focal,
        u * (7 + penaltyProgress * 14),
        Paint()
          ..color = AppColors.penalty.withValues(alpha: flickerAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // =========================================================================
    // LAYER 4: Meridian-Traveling Task Completion Shockwave & Radial Rings
    // =========================================================================
    if (shockwaveProgress > 0 && shockwaveProgress < 1 && shockwaveSlot != null) {
      _paintMeridianShockwave(
        canvas: canvas,
        g: g,
        slot: shockwaveSlot!,
        color: shockwaveColor,
        progress: shockwaveProgress,
        surge: shockSurge,
        u: u,
      );
    }

    canvas.restore();
  }

  void _paintLayer1Silhouette(
    Canvas canvas,
    AnatomicalBodyGeometry g,
    Color rimColor,
    double powerScale,
    double shockSurge,
  ) {
    final bounds = Rect.fromLTWH(
      g.cx - 24 * g.unit,
      g.topY,
      48 * g.unit,
      g.baseY - g.topY,
    );

    // Sleek dark-obsidian anatomical fill with level-reactive top sheen
    canvas.drawPath(
      g.bodySilhouette,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(
              const Color(0xFF0D172B),
              rimColor,
              0.08 + powerScale * 0.14,
            )!,
            const Color(0xFF0A1326),
            const Color(0xFF060B18),
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(bounds),
    );

    // Subtle internal chest/shoulder ambient depth gradient (clipped)
    canvas.save();
    canvas.clipPath(g.bodySilhouette);
    canvas.drawCircle(
      Offset(g.cx, g.topY + 30 * g.unit),
      20 * g.unit,
      Paint()
        ..shader = RadialGradient(
          colors: [
            rimColor.withValues(
              alpha: 0.06 + powerScale * 0.12 + shockSurge * 0.12,
            ),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(
            center: Offset(g.cx, g.topY + 30 * g.unit),
            radius: 20 * g.unit,
          ),
        ),
    );
    canvas.restore();

    // Level-scaled outer rim glow + crisp rim-light outline
    if (effectsEnabled) {
      canvas.drawPath(
        g.bodySilhouette,
        Paint()
          ..color = rimColor.withValues(
            alpha: (0.14 + powerScale * 0.34 + shockSurge * 0.24).clamp(0.0, 0.85),
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 + powerScale * 1.8
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            3.0 + powerScale * 3.0,
          ),
      );
    }
    canvas.drawPath(
      g.bodySilhouette,
      Paint()
        ..color = rimColor.withValues(
          alpha: (0.38 + powerScale * 0.52 + shockSurge * 0.22).clamp(0.0, 1.0),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.05 + powerScale * 0.45
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _paintLayer2Meridians(
    {
    required Canvas canvas,
    required AnatomicalBodyGeometry g,
    required Color tint,
    required double avgScale,
    required int maxLevel,
    required double pulse,
    required double selectionDim,
  }) {
    final baseAlpha = ((0.16 + avgScale * 0.32) * pulse * selectionDim)
        .clamp(0.06, 0.58);

    canvas.save();
    canvas.clipPath(g.bodySilhouette);

    // Tier 1: Primary skeletal & limb meridian channels
    canvas.drawPath(
      g.meridianTier1,
      Paint()
        ..color = tint.withValues(alpha: baseAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 + avgScale * 0.45
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Tier 2: Secondary geometric branches (emerge clearly from Lv. 3+)
    final tier2Alpha =
        (baseAlpha * ((maxLevel >= 3) ? 0.85 : 0.35)).clamp(0.03, 0.45);
    canvas.drawPath(
      g.meridianTier2,
      Paint()
        ..color = tint.withValues(alpha: tier2Alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..strokeCap = StrokeCap.round,
    );

    // Tier 3: High-level fine micro-circuits (emerge at Lv. 8+)
    if (maxLevel >= 8 || selectionMix > 0.25) {
      final tier3Alpha = (baseAlpha * 0.65).clamp(0.04, 0.38);
      canvas.drawPath(
        g.meridianTier3,
        Paint()
          ..color = tint.withValues(alpha: tier3Alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.75,
      );
    }

    // Pulsing meridian joint nodes
    final nodeOuter = Paint()..color = tint.withValues(alpha: baseAlpha * 0.55);
    final nodeCore = Paint()
      ..color = Color.lerp(tint, Colors.white, 0.45)!
          .withValues(alpha: (baseAlpha * 1.25).clamp(0.0, 0.85));
    for (final node in g.jointNodes) {
      canvas.drawCircle(node, 2.3 + avgScale * 0.8, nodeOuter);
      canvas.drawCircle(node, 1.15, nodeCore);
    }

    canvas.restore();
  }

  void _paintAttributeZone({
    required Canvas canvas,
    required AnatomicalBodyGeometry g,
    required int slot,
    required Color color,
    required int attrLevel,
    required double intensity,
    required bool isFocused,
    required double surge,
    required double pulse,
  }) {
    final u = g.unit;
    final effective = (intensity * pulse).clamp(0.0, 1.4);
    final showSecondary = attrLevel >= 4 || isFocused;
    final showHighDetail = attrLevel >= 10 || isFocused;

    /// Multi-pass luminous vector stroke (bloom -> halo -> crisp white-tinted filament).
    void drawLuminousPath(
      Path path, {
      double baseWidth = 1.25,
      bool fillSoft = false,
    }) {
      if (fillSoft) {
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withValues(
              alpha: (effective * (isFocused ? 0.26 : 0.09)).clamp(0.0, 0.45),
            )
            ..style = PaintingStyle.fill,
        );
      }

      if (effectsEnabled && (isFocused || attrLevel >= 6)) {
        final blurR = isFocused ? (5.5 + surge * 5.0) : 3.0;
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withValues(
              alpha: (effective * (isFocused ? 0.55 : 0.24)).clamp(0.0, 0.85),
            )
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseWidth * (isFocused ? 3.4 : 2.2)
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurR),
        );
      }

      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: (effective * 0.92).clamp(0.0, 1.0))
          ..style = PaintingStyle.stroke
          ..strokeWidth = baseWidth * (isFocused ? 1.25 : 0.95)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      if (isFocused || attrLevel >= 12) {
        canvas.drawPath(
          path,
          Paint()
            ..color = Colors.white.withValues(
              alpha: (effective * (isFocused ? 0.62 : 0.28)).clamp(0.0, 0.9),
            )
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseWidth * 0.48
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    switch (slot) {
      case 0:
        // STRENGTH: Pectorals, deltoids, arms & abdominal core
        canvas.save();
        canvas.clipPath(g.bodySilhouette);
        if (isFocused || attrLevel >= 5) {
          for (final pt in [
            Offset(g.cx - 12.6 * u, g.topY + 25.5 * u),
            Offset(g.cx + 12.6 * u, g.topY + 25.5 * u),
            Offset(g.cx, g.topY + 29.5 * u),
          ]) {
            final r = (isFocused ? 11.5 : 8.5) * u;
            canvas.drawCircle(
              pt,
              r,
              Paint()
                ..shader = RadialGradient(
                  colors: [
                    color.withValues(
                      alpha: (effective * (isFocused ? 0.34 : 0.14)).clamp(0.0, 0.6),
                    ),
                    Colors.transparent,
                  ],
                ).createShader(Rect.fromCircle(center: pt, radius: r)),
            );
          }
        }
        drawLuminousPath(g.strengthPrimary, baseWidth: 1.35, fillSoft: true);
        if (showSecondary) {
          drawLuminousPath(g.strengthCoreSegments, baseWidth: 1.05, fillSoft: true);
        }
        if (showHighDetail) {
          drawLuminousPath(g.strengthSecondary, baseWidth: 0.95);
        }
        canvas.restore();

      case 1:
        // INTELLIGENCE: Cranial neural network & sharp eye glow
        final headCenter = Offset(g.cx, g.topY + 8.4 * u);
        if (isFocused || attrLevel >= 4) {
          final r = (isFocused ? 12.5 : 8.0) * u;
          canvas.drawCircle(
            headCenter,
            r,
            Paint()
              ..shader = RadialGradient(
                colors: [
                  color.withValues(
                    alpha: (effective * (isFocused ? 0.48 : 0.18)).clamp(0.0, 0.72),
                  ),
                  Colors.transparent,
                ],
              ).createShader(Rect.fromCircle(center: headCenter, radius: r)),
          );
        }

        canvas.save();
        canvas.clipPath(g.bodySilhouette);
        drawLuminousPath(g.intelligenceLattice, baseWidth: 1.15);
        for (final syn in g.intelligenceSynapses) {
          canvas.drawCircle(
            syn,
            isFocused ? 1.8 : 1.2,
            Paint()
              ..color = Color.lerp(color, Colors.white, isFocused ? 0.55 : 0.2)!
                  .withValues(alpha: (effective * 0.95).clamp(0.0, 1.0)),
          );
        }
        canvas.restore();

        // Subtle glowing hunter eyes (always faintly alive, radiant when focused)
        final eyeAlpha = (isFocused ? 0.98 : (0.42 + effective * 0.45)).clamp(0.0, 1.0);
        if (effectsEnabled) {
          final eyeGlow = Paint()
            ..color = color.withValues(alpha: eyeAlpha * 0.65)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, isFocused ? 4.5 : 2.5);
          canvas.drawPath(g.leftEyePath, eyeGlow);
          canvas.drawPath(g.rightEyePath, eyeGlow);
        }
        final eyeCore = Paint()
          ..color = Color.lerp(color, Colors.white, isFocused ? 0.68 : 0.35)!
              .withValues(alpha: eyeAlpha);
        canvas.drawPath(g.leftEyePath, eyeCore);
        canvas.drawPath(g.rightEyePath, eyeCore);

        if (showHighDetail) {
          drawLuminousPath(g.intelligenceSecondary, baseWidth: 0.9);
          // Delicate crown neural orbit ring
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(g.cx, g.topY + 4.4 * u),
              width: 15.5 * u,
              height: 3.6 * u,
            ),
            Paint()
              ..color = color.withValues(
                alpha: (effective * (isFocused ? 0.65 : 0.22)).clamp(0.0, 0.8),
              )
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
        }

      case 2:
        // DISCIPLINE: Spinal column, central posture axis & structural frame
        canvas.save();
        canvas.clipPath(g.bodySilhouette);
        drawLuminousPath(g.disciplineAxis, baseWidth: 1.6);
        if (showSecondary) {
          drawLuminousPath(g.disciplineFrame, baseWidth: 1.15);
        }
        for (final vert in g.disciplineVertebrae) {
          drawLuminousPath(vert, baseWidth: 0.95, fillSoft: true);
        }
        canvas.restore();

      case 3:
        // SOUL: Central chest/heart core reactor & radiating inner spirit channels
        final coreCenter = g.soulCoreCenter;
        final haloR = (isFocused ? 14.5 : 9.5) * u;
        canvas.drawCircle(
          coreCenter,
          haloR,
          Paint()
            ..shader = RadialGradient(
              colors: [
                color.withValues(
                  alpha: (effective * (isFocused ? 0.56 : 0.24)).clamp(0.0, 0.85),
                ),
                color.withValues(
                  alpha: (effective * (isFocused ? 0.18 : 0.06)).clamp(0.0, 0.35),
                ),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: coreCenter, radius: haloR)),
        );

        canvas.save();
        canvas.clipPath(g.bodySilhouette);
        drawLuminousPath(g.soulChannelsPrimary, baseWidth: 1.15);
        if (showHighDetail) {
          drawLuminousPath(g.soulChannelsSecondary, baseWidth: 0.9);
        }
        canvas.restore();

        // Concentric reactor rings & crystalline heart diamond
        final ringR = (4.6 + 0.45 * (pulse - 0.86) * 5) * u;
        canvas.drawCircle(
          coreCenter,
          ringR,
          Paint()
            ..color = color.withValues(alpha: (effective * 0.8).clamp(0.0, 0.95))
            ..style = PaintingStyle.stroke
            ..strokeWidth = isFocused ? 1.35 : 0.9,
        );
        if (showSecondary) {
          canvas.drawCircle(
            coreCenter,
            ringR * 1.55,
            Paint()
              ..color = color.withValues(alpha: (effective * 0.42).clamp(0.0, 0.65))
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.85,
          );
        }
        drawLuminousPath(g.soulCoreDiamond, baseWidth: 1.3, fillSoft: true);
        if (isFocused) {
          canvas.drawCircle(
            coreCenter,
            1.7 * u,
            Paint()..color = Colors.white.withValues(alpha: 0.9),
          );
        }

      default:
        // 5TH ATTRIBUTE: Quadriceps, calves & lower-body kinetic lines
        canvas.save();
        canvas.clipPath(g.bodySilhouette);
        if (isFocused || attrLevel >= 5) {
          for (final s in [-1.0, 1.0]) {
            for (final y in [63.0, 83.0]) {
              final pt = Offset(g.cx + s * 7.4 * u, g.topY + y * u);
              final r = (isFocused ? 10.5 : 7.5) * u;
              canvas.drawCircle(
                pt,
                r,
                Paint()
                  ..shader = RadialGradient(
                    colors: [
                      color.withValues(
                        alpha: (effective * (isFocused ? 0.36 : 0.14)).clamp(0.0, 0.62),
                      ),
                      Colors.transparent,
                    ],
                  ).createShader(Rect.fromCircle(center: pt, radius: r)),
              );
            }
          }
        }
        drawLuminousPath(g.lowerBodyPrimary, baseWidth: 1.3, fillSoft: true);
        if (showSecondary) {
          drawLuminousPath(g.lowerBodySecondary, baseWidth: 1.0);
        }
        for (final jt in g.lowerBodyJoints) {
          canvas.drawCircle(
            jt,
            isFocused ? 2.4 : 1.5,
            Paint()
              ..color = Color.lerp(color, Colors.white, isFocused ? 0.5 : 0.2)!
                  .withValues(alpha: (effective * 0.9).clamp(0.0, 1.0)),
          );
        }
        canvas.restore();

        // Outer kinetic aura rim glow when focused
        if (isFocused) {
          drawLuminousPath(g.bodySilhouette, baseWidth: 1.35);
        }
    }
  }

  /// Renders a bright energy surge racing along cached meridian [PathMetric]s
  /// straight into the completed attribute's anatomical zone, followed by
  /// expanding radial shockwave rings.
  void _paintMeridianShockwave({
    required Canvas canvas,
    required AnatomicalBodyGeometry g,
    required int slot,
    required Color color,
    required double progress,
    required double surge,
    required double u,
  }) {
    // Phase 1: Meridian traveling energy comet (0.0 -> 0.52)
    final metrics = g.shockwaveMetricsBySlot[slot] ?? const [];
    if (progress < 0.62 && metrics.isNotEmpty) {
      final travelT = Curves.easeOutQuart.transform((progress / 0.55).clamp(0.0, 1.0));
      final fadeOut = progress > 0.40
          ? (1.0 - ((progress - 0.40) / 0.22)).clamp(0.0, 1.0)
          : 1.0;

      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.72 * fadeOut)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      final corePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.95 * fadeOut)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round;

      for (final metric in metrics) {
        final len = metric.length;
        if (len <= 0) continue;
        final head = len * travelT;
        final tail = (head - len * 0.34).clamp(0.0, head);
        final segment = metric.extractPath(tail, head);
        if (effectsEnabled) {
          canvas.drawPath(segment, glowPaint);
        }
        canvas.drawPath(segment, corePaint);
      }
    }

    // Phase 2: Expanding concentric radial shockwave rings from zone focal point
    final focal = g.focalPointsBySlot[slot] ?? g.soulCoreCenter;
    final ring1T = Curves.easeOutCubic.transform(progress);
    final ring1R = u * (5 + ring1T * 42);
    final ring1Alpha = ((1.0 - ring1T) * 0.92).clamp(0.0, 1.0);

    if (effectsEnabled) {
      canvas.drawCircle(
        focal,
        ring1R,
        Paint()
          ..color = color.withValues(alpha: ring1Alpha * 0.48)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5 * (1.0 - ring1T * 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.5),
      );
    }
    canvas.drawCircle(
      focal,
      ring1R,
      Paint()
        ..color = Colors.white.withValues(alpha: ring1Alpha * 0.88)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9 * (1.0 - ring1T * 0.45),
    );

    if (progress > 0.16) {
      final ring2T = Curves.easeOutCubic
          .transform(((progress - 0.16) / 0.84).clamp(0.0, 1.0));
      final ring2R = u * (4 + ring2T * 34);
      final ring2Alpha = ((1.0 - ring2T) * 0.72).clamp(0.0, 1.0);
      canvas.drawCircle(
        focal,
        ring2R,
        Paint()
          ..color = color.withValues(alpha: ring2Alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    // Radiant core flash bloom
    final flashR = u * (12 + surge * 9);
    canvas.drawCircle(
      focal,
      flashR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: surge * 0.45),
            color.withValues(alpha: surge * 0.52),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: focal, radius: flashR)),
    );
  }

  @override
  bool shouldRepaint(covariant _AnatomicalFigurePainter oldDelegate) {
    return oldDelegate.cycle != cycle ||
        oldDelegate.aura.id != aura.id ||
        oldDelegate.characterLevel != characterLevel ||
        oldDelegate.geometry != geometry ||
        oldDelegate.selectedSlot != selectedSlot ||
        oldDelegate.selectedColor != selectedColor ||
        oldDelegate.selectionMix != selectionMix ||
        oldDelegate.shockwaveProgress != shockwaveProgress ||
        oldDelegate.penaltyProgress != penaltyProgress ||
        oldDelegate.isAuraFractured != isAuraFractured ||
        oldDelegate.effectsEnabled != effectsEnabled ||
        oldDelegate.slotAttributes != slotAttributes;
  }
}
