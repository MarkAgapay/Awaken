import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_awakening/app.dart';
import 'package:project_awakening/data/models/activity.dart';
import 'package:project_awakening/data/models/app_snapshot.dart';
import 'package:project_awakening/data/models/character_attribute.dart';
import 'package:project_awakening/data/models/character_profile.dart';
import 'package:project_awakening/data/models/system_settings.dart';
import 'package:project_awakening/data/repositories/app_data_repository.dart';
import 'package:project_awakening/domain/services/local_notification_service.dart';
import 'package:project_awakening/domain/services/system_feedback_service.dart';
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
  test('Compact JSON backup shrinks payload dramatically and round-trips full progress cleanly', () async {
    final now = DateTime(2026, 12, 21, 18, 0);
    final seedAttrs = CharacterAttribute.defaults(now: now).map((a) {
      if (a.key == 'soul') return a.copyWith(level: 6, currentXp: 25, totalXp: 825);
      if (a.key == 'strength') return a.copyWith(level: 3, currentXp: 10, totalXp: 200);
      return a;
    }).toList();

    final seedSnapshot = AppSnapshot.initial(now: now).copyWith(
      onboardingCompleted: true,
      character: CharacterProfile.initial(now: now).copyWith(
        name: 'ANT',
        level: 9,
        currentXp: 140,
        totalXp: 4835,
        activeEnvironmentId: 'env_quiet_forest',
      ),
      attributes: seedAttrs,
    );

    final sourceController = AppController(
      repository: _InMemoryRepository(seedSnapshot),
      notificationService: _NoOpNotificationService(),
      feedbackService: const _NoOpFeedbackService(),
    );
    await sourceController.initialize();

    await sourceController.createActivity(
      title: 'Meditation',
      description: '10 min breathwork',
      type: ActivityType.habit,
      attributeId: 'attr_soul',
      xpReward: 50,
    );
    await sourceController.acceptTrial(sourceController.trialOffers.first.id);
    await sourceController.equipEnvironment('env_moonlit_waterfall');

    // Suggested filename format
    expect(
      sourceController.suggestedBackupFileName(now: now),
      'awaken_backup_2026-12-21.json',
    );

    // Compact JSON must be significantly smaller than raw full-catalog pretty JSON
    final compactJson = sourceController.exportBackupJson();
    final verbosePrettyJson = const JsonEncoder.withIndent('  ').convert(
      (await _InMemoryRepository(seedSnapshot).loadSnapshot()).toJson(),
    );
    expect(compactJson.length, lessThan(verbosePrettyJson.length * 0.45));

    // Restore into a completely fresh Lv. 1 controller
    final freshController = AppController(
      repository: _InMemoryRepository(AppSnapshot.initial(now: now)),
      notificationService: _NoOpNotificationService(),
      feedbackService: const _NoOpFeedbackService(),
    );
    await freshController.initialize();

    final error = await freshController.importBackupJson(compactJson);
    expect(error, isNull);

    expect(freshController.character.name, 'ANT');
    expect(freshController.character.level, 9);
    expect(freshController.character.totalXp, 4835);
    expect(freshController.attributeByKey('soul').level, 6);
    expect(freshController.attributeByKey('strength').level, 3);
    expect(freshController.activities.length, 1);
    expect(freshController.activities.first.title, 'Meditation');
    expect(freshController.activeEnvironment.id, 'env_moonlit_waterfall');
    expect(freshController.environments.length, 12);
    expect(freshController.activeTrial, isNotNull);
    expect(
      freshController.activeTrial!.id,
      sourceController.activeTrial!.id,
    );
  });

  testWidgets('Settings sheet shows Export File, Import File, and manual paste fallback cleanly', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = DateTime.now();
    final snapshot = AppSnapshot.initial(now: now).copyWith(
      onboardingCompleted: true,
      settings: const SystemSettings(
        visualEffectsEnabled: true,
        reducedMotion: true,
        soundEffectsEnabled: false,
      ),
    );
    final controller = AppController(
      repository: _InMemoryRepository(snapshot),
      notificationService: _NoOpNotificationService(),
      feedbackService: const _NoOpFeedbackService(),
    );
    await controller.initialize();

    await tester.pumpWidget(ProjectAwakeningApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('hud_settings_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('settings_export_backup_file')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_import_backup_file')), findsOneWidget);
    expect(find.text('EXPORT FILE'), findsOneWidget);
    expect(find.text('IMPORT FILE'), findsOneWidget);
    expect(find.text('Paste JSON manually'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
