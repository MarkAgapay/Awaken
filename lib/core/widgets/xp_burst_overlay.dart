import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/system_settings.dart';
import '../../state/app_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Lightweight floating "+XX XP" glow pill that rises and fades cleanly
/// whenever the player earns real XP.
class XpBurstOverlay extends StatefulWidget {
  const XpBurstOverlay({
    super.key,
    required this.event,
    required this.settings,
    required this.onComplete,
  });

  final XpBurstEvent? event;
  final SystemSettings settings;
  final ValueChanged<String> onComplete;

  @override
  State<XpBurstOverlay> createState() => _XpBurstOverlayState();
}

class _XpBurstOverlayState extends State<XpBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    _opacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 18),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 46),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 36),
    ]).animate(_controller);

    _slide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: const Offset(0, -0.55),
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _triggerIfPresent();
  }

  @override
  void didUpdateWidget(covariant XpBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.event?.id != widget.event?.id) {
      _triggerIfPresent();
    }
  }

  void _triggerIfPresent() {
    _hideTimer?.cancel();
    final event = widget.event;
    if (event == null) return;
    if (!widget.settings.visualEffectsEnabled ||
        widget.settings.reducedMotion) {
      return;
    }

    _controller
      ..reset()
      ..forward();

    _hideTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) {
        widget.onComplete(event.id);
      }
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    if (event == null ||
        !widget.settings.visualEffectsEnabled ||
        widget.settings.reducedMotion) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: Align(
        alignment: const Alignment(0, 0.62),
        child: SlideTransition(
          position: _slide,
          child: FadeTransition(
            opacity: _opacity,
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.abyss.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: event.color.withValues(alpha: 0.85),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: event.color.withValues(alpha: 0.45),
                      blurRadius: 18,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: event.color,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '+${event.xpAmount} XP',
                      style: AppTypography.statValue.copyWith(
                        color: event.color,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '· ${event.attributeName}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
