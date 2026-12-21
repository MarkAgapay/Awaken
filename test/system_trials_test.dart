import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_awakening/app.dart';
import 'package:project_awakening/data/models/activity.dart';
import 'package:project_awakening/data/models/app_snapshot.dart';
import 'package:project_awakening/data/models/character_attribute.dart';
import 'package:project_awakening/data/models/chronicle_entry.dart';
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

class _NoOpFeedbackService extends SystemFeedbackService {
  const _NoOpFeedbackService();

  @override
  Future<void> onObjectiveRegistered(SystemSettings settings) async {}

  @override
  Future<void> onObjectiveCompleted(SystemSettings settings) async {}

  @override
  Future<void> onLevelUp(SystemSettings settings) async {}

  @override
  Future<void> onChallengeAccepted(SystemSettings settings) async {}

  @override
  Future<void> onChallengeCleared(SystemSettings settings) async {}

  @override
  Future<void> onPenaltyLogged(SystemSettings settings) async {}
}

void main() {
  test('TrialBoardState generates 3 distinct weekly System offers and scales +1 Level duration at higher attribute levels', () {
    final now = DateTime(2026, 12, 21);
    final lv1Attrs = CharacterAttribute.defaults(now: now);
    final lv1Offers =
        TrialBoardState.generateWeeklyOffers(attributes: lv1Attrs, now: now);

    expect(lv1Offers.length, 3);
    expect(
      lv1Offers.map((o) => o.objectiveType).toList(),
      [
        TrialObjectiveType.levelGain,
        TrialObjectiveType.attributeXp,
        TrialObjectiveType.attributeCompletions,
      ],
    );
    expect(lv1Offers.map((o) => o.attributeId).toSet().length, 3);
    expect(lv1Offers.first.durationDays, 7);

    // High-level attributes get extended timeframes for the +1 Level trial
    final lv12Attrs = lv1Attrs.map((a) => a.copyWith(level: 12)).toList();
    final lv12Offers =
        TrialBoardState.generateWeeklyOffers(attributes: lv12Attrs, now: now);
    expect(lv12Offers.first.durationDays, 10);

    final lv22Attrs = lv1Attrs.map((a) => a.copyWith(level: 22)).toList();
    final lv22Offers =
        TrialBoardState.generateWeeklyOffers(attributes: lv22Attrs, now: now);
    expect(lv22Offers.first.durationDays, 14);

    // Growth Edge slot intentionally targets the user's lowest-level attribute
    final gymHeavyAttrs = lv1Attrs.map((a) {
      if (a.key == 'soul') return a.copyWith(level: 1, totalXp: 0);
      return a.copyWith(level: 12, totalXp: 1500);
    }).toList();
    final balancedOffers = TrialBoardState.generateWeeklyOffers(
      attributes: gymHeavyAttrs,
      now: now,
    );
    expect(balancedOffers[2].isGrowthEdge, isTrue);
    expect(balancedOffers[2].attributeKey, 'soul');
    expect(balancedOffers[2].targetValue, 3);
  });

  test('Reroll refreshes all 3 offers and enforces the 3-day cooldown', () async {
    final baseTime = DateTime(2026, 12, 21, 10, 0);
    final snapshot = AppSnapshot.initial(now: baseTime).copyWith(
      onboardingCompleted: true,
    );
    final controller = AppController(
      repository: _InMemoryRepository(snapshot),
      notificationService: _NoOpNotificationService(),
      feedbackService: const _NoOpFeedbackService(),
    );
    await controller.initialize();

    final initialIds = controller.trialOffers.map((o) => o.id).toList();
    expect(controller.trialBoard.canRerollAt(baseTime), isTrue);

    final didReroll = await controller.rerollChallengeOffers(
      nowOverride: baseTime,
    );
    expect(didReroll, isTrue);

    final afterIds = controller.trialOffers.map((o) => o.id).toList();
    expect(afterIds, isNot(equals(initialIds)));
    expect(controller.trialOffers.length, 3);
    expect(controller.trialOffers.every((o) => o.isOffered), isTrue);

    // Blocked while inside 3-day cooldown
    expect(
      controller.trialBoard.canRerollAt(baseTime.add(const Duration(days: 2))),
      isFalse,
    );
    final blocked = await controller.rerollChallengeOffers(
      nowOverride: baseTime.add(const Duration(days: 2)),
    );
    expect(blocked, isFalse);

    // Available again after 3 days
    final afterCooldown = baseTime.add(const Duration(days: 3, minutes: 1));
    expect(controller.trialBoard.canRerollAt(afterCooldown), isTrue);
    final secondReroll = await controller.rerollChallengeOffers(
      nowOverride: afterCooldown,
    );
    expect(secondReroll, isTrue);
  });

  test('Accepting and completing a +1 Level Trial awards bonus XP, logs Chronicle victory, and clears activeTrial', () async {
    final now = DateTime.now();
    final snapshot = AppSnapshot.initial(now: now).copyWith(
      onboardingCompleted: true,
    );
    final levelOffer = snapshot.trialBoard!.offers
        .firstWhere((o) => o.objectiveType == TrialObjectiveType.levelGain);

    final trainingHabit = Activity(
      id: 'act_trial_train',
      title: 'Heavy Training',
      description: '',
      type: ActivityType.habit,
      attributeId: levelOffer.attributeId,
      xpReward: 70, // Lv. 1 attribute needs 60 XP -> Lv. 2
      trackingRule: const TrackingRule(mode: TrackingMode.dailyMultiple),
      status: ActivityStatus.active,
      completionCount: 0,
      createdAt: now,
      updatedAt: now,
    );

    final repo = _InMemoryRepository(
      snapshot.copyWith(activities: [trainingHabit]),
    );
    final controller = AppController(
      repository: repo,
      notificationService: _NoOpNotificationService(),
      feedbackService: const _NoOpFeedbackService(),
    );
    await controller.initialize();

    await controller.acceptTrial(levelOffer.id);
    expect(controller.activeTrial, isNotNull);
    expect(controller.activeTrial!.id, levelOffer.id);

    // Second concurrent trial acceptance is blocked while one is active
    final secondOffer = controller.trialOffers[1];
    await controller.acceptTrial(secondOffer.id);
    expect(controller.activeTrial!.id, levelOffer.id);

    // Complete the activity -> raises target attribute Lv. 1 -> Lv. 2 -> clears Trial!
    await controller.completeActivity(trainingHabit.id);

    expect(controller.activeTrial, isNull);
    expect(controller.trialsCleared, 1);
    expect(controller.trialsFailed, 0);
    // Completed slot immediately replenished with a fresh offered challenge
    expect(controller.trialOffers.length, 3);
    expect(controller.trialOffers.every((o) => o.isOffered), isTrue);
    expect(
      controller.trialOffers.any((o) => o.id == levelOffer.id),
      isFalse,
    );
    // Target attribute received both the 70 XP activity reward AND the Trial bonus XP
    final updatedAttr = controller.attributeById(levelOffer.attributeId);
    expect(updatedAttr.totalXp, 70 + levelOffer.rewardXp);
    expect(
      controller.chronicleEntries.any(
        (e) => e.title.startsWith('Challenge Cleared:'),
      ),
      isTrue,
    );
  });

  test('Forfeiting an active Trial deducts XP, applies Attribute Fatigue & Fractured Aura, and logs penalty', () async {
    final now = DateTime.now();
    final baseSnapshot = AppSnapshot.initial(now: now).copyWith(
      onboardingCompleted: true,
    );
    final offer = baseSnapshot.trialBoard!.offers.first;

    // Seed target attribute & character with XP so deduction is observable
    final seededAttrs = baseSnapshot.attributes.map((a) {
      if (a.id != offer.attributeId) return a;
      return a.copyWith(level: 2, currentXp: 25, totalXp: 85);
    }).toList();
    final seededChar = baseSnapshot.character.copyWith(
      level: 2,
      currentXp: 25,
      totalXp: 125,
    );

    final controller = AppController(
      repository: _InMemoryRepository(
        baseSnapshot.copyWith(character: seededChar, attributes: seededAttrs),
      ),
      notificationService: _NoOpNotificationService(),
      feedbackService: const _NoOpFeedbackService(),
    );
    await controller.initialize();

    await controller.acceptTrial(offer.id);
    expect(controller.activeTrial, isNotNull);

    await controller.forfeitActiveTrial();

    expect(controller.activeTrial, isNull);
    expect(controller.trialsFailed, 1);
    expect(controller.isAuraFractured, isTrue);

    final penalizedAttr = controller.attributeById(offer.attributeId);
    expect(penalizedAttr.isFatigued, isTrue);
    expect(penalizedAttr.totalXp, 85 - offer.penaltyXp);
    expect(
      controller.chronicleEntries.any(
        (e) =>
            e.type == ChronicleEventType.penaltyLogged &&
            e.title.startsWith('Challenge Forfeited:'),
      ),
      isTrue,
    );
  });

  test('Expired active Trial automatically resolves on deadline check with XP loss, Fatigue, and Fractured Aura', () async {
    final now = DateTime.now();
    final baseSnapshot = AppSnapshot.initial(now: now).copyWith(
      onboardingCompleted: true,
    );
    final offer = baseSnapshot.trialBoard!.offers.first;
    final seededAttrs = baseSnapshot.attributes.map((a) {
      if (a.id != offer.attributeId) return a;
      return a.copyWith(level: 2, currentXp: 50, totalXp: 110);
    }).toList();

    final controller = AppController(
      repository: _InMemoryRepository(
        baseSnapshot.copyWith(
          character: baseSnapshot.character.copyWith(
            level: 2,
            currentXp: 50,
            totalXp: 150,
          ),
          attributes: seededAttrs,
        ),
      ),
      notificationService: _NoOpNotificationService(),
      feedbackService: const _NoOpFeedbackService(),
    );
    await controller.initialize();

    final acceptedAt = now.subtract(Duration(days: offer.durationDays + 1));
    await controller.acceptTrial(offer.id, nowOverride: acceptedAt);
    expect(controller.activeTrial, isNotNull);

    final didExpire = await controller.checkTrialDeadlines(nowOverride: now);
    expect(didExpire, isTrue);
    expect(controller.activeTrial, isNull);
    expect(controller.trialsFailed, 1);
    expect(controller.isAuraFractured, isTrue);
    expect(controller.attributeById(offer.attributeId).isFatigued, isTrue);
    expect(
      controller.attributeById(offer.attributeId).totalXp,
      110 - offer.penaltyXp,
    );
    expect(
      controller.chronicleEntries.any(
        (e) =>
            e.type == ChronicleEventType.penaltyLogged &&
            e.title.startsWith('Challenge Failed:'),
      ),
      isTrue,
    );
  });

  testWidgets('UI flow: accept a voluntary System Trial, see active HUD pill, and forfeit with penalty confirmation', (tester) async {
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

    // No challenge active initially -> idle CHALLENGE/OPEN notifier sits below top-right buttons
    expect(find.byKey(const ValueKey('active_trial_hud_pill')), findsNothing);
    final idlePill = find.byKey(const ValueKey('idle_challenge_hud_pill'));
    expect(idlePill, findsOneWidget);
    expect(find.text('CHALLENGE'), findsOneWidget);
    expect(find.text('OPEN'), findsOneWidget);

    // Tap idle Challenge notifier -> opens directly to Challenges tab
    await tester.tap(idlePill);
    await tester.pumpAndSettle();

    // 3 voluntary System offers + Reroll button are presented
    expect(controller.trialOffers.length, 3);
    expect(find.byKey(const ValueKey('reroll_challenges_button')), findsOneWidget);

    // Scroll down to verify Slot 3 displays the GROWTH EDGE badge, then scroll back up
    final trialsList = find.byKey(const ValueKey('system_trials_list'));
    for (var i = 0; i < 6 && find.text('GROWTH EDGE').evaluate().isEmpty; i++) {
      await tester.drag(trialsList, const Offset(0, -220));
      await tester.pumpAndSettle();
    }
    expect(find.text('GROWTH EDGE'), findsWidgets);

    final firstOffer = controller.trialOffers.first;
    final acceptBtn = find.byKey(ValueKey('accept_trial_${firstOffer.id}'));
    for (var i = 0; i < 6 && acceptBtn.evaluate().isEmpty; i++) {
      await tester.drag(trialsList, const Offset(0, 260));
      await tester.pumpAndSettle();
    }
    expect(acceptBtn, findsOneWidget);

    await tester.ensureVisible(acceptBtn);
    await tester.pumpAndSettle();
    await tester.tap(acceptBtn);
    await tester.pumpAndSettle();

    // Confirm Challenge Contract dialog
    expect(find.text('[ CHALLENGE CONTRACT ]'), findsOneWidget);
    await tester.tap(find.text('ACCEPT CHALLENGE'));
    await tester.pumpAndSettle();

    expect(controller.activeTrial, isNotNull);
    expect(find.byKey(const ValueKey('active_trial_card')), findsOneWidget);

    // Close modal -> active challenge countdown pill is visible on CharacterScreen
    Navigator.of(tester.element(find.byKey(const ValueKey('active_trial_card'))))
        .pop();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    final hudPill = find.byKey(const ValueKey('active_trial_hud_pill'));
    expect(hudPill, findsOneWidget);

    // Verify Challenge notifier sits directly below the Progression Hub &
    // Settings buttons and does not extend beyond the Profile card's bounds.
    final profileRect =
        tester.getRect(find.byKey(const ValueKey('top_left_identity_hud')));
    final hubBtnRect =
        tester.getRect(find.byKey(const ValueKey('hud_achievements_button')));
    final settingsBtnRect =
        tester.getRect(find.byKey(const ValueKey('hud_settings_button')));
    final pillRect = tester.getRect(hudPill);
    expect(pillRect.top, greaterThanOrEqualTo(hubBtnRect.bottom));
    expect(pillRect.top, greaterThanOrEqualTo(settingsBtnRect.bottom));
    expect(pillRect.left, greaterThanOrEqualTo(profileRect.right));
    expect(pillRect.bottom, lessThanOrEqualTo(profileRect.bottom + 0.5));
    expect(pillRect.width, lessThanOrEqualTo(profileRect.width));

    // Tap active challenge pill -> opens directly to Challenges tab
    await tester.tap(hudPill);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('active_trial_card')), findsOneWidget);

    // Forfeit active challenge via confirmation modal
    final forfeitBtn = find.byKey(const ValueKey('forfeit_active_trial_button'));
    await tester.ensureVisible(forfeitBtn);
    await tester.pumpAndSettle();
    await tester.tap(forfeitBtn);
    await tester.pumpAndSettle();

    expect(find.text('[ FORFEIT CHALLENGE ]'), findsOneWidget);
    await tester.tap(find.text('CONFIRM FORFEIT'));
    await tester.pumpAndSettle();

    expect(controller.activeTrial, isNull);
    expect(controller.isAuraFractured, isTrue);
    expect(controller.attributeById(firstOffer.attributeId).isFatigued, isTrue);
    expect(tester.takeException(), isNull);
  });
}
