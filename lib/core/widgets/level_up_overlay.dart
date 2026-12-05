import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/system_settings.dart';
import '../../domain/services/progression_service.dart';
import '../constants/attribute_icons.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'glow_progress_bar.dart';
import 'system_frame.dart';

/// Reusable cinematic Level-Up presentation overlay for Character, Attribute,
/// and future progression milestones.
class LevelUpOverlay extends StatefulWidget {
  const LevelUpOverlay({
    super.key,
    required this.event,
    required this.settings,
    required this.onDismiss,
  });

  final LevelUpEvent event;
  final SystemSettings settings;
  final VoidCallback onDismiss;

  @override
  State<LevelUpOverlay> createState() => _LevelUpOverlayState();
}

class _LevelUpOverlayState extends State<LevelUpOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _pulseController;

  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    final reduced = widget.settings.reducedMotion;
    _entranceController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: reduced ? 160 : 540),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );

    _fadeAnim = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _scaleAnim = Tween<double>(begin: reduced ? 0.96 : 0.86, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutBack,
      ),
    );

    _entranceController.forward();
    if (widget.settings.visualEffectsEnabled && !reduced) {
      _pulseController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant LevelUpOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.event != widget.event) {
      _entranceController
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final isCharacter = event.targetType == LevelUpTargetType.character;
    final primaryGlow = isCharacter ? AppColors.cyan : event.accentColor;
    final xpRatio = event.xpRequiredForNext > 0
        ? (event.currentXp / event.xpRequiredForNext).clamp(0.0, 1.0)
        : 0.0;

    return Material(
      color: Colors.transparent,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Deep atmospheric backdrop with electric blue radial aura
            GestureDetector(
              onTap: widget.onDismiss,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.abyss.withValues(alpha: 0.88),
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.15),
                    radius: 0.9,
                    colors: [
                      primaryGlow.withValues(alpha: 0.22),
                      AppColors.electricBlue.withValues(alpha: 0.10),
                      AppColors.abyss.withValues(alpha: 0.94),
                    ],
                  ),
                ),
              ),
            ),

            // Animated arcane/system geometric ring behind card
            if (widget.settings.visualEffectsEnabled)
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _SystemRingPainter(
                        progress: _pulseController.value,
                        color: primaryGlow,
                      ),
                    );
                  },
                ),
              ),

            // Center holographic Level-Up Status Window
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: ScaleTransition(
                    scale: _scaleAnim,
                    child: SystemFrame(
                      accentColor: primaryGlow,
                      glowIntensity: 0.6,
                      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // System notification tag
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: primaryGlow.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: primaryGlow.withValues(alpha: 0.55),
                              ),
                            ),
                            child: Text(
                              'SYSTEM NOTIFICATION',
                              style: AppTypography.systemTag.copyWith(
                                color: primaryGlow,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Headline
                          Text(
                            event.systemHeadline,
                            textAlign: TextAlign.center,
                            style: AppTypography.displayLarge.copyWith(
                              fontSize: 25,
                              letterSpacing: 2.6,
                              shadows: [
                                Shadow(
                                  color: primaryGlow.withValues(alpha: 0.65),
                                  blurRadius: 18,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Emphasized Emblem / Attribute Icon
                          Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  primaryGlow.withValues(alpha: 0.34),
                                  primaryGlow.withValues(alpha: 0.08),
                                  Colors.transparent,
                                ],
                              ),
                              border: Border.all(
                                color: primaryGlow.withValues(alpha: 0.8),
                                width: 1.6,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: primaryGlow.withValues(alpha: 0.42),
                                  blurRadius: 24,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Icon(
                              isCharacter
                                  ? Icons.shield_moon_rounded
                                  : AttributeIcons.resolve(event.iconKey),
                              size: 38,
                              color: primaryGlow,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Target name
                          Text(
                            isCharacter
                                ? 'CHARACTER · ${event.targetName.toUpperCase()}'
                                : event.targetName.toUpperCase(),
                            textAlign: TextAlign.center,
                            style: AppTypography.titleSmall.copyWith(
                              color: AppColors.textSecondary,
                              letterSpacing: 1.8,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Previous -> New Level display
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.abyss.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: primaryGlow.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _LevelChip(
                                  label: 'PREV',
                                  level: event.previousLevel,
                                  color: AppColors.textMuted,
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                  ),
                                  child: Icon(
                                    Icons.keyboard_double_arrow_right_rounded,
                                    color: primaryGlow,
                                    size: 28,
                                  ),
                                ),
                                _LevelChip(
                                  label: 'NEW',
                                  level: event.newLevel,
                                  color: primaryGlow,
                                  emphasized: true,
                                ),
                              ],
                            ),
                          ),

                          if (event.levelsGained > 1) ...[
                            const SizedBox(height: 10),
                            Text(
                              '+${event.levelsGained} LEVELS GAINED',
                              style: AppTypography.systemTag.copyWith(
                                color: AppColors.warning,
                                fontSize: 10.5,
                              ),
                            ),
                          ],

                          const SizedBox(height: 14),

                          // Authoritative System message
                          Text(
                            event.systemMessage,
                            textAlign: TextAlign.center,
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Carryover XP readout
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'NEXT THRESHOLD',
                                style: AppTypography.caption.copyWith(
                                  letterSpacing: 1.2,
                                ),
                              ),
                              Text(
                                '${event.currentXp} / ${event.xpRequiredForNext} XP',
                                style: AppTypography.statValue.copyWith(
                                  color: primaryGlow,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          GlowProgressBar(
                            progress: xpRatio,
                            color: primaryGlow,
                            height: 8,
                          ),
                          const SizedBox(height: 22),

                          // Acknowledge / Dismiss button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: widget.onDismiss,
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    primaryGlow.withValues(alpha: 0.2),
                                foregroundColor: AppColors.textPrimary,
                                side: BorderSide(
                                  color: primaryGlow.withValues(alpha: 0.8),
                                  width: 1.2,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                              child: const Text('ACKNOWLEDGE'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({
    required this.label,
    required this.level,
    required this.color,
    this.emphasized = false,
  });

  final String label;
  final int level;
  final Color color;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(
            fontSize: 10,
            letterSpacing: 1.4,
            color: emphasized ? color : AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'LV. $level',
          style: AppTypography.levelNumber.copyWith(
            fontSize: emphasized ? 28 : 22,
            color: emphasized ? AppColors.textPrimary : AppColors.textSecondary,
            shadows: emphasized
                ? [
                    Shadow(
                      color: color.withValues(alpha: 0.65),
                      blurRadius: 14,
                    ),
                  ]
                : null,
          ),
        ),
      ],
    );
  }
}

class _SystemRingPainter extends CustomPainter {
  const _SystemRingPainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = math.min(size.width, size.height) * 0.44;
    final angle = progress * math.pi * 2;

    final ringPaint = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawCircle(center, outerRadius, ringPaint);
    canvas.drawCircle(center, outerRadius * 0.84, ringPaint);

    final arcPaint = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final outerRect = Rect.fromCircle(center: center, radius: outerRadius);
    canvas.drawArc(outerRect, angle, math.pi * 0.35, false, arcPaint);
    canvas.drawArc(
      outerRect,
      angle + math.pi,
      math.pi * 0.35,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SystemRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
