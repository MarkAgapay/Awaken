import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_awakening/app.dart';
import 'package:project_awakening/core/constants/attribute_icons.dart';
import 'package:project_awakening/core/theme/app_colors.dart';
import 'package:project_awakening/core/theme/app_theme.dart';
import 'package:project_awakening/core/widgets/glow_progress_bar.dart';
import 'package:project_awakening/core/widgets/system_notification_banner.dart';
import 'package:project_awakening/core/widgets/xp_burst_overlay.dart';
import 'package:project_awakening/data/models/achievement.dart';
import 'package:project_awakening/data/models/activity.dart';
import 'package:project_awakening/data/models/activity_completion.dart';
import 'package:project_awakening/data/models/app_snapshot.dart';
import 'package:project_awakening/data/models/aura_style.dart';
import 'package:project_awakening/data/models/character_attribute.dart';
import 'package:project_awakening/data/models/chronicle_entry.dart';
import 'package:project_awakening/data/models/system_settings.dart';
import 'package:project_awakening/data/repositories/app_data_repository.dart';
import 'package:project_awakening/domain/services/local_notification_service.dart';
import 'package:project_awakening/domain/services/system_feedback_service.dart';
import 'package:project_awakening/features/character/widgets/anatomical_avatar_stage.dart';
import 'package:project_awakening/features/character/widgets/anatomical_body_geometry.dart';
import 'package:project_awakening/features/tasks/widgets/activity_card.dart';
import 'package:project_awakening/state/app_controller.dart';

class _InMemoryRepository implements AppDataRepository {
  _InMemoryRepository(this._snapshot);

  AppSnapshot _snapshot;

  @override
  Future<AppSnapshot> loadSnapshot() async => _snapshot;

  @override
  Future<void> saveSnapshot(AppSnapshot snapshot) async {
    _snapshot = snapshot;
  }
}

class _NoOpNotificationService extends LocalNotificationService {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => false;

  @override
  Future<bool> sendTestSystemAlert() async => false;

  @override
  Future<void> syncSchedules({
    required SystemSettings settings,
    required List<Activity> activities,
  }) async {}
}

class _NoOpFeedbackService extends SystemFeedbackService {
  const _NoOpFeedbackService();

  @override
  Future<void> onObjectiveRegistered(SystemSettings settings) async {}

  @override
  Future<void> onObjectiveCompleted(SystemSettings settings) async {}

  @override
  Future<void> onLevelUp(SystemSettings settings) async {}
}

void main() {
  test('AnatomicalBodyGeometry builds symmetrical cached geometry and shockwave metrics for all 5 slots', () {
    final geom = AnatomicalBodyGeometry.forSize(const Size(240, 428));
    expect(geom.bodySilhouette.getBounds().width, greaterThan(60));
    expect(geom.bodySilhouette.getBounds().height, greaterThan(250));
    expect(geom.jointNodes.length, greaterThanOrEqualTo(15));
    expect(geom.disciplineVertebrae.length, 9);
    for (var slot = 0; slot < 5; slot++) {
      expect(geom.shockwaveMetricsBySlot[slot], isNotEmpty);
      expect(geom.focalPointsBySlot[slot], isNotNull);
    }
  });

  testWidgets(
    'AnatomicalAvatarStage renders all 5 level-scaled highlight zones, breathing loop, particles, and meridian shockwave cleanly',
    (tester) async {
      final now = DateTime(2026, 1, 1);
      final highAttrs = CharacterAttribute.defaults(now: now)
          .asMap()
          .entries
          .map((e) => e.value.copyWith(level: 2 + e.key * 7))
          .toList();
      final sovereignAura = AuraStyle.catalog(initialUnlockTime: now).last;

      for (var i = 0; i < highAttrs.length; i++) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: SizedBox(
                width: 360,
                height: 600,
                child: AnatomicalAvatarStage(
                  activeAura: sovereignAura,
                  characterLevel: 50,
                  attributes: highAttrs,
                  selectedAttribute: highAttrs[i],
                  shockwaveTrigger: i + 1,
                  shockwaveColor: highAttrs[i].color,
                  shockwaveSlot: i,
                  settings: const SystemSettings(
                    visualEffectsEnabled: true,
                    reducedMotion: false,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull);
      }
    },
  );

  test('TitleRarity hierarchy maps starter vs forged vs ascendant vs sovereign milestones accurately, and Penalty Mode color is distinct from Strength & all attribute swatches', () {
    final catalog = Achievement.defaults();

    // Starter / Common
    expect(Achievement.rarityForTitle('The Awakened', catalog), TitleRarity.starter);
    expect(Achievement.rarityForAchievementId('ach_first_completion'), TitleRarity.starter);

    // Forged / Rare
    expect(Achievement.rarityForAchievementId('ach_str_lv3'), TitleRarity.forged);
    expect(Achievement.rarityForTitle('Iron Contender', catalog), TitleRarity.forged);

    // Ascendant / Epic
    expect(Achievement.rarityForAchievementId('ach_str_lv15'), TitleRarity.ascendant);
    expect(Achievement.rarityForAchievementId('ach_streak_30'), TitleRarity.ascendant);

    // Sovereign / Mythic
    expect(Achievement.rarityForAchievementId('ach_str_lv50'), TitleRarity.sovereign);
    expect(Achievement.rarityForAchievementId('ach_char_lv50'), TitleRarity.sovereign);
    expect(Achievement.rarityForTitle('S-Rank Sovereign', catalog), TitleRarity.sovereign);

    // Ordering check
    expect(TitleRarity.sovereign.rankOrder, greaterThan(TitleRarity.ascendant.rankOrder));
    expect(TitleRarity.ascendant.rankOrder, greaterThan(TitleRarity.forged.rankOrder));
    expect(TitleRarity.forged.rankOrder, greaterThan(TitleRarity.starter.rankOrder));

    // Dedicated Penalty Mode color avoids colliding with Strength, Danger, or any customizable attribute swatch
    expect(AppColors.penalty, isNot(equals(const Color(AppColors.strengthHex))));
    expect(AppColors.penalty, isNot(equals(AppColors.danger)));
    expect(
      AttributeIcons.colorPalette.map(Color.new),
      everyElement(isNot(equals(AppColors.penalty))),
    );
    expect(
      AttributeIcons.colorPalette.map(Color.new),
      everyElement(isNot(equals(AppColors.penaltyDeep))),
    );
  });

  test('Level-to-glow scaling and particle density scale up and drop proportionally on de-level', () {
    final g1 = AnatomicalAvatarStage.attributeGlowFactor(1);
    final g2 = AnatomicalAvatarStage.attributeGlowFactor(2);
    final g10 = AnatomicalAvatarStage.attributeGlowFactor(10);
    final g30 = AnatomicalAvatarStage.attributeGlowFactor(30);
    expect(g1, lessThan(g2));
    expect(g2, lessThan(g10));
    expect(g10, lessThan(g30));
    expect(g30, closeTo(1.0, 0.001));

    final p1 = AnatomicalAvatarStage.ambientParticleCount(1);
    final p12 = AnatomicalAvatarStage.ambientParticleCount(12);
    final p50 = AnatomicalAvatarStage.ambientParticleCount(50);
    expect(p1, lessThan(p12));
    expect(p12, lessThan(p50));
    expect(p50, AnatomicalAvatarStage.maxAmbientParticles);
  });

  test('Manual penalties support real de-leveling (floored at Lv. 1), fatigue debuff, streak reset, and Chronicle logging', () async {
    final now = DateTime.now();
    final xpPenaltyHabit = Activity(
      id: 'act_xp_pen',
      title: 'Daily Lift',
      description: '',
      type: ActivityType.habit,
      attributeId: 'attr_strength',
      xpReward: 70, // Lv 1 attr needs 60 XP -> Lv 2 with 10 XP
      trackingRule: const TrackingRule(mode: TrackingMode.dailyMultiple),
      status: ActivityStatus.active,
      completionCount: 0,
      penaltyType: PenaltyType.xpLoss,
      penaltyXp: 25,
      createdAt: now,
      updatedAt: now,
    );
    final fatigueHabit = Activity(
      id: 'act_fatigue',
      title: 'Deep Reading',
      description: '',
      type: ActivityType.habit,
      attributeId: 'attr_intelligence',
      xpReward: 40,
      trackingRule: const TrackingRule(mode: TrackingMode.dailyMultiple),
      status: ActivityStatus.active,
      completionCount: 0,
      penaltyType: PenaltyType.attributeFatigue,
      createdAt: now,
      updatedAt: now,
    );
    final streakHabit = Activity(
      id: 'act_streak',
      title: 'Morning Discipline',
      description: '',
      type: ActivityType.habit,
      attributeId: 'attr_discipline',
      xpReward: 20,
      trackingRule: const TrackingRule(mode: TrackingMode.dailyMultiple),
      status: ActivityStatus.active,
      completionCount: 3,
      bestStreak: 0,
      penaltyType: PenaltyType.streakReset,
      createdAt: now.subtract(const Duration(days: 5)),
      updatedAt: now,
    );

    final seededCompletions = [
      ActivityCompletion(
        id: 'c1',
        activityId: 'act_streak',
        activityTitleSnapshot: 'Morning Discipline',
        activityType: ActivityType.habit,
        attributeId: 'attr_discipline',
        attributeNameSnapshot: 'Discipline',
        xpAwarded: 20,
        completedAt: now.subtract(const Duration(days: 2)),
      ),
      ActivityCompletion(
        id: 'c2',
        activityId: 'act_streak',
        activityTitleSnapshot: 'Morning Discipline',
        activityType: ActivityType.habit,
        attributeId: 'attr_discipline',
        attributeNameSnapshot: 'Discipline',
        xpAwarded: 20,
        completedAt: now.subtract(const Duration(days: 1)),
      ),
      ActivityCompletion(
        id: 'c3',
        activityId: 'act_streak',
        activityTitleSnapshot: 'Morning Discipline',
        activityType: ActivityType.habit,
        attributeId: 'attr_discipline',
        attributeNameSnapshot: 'Discipline',
        xpAwarded: 20,
        completedAt: now.subtract(const Duration(hours: 2)),
      ),
    ];

    final snapshot = AppSnapshot.initial(now: now).copyWith(
      onboardingCompleted: true,
      activities: [xpPenaltyHabit, fatigueHabit, streakHabit],
      completions: seededCompletions,
    );

    final controller = AppController(
      repository: _InMemoryRepository(snapshot),
      notificationService: _NoOpNotificationService(),
      feedbackService: const _NoOpFeedbackService(),
    );
    await controller.initialize();

    // 1. Level up Strength & Character via two completions (140 XP)
    await controller.completeActivity('act_xp_pen');
    await controller.completeActivity('act_xp_pen');
    expect(controller.attributeByKey('strength').level, 2);
    expect(controller.character.level, 2);

    // 2. 1st slip = 1.0x base penalty -> de-levels Attribute & Character
    final firstSlip = await controller.logActivityPenalty(
      'act_xp_pen',
      overrideType: PenaltyType.xpLoss,
      overrideXp: 100,
    );
    expect(firstSlip?.didDeLevel, isTrue);
    expect(firstSlip?.multiplierApplied, 1.0);
    expect(firstSlip?.triggeredFracturedAura, isFalse);
    expect(controller.consecutiveSlips, 1);
    expect(controller.isAuraFractured, isFalse);
    expect(controller.attributeByKey('strength').level, 1);
    expect(controller.attributeByKey('strength').currentXp, 40);
    expect(controller.character.level, 1);
    expect(controller.character.currentXp, 40);
    expect(
      controller.chronicleEntries.any((e) => e.type == ChronicleEventType.levelDown),
      isTrue,
    );
    expect(
      controller.chronicleEntries.any((e) => e.type == ChronicleEventType.penaltyLogged),
      isTrue,
    );

    // 3. 2nd consecutive slip = 1.5x escalated XP loss + triggers Fractured Aura!
    final secondSlip = await controller.logDirectAttributePenalty(
      attributeId: 'attr_strength',
      baseXp: 20, // 20 * 1.5 = 30 XP deducted (40 -> 10)
      reason: 'Missed second session',
    );
    expect(secondSlip.multiplierApplied, 1.5);
    expect(secondSlip.xpDeducted, 30);
    expect(secondSlip.triggeredFracturedAura, isTrue);
    expect(controller.consecutiveSlips, 2);
    expect(controller.isAuraFractured, isTrue);
    expect(controller.attributeByKey('strength').currentXp, 10);

    // 4. Floor check: deducting huge XP never drops below Level 1 / 0 XP
    await controller.logActivityPenalty(
      'act_xp_pen',
      overrideType: PenaltyType.xpLoss,
      overrideXp: 500,
    );
    expect(controller.attributeByKey('strength').level, 1);
    expect(controller.attributeByKey('strength').currentXp, 0);
    expect(controller.character.level, 1);
    expect(controller.character.currentXp, 0);

    // 5. Completing any task stabilizes Fractured Aura and resets consecutive slips
    await controller.completeActivity('act_xp_pen');
    expect(controller.consecutiveSlips, 0);
    expect(controller.isAuraFractured, isFalse);

    // 6. Fatigue debuff dims attribute, halves next XP, then clears
    await controller.logActivityPenalty('act_fatigue');
    expect(controller.attributeByKey('intelligence').isFatigued, isTrue);
    await controller.completeActivity('act_fatigue'); // 40 XP * 0.5 = 20 XP
    expect(controller.attributeByKey('intelligence').isFatigued, isFalse);
    expect(controller.attributeByKey('intelligence').currentXp, 20);

    // 7. Streak reset zeroes active streak while preserving best streak (3d)
    expect(controller.streakDaysForActivity('act_streak'), 3);
    await controller.logActivityPenalty('act_streak');
    expect(controller.streakDaysForActivity('act_streak'), 0);
    expect(controller.bestHabitStreak, greaterThanOrEqualTo(3));
  });

  test('AppSnapshot.fromJson cleanly migrates legacy v7 data to schema v8', () {
    final legacyJson = {
      'schemaVersion': 7,
      'lastModifiedAt': '2026-01-01T10:00:00.000',
      'onboardingCompleted': true,
      'character': {
        'id': 'character_primary',
        'name': 'Jin',
        'level': 6,
        'currentXp': 40,
        'totalXp': 900,
        'activeTitle': 'D-Rank Vanguard',
        'avatarStyleKey': 'sentinel_crest',
        'createdAt': '2026-01-01T00:00:00.000',
        'updatedAt': '2026-01-01T10:00:00.000',
      },
      'attributes': CharacterAttribute.defaults()
          .map((a) => a.toJson())
          .toList(),
      'equipmentSlots': [
        {'id': 'slot_weapon', 'type': 'weapon', 'label': 'Weapon', 'equippedItemName': 'Cobalt Edge'},
        {'id': 'slot_aura', 'type': 'aura', 'label': 'Aura', 'equippedItemName': 'Astral Resonance'},
      ],
      'cosmetics': [
        {
          'id': 'cos_aura_violet',
          'name': 'Astral Resonance',
          'slotType': 'aura',
          'unlockedAt': '2026-01-01T09:00:00.000',
        },
      ],
      'grandQuests': [
        {'id': 'q1', 'title': 'Old Quest'},
      ],
      'realmTrials': [
        {'id': 't1', 'title': 'Old Trial'},
      ],
    };

    final migrated = AppSnapshot.fromJson(legacyJson);
    expect(migrated.schemaVersion, AppSnapshot.currentSchemaVersion);
    expect(migrated.character.name, 'Jin');
    expect(migrated.character.level, 6);
    expect(migrated.character.activeAuraId, 'aura_astral_resonance');
    expect(
      migrated.auras
          .firstWhere((a) => a.id == 'aura_astral_resonance')
          .isUnlocked,
      isTrue,
    );
  });

  testWidgets(
    'Portrait Anatomical Status HUD, 5-slot dock, two-stage drawer & completion shockwave work cleanly on narrow screens',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final now = DateTime.now();
      final seedTask = Activity(
        id: 'act_str_1',
        title: 'Push-up Session',
        description: '3 sets of 20',
        type: ActivityType.task,
        attributeId: 'attr_strength',
        xpReward: 35,
        trackingRule: const TrackingRule(mode: TrackingMode.singleCompletion),
        status: ActivityStatus.active,
        completionCount: 0,
        penaltyType: PenaltyType.xpLoss,
        penaltyXp: 15,
        createdAt: now,
        updatedAt: now,
      );

      final initialSnapshot = AppSnapshot.initial(now: now).copyWith(
        onboardingCompleted: true,
        activities: [seedTask],
        settings: const SystemSettings(
          visualEffectsEnabled: true,
          reducedMotion: true,
          soundEffectsEnabled: false,
        ),
      );

      final controller = AppController(
        repository: _InMemoryRepository(initialSnapshot),
        notificationService: _NoOpNotificationService(),
        feedbackService: const _NoOpFeedbackService(),
      );
      await controller.initialize();

      await tester.pumpWidget(ProjectAwakeningApp(controller: controller));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Verify Top-Left HUD, custom ProfileAvatar top-right placement (above XP bar & right of name/title),
      // minimal Top-Right HUD, & 5-slot dock
      final profileCardFinder = find.byKey(const ValueKey('top_left_identity_hud'));
      final avatarFinder = find.byKey(const ValueKey('home_profile_avatar'));
      final xpBarFinder = find.descendant(
        of: profileCardFinder,
        matching: find.byType(GlowProgressBar),
      );
      final nameFinder = find.descendant(
        of: profileCardFinder,
        matching: find.text('Awakened'),
      );
      final titleFinder = find.descendant(
        of: profileCardFinder,
        matching: find.text('The Awakened'),
      );

      expect(profileCardFinder, findsOneWidget);
      expect(avatarFinder, findsOneWidget);
      expect(xpBarFinder, findsOneWidget);

      final avatarRect = tester.getRect(avatarFinder);
      final nameRect = tester.getRect(nameFinder);
      final titleRect = tester.getRect(titleFinder);
      final xpBarRect = tester.getRect(xpBarFinder);
      // Avatar sits to the LEFT of Name/Title and ABOVE the full-width EXP bar
      expect(avatarRect.right, lessThanOrEqualTo(nameRect.left));
      expect(avatarRect.right, lessThanOrEqualTo(titleRect.left));
      expect(avatarRect.bottom, lessThanOrEqualTo(xpBarRect.top));

      expect(find.byKey(const ValueKey('hud_radar_button')), findsNothing);
      expect(find.byKey(const ValueKey('hud_achievements_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('hud_settings_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('dock_attr_strength')), findsOneWidget);
      expect(find.byKey(const ValueKey('dock_attr_intelligence')), findsOneWidget);
      expect(find.byKey(const ValueKey('dock_attr_discipline')), findsOneWidget);
      expect(find.byKey(const ValueKey('dock_attr_soul')), findsOneWidget);
      expect(find.byKey(const ValueKey('dock_attr_achievement')), findsOneWidget);
      expect(find.text('STR 1'), findsOneWidget);

      // Phase 1: Tap Strength slot -> Floating HUD pill appears with + / − mode toggle, Tasks (1) & New Task
      await tester.tap(find.byKey(const ValueKey('dock_attr_strength')));
      await tester.pumpAndSettle();
      expect(find.text('Tasks (1)'), findsOneWidget);
      expect(find.byKey(const ValueKey('stage1_mode_reward')), findsOneWidget);
      expect(find.byKey(const ValueKey('stage1_mode_penalty')), findsOneWidget);
      expect(find.byKey(const ValueKey('stage1_add_button')), findsOneWidget);

      // Switch Phase 1 toggle to − (Penalty Mode) -> transitions directly into Phase 2 task list
      // with minus (−) indicators replacing the left checkboxes
      await tester.tap(find.byKey(const ValueKey('stage1_mode_penalty')));
      await tester.pumpAndSettle();
      expect(find.text('Push-up Session'), findsOneWidget);
      expect(find.byKey(const ValueKey('task_penalty_act_str_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('task_check_act_str_1')), findsNothing);
      expect(find.text('Direct Penalty'), findsOneWidget);

      // Penalty Mode overflow menu (⋮) hides Focus Chamber & Log Penalty, keeping Edit & Delete
      await tester.tap(find.byKey(const ValueKey('task_menu_act_str_1')));
      await tester.pumpAndSettle();
      expect(find.text('Focus Chamber'), findsNothing);
      expect(find.textContaining('Log Penalty'), findsNothing);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      // Dismiss popup menu
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Tapping left minus (−) indicator opens Log Penalty Impact Preview cleanly
      await tester.tap(find.byKey(const ValueKey('task_penalty_act_str_1')));
      await tester.pumpAndSettle();
      expect(find.text('IMPACT PREVIEW'), findsOneWidget);
      expect(find.text('Log Penalty: Push-up Session'), findsOneWidget);
      await tester.tap(find.text('CANCEL'));
      await tester.pumpAndSettle();

      // Switch Phase 2 toggle back to + (Reward Mode) -> restores left checkbox & full ⋮ menu
      await tester.tap(find.byKey(const ValueKey('stage2_mode_reward')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('task_check_act_str_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('task_penalty_act_str_1')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('task_menu_act_str_1')));
      await tester.pumpAndSettle();
      expect(find.text('Focus Chamber'), findsOneWidget);
      expect(find.text('Log Penalty (XP Loss)'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Complete task -> awards XP & triggers shockwave fade-out then restore
      await tester.tap(find.byKey(const ValueKey('task_check_act_str_1')));
      await tester.pump(const Duration(milliseconds: 120));
      expect(controller.character.totalXp, 35);
      expect(controller.attributeByKey('strength').totalXp, 35);

      // Wait for shockwave timer + XP burst/notice timers to finish cleanly
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Tap active Strength slot again -> deselects and hides drawer
      await tester.tap(find.byKey(const ValueKey('dock_attr_strength')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('stage1_tasks_button')), findsNothing);
      expect(find.byKey(const ValueKey('stage2_collapse_button')), findsNothing);

      // Tap the central anatomical character model -> opens Status Radar & fixed-height Chronicle modal
      await tester.tap(find.byKey(const ValueKey('anatomical_character_hitbox')));
      await tester.pumpAndSettle();
      expect(find.text('Radar & Log'), findsOneWidget);
      expect(find.text('ATTRIBUTE RESONANCE'), findsOneWidget);
      expect(find.text('SYSTEM CHRONICLE'), findsOneWidget);
      expect(find.byKey(const ValueKey('system_chronicle_scrollbox')), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('system_chronicle_scrollbox'))).height,
        lessThanOrEqualTo(220.5),
      );
      expect(find.text('Push-up Session'), findsOneWidget);
      await tester.tap(find.text('Analytics'));
      await tester.pumpAndSettle();
      expect(find.text('7-Day Progression Log'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Tap Top-Left Identity HUD -> opens Profile Customization sheet (custom photo upload, Titles & Scenes tabs, NO redundant title preview bar, NO crests)
      await tester.tap(find.byKey(const ValueKey('top_left_identity_hud')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('profile_upload_avatar_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('profile_pick_photo_chip')), findsOneWidget);
      expect(find.byKey(const ValueKey('profile_selected_title_preview')), findsNothing);
      expect(find.byKey(const ValueKey('profile_tab_titles')), findsOneWidget);
      expect(find.byKey(const ValueKey('profile_tab_scenes')), findsOneWidget);
      expect(find.byKey(const ValueKey('profile_title_search')), findsOneWidget);
      expect(find.byKey(const ValueKey('profile_unlocked_only_toggle')), findsOneWidget);
      expect(find.byKey(const ValueKey('profile_tab_crests')), findsNothing);
      expect(find.text('Hex Sentinel'), findsNothing);
      expect(tester.takeException(), isNull);

      // Toggle Unlocked Only off -> displays locked higher-tier titles (Sovereign / Ascendant / Forged) cleanly in 2-column grid
      await tester.tap(find.byKey(const ValueKey('profile_unlocked_only_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('SOVEREIGN'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('CANCEL'));
      await tester.pumpAndSettle();

      // Verify custom profile picture updates cleanly and persists to snapshot JSON
      const samplePngBase64 =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+X2f0AAAAASUVORK5CYII=';
      await controller.updateCharacterIdentity(
        name: 'Jin',
        profileImageBase64: samplePngBase64,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(controller.character.hasProfileImage, isTrue);
      expect(find.byType(Image), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Open Top-Right Achievements/Titles/Auras/Badges/Daily sheet cleanly and verify Titles rarity display
      await tester.tap(find.byKey(const ValueKey('hud_achievements_button')));
      await tester.pumpAndSettle();
      expect(find.text('Awards'), findsOneWidget);
      expect(find.text('Titles'), findsOneWidget);
      expect(find.text('Auras'), findsOneWidget);
      expect(find.text('Badges'), findsOneWidget);
      expect(find.text('Daily'), findsOneWidget);
      await tester.tap(find.text('Titles'));
      await tester.pumpAndSettle();
      expect(find.text('STARTER'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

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

      await tester.pump(const Duration(seconds: 4));
    },
  );
}
