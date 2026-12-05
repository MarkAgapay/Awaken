import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/level_up_overlay.dart';
import '../../core/widgets/system_notification_banner.dart';
import '../../core/widgets/xp_burst_overlay.dart';
import '../../state/app_scope.dart';
import '../character/character_screen.dart';
import '../collection/collection_screen.dart';
import '../onboarding/awakening_onboarding_screen.dart';
import '../quests/quests_screen.dart';
import '../tasks/tasks_screen.dart';
import '../world/world_screen.dart';

/// Root five-destination navigation shell hosting all primary screens,
/// System notification banners, and cinematic Level-Up overlays.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;

  static const List<Widget> _screens = [
    CharacterScreen(),
    WorldScreen(),
    TasksScreen(),
    QuestsScreen(),
    CollectionScreen(),
  ];

  static const List<_NavItem> _navItems = [
    _NavItem(
      label: 'Character',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
    _NavItem(
      label: 'World',
      icon: Icons.public_outlined,
      activeIcon: Icons.public_rounded,
    ),
    _NavItem(
      label: 'Tasks',
      icon: Icons.task_alt_outlined,
      activeIcon: Icons.task_alt_rounded,
    ),
    _NavItem(
      label: 'Quests',
      icon: Icons.flag_outlined,
      activeIcon: Icons.flag_rounded,
    ),
    _NavItem(
      label: 'Collection',
      icon: Icons.auto_awesome_mosaic_outlined,
      activeIcon: Icons.auto_awesome_mosaic_rounded,
    ),
  ];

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
              Expanded(
                child: IndexedStack(
                  index: _currentIndex,
                  children: _screens,
                ),
              ),
            ],
          ),
          bottomNavigationBar: _SystemBottomNavBar(
            items: _navItems,
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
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

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class _SystemBottomNavBar extends StatelessWidget {
  const _SystemBottomNavBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<_NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.abyss,
        border: Border(
          top: BorderSide(
            color: AppColors.electricBlue.withValues(alpha: 0.3),
            width: 1.0,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final selected = index == currentIndex;

              return Expanded(
                child: InkWell(
                  onTap: () => onTap(index),
                  splashColor: AppColors.cyan.withValues(alpha: 0.14),
                  highlightColor: Colors.transparent,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: selected ? 26 : 0,
                        height: 2.5,
                        margin: const EdgeInsets.only(bottom: 6),
                        decoration: BoxDecoration(
                          color: AppColors.cyan,
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: AppColors.cyan.withValues(alpha: 0.8),
                                    blurRadius: 8,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      Icon(
                        selected ? item.activeIcon : item.icon,
                        size: 22,
                        color: selected ? AppColors.cyan : AppColors.textMuted,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          fontSize: 10.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? AppColors.textPrimary
                              : AppColors.textMuted,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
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
