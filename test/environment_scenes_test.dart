import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_awakening/app.dart';
import 'package:project_awakening/core/theme/app_theme.dart';
import 'package:project_awakening/data/models/activity.dart';
import 'package:project_awakening/data/models/app_snapshot.dart';
import 'package:project_awakening/data/models/character_attribute.dart';
import 'package:project_awakening/data/models/character_profile.dart';
import 'package:project_awakening/data/models/environment_scene.dart';
import 'package:project_awakening/data/models/system_settings.dart';
import 'package:project_awakening/data/repositories/app_data_repository.dart';
import 'package:project_awakening/domain/services/local_notification_service.dart';
import 'package:project_awakening/domain/services/progression_service.dart';
import 'package:project_awakening/domain/services/system_feedback_service.dart';
import 'package:project_awakening/features/character/widgets/environment_backdrop.dart';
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
  test('Environment catalog provides 6 free starters, 6 tiered unlocks, and valid image assets on disk', () {
    final now = DateTime(2026, 12, 20);
    final catalog = EnvironmentScene.catalog(initialUnlockTime: now);

    expect(catalog.length, 12);

    final starters = catalog.where((e) => e.isStarter).toList();
    final tiered = catalog.where((e) => !e.isStarter).toList();
    expect(starters.length, 6);
    expect(tiered.length, 6);
    expect(starters.every((e) => e.isUnlocked), isTrue);
    expect(tiered.every((e) => !e.isUnlocked), isTrue);

    // Every non-void scene must reference an actual bundled asset file
    for (final scene in catalog) {
      if (scene.sceneKind == EnvironmentSceneKind.awakeningVoid) {
        expect(scene.assetPath, isNull);
      } else {
        expect(scene.assetPath, isNotNull);
        expect(
          File(scene.assetPath!).existsSync(),
          isTrue,
          reason: 'Missing generated asset file: ${scene.assetPath}',
        );
      }
    }
  });

  test('ProgressionService unlocks each tiered environment at its exact attribute or character rank threshold', () {
    const progression = ProgressionService();
    final now = DateTime(2026, 12, 20);
    final baseAttrs = CharacterAttribute.defaults(now: now);
    final baseChar = CharacterProfile.initial(now: now);
    final baseEnvs = EnvironmentScene.catalog(initialUnlockTime: now);

    // Lv. 1 baseline: no new unlocks
    final lv1Eval = progression.evaluateEnvironments(
      currentEnvironments: baseEnvs,
      character: baseChar,
      attributes: baseAttrs,
      timestamp: now,
    );
    expect(lv1Eval.newlyUnlocked, isEmpty);

    // Raise Soul to Lv. 5 -> unlocks Moonlit Waterfall only
    final soulLv5Attrs = baseAttrs
        .map((a) => a.key == 'soul' ? a.copyWith(level: 5) : a)
        .toList();
    final soulEval = progression.evaluateEnvironments(
      currentEnvironments: baseEnvs,
      character: baseChar,
      attributes: soulLv5Attrs,
      timestamp: now,
    );
    expect(soulEval.newlyUnlocked.map((e) => e.id), ['env_moonlit_waterfall']);

    // Raise all attributes to Lv. 5 and Character to Lv. 12 -> unlocks remaining 5
    final maxedAttrs = baseAttrs.map((a) => a.copyWith(level: 5)).toList();
    final cRankChar = baseChar.copyWith(level: 12);
    final fullEval = progression.evaluateEnvironments(
      currentEnvironments: soulEval.environments,
      character: cRankChar,
      attributes: maxedAttrs,
      timestamp: now,
    );
    expect(
      fullEval.newlyUnlocked.map((e) => e.id).toSet(),
      {
        'env_midnight_library',
        'env_shadow_dojo',
        'env_rainy_shrine',
        'env_hall_of_honors',
        'env_astral_spire',
      },
    );
    expect(fullEval.environments.every((e) => e.isUnlocked), isTrue);
  });

  test('Legacy pre-v11 snapshot migrates cleanly and AppController enforces unlock checks on equipEnvironment', () async {
    final now = DateTime(2026, 12, 20);
    final rawJson = AppSnapshot.initial(now: now)
        .copyWith(
          onboardingCompleted: true,
          character: CharacterProfile.initial(now: now).copyWith(level: 12),
          attributes: CharacterAttribute.defaults(now: now)
              .map((a) => a.key == 'intelligence' ? a.copyWith(level: 5) : a)
              .toList(),
        )
        .toJson();

    // Simulate a legacy v10 save without `environments` or `activeEnvironmentId`
    rawJson['schemaVersion'] = 10;
    rawJson.remove('environments');
    (rawJson['character'] as Map<String, dynamic>).remove('activeEnvironmentId');

    final migrated = AppSnapshot.fromJson(rawJson);
    expect(migrated.environments.length, 12);
    expect(
      migrated.character.activeEnvironmentId,
      EnvironmentScene.defaultEnvironmentId,
    );

    final repo = _InMemoryRepository(migrated);
    final controller = AppController(
      repository: repo,
      notificationService: _NoOpNotificationService(),
      feedbackService: const _NoOpFeedbackService(),
    );
    await controller.initialize();

    // Reconcile automatically unlocks Midnight Library (Int Lv 5) & Astral Spire (Char Lv 12)
    final midnightLib = controller.environments
        .firstWhere((e) => e.id == 'env_midnight_library');
    final astralSpire =
        controller.environments.firstWhere((e) => e.id == 'env_astral_spire');
    final shadowDojo =
        controller.environments.firstWhere((e) => e.id == 'env_shadow_dojo');
    expect(midnightLib.isUnlocked, isTrue);
    expect(astralSpire.isUnlocked, isTrue);
    expect(shadowDojo.isUnlocked, isFalse);

    // Attempting to equip a locked scene is ignored
    await controller.equipEnvironment('env_shadow_dojo');
    expect(
      controller.activeEnvironment.id,
      EnvironmentScene.defaultEnvironmentId,
    );

    // Equipping an unlocked scene updates activeEnvironment and persists
    await controller.equipEnvironment('env_midnight_library');
    expect(controller.activeEnvironment.id, 'env_midnight_library');

    final persisted = await repo.loadSnapshot();
    expect(persisted.character.activeEnvironmentId, 'env_midnight_library');
  });

  testWidgets('EnvironmentBackdrop renders all 12 scenes and particle styles cleanly', (tester) async {
    final catalog = EnvironmentScene.catalog();
    for (final scene in catalog) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SizedBox(
              width: 390,
              height: 844,
              child: EnvironmentBackdrop(
                environment: scene,
                accentColor: scene.accentColor,
                particlesEnabled: true,
                reducedMotion: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Profile sheet Scenes tab displays starters & locked realms, hides redundant title preview, and equips on Save Profile', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = DateTime(2026, 12, 20);
    final snapshot = AppSnapshot.initial(now: now).copyWith(
      onboardingCompleted: true,
    );
    final controller = AppController(
      repository: _InMemoryRepository(snapshot),
      notificationService: _NoOpNotificationService(),
      feedbackService: const _NoOpFeedbackService(),
    );
    await controller.initialize();

    await tester.pumpWidget(ProjectAwakeningApp(controller: controller));
    await tester.pump(const Duration(milliseconds: 350));

    expect(
      find.byKey(const ValueKey('character_environment_backdrop')),
      findsOneWidget,
    );
    expect(
      controller.activeEnvironment.id,
      EnvironmentScene.defaultEnvironmentId,
    );

    // Open Profile sheet via Top-Left Identity HUD
    await tester.tap(find.byKey(const ValueKey('top_left_identity_hud')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Redundant title preview bar below Character Name is removed
    expect(
      find.byKey(const ValueKey('profile_selected_title_preview')),
      findsNothing,
    );

    // Switch to Scenes tab inside Profile sheet
    final scenesTab = find.byKey(const ValueKey('profile_tab_scenes'));
    expect(scenesTab, findsOneWidget);
    await tester.tap(scenesTab);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('6/12'), findsOneWidget);
    expect(find.text('Awakening Void'), findsOneWidget);

    // Scroll inside the Profile Scenes list to reveal Quiet Forest and select it
    final scenesList = find.byKey(const ValueKey('profile_scenes_list'));
    final quietForestCard = find.byKey(const ValueKey('env_card_env_quiet_forest'));
    for (var i = 0; i < 6 && quietForestCard.evaluate().isEmpty; i++) {
      await tester.drag(scenesList, const Offset(0, -180));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Quiet Forest'), findsOneWidget);
    expect(quietForestCard, findsOneWidget);

    await tester.ensureVisible(quietForestCard);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(quietForestCard);
    await tester.pump(const Duration(milliseconds: 200));

    // Save Profile commits the selected scene
    await tester.tap(find.text('SAVE PROFILE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(controller.activeEnvironment.id, 'env_quiet_forest');
    expect(tester.takeException(), isNull);

    // Wait for the top System notification banner to auto-dismiss, then verify
    // Progression Hub opens cleanly without a Scenes tab.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('hud_achievements_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Titles'), findsOneWidget);
    expect(find.text('Scenes'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
