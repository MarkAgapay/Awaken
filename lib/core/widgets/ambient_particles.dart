import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Restrained ambient drifting energy motes for RPG screens.
///
/// Designed for minimal GPU/CPU overhead and automatically halts animation
/// when [enabled] is false.
class AmbientParticles extends StatefulWidget {
  const AmbientParticles({
    super.key,
    this.enabled = true,
    this.particleCount = 18,
    this.color = AppColors.cyan,
  });

  final bool enabled;
  final int particleCount;
  final Color color;

  @override
  State<AmbientParticles> createState() => _AmbientParticlesState();
}

class _AmbientParticlesState extends State<AmbientParticles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_ParticleSeed> _seeds;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(42);
    _seeds = List.generate(
      widget.particleCount,
      (_) => _ParticleSeed(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 0.9 + rng.nextDouble() * 1.9,
        speed: 0.15 + rng.nextDouble() * 0.45,
        drift: (rng.nextDouble() - 0.5) * 0.06,
        phase: rng.nextDouble() * math.pi * 2,
        opacity: 0.12 + rng.nextDouble() * 0.34,
      ),
    );

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    if (widget.enabled) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AmbientParticles oldWidget) {
    super.didUpdateWidget(oldWidget);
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
  });

  final double x;
  final double y;
  final double radius;
  final double speed;
  final double drift;
  final double phase;
  final double opacity;
}

class _ParticlesPainter extends CustomPainter {
  const _ParticlesPainter({
    required this.progress,
    required this.seeds,
    required this.color,
  });

  final double progress;
  final List<_ParticleSeed> seeds;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in seeds) {
      final t = (progress * p.speed + p.y) % 1.0;
      final dy = (1.0 - t) * size.height;
      final sway = math.sin(progress * math.pi * 2 + p.phase) * size.width * p.drift;
      final dx = (p.x * size.width + sway) % size.width;
      final pulse = 0.65 + 0.35 * math.sin(progress * math.pi * 4 + p.phase);

      paint.color = color.withValues(alpha: p.opacity * pulse);
      canvas.drawCircle(Offset(dx, dy), p.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlesPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
