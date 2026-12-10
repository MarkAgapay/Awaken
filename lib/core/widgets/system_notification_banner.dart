import 'dart:async';

import 'package:flutter/material.dart';

import '../../state/app_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Authoritative floating System notification banner.
///
/// Automatically dismisses after a short interval and supports manual tap dismissal.
class SystemNotificationBanner extends StatefulWidget {
  const SystemNotificationBanner({
    super.key,
    required this.notice,
    required this.onDismiss,
  });

  final SystemNotice? notice;
  final ValueChanged<String> onDismiss;

  @override
  State<SystemNotificationBanner> createState() =>
      _SystemNotificationBannerState();
}

class _SystemNotificationBannerState extends State<SystemNotificationBanner> {
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _scheduleDismiss();
  }

  @override
  void didUpdateWidget(covariant SystemNotificationBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notice?.id != widget.notice?.id) {
      _scheduleDismiss();
    }
  }

  void _scheduleDismiss() {
    _dismissTimer?.cancel();
    final active = widget.notice;
    if (active == null) return;
    _dismissTimer = Timer(const Duration(milliseconds: 3400), () {
      if (mounted) {
        widget.onDismiss(active.id);
      }
    });
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notice = widget.notice;
    return IgnorePointer(
      ignoring: notice == null,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, -0.35),
                  end: Offset.zero,
                ).animate(animation),
                child: FadeTransition(opacity: animation, child: child),
              );
            },
            child: notice == null
                ? const SizedBox.shrink(key: ValueKey('empty_notice'))
                : Material(
                    key: ValueKey(notice.id),
                    type: MaterialType.transparency,
                    child: GestureDetector(
                      onTap: () => widget.onDismiss(notice.id),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceRpg.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: notice.accentColor.withValues(alpha: 0.65),
                            width: 1.1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: notice.accentColor.withValues(alpha: 0.25),
                              blurRadius: 18,
                              spreadRadius: -3,
                              offset: const Offset(0, 6),
                            ),
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.55),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 3,
                              height: notice.detail != null ? 34 : 22,
                              decoration: BoxDecoration(
                                color: notice.accentColor,
                                borderRadius: BorderRadius.circular(2),
                                boxShadow: [
                                  BoxShadow(
                                    color: notice.accentColor.withValues(alpha: 0.7),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '[ ${notice.tag} ]',
                                    style: AppTypography.systemTag.copyWith(
                                      color: notice.accentColor,
                                      fontSize: 10,
                                      letterSpacing: 1.9,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    notice.message,
                                    style: AppTypography.titleSmall.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  if (notice.detail != null &&
                                      notice.detail!.isNotEmpty) ...[
                                    const SizedBox(height: 1),
                                    Text(
                                      notice.detail!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
