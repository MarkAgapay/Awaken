import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_awakening/core/theme/app_colors.dart';
import 'package:project_awakening/core/theme/app_theme.dart';
import 'package:project_awakening/core/widgets/system_notification_banner.dart';
import 'package:project_awakening/core/widgets/xp_burst_overlay.dart';
import 'package:project_awakening/data/models/activity.dart';
import 'package:project_awakening/data/models/character_attribute.dart';
import 'package:project_awakening/data/models/system_settings.dart';
import 'package:project_awakening/features/tasks/widgets/activity_card.dart';
import 'package:project_awakening/state/app_controller.dart';

void main() {
  testWidgets(
    'ActivityCard does not overflow on narrow screens or with long attribute names',
    (tester) async {
      final now = DateTime(2026, 1, 1);
      final activity = Activity(
        id: 'task_1',
        title: 'Adapt LigtasMarikina to Web',
        description:
            'to allow groupmates to test and to serve as a possible expansion idea of the project',
        type: ActivityType.task,
        attributeId: 'attr_achievement',
        xpReward: 100,
        trackingRule: const TrackingRule(mode: TrackingMode.singleCompletion),
        status: ActivityStatus.active,
        completionCount: 0,
        createdAt: now,
        updatedAt: now,
      );

      final attributes = [
        CharacterAttribute(
          id: 'attr_achievement',
          key: 'achievement',
          name: 'Achievement',
          description: 'Major milestones',
          iconKey: 'achievement',
          colorHex: AppColors.warning.toARGB32(),
          level: 1,
          currentXp: 0,
          totalXp: 0,
          sortOrder: 0,
          updatedAt: now,
        ),
        CharacterAttribute(
          id: 'attr_long',
          key: 'long',
          name: 'Very Long Custom Attribute Name For Stress Testing',
          description: 'Stress test',
          iconKey: 'achievement',
          colorHex: AppColors.warning.toARGB32(),
          level: 1,
          currentXp: 0,
          totalXp: 0,
          sortOrder: 1,
          updatedAt: now,
        ),
      ];

      for (final width in [360.0, 320.0]) {
        for (final attr in attributes) {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.darkTheme,
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: width,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: ActivityCard(
                        activity: activity,
                        attribute: attr,
                        completionsToday: 0,
                        quantityToday: 0,
                        streakDays: 0,
                        isDoneTodayOnce: false,
                        onComplete: () async {},
                        onLogQuantity: () {},
                        onEdit: () {},
                        onDelete: () {},
                        onStartFocus: () {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets(
    'SystemNotificationBanner and XpBurstOverlay render without yellow debug underline outside Scaffold',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Stack(
            children: [
              const Scaffold(body: SizedBox.shrink()),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SystemNotificationBanner(
                  notice: const SystemNotice(
                    id: 'notice_1',
                    tag: 'SYSTEM',
                    message: 'Task completed successfully',
                    detail: '+100 XP granted to Achievement',
                  ),
                  onDismiss: (_) {},
                ),
              ),
              Positioned.fill(
                child: XpBurstOverlay(
                  event: const XpBurstEvent(
                    id: 'xp_1',
                    xpAmount: 100,
                    attributeName: 'Achievement',
                    color: AppColors.cyan,
                  ),
                  settings: const SystemSettings(),
                  onComplete: (_) {},
                ),
              ),
            ],
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 250));

      for (final text in [
        '[ SYSTEM ]',
        'Task completed successfully',
        '+100 XP granted to Achievement',
        '+100 XP',
        '· Achievement',
      ]) {
        final element = tester.element(find.text(text));
        final defaultStyle = DefaultTextStyle.of(element).style;
        expect(
          defaultStyle.decoration,
          isNot(TextDecoration.underline),
          reason: 'Text "$text" should not inherit yellow debug underline',
        );
      }

      // Let timers complete cleanly so test teardown has no pending timers
      await tester.pump(const Duration(seconds: 4));
    },
  );
}
