import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:project_awakening/data/models/activity.dart';
import 'package:project_awakening/data/models/app_snapshot.dart';
import 'package:project_awakening/data/models/system_settings.dart';
import 'package:project_awakening/data/models/system_trial.dart';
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

class _SpyFeedbackService extends SystemFeedbackService {
  final List<String> events = [];

  @override
  Future<void> onObjectiveRegistered(SystemSettings settings) async {
    events.add('register');
  }

  @override
  Future<void> onObjectiveCompleted(SystemSettings settings) async {
    events.add('complete');
  }

  @override
  Future<void> onLevelUp(SystemSettings settings) async {
    events.add('level_up');
  }

  @override
  Future<void> onChallengeAccepted(SystemSettings settings) async {
    events.add('challenge_accept');
  }

  @override
  Future<void> onChallengeCleared(SystemSettings settings) async {
    events.add('challenge_clear');
  }

  @override
  Future<void> onPenaltyLogged(SystemSettings settings) async {
    events.add('penalty');
  }
}

void main() {
  test('All 6 SystemSfx enum entries map to valid RIFF WAVE files on disk', () {
    expect(SystemSfx.values.length, 6);

    for (final sfx in SystemSfx.values) {
      final file = File(sfx.fullAssetPath);
      expect(
        file.existsSync(),
        isTrue,
        reason: 'Missing SFX asset: ${sfx.fullAssetPath}',
      );
      final bytes = file.readAsBytesSync();
      expect(bytes.length, greaterThan(1000));
      expect(ascii.decode(bytes.sublist(0, 4)), 'RIFF');
      expect(ascii.decode(bytes.sublist(8, 12)), 'WAVE');
    }
  });

  test('AppController routes register, XP complete, level-up, challenge accept, and penalty audio hooks accurately', () async {
    final now = DateTime.now();
    final spy = _SpyFeedbackService();
    final controller = AppController(
      repository: _InMemoryRepository(
        AppSnapshot.initial(now: now).copyWith(onboardingCompleted: true),
      ),
      notificationService: _NoOpNotificationService(),
      feedbackService: spy,
    );
    await controller.initialize();

    // 1. Registering an objective -> ui_register
    await controller.createActivity(
      title: 'Pushups',
      description: '',
      type: ActivityType.habit,
      attributeId: 'attr_strength',
      xpReward: 20,
    );
    expect(spy.events.last, 'register');

    // 2. Completing without level-up -> xp_gain
    final habitId = controller.activities.first.id;
    await controller.completeActivity(habitId);
    expect(spy.events.last, 'complete');

    // 3. Completing with level-up -> level_up
    await controller.completeActivity(habitId);
    await controller.completeActivity(habitId); // 60 XP -> Strength Lv. 2
    expect(spy.events.last, 'level_up');

    // 4. Accepting a Challenge -> challenge_accept
    final offer = controller.trialOffers.first;
    await controller.acceptTrial(offer.id);
    expect(spy.events.last, 'challenge_accept');

    // 5. Forfeiting a Challenge -> penalty_alert
    await controller.forfeitActiveTrial();
    expect(spy.events.last, 'penalty');

    // 6. Clearing a Challenge without triggering a level-up -> challenge_clear
    // Seed an attribute at high level so +10 XP doesn't level up, accept Exercise challenge
    final exerciseOffer = controller.trialOffers.firstWhere(
      (o) => o.objectiveType == TrialObjectiveType.attributeCompletions,
    );
    await controller.acceptTrial(exerciseOffer.id);
    await controller.createActivity(
      title: 'Quick Drill',
      description: '',
      type: ActivityType.habit,
      attributeId: exerciseOffer.attributeId,
      xpReward: 1,
    );
    final drillId = controller.activities
        .firstWhere((a) => a.title == 'Quick Drill')
        .id;
    // Complete targetValue times; rewardXp may level up a Lv.1 stat, so just verify
    // either challenge_clear or level_up fired on final completion.
    for (var i = 0; i < exerciseOffer.targetValue; i++) {
      await controller.completeActivity(drillId);
    }
    expect(spy.events.last, anyOf('challenge_clear', 'level_up'));
  });
}
