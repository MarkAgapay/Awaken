import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/environment_scene.dart';
import '../theme/app_colors.dart';

/// Restrained ambient drifting atmospheric particles for RPG screens.
///
/// Supports scene-specific motion styles (drifting energy motes, blinking
/// fireflies, warm dust, rising embers, waterfall mist, gentle diagonal rain,
/// golden hall motes, astral sparkles, and distant city bokeh) while staying
/// lightweight on GPU/CPU and halting immediately when [enabled] is false.
class AmbientParticles extends StatefulWidget {
  const AmbientParticles({
    super.key,
    this.enabled = true,
    this.particleCount = 18,
    this.color = AppColors.cyan,
    this.secondaryColor,
    this.style = EnvironmentParticleStyle.energy,
  });

  final bool enabled;
  final int particleCount;
  final Color color;
  final Color? secondaryColor;
  final EnvironmentParticleStyle style;

  @override
  State<AmbientParticles> createState() => _AmbientParticlesState();
}

class _AmbientParticlesState extends State<AmbientParticles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<_ParticleSeed> _seeds;

  @override
  void initState() {
    super.initState();
    _seeds = _generateSeeds(widget.particleCount);
    _controller = AnimationController(
      vsync: this,
      duration: _durationForStyle(widget.style),
    );
    if (widget.enabled) {
      _controller.repeat();
    }
  }

  List<_ParticleSeed> _generateSeeds(int count) {
    final rng = math.Random(42);
    return List.generate(
      count,
      (index) => _ParticleSeed(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 0.9 + rng.nextDouble() * 1.9,
        speed: 0.15 + rng.nextDouble() * 0.45,
        drift: (rng.nextDouble() - 0.5) * 0.06,
        phase: rng.nextDouble() * math.pi * 2,
        opacity: 0.12 + rng.nextDouble() * 0.34,
        useSecondary: index % 3 == 0,
      ),
    );
  }

  Duration _durationForStyle(EnvironmentParticleStyle style) {
    return switch (style) {
      EnvironmentParticleStyle.rain => const Duration(seconds: 6),
      EnvironmentParticleStyle.embers => const Duration(seconds: 14),
      EnvironmentParticleStyle.mist => const Duration(seconds: 22),
      EnvironmentParticleStyle.fireflies => const Duration(seconds: 16),
      EnvironmentParticleStyle.dust => const Duration(seconds: 24),
      _ => const Duration(seconds: 18),
    };
  }

  @override
  void didUpdateWidget(covariant AmbientParticles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.particleCount != widget.particleCount) {
      _seeds = _generateSeeds(widget.particleCount);
    }
    if (oldWidget.style != widget.style) {
      _controller.duration = _durationForStyle(widget.style);
      if (widget.enabled) {
        _controller.repeat();
      }
    }
    if (widget.enabled && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.enabled && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _ParticlesPainter(
                progress: _controller.value,
                seeds: _seeds,
                color: widget.color,
                secondaryColor: widget.secondaryColor ?? widget.color,
                style: widget.style,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _ParticleSeed {
  const _ParticleSeed({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.drift,
    required this.phase,
    required this.opacity,
    required this.useSecondary,
  });

  final double x;
  final double y;
  final double radius;
  final double speed;
  final double drift;
  final double phase;
  final double opacity;
  final bool useSecondary;
}

class _ParticlesPainter extends CustomPainter {
  const _ParticlesPainter({
    required this.progress,
    required this.seeds,
    required this.color,
    required this.secondaryColor,
    required this.style,
  });

  final double progress;
  final List<_ParticleSeed> seeds;
  final Color color;
  final Color secondaryColor;
  final EnvironmentParticleStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case EnvironmentParticleStyle.rain:
        _paintRain(canvas, size);
      case EnvironmentParticleStyle.mist:
        _paintMist(canvas, size);
      case EnvironmentParticleStyle.fireflies:
        _paintFireflies(canvas, size);
      case EnvironmentParticleStyle.embers:
        _paintEmbers(canvas, size);
      case EnvironmentParticleStyle.dust:
        _paintDust(canvas, size);
      case EnvironmentParticleStyle.goldenMotes:
        _paintGoldenMotes(canvas, size);
      case EnvironmentParticleStyle.astral:
        _paintAstral(canvas, size);
      case EnvironmentParticleStyle.cityBokeh:
        _paintCityBokeh(canvas, size);
      case EnvironmentParticleStyle.energy:
        _paintEnergy(canvas, size);
    }
  }

  void _paintEnergy(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final p in seeds) {
      final t = (progress * p.speed + p.y) % 1.0;
      final dy = (1.0 - t) * size.height;
      final sway =
          math.sin(progress * math.pi * 2 + p.phase) * size.width * p.drift;
      final dx = (p.x * size.width + sway) % size.width;
      final pulse = 0.65 + 0.35 * math.sin(progress * math.pi * 4 + p.phase);

      final base = p.useSecondary ? secondaryColor : color;
      paint.color = base.withValues(alpha: p.opacity * pulse);
      canvas.drawCircle(Offset(dx, dy), p.radius, paint);
    }
  }

  void _paintFireflies(Canvas canvas, Size size) {
    final glowPaint = Paint()..style = PaintingStyle.fill;
    final corePaint = Paint()..style = PaintingStyle.fill;
    for (final p in seeds) {
      // Keep fireflies meandering gently, favoring edges & lower forest floor
      final swayX =
          math.sin(progress * math.pi * 2 + p.phase) * size.width * 0.045;
      final swayY =
          math.cos(progress * math.pi * 2 * p.speed + p.phase) * 26.0;
      final dx = (p.x * size.width + swayX + size.width) % size.width;
      final dy = ((0.22 + p.y * 0.72) * size.height + swayY)
          .clamp(0.0, size.height);
      final blink =
          math.pow(0.5 + 0.5 * math.sin(progress * math.pi * 6 + p.phase), 2)
              .toDouble();
      final base = p.useSecondary ? secondaryColor : color;

      glowPaint.color = base.withValues(alpha: 0.16 * blink);
      canvas.drawCircle(Offset(dx, dy), p.radius * 3.4, glowPaint);

      corePaint.color = base.withValues(alpha: (0.28 + 0.45 * blink));
      canvas.drawCircle(Offset(dx, dy), p.radius * 0.95, corePaint);
    }
  }

  void _paintEmbers(Canvas canvas, Size size) {
    final glowPaint = Paint()..style = PaintingStyle.fill;
    final corePaint = Paint()..style = PaintingStyle.fill;
    for (final p in seeds) {
      final t = (progress * (0.4 + p.speed * 0.85) + p.y) % 1.0;
      final dy = (1.0 - t) * size.height;
      final turbulence =
          math.sin(progress * math.pi * 4 + p.phase) * size.width * 0.035;
      final dx = (p.x * size.width + turbulence + size.width) % size.width;
      final fade = (1.0 - t).clamp(0.0, 1.0);
      final flicker = 0.65 + 0.35 * math.sin(progress * math.pi * 8 + p.phase);
      final base = p.useSecondary ? secondaryColor : color;

      glowPaint.color = base.withValues(alpha: 0.18 * fade * flicker);
      canvas.drawCircle(Offset(dx, dy), p.radius * 2.5, glowPaint);

      corePaint.color = base.withValues(alpha: 0.52 * fade * flicker);
      canvas.drawCircle(Offset(dx, dy), p.radius * 0.85, corePaint);
    }
  }

  void _paintMist(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);

    for (var i = 0; i < seeds.length; i++) {
      final p = seeds[i];
      if (i.isEven) {
        // Soft rising mist puffs near lower half
        final t = (progress * (0.18 + p.speed * 0.25) + p.y) % 1.0;
        final dy = size.height * (0.98 - t * 0.58);
        final dx =
            ((p.x + progress * 0.12 * (p.drift >= 0 ? 1 : -1)) % 1.0) *
                size.width;
        final fade = math.sin(t * math.pi).clamp(0.0, 1.0);
        final base = p.useSecondary ? secondaryColor : color;
        paint.color = base.withValues(alpha: 0.075 * fade);
        canvas.drawCircle(Offset(dx, dy), 22 + p.radius * 14, paint);
      } else {
        // Fine cool spray droplets
        final t = (progress * (0.32 + p.speed * 0.4) + p.y) % 1.0;
        final dy = (1.0 - t) * size.height;
        final dx = (p.x * size.width +
                math.sin(progress * math.pi * 2 + p.phase) * 14) %
            size.width;
        final dropPaint = Paint()
          ..color = color.withValues(alpha: p.opacity * 0.6);
        canvas.drawCircle(Offset(dx, dy), p.radius * 0.75, dropPaint);
      }
    }
  }

  void _paintRain(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final streakCount = math.max(seeds.length, 24);
    for (var i = 0; i < streakCount; i++) {
      final p = seeds[i % seeds.length];
      final offsetSeed = (i * 0.37) % 1.0;
      final speed = 1.0 + (p.speed * 1.4);
      final t = (progress * speed + p.y + offsetSeed) % 1.0;
      final yStart = t * (size.height + 60) - 30;
      final xBase = ((p.x + offsetSeed * 0.6) % 1.0) * size.width;
      final xStart = (xBase - t * size.width * 0.14 + size.width) % size.width;
      final length = 14.0 + p.radius * 8.5;

      final base = p.useSecondary ? secondaryColor : color;
      strokePaint
        ..strokeWidth = 0.8 + (p.radius * 0.25)
        ..color = base.withValues(alpha: 0.14 + p.opacity * 0.36);
      canvas.drawLine(
        Offset(xStart, yStart),
        Offset(xStart - length * 0.18, yStart + length),
        strokePaint,
      );
    }
  }

  void _paintDust(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final p in seeds) {
      final t = (progress * (0.12 + p.speed * 0.22) + p.y) % 1.0;
      final dy = t * size.height;
      final sway =
          math.sin(progress * math.pi * 2 + p.phase) * size.width * 0.04;
      final dx = (p.x * size.width + sway + size.width) % size.width;
      final shimmer = 0.45 + 0.55 * math.sin(progress * math.pi * 4 + p.phase);
      final base = p.useSecondary ? secondaryColor : color;
      paint.color = base.withValues(alpha: p.opacity * 0.72 * shimmer);
      canvas.drawCircle(Offset(dx, dy), p.radius * 0.9, paint);
    }
  }

  void _paintGoldenMotes(Canvas canvas, Size size) {
    final glowPaint = Paint()..style = PaintingStyle.fill;
    final corePaint = Paint()..style = PaintingStyle.fill;
    for (final p in seeds) {
      final t = (progress * (0.18 + p.speed * 0.32) + p.y) % 1.0;
      final dy = (1.0 - t) * size.height;
      final sway =
          math.sin(progress * math.pi * 2 + p.phase) * size.width * 0.025;
      final dx = (p.x * size.width + sway + size.width) % size.width;
      final shimmer = 0.55 + 0.45 * math.sin(progress * math.pi * 6 + p.phase);
      final base = p.useSecondary ? secondaryColor : color;

      glowPaint.color = base.withValues(alpha: 0.13 * shimmer);
      canvas.drawCircle(Offset(dx, dy), p.radius * 2.6, glowPaint);

      corePaint.color = base.withValues(alpha: (0.24 + p.opacity * 0.7) * shimmer);
      canvas.drawCircle(Offset(dx, dy), p.radius * 0.95, corePaint);
    }
  }

  void _paintAstral(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final crossPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    for (final p in seeds) {
      final t = (progress * (0.2 + p.speed * 0.35) + p.y) % 1.0;
      final dy = (1.0 - t) * size.height;
      final sway =
          math.sin(progress * math.pi * 2 + p.phase) * size.width * 0.04;
      final dx = (p.x * size.width + sway + size.width) % size.width;
      final twinkle = 0.45 + 0.55 * math.sin(progress * math.pi * 6 + p.phase);
      final base = p.useSecondary ? secondaryColor : color;

      paint.color = base.withValues(alpha: (0.22 + p.opacity * 0.7) * twinkle);
      canvas.drawCircle(Offset(dx, dy), p.radius * 0.9, paint);

      if (p.radius > 1.8) {
        final arm = p.radius * 2.4 * twinkle;
        crossPaint.color = base.withValues(alpha: 0.28 * twinkle);
        canvas.drawLine(Offset(dx - arm, dy), Offset(dx + arm, dy), crossPaint);
        canvas.drawLine(Offset(dx, dy - arm), Offset(dx, dy + arm), crossPaint);
      }
    }
  }

  void _paintCityBokeh(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final p in seeds) {
      final swayX =
          math.sin(progress * math.pi * 2 + p.phase) * size.width * 0.015;
      final dx = (p.x * size.width + swayX + size.width) % size.width;
      final dy = (0.35 + p.y * 0.55) * size.height;
      final pulse = 0.55 + 0.45 * math.sin(progress * math.pi * 4 + p.phase);
      final base = p.useSecondary ? secondaryColor : color;

      paint.color = base.withValues(alpha: 0.09 * pulse);
      canvas.drawCircle(Offset(dx, dy), 3.0 + p.radius * 2.2, paint);

      paint.color = base.withValues(alpha: 0.25 * pulse);
      canvas.drawCircle(Offset(dx, dy), p.radius * 0.85, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlesPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.style != style;
  }
}
