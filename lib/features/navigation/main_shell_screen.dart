import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/level_up_overlay.dart';
import '../../core/widgets/system_notification_banner.dart';
import '../../core/widgets/xp_burst_overlay.dart';
import '../../state/app_scope.dart';
import '../character/character_screen.dart';
import '../onboarding/awakening_onboarding_screen.dart';

/// Portrait-first root shell hosting the Anatomical Character Status screen,
/// onboarding gate, global System banners, floating XP bursts, and Level-Up overlays.
class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);

    if (controller.isLoading) {
      return const _SystemLoadingScreen();
    }

    if (!controller.onboardingCompleted) {
      return const AwakeningOnboardingScreen();
    }

    final activeLevelUp = controller.activeLevelUp;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              if (controller.errorMessage != null)
                Material(
                  color: AppColors.danger.withValues(alpha: 0.18),
                  child: SafeArea(
                    bottom: false,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Text(
                        controller.errorMessage!,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ),
                ),
              const Expanded(child: CharacterScreen()),
            ],
          ),
        ),

        // Global authoritative System notification banner
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SystemNotificationBanner(
            notice: controller.activeNotice,
            onDismiss: controller.dismissNotice,
          ),
        ),

        // Floating "+XX XP" feedback pill
        Positioned.fill(
          child: XpBurstOverlay(
            event: controller.activeXpBurst,
            settings: controller.settings,
            onComplete: controller.dismissXpBurst,
          ),
        ),

        // Global reusable cinematic Level-Up overlay
        if (activeLevelUp != null)
          Positioned.fill(
            child: LevelUpOverlay(
              event: activeLevelUp,
              settings: controller.settings,
              onDismiss: controller.dismissActiveLevelUp,
            ),
          ),
      ],
    );
  }
}

class _SystemLoadingScreen extends StatelessWidget {
  const _SystemLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.abyss,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: AppColors.cyan,
                backgroundColor: AppColors.electricBlue.withValues(alpha: 0.2),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              '[ INITIALIZING SYSTEM ]',
              style: AppTypography.systemTag,
            ),
          ],
        ),
      ),
    );
  }
}
