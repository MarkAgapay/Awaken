import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/attribute_badge.dart';
import '../../../data/models/activity.dart';
import '../../../data/models/character_attribute.dart';
import '../../../state/app_scope.dart';

/// Immersive dark-mode Focus Chamber countdown timer linked directly to a
/// real-life Habit or Task.
class FocusChamberSheet extends StatefulWidget {
  const FocusChamberSheet({
    super.key,
    required this.activity,
    required this.attribute,
  });

  final Activity activity;
  final CharacterAttribute attribute;

  @override
  State<FocusChamberSheet> createState() => _FocusChamberSheetState();
}

class _FocusChamberSheetState extends State<FocusChamberSheet> {
  static const List<int> _minutePresets = [1, 10, 15, 25, 45];

  int _selectedMinutes = 25;
  int _remainingSeconds = 25 * 60;
  int _elapsedSeconds = 0;
  bool _isRunning = false;
  bool _isFinished = false;
  Timer? _timer;

  void _selectDuration(int minutes) {
    if (_isRunning) return;
    setState(() {
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
      _elapsedSeconds = 0;
      _isFinished = false;
    });
  }

  void _toggleStartPause() {
    if (_isFinished) return;
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      return;
    }

    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_remainingSeconds > 1) {
          _remainingSeconds -= 1;
          _elapsedSeconds += 1;
        } else {
          _remainingSeconds = 0;
          _elapsedSeconds += 1;
          _isRunning = false;
          _isFinished = true;
          timer.cancel();
        }
      });
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isFinished = false;
      _remainingSeconds = _selectedMinutes * 60;
      _elapsedSeconds = 0;
    });
  }

  Future<void> _finishSession({required bool completeObjective}) async {
    _timer?.cancel();
    final controller = AppScope.read(context);
    final minutes = (_elapsedSeconds / 60).ceil().clamp(1, _selectedMinutes);
    Navigator.of(context).pop();
    await controller.completeFocusSession(
      activityId: widget.activity.id,
      minutesFocused: minutes,
      completeObjective: completeObjective,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.attribute.color;
    final totalSeconds = _selectedMinutes * 60;
    final progress = totalSeconds > 0
        ? (1.0 - (_remainingSeconds / totalSeconds)).clamp(0.0, 1.0)
        : 0.0;
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '[ SYSTEM FOCUS CHAMBER ]',
                style: AppTypography.systemTag.copyWith(color: accent),
              ),
              const SizedBox(height: 6),
              Text(
                widget.activity.title,
                textAlign: TextAlign.center,
                style: AppTypography.titleLarge,
              ),
              const SizedBox(height: 8),
              AttributeBadge(
                name: widget.attribute.name,
                iconKey: widget.attribute.iconKey,
                color: accent,
                compact: true,
              ),
              const SizedBox(height: 20),

              // Glowing Radial Countdown Ring
              SizedBox(
                width: 196,
                height: 196,
                child: CustomPaint(
                  painter: _FocusRingPainter(
                    progress: progress,
                    accentColor: _isFinished ? AppColors.success : accent,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _isFinished ? 'COMPLETE' : '$mins:$secs',
                          style: AppTypography.levelNumber.copyWith(
                            fontSize: _isFinished ? 22 : 38,
                            color: _isFinished
                                ? AppColors.success
                                : AppColors.textPrimary,
                            letterSpacing: _isFinished ? 2.0 : 1.0,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isRunning
                              ? 'CONCENTRATION ACTIVE'
                              : (_isFinished
                                  ? 'READY TO CLAIM'
                                  : '$_selectedMinutes MIN SESSION'),
                          style: AppTypography.caption.copyWith(
                            fontSize: 9.5,
                            letterSpacing: 1.2,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Duration presets
              if (!_isRunning && _elapsedSeconds == 0)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: _minutePresets.map((m) {
                    final selected = m == _selectedMinutes;
                    return ChoiceChip(
                      label: Text('${m}m'),
                      selected: selected,
                      onSelected: (_) => _selectDuration(m),
                      backgroundColor: AppColors.surfaceInput,
                      selectedColor: accent.withValues(alpha: 0.22),
                      side: BorderSide(
                        color: selected ? accent : AppColors.borderSubtle,
                      ),
                      labelStyle: AppTypography.statValue.copyWith(
                        fontSize: 12,
                        color: selected
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    );
                  }).toList(),
                ),

              const SizedBox(height: 18),

              // Primary timer controls
              if (!_isFinished)
                Row(
                  children: [
                    if (_elapsedSeconds > 0 && !_isRunning) ...[
                      OutlinedButton(
                        onPressed: _resetTimer,
                        child: const Text('RESET'),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isRunning
                              ? AppColors.surfaceRpgElevated
                              : accent.withValues(alpha: 0.25),
                          side: BorderSide(
                            color: accent.withValues(alpha: 0.8),
                          ),
                        ),
                        onPressed: _toggleStartPause,
                        icon: Icon(
                          _isRunning
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        label: Text(
                          _isRunning
                              ? 'PAUSE'
                              : (_elapsedSeconds > 0
                                  ? 'RESUME FOCUS'
                                  : 'START FOCUS'),
                        ),
                      ),
                    ),
                  ],
                ),

              // Session completion actions
              if (_elapsedSeconds > 0 || _isFinished) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _finishSession(completeObjective: true),
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: Text(
                      'COMPLETE & CLAIM +${widget.activity.xpReward} XP',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => _finishSession(completeObjective: false),
                    child: const Text('LOG FOCUS TIME ONLY'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FocusRingPainter extends CustomPainter {
  const _FocusRingPainter({
    required this.progress,
    required this.accentColor,
  });

  final double progress;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 10;

    final trackPaint = Paint()
      ..color = AppColors.borderSubtle.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final glowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.round;

      final activePaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round;

      final rect = Rect.fromCircle(center: center, radius: radius);
      final sweep = math.pi * 2 * progress;
      canvas.drawArc(rect, -math.pi / 2, sweep, false, glowPaint);
      canvas.drawArc(rect, -math.pi / 2, sweep, false, activePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FocusRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor;
  }
}
