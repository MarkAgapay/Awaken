import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/progression_config.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/achievement.dart';
import '../../data/models/activity.dart';
import '../../data/models/activity_completion.dart';
import '../../data/models/app_snapshot.dart';
import '../../data/models/aura_style.dart';
import '../../data/models/character_attribute.dart';
import '../../data/models/character_profile.dart';
import '../../data/models/chronicle_entry.dart';
import '../../data/models/daily_directive.dart';
import '../../data/models/environment_scene.dart';
import '../../data/models/honor_badge.dart';
import '../../data/models/system_settings.dart';
import '../../data/models/system_trial.dart';
import '../../data/repositories/app_data_repository.dart';
import '../../domain/services/local_notification_service.dart';
import '../../domain/services/progression_service.dart';
import '../../domain/services/system_feedback_service.dart';

/// Authoritative System banner notification payload.
class SystemNotice {
  const SystemNotice({
    required this.id,
    required this.tag,
    required this.message,
    this.detail,
    this.accentColor = AppColors.cyan,
  });

  final String id;
  final String tag;
  final String message;
  final String? detail;
  final Color accentColor;
}

/// Floating "+XX XP" feedback event emitted whenever real XP is acquired.
class XpBurstEvent {
  const XpBurstEvent({
    required this.id,
    required this.xpAmount,
    required this.attributeName,
    required this.color,
  });

  final String id;
  final int xpAmount;
  final String attributeName;
  final Color color;
}

/// Summary returned when a manual penalty / slip is logged on a task or attribute.
class PenaltyOutcome {
  const PenaltyOutcome({
    required this.attributeId,
    required this.penaltyType,
    required this.summary,
    this.xpDeducted = 0,
    this.didDeLevel = false,
    this.triggeredFracturedAura = false,
    this.multiplierApplied = 1.0,
  });

  final String attributeId;
  final PenaltyType penaltyType;
  final String summary;
  final int xpDeducted;
  final bool didDeLevel;
  final bool triggeredFracturedAura;
  final double multiplierApplied;
}

/// Non-mutating preview of an XP penalty before confirmation.
class PenaltyImpactPreview {
  const PenaltyImpactPreview({
    required this.baseXp,
    required this.effectiveXp,
    required this.multiplier,
    required this.willFractureAura,
    required this.nextSlipCount,
    required this.deduction,
  });

  final int baseXp;
  final int effectiveXp;
  final double multiplier;
  final bool willFractureAura;
  final int nextSlipCount;
  final ProgressionDeductionResult deduction;
}

/// Primary application state controller coordinating persistence, progression,
/// tasks/habits, Daily Directives, Focus Chamber, Auras, Achievements, Titles,
/// Badges, analytics, and backup.
class AppController extends ChangeNotifier {
  AppController({
    required this._repository,
    this._progressionService = const ProgressionService(),
    this._feedbackService = const SystemFeedbackService(),
    LocalNotificationService? notificationService,
  }) : _notificationService = notificationService ?? LocalNotificationService();

  final AppDataRepository _repository;
  final ProgressionService _progressionService;
  final SystemFeedbackService _feedbackService;
  final LocalNotificationService _notificationService;
  final math.Random _random = math.Random();

  AppSnapshot _snapshot = AppSnapshot.initial();
  bool _isLoading = true;
  String? _errorMessage;

  final Queue<LevelUpEvent> _pendingLevelUps = Queue<LevelUpEvent>();
  LevelUpEvent? _activeLevelUp;
  SystemNotice? _activeNotice;
  XpBurstEvent? _activeXpBurst;
  String? _highlightedAttributeId;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get onboardingCompleted => _snapshot.onboardingCompleted;

  ProgressionService get progression => _progressionService;
  CharacterProfile get character => _snapshot.character;
  List<CharacterAttribute> get attributes =>
      List.unmodifiable(_snapshot.attributes);
  List<Activity> get activities => List.unmodifiable(_snapshot.activities);
  List<ActivityCompletion> get completions =>
      List.unmodifiable(_snapshot.completions);
  List<ChronicleEntry> get chronicleEntries =>
      List.unmodifiable(_snapshot.chronicleEntries);
  List<Achievement> get achievements => List.unmodifiable(_snapshot.achievements);
  List<AuraStyle> get auras => List.unmodifiable(_snapshot.auras);
  List<EnvironmentScene> get environments =>
      List.unmodifiable(_snapshot.environments);
  List<HonorBadge> get honorBadges => List.unmodifiable(_snapshot.honorBadges);
  int get totalFocusMinutes => _snapshot.totalFocusMinutes;
  int get dailyDirectivesCleared => _snapshot.dailyDirectivesCleared;
  int get consecutiveSlips => _snapshot.consecutiveSlips;
  bool get isAuraFractured => _snapshot.isAuraFractured;
  double get nextPenaltyMultiplier => _snapshot.consecutiveSlips >= 1 ? 1.5 : 1.0;
  SystemSettings get settings => _snapshot.settings;

  /// Pure preview of what an XP slip penalty will deduct and whether it triggers
  /// escalation (`1.5×`), Fractured Aura, or de-leveling.
  PenaltyImpactPreview previewXpPenalty({
    required String attributeId,
    required int baseXp,
  }) {
    final safeBase = baseXp.clamp(
      ProgressionConfig.minActivityXp,
      ProgressionConfig.maxActivityXp,
    );
    final nextSlipCount = _snapshot.consecutiveSlips + 1;
    final multiplier = nextSlipCount >= 2 ? 1.5 : 1.0;
    final effectiveXp = (safeBase * multiplier).round();
    final attr = attributeById(attributeId);
    final deduction = _progressionService.deductExperience(
      character: _snapshot.character,
      attribute: attr,
      xpPenalty: effectiveXp,
    );
    return PenaltyImpactPreview(
      baseXp: safeBase,
      effectiveXp: effectiveXp,
      multiplier: multiplier,
      willFractureAura: nextSlipCount >= 2,
      nextSlipCount: nextSlipCount,
      deduction: deduction,
    );
  }

  DailyDirectiveState get dailyDirective {
    final todayKey = DailyDirectiveState.dateKeyFor(DateTime.now());
    if (_snapshot.dailyDirective.dateKey != todayKey) {
      return DailyDirectiveState.forDate(DateTime.now());
    }
    return _snapshot.dailyDirective;
  }

  /// Current weekly System Trial board (3 voluntary offers + optional active trial).
  TrialBoardState get trialBoard {
    final now = DateTime.now();
    final existing = _snapshot.trialBoard;
    if (existing == null) {
      return TrialBoardState.forWeek(attributes: _snapshot.attributes, now: now);
    }
    return existing.refreshForWeekIfNeeded(
      attributes: _snapshot.attributes,
      now: now,
    );
  }

  SystemTrial? get activeTrial => trialBoard.activeTrial;
  List<SystemTrial> get trialOffers => List.unmodifiable(trialBoard.offers);
  int get trialsCleared => trialBoard.trialsCleared;
  int get trialsFailed => trialBoard.trialsFailed;

  /// Computes current progress toward [trial.targetValue].
  int trialProgressFor(SystemTrial trial) {
    if (trial.isResolved) {
      return trial.progressCount.clamp(0, trial.targetValue);
    }
    if (!trial.isActive) return 0;

    return switch (trial.objectiveType) {
      TrialObjectiveType.levelGain => (attributeById(trial.attributeId).level -
              trial.baselineAttributeLevel)
          .clamp(0, trial.targetValue),
      TrialObjectiveType.attributeXp =>
        trial.progressCount.clamp(0, trial.targetValue),
      TrialObjectiveType.attributeCompletions =>
        trial.progressCount.clamp(0, trial.targetValue),
    };
  }

  double trialProgressRatio(SystemTrial trial) {
    if (trial.targetValue <= 0) return 0;
    return (trialProgressFor(trial) / trial.targetValue).clamp(0.0, 1.0);
  }

  /// Pure preview of the XP deduction & potential de-leveling for failing or
  /// forfeiting [trial] (in addition to Attribute Fatigue & Fractured Aura).
  ProgressionDeductionResult previewTrialPenalty(SystemTrial trial) {
    final attr = attributeById(trial.attributeId);
    return _progressionService.deductExperience(
      character: _snapshot.character,
      attribute: attr,
      xpPenalty: trial.penaltyXp,
    );
  }

  /// Counts today's genuine activity completions (excluding directive & trial
  /// rewards) so Daily Directives cannot self-trigger.
  int get _directiveEligibleCompletionsToday {
    final now = DateTime.now();
    return _snapshot.completions.where((c) {
      return _isSameDay(c.completedAt, now) &&
          c.xpAwarded > 0 &&
          !c.activityId.startsWith('daily_') &&
          !c.activityId.startsWith('trial_');
    }).length;
  }

  int get _directiveEligibleXpToday {
    final now = DateTime.now();
    return _snapshot.completions
        .where(
          (c) =>
              _isSameDay(c.completedAt, now) &&
              !c.activityId.startsWith('daily_') &&
              !c.activityId.startsWith('trial_'),
        )
        .fold<int>(0, (sum, c) => sum + c.xpAwarded);
  }

  int dailyDirectiveProgressFor(DailyDirectiveItem item) {
    final raw = switch (item.objectiveType) {
      DailyObjectiveType.completionsToday => _directiveEligibleCompletionsToday,
      DailyObjectiveType.xpToday => _directiveEligibleXpToday,
    };
    return raw.clamp(0, item.targetValue);
  }

  bool isDailyItemReadyToClaim(DailyDirectiveItem item) {
    return !item.isClaimed && dailyDirectiveProgressFor(item) >= item.targetValue;
  }

  bool get isDailyFullClearReady {
    final state = dailyDirective;
    return state.allItemsClaimed && !state.fullClearClaimed;
  }

  int get claimableDailyDirectiveCount {
    final state = dailyDirective;
    var count = 0;
    for (final item in state.items) {
      if (isDailyItemReadyToClaim(item)) count += 1;
    }
    if (isDailyFullClearReady) count += 1;
    return count;
  }

  LevelUpEvent? get activeLevelUp => _activeLevelUp;
  SystemNotice? get activeNotice => _activeNotice;
  XpBurstEvent? get activeXpBurst => _activeXpBurst;
  String? get highlightedAttributeId => _highlightedAttributeId;

  List<Activity> get activeActivities => _snapshot.activities
      .where((a) => a.status == ActivityStatus.active)
      .toList();

  List<Activity> get completedTaskActivities => _snapshot.activities
      .where((a) => a.status == ActivityStatus.completed)
      .toList();

  List<Activity> activeActivitiesForAttribute(String attributeId) {
    return _snapshot.activities
        .where(
          (a) => a.status == ActivityStatus.active && a.attributeId == attributeId,
        )
        .toList();
  }

  List<Activity> completedActivitiesForAttribute(String attributeId) {
    return _snapshot.activities
        .where(
          (a) =>
              a.status == ActivityStatus.completed &&
              a.attributeId == attributeId,
        )
        .toList();
  }

  /// Resolves the currently equipped Aura style.
  AuraStyle get activeAura {
    return _snapshot.auras.firstWhere(
      (a) => a.id == _snapshot.character.activeAuraId,
      orElse: () => _snapshot.auras.first,
    );
  }

  /// Resolves the accent color of the currently equipped Aura.
  Color get activeAuraColor => activeAura.accentColor;

  /// Resolves the currently equipped background Environment scene.
  EnvironmentScene get activeEnvironment {
    if (_snapshot.environments.isEmpty) {
      return EnvironmentScene.catalog().first;
    }
    return _snapshot.environments.firstWhere(
      (e) => e.id == _snapshot.character.activeEnvironmentId,
      orElse: () => _snapshot.environments.first,
    );
  }

  CharacterAttribute attributeById(String id) {
    return _snapshot.attributes.firstWhere(
      (a) => a.id == id,
      orElse: () => _snapshot.attributes.first,
    );
  }

  CharacterAttribute attributeByKey(String key) {
    return _snapshot.attributes.firstWhere(
      (a) => a.key == key,
      orElse: () => _snapshot.attributes.first,
    );
  }

  int completionsTodayForActivity(String activityId) {
    final now = DateTime.now();
    return _snapshot.completions.where((c) {
      return c.activityId == activityId && _isSameDay(c.completedAt, now);
    }).length;
  }

  int quantityTodayForActivity(String activityId) {
    final now = DateTime.now();
    return _snapshot.completions
        .where((c) => c.activityId == activityId && _isSameDay(c.completedAt, now))
        .fold<int>(0, (sum, c) => sum + c.quantity);
  }

  bool isDailyOnceCompletedToday(Activity activity) {
    return activity.isHabit &&
        activity.trackingRule.mode == TrackingMode.dailyOnce &&
        completionsTodayForActivity(activity.id) > 0;
  }

  /// Calculates consecutive scheduled days with at least one logged entry.
  /// Unscheduled weekday rest days do not break a habit's streak.
  /// Completions logged before [Activity.streakResetAt] are excluded while
  /// preserving historical XP and [Activity.bestStreak].
  int streakDaysForActivity(String activityId) {
    final activity =
        _snapshot.activities.where((a) => a.id == activityId).firstOrNull;
    final resetAt = activity?.streakResetAt;
    final dates = _snapshot.completions
        .where(
          (c) =>
              c.activityId == activityId &&
              (resetAt == null || c.completedAt.isAfter(resetAt)),
        )
        .map((c) => DateTime(c.completedAt.year, c.completedAt.month, c.completedAt.day))
        .toSet();
    if (dates.isEmpty) return 0;

    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);

    if (!dates.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var streak = 0;
    var guard = 0;
    while (guard < 366) {
      guard += 1;
      if (dates.contains(cursor)) {
        streak += 1;
        cursor = cursor.subtract(const Duration(days: 1));
      } else if (activity != null &&
          activity.isHabit &&
          !activity.isScheduledForDate(cursor)) {
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  int get bestHabitStreak {
    var best = 0;
    for (final activity in _snapshot.activities) {
      if (!activity.isHabit) continue;
      final current = streakDaysForActivity(activity.id);
      final candidate = math.max(activity.bestStreak, current);
      if (candidate > best) best = candidate;
    }
    return best;
  }

  CharacterAttribute get strongestAttribute {
    return _snapshot.attributes.reduce(
      (a, b) => a.totalXp >= b.totalXp ? a : b,
    );
  }

  int get totalRewardedCompletions =>
      _snapshot.completions.where((c) => c.xpAwarded > 0).length;

  /// Real 7-day XP breakdown (oldest day first, ending on today).
  List<({DateTime date, int xp})> get last7DaysXp {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(7, (offset) {
      final day = today.subtract(Duration(days: 6 - offset));
      final xp = _snapshot.completions
          .where((c) => _isSameDay(c.completedAt, day))
          .fold<int>(0, (sum, c) => sum + c.xpAwarded);
      return (date: day, xp: xp);
    });
  }

  /// Real 28-day (4-week) XP history for the consistency heatmap.
  List<({DateTime date, int xp})> get last28DaysXp {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(28, (offset) {
      final day = today.subtract(Duration(days: 27 - offset));
      final xp = _snapshot.completions
          .where((c) => _isSameDay(c.completedAt, day))
          .fold<int>(0, (sum, c) => sum + c.xpAwarded);
      return (date: day, xp: xp);
    });
  }

  int get totalCompletionsToday {
    final now = DateTime.now();
    return _snapshot.completions
        .where((c) => _isSameDay(c.completedAt, now) && c.xpAwarded > 0)
        .length;
  }

  int get xpEarnedToday {
    final now = DateTime.now();
    return _snapshot.completions
        .where((c) => _isSameDay(c.completedAt, now))
        .fold<int>(0, (sum, c) => sum + c.xpAwarded);
  }

  List<String> get unlockedTitles {
    final titles = <String>['The Awakened'];
    for (final ach in _snapshot.achievements) {
      if (ach.isUnlocked && ach.rewardTitle.isNotEmpty) {
        if (!titles.contains(ach.rewardTitle)) {
          titles.add(ach.rewardTitle);
        }
      }
    }
    return titles;
  }

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _snapshot = await _repository.loadSnapshot();
      final now = DateTime.now();
      var dirty = false;

      final refreshedBoard = (_snapshot.trialBoard ??
              TrialBoardState.forWeek(attributes: _snapshot.attributes, now: now))
          .refreshForWeekIfNeeded(attributes: _snapshot.attributes, now: now);
      if (!identical(refreshedBoard, _snapshot.trialBoard)) {
        _snapshot = _snapshot.copyWith(trialBoard: refreshedBoard);
        dirty = true;
      }

      final expiredResolution = _resolveExpiredTrialIfNeeded(_snapshot, now);
      if (expiredResolution.didExpire) {
        _snapshot = expiredResolution.snapshot;
        dirty = true;
      }

      final reconciled = _reconcileMilestones(_snapshot, now);
      if (reconciled.changed) {
        _snapshot = reconciled.snapshot;
        dirty = true;
      }
      if (dirty) {
        await _persist();
      }
      await _notificationService.initialize();
      await _syncNotifications();
      if (expiredResolution.failedTrial != null) {
        _pushNotice(
          tag: 'CHALLENGE FAILED',
          message: '${expiredResolution.failedTrial!.title} expired.',
          detail: expiredResolution.failureSummary,
          accentColor: AppColors.penalty,
        );
      }
    } catch (_) {
      _errorMessage = 'Failed to load local System data. Using fresh profile.';
      _snapshot = AppSnapshot.initial();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Awakening Onboarding
  // ---------------------------------------------------------------------------

  Future<void> completeOnboarding({
    required String characterName,
    String? profileImageBase64,
    List<
            ({
              String title,
              String description,
              String attributeKey,
              int xpReward,
              TrackingRule trackingRule,
            })>
        starterHabits = const [],
  }) async {
    final now = DateTime.now();
    final safeName =
        characterName.trim().isNotEmpty ? characterName.trim() : 'Awakened';

    final newActivities = <Activity>[];
    for (final habit in starterHabits) {
      final attr = attributeByKey(habit.attributeKey);
      newActivities.add(
        Activity(
          id: _generateId('act'),
          title: habit.title,
          description: habit.description,
          type: ActivityType.habit,
          attributeId: attr.id,
          xpReward: habit.xpReward,
          trackingRule: habit.trackingRule,
          status: ActivityStatus.active,
          completionCount: 0,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      onboardingCompleted: true,
      character: _snapshot.character.copyWith(
        name: safeName,
        profileImageBase64: profileImageBase64,
        updatedAt: now,
      ),
      activities: [...newActivities, ..._snapshot.activities],
    );

    await _persist();
    await _feedbackService.onObjectiveCompleted(_snapshot.settings);
    _pushNotice(
      tag: 'SYSTEM ONLINE',
      message: 'Awakening protocol complete.',
      detail: newActivities.isNotEmpty
          ? 'Welcome, $safeName · ${newActivities.length} starter habit${newActivities.length > 1 ? 's' : ''} registered.'
          : 'Welcome, $safeName.',
      accentColor: activeAuraColor,
    );
  }

  // ---------------------------------------------------------------------------
  // Identity, Attributes, Auras, Titles & Backup
  // ---------------------------------------------------------------------------

  Future<void> updateCharacterIdentity({
    required String name,
    String? activeTitle,
    String? activeEnvironmentId,
    String? profileImageBase64,
    bool clearProfileImage = false,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final now = DateTime.now();

    var resolvedEnvId = _snapshot.character.activeEnvironmentId;
    if (activeEnvironmentId != null) {
      final candidate = _snapshot.environments
          .where((e) => e.id == activeEnvironmentId)
          .firstOrNull;
      if (candidate != null && candidate.isUnlocked) {
        resolvedEnvId = candidate.id;
      }
    }

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      character: _snapshot.character.copyWith(
        name: trimmed,
        activeTitle: activeTitle ?? _snapshot.character.activeTitle,
        activeEnvironmentId: resolvedEnvId,
        profileImageBase64: profileImageBase64,
        clearProfileImage: clearProfileImage,
        updatedAt: now,
      ),
    );
    await _persist();
    _pushNotice(
      tag: 'SYSTEM',
      message: 'Status identity updated.',
      detail: trimmed,
    );
  }

  Future<void> equipTitle(String title) async {
    if (!unlockedTitles.contains(title)) return;
    final now = DateTime.now();
    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      character: _snapshot.character.copyWith(
        activeTitle: title,
        updatedAt: now,
      ),
    );
    await _persist();
    _pushNotice(
      tag: 'TITLE EQUIPPED',
      message: 'Active designation updated.',
      detail: title,
    );
  }

  Future<void> equipAura(String auraId) async {
    final aura = _snapshot.auras.where((a) => a.id == auraId).firstOrNull;
    if (aura == null || !aura.isUnlocked) return;

    final now = DateTime.now();
    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      character: _snapshot.character.copyWith(
        activeAuraId: aura.id,
        updatedAt: now,
      ),
    );
    await _persist();
    await _feedbackService.onObjectiveRegistered(_snapshot.settings);
    _pushNotice(
      tag: 'AURA EQUIPPED',
      message: 'Character aura synchronized.',
      detail: aura.name,
      accentColor: aura.accentColor,
    );
  }

  Future<void> equipEnvironment(String environmentId) async {
    final env = _snapshot.environments
        .where((e) => e.id == environmentId)
        .firstOrNull;
    if (env == null || !env.isUnlocked) return;

    final now = DateTime.now();
    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      character: _snapshot.character.copyWith(
        activeEnvironmentId: env.id,
        updatedAt: now,
      ),
    );
    await _persist();
    await _feedbackService.onObjectiveRegistered(_snapshot.settings);
    _pushNotice(
      tag: 'SCENE EQUIPPED',
      message: 'Sanctuary environment synchronized.',
      detail: env.name,
      accentColor: env.accentColor,
    );
  }

  Future<void> customizeAttribute({
    required String attributeId,
    required String name,
    required String description,
    required String iconKey,
    required int colorHex,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return;
    final now = DateTime.now();

    final updatedAttrs = _snapshot.attributes.map((attr) {
      if (attr.id != attributeId) return attr;
      return attr.copyWith(
        name: trimmedName,
        description: description.trim(),
        iconKey: iconKey,
        colorHex: colorHex,
        updatedAt: now,
      );
    }).toList();

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      attributes: updatedAttrs,
    );
    await _persist();
    _pushNotice(
      tag: 'SYSTEM',
      message: 'Attribute configuration updated.',
      detail: trimmedName,
      accentColor: Color(colorHex),
    );
  }

  Future<void> resetAttributeToDefault(String attributeId) async {
    final defaults = CharacterAttribute.defaults();
    final match = defaults.where((d) => d.id == attributeId).firstOrNull;
    if (match == null) return;
    await customizeAttribute(
      attributeId: attributeId,
      name: match.name,
      description: match.description,
      iconKey: match.iconKey,
      colorHex: match.colorHex,
    );
  }

  Future<void> updateSettings(SystemSettings updatedSettings) async {
    var nextSettings = updatedSettings;
    if (updatedSettings.dailyReminderEnabled &&
        !_snapshot.settings.dailyReminderEnabled) {
      final granted = await _notificationService.requestPermissions();
      if (!granted) {
        nextSettings = updatedSettings.copyWith(dailyReminderEnabled: false);
        _pushNotice(
          tag: 'PERMISSION REQUIRED',
          message: 'Notification permission was not granted.',
          detail: 'Enable notifications in device settings to schedule reminders.',
          accentColor: AppColors.warning,
        );
      }
    }

    final enabledSoundJustNow = updatedSettings.soundEffectsEnabled &&
        !_snapshot.settings.soundEffectsEnabled;

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: DateTime.now(),
      settings: nextSettings,
    );
    await _persist();
    await _syncNotifications();
    if (enabledSoundJustNow) {
      await _feedbackService.onObjectiveRegistered(nextSettings);
    }
    notifyListeners();
  }

  Future<bool> sendTestSystemNotification() async {
    final sent = await _notificationService.sendTestSystemAlert();
    _pushNotice(
      tag: sent ? 'SYSTEM ALERT SENT' : 'PERMISSION REQUIRED',
      message: sent
          ? 'Test notification dispatched.'
          : 'Notification permission is disabled.',
      detail: sent
          ? 'Check your device notification shade.'
          : 'Grant notification access to receive System reminders.',
      accentColor: sent ? AppColors.cyan : AppColors.warning,
    );
    return sent;
  }

  Future<void> _syncNotifications() async {
    await _notificationService.syncSchedules(
      settings: _snapshot.settings,
      activities: _snapshot.activities,
    );
    await _notificationService.syncTrialReminder(activeTrial);
  }

  /// Suggested filename for exported `.json` backup files.
  String suggestedBackupFileName({DateTime? now}) {
    final t = now ?? DateTime.now();
    final m = t.month.toString().padLeft(2, '0');
    final d = t.day.toString().padLeft(2, '0');
    return 'awaken_backup_${t.year}-$m-$d.json';
  }

  /// Exports full local progression state as a compact, portable JSON backup.
  ///
  /// Static catalog entries (`achievements`, `auras`, `environments`,
  /// `honorBadges`) are compacted to only unlocked `{id, unlockedAt}` pairs,
  /// since [AppSnapshot.fromJson] merges them cleanly back onto the full
  /// catalogs — keeping backups small while preserving 100% of progress.
  String exportBackupJson() {
    final payload = _snapshot.toJson();
    payload['achievements'] = _snapshot.achievements
        .where((a) => a.isUnlocked)
        .map((a) => {'id': a.id, 'unlockedAt': a.unlockedAt!.toIso8601String()})
        .toList();
    payload['auras'] = _snapshot.auras
        .where((a) => a.isUnlocked)
        .map((a) => {'id': a.id, 'unlockedAt': a.unlockedAt!.toIso8601String()})
        .toList();
    payload['environments'] = _snapshot.environments
        .where((e) => e.unlockedAt != null)
        .map((e) => {'id': e.id, 'unlockedAt': e.unlockedAt!.toIso8601String()})
        .toList();
    payload['honorBadges'] = _snapshot.honorBadges
        .where((b) => b.isUnlocked)
        .map((b) => {'id': b.id, 'unlockedAt': b.unlockedAt!.toIso8601String()})
        .toList();
    return jsonEncode(payload);
  }

  /// Validates and restores a previously exported JSON backup snapshot.
  /// Returns `null` on success, or an error string if validation fails.
  Future<String?> importBackupJson(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson.trim());
      if (decoded is! Map<String, dynamic>) {
        return 'Backup must be a valid JSON object.';
      }
      if (decoded['character'] is! Map<String, dynamic> ||
          decoded['attributes'] is! List<dynamic>) {
        return 'Missing required character or attribute backup data.';
      }
      final parsed = AppSnapshot.fromJson(decoded);
      final reconciled = _reconcileMilestones(parsed, DateTime.now());
      _snapshot = reconciled.snapshot;
      await _persist();
      await _syncNotifications();
      _pushNotice(
        tag: 'BACKUP RESTORED',
        message: 'System state restored successfully.',
        detail: '${_snapshot.character.name} · LV. ${_snapshot.character.level}',
      );
      return null;
    } catch (_) {
      return 'Invalid backup JSON format. No existing data was changed.';
    }
  }

  // ---------------------------------------------------------------------------
  // Activities (Habits & Tasks)
  // ---------------------------------------------------------------------------

  Future<void> createActivity({
    required String title,
    required String description,
    required ActivityType type,
    required String attributeId,
    required int xpReward,
    TrackingRule? trackingRule,
    DateTime? dueDate,
    List<int>? scheduledWeekdays,
    int? reminderHour,
    int? reminderMinute,
    PenaltyType penaltyType = PenaltyType.none,
    int penaltyXp = 20,
  }) async {
    final now = DateTime.now();
    final safeXp = xpReward.clamp(
      ProgressionConfig.minActivityXp,
      ProgressionConfig.maxActivityXp,
    );
    final safePenaltyXp = penaltyXp.clamp(
      ProgressionConfig.minActivityXp,
      ProgressionConfig.maxActivityXp,
    );

    if (reminderHour != null && reminderMinute != null) {
      await _notificationService.requestPermissions();
    }

    final activity = Activity(
      id: _generateId('act'),
      title: title.trim(),
      description: description.trim(),
      type: type,
      attributeId: attributeId,
      xpReward: safeXp,
      trackingRule: trackingRule ?? TrackingRule.defaultFor(type),
      status: ActivityStatus.active,
      completionCount: 0,
      dueDate: type == ActivityType.task ? dueDate : null,
      scheduledWeekdays: type == ActivityType.habit
          ? (scheduledWeekdays != null && scheduledWeekdays.isNotEmpty
              ? scheduledWeekdays
              : Activity.allWeekdays)
          : Activity.allWeekdays,
      reminderHour: reminderHour,
      reminderMinute: reminderMinute,
      penaltyType: penaltyType,
      penaltyXp: safePenaltyXp,
      createdAt: now,
      updatedAt: now,
    );

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      activities: [activity, ..._snapshot.activities],
    );

    await _persist();
    await _syncNotifications();
    await _feedbackService.onObjectiveRegistered(_snapshot.settings);

    final attr = attributeById(attributeId);
    _pushNotice(
      tag: 'SYSTEM',
      message: 'New objective registered.',
      detail: '${activity.title} · +$safeXp XP (${attr.name})',
      accentColor: attr.color,
    );
  }

  Future<void> updateActivity({
    required String activityId,
    required String title,
    required String description,
    required ActivityType type,
    required String attributeId,
    required int xpReward,
    TrackingRule? trackingRule,
    DateTime? dueDate,
    bool clearDueDate = false,
    List<int>? scheduledWeekdays,
    int? reminderHour,
    int? reminderMinute,
    bool clearReminder = false,
    PenaltyType? penaltyType,
    int? penaltyXp,
  }) async {
    final now = DateTime.now();
    final safeXp = xpReward.clamp(
      ProgressionConfig.minActivityXp,
      ProgressionConfig.maxActivityXp,
    );
    final safePenaltyXp = penaltyXp?.clamp(
      ProgressionConfig.minActivityXp,
      ProgressionConfig.maxActivityXp,
    );

    if (!clearReminder && reminderHour != null && reminderMinute != null) {
      await _notificationService.requestPermissions();
    }

    final updatedList = _snapshot.activities.map((activity) {
      if (activity.id != activityId) return activity;
      return activity.copyWith(
        title: title.trim(),
        description: description.trim(),
        type: type,
        attributeId: attributeId,
        xpReward: safeXp,
        trackingRule: trackingRule ?? activity.trackingRule,
        dueDate: type == ActivityType.task ? dueDate : null,
        clearDueDate: clearDueDate || type == ActivityType.habit,
        scheduledWeekdays: type == ActivityType.habit
            ? (scheduledWeekdays != null && scheduledWeekdays.isNotEmpty
                ? scheduledWeekdays
                : Activity.allWeekdays)
            : Activity.allWeekdays,
        reminderHour: reminderHour,
        reminderMinute: reminderMinute,
        clearReminder: clearReminder,
        penaltyType: penaltyType ?? activity.penaltyType,
        penaltyXp: safePenaltyXp ?? activity.penaltyXp,
        updatedAt: now,
      );
    }).toList();

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      activities: updatedList,
    );

    await _persist();
    await _syncNotifications();
    _pushNotice(
      tag: 'SYSTEM',
      message: 'Objective parameters updated.',
      detail: title.trim(),
    );
  }

  /// Re-opens a previously completed Task as active while retaining all earned XP.
  Future<void> reopenCompletedTask(String activityId) async {
    final now = DateTime.now();
    final updatedList = _snapshot.activities.map((activity) {
      if (activity.id != activityId) return activity;
      return activity.copyWith(
        status: ActivityStatus.active,
        updatedAt: now,
      );
    }).toList();

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      activities: updatedList,
    );
    await _persist();
    await _syncNotifications();
    _pushNotice(
      tag: 'SYSTEM',
      message: 'Objective reactivated.',
      detail: 'Moved back to Active Tasks.',
    );
  }

  Future<void> deleteActivity(String activityId) async {
    final now = DateTime.now();
    final updatedList =
        _snapshot.activities.where((a) => a.id != activityId).toList();
    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      activities: updatedList,
    );

    await _persist();
    await _syncNotifications();
    _pushNotice(
      tag: 'SYSTEM',
      message: 'Objective removed.',
      detail: 'All previously acquired XP has been retained.',
    );
  }

  Future<void> completeActivity(String activityId, {int quantity = 1}) async {
    final index = _snapshot.activities.indexWhere((a) => a.id == activityId);
    if (index == -1) return;

    final activity = _snapshot.activities[index];
    if (activity.isTask && activity.isCompleted) return;
    if (isDailyOnceCompletedToday(activity)) return;

    final safeQty = quantity < 1 ? 1 : quantity;
    final now = DateTime.now();

    // If an active trial already passed its deadline before this completion,
    // settle the expired trial first so late completions don't bypass expiry.
    final expiredCheck = _resolveExpiredTrialIfNeeded(_snapshot, now);
    if (expiredCheck.didExpire) {
      _snapshot = expiredCheck.snapshot;
    }

    final targetAttribute = attributeById(activity.attributeId);

    var xpToAward = activity.xpReward;
    String? partialProgressDetail;

    if (activity.isHabit &&
        activity.trackingRule.mode == TrackingMode.quantityBased) {
      final target = (activity.trackingRule.targetCount ?? 1).clamp(1, 100000);
      final prevQty = quantityTodayForActivity(activity.id);
      final newQty = prevQty + safeQty;
      final completedSets = (newQty ~/ target) - (prevQty ~/ target);
      xpToAward = completedSets * activity.xpReward;
      final unit = activity.trackingRule.unitLabel?.trim().isNotEmpty == true
          ? activity.trackingRule.unitLabel!.trim()
          : 'units';
      if (xpToAward == 0) {
        partialProgressDetail = '$newQty / $target $unit logged today';
      }
    }

    final wasFatigued = targetAttribute.isFatigued;
    if (wasFatigued && xpToAward > 0) {
      xpToAward = math.max(1, (xpToAward * 0.5).round());
    }

    final awardResult = _progressionService.awardExperience(
      character: _snapshot.character,
      attribute: targetAttribute,
      xpAmount: xpToAward,
      timestamp: now,
    );

    final finalUpdatedAttribute = wasFatigued
        ? awardResult.updatedAttribute.copyWith(isFatigued: false)
        : awardResult.updatedAttribute;

    final completionRecord = ActivityCompletion(
      id: _generateId('cmp'),
      activityId: activity.id,
      activityTitleSnapshot: activity.title,
      activityType: activity.type,
      attributeId: targetAttribute.id,
      attributeNameSnapshot: targetAttribute.name,
      xpAwarded: awardResult.xpAwarded,
      completedAt: now,
      quantity: safeQty,
    );

    final updatedCompletions = [completionRecord, ..._snapshot.completions];

    var nextBestStreak = activity.bestStreak;
    if (activity.isHabit) {
      final candidateStreak = _computeStreakForActivity(
        activity: activity,
        completions: updatedCompletions,
        now: now,
      );
      if (candidateStreak > nextBestStreak) {
        nextBestStreak = candidateStreak;
      }
    }

    final updatedActivity = activity.copyWith(
      status: activity.isTask ? ActivityStatus.completed : ActivityStatus.active,
      completionCount: activity.completionCount + 1,
      bestStreak: nextBestStreak,
      lastCompletedAt: now,
      updatedAt: now,
    );

    final updatedActivities = List<Activity>.from(_snapshot.activities);
    updatedActivities[index] = updatedActivity;

    final updatedAttributes = _snapshot.attributes.map((attr) {
      return attr.id == targetAttribute.id ? finalUpdatedAttribute : attr;
    }).toList();

    final wasFractured = _snapshot.isAuraFractured;
    final hadSlips = _snapshot.consecutiveSlips > 0;

    var nextSnapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      character: awardResult.updatedCharacter,
      attributes: updatedAttributes,
      activities: updatedActivities,
      completions: updatedCompletions,
      consecutiveSlips: 0,
      isAuraFractured: false,
    );

    final trialCheck = _evaluateActiveTrialProgress(
      snapshot: nextSnapshot,
      attributeId: targetAttribute.id,
      xpAwarded: awardResult.xpAwarded,
      isRealCompletion: true,
      now: now,
    );
    nextSnapshot = trialCheck.snapshot;

    final combinedAwardResult = trialCheck.trialAwardResult == null
        ? awardResult
        : ProgressionAwardResult(
            updatedCharacter: trialCheck.trialAwardResult!.updatedCharacter,
            updatedAttribute: trialCheck.trialAwardResult!.updatedAttribute,
            xpAwarded:
                awardResult.xpAwarded + trialCheck.trialAwardResult!.xpAwarded,
            levelUpEvents: [
              ...awardResult.levelUpEvents,
              ...trialCheck.trialAwardResult!.levelUpEvents,
            ],
          );

    final milestoneCheck = _reconcileMilestones(nextSnapshot, now);
    nextSnapshot = milestoneCheck.snapshot;

    final statusTags = <String>[
      if (wasFatigued) 'Fatigue cleared',
      if (wasFractured) 'Aura stabilized',
    ];
    final tagSuffix = statusTags.isEmpty ? '' : ' (${statusTags.join(' · ')})';

    final newLogs = <ChronicleEntry>[
      if (trialCheck.clearedTrial != null)
        ChronicleEntry(
          id: _generateId('chr'),
          type: ChronicleEventType.achievementUnlocked,
          title: 'Challenge Cleared: ${trialCheck.clearedTrial!.title}',
          detail:
              '+${trialCheck.clearedTrial!.rewardXp} Bonus XP · ${trialCheck.clearedTrial!.attributeNameSnapshot}',
          timestamp: now,
          attributeId: trialCheck.clearedTrial!.attributeId,
          xpDelta: trialCheck.clearedTrial!.rewardXp,
        ),
      ChronicleEntry(
        id: _generateId('chr'),
        type: ChronicleEventType.taskCompleted,
        title: activity.title,
        detail: partialProgressDetail ??
            '+${awardResult.xpAwarded} XP · ${targetAttribute.name}$tagSuffix',
        timestamp: now,
        attributeId: targetAttribute.id,
        xpDelta: awardResult.xpAwarded,
      ),
      ..._chronicleEntriesForEvents(
        awardResult: combinedAwardResult,
        newAchievements: milestoneCheck.newAchievements,
        timestamp: now,
      ),
    ];

    nextSnapshot = nextSnapshot.copyWith(
      chronicleEntries: _prependChronicle(
        nextSnapshot.chronicleEntries,
        newLogs,
      ),
    );
    _snapshot = nextSnapshot;

    await _persist();
    if ((activity.isTask && activity.hasReminder) ||
        trialCheck.clearedTrial != null ||
        expiredCheck.didExpire) {
      await _syncNotifications();
    }
    await _dispatchProgressionFeedback(
      awardResult: combinedAwardResult,
      newlyUnlockedAchievements: milestoneCheck.newAchievements,
      newlyUnlockedAuras: milestoneCheck.newAuras,
      newlyUnlockedEnvironments: milestoneCheck.newEnvironments,
      clearedTrial: trialCheck.clearedTrial,
      fallbackNoticeTag: partialProgressDetail != null
          ? 'PROGRESS LOGGED'
          : (wasFractured
              ? 'AURA STABILIZED'
              : (wasFatigued
                  ? 'FATIGUE CLEARED'
                  : (hadSlips ? 'MOMENTUM RESTORED' : 'OBJECTIVE COMPLETED'))),
      fallbackNoticeMessage: partialProgressDetail != null
          ? 'Objective progress updated.'
          : (wasFractured
              ? 'Fractured Aura stabilized.'
              : (wasFatigued
                  ? 'Objective completed (50% Fatigue XP).'
                  : 'Objective completed.')),
      fallbackNoticeDetail: partialProgressDetail ??
          '+${awardResult.xpAwarded} XP · ${targetAttribute.name} & Character',
      accentColor: targetAttribute.color,
    );
  }

  /// Logs a direct manual XP slip on an attribute (triggered from the Stage 1
  /// floating pill `−` button or a task with XP Loss penalty).
  ///
  /// Implements **Stacked / Escalating Slips (Fractured Aura)**:
  /// - 1st consecutive slip: `1.0×` base penalty XP (allows real de-leveling)
  /// - 2nd+ consecutive slip: `1.5×` escalated penalty XP + triggers temporary
  ///   **Fractured Aura** until the next objective is completed.
  Future<PenaltyOutcome> logDirectAttributePenalty({
    required String attributeId,
    required int baseXp,
    String? reason,
  }) async {
    final now = DateTime.now();
    final targetAttribute = attributeById(attributeId);
    final preview = previewXpPenalty(attributeId: attributeId, baseXp: baseXp);
    final deduction = _progressionService.deductExperience(
      character: _snapshot.character,
      attribute: targetAttribute,
      xpPenalty: preview.effectiveXp,
      timestamp: now,
    );

    final updatedAttributes = _snapshot.attributes.map((attr) {
      return attr.id == targetAttribute.id ? deduction.updatedAttribute : attr;
    }).toList();

    final label = (reason != null && reason.trim().isNotEmpty)
        ? reason.trim()
        : '${targetAttribute.name} Penalty';
    final multNote = preview.multiplier > 1.0
        ? ' (${preview.multiplier.toStringAsFixed(1)}× Escalated · Fractured Aura)'
        : '';

    final logs = <ChronicleEntry>[
      ChronicleEntry(
        id: _generateId('chr'),
        type: ChronicleEventType.penaltyLogged,
        title: 'Penalty: $label',
        detail: '-${deduction.xpDeducted} XP · ${targetAttribute.name}$multNote',
        timestamp: now,
        attributeId: targetAttribute.id,
        xpDelta: -deduction.xpDeducted,
      ),
    ];

    if (deduction.didAttributeDeLevel) {
      logs.add(
        ChronicleEntry(
          id: _generateId('chr'),
          type: ChronicleEventType.levelDown,
          title: '${targetAttribute.name} Level Decreased',
          detail:
              'LV. ${deduction.attributePreviousLevel} → LV. ${deduction.attributeNewLevel}',
          timestamp: now,
          attributeId: targetAttribute.id,
        ),
      );
    }

    if (deduction.didCharacterDeLevel) {
      logs.add(
        ChronicleEntry(
          id: _generateId('chr'),
          type: ChronicleEventType.levelDown,
          title: '${_snapshot.character.name} Level Decreased',
          detail: deduction.didRankDrop
              ? 'LV. ${deduction.characterPreviousLevel} → LV. ${deduction.characterNewLevel} (${deduction.previousRankCode} → ${deduction.newRankCode})'
              : 'LV. ${deduction.characterPreviousLevel} → LV. ${deduction.characterNewLevel}',
          timestamp: now,
        ),
      );
    }

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      character: deduction.updatedCharacter,
      attributes: updatedAttributes,
      consecutiveSlips: preview.nextSlipCount,
      isAuraFractured: preview.willFractureAura || _snapshot.isAuraFractured,
      chronicleEntries: _prependChronicle(
        _snapshot.chronicleEntries,
        logs,
      ),
    );
    await _persist();
    await _feedbackService.onPenaltyLogged(_snapshot.settings);

    final didDeLevel =
        deduction.didAttributeDeLevel || deduction.didCharacterDeLevel;
    final summary = preview.willFractureAura
        ? '-${deduction.xpDeducted} XP (1.5×) · Fractured Aura active until next completion'
        : (didDeLevel
            ? '-${deduction.xpDeducted} XP · Level dropped (${targetAttribute.name} LV. ${deduction.attributeNewLevel})'
            : '-${deduction.xpDeducted} XP deducted from ${targetAttribute.name}');

    _pushNotice(
      tag: preview.willFractureAura
          ? 'AURA FRACTURED (1.5×)'
          : (didDeLevel ? 'LEVEL DECREASED' : 'PENALTY LOGGED'),
      message: label,
      detail: summary,
      accentColor: AppColors.penalty,
    );

    return PenaltyOutcome(
      attributeId: targetAttribute.id,
      penaltyType: PenaltyType.xpLoss,
      summary: summary,
      xpDeducted: deduction.xpDeducted,
      didDeLevel: didDeLevel,
      triggeredFracturedAura: preview.willFractureAura,
      multiplierApplied: preview.multiplier,
    );
  }

  /// Logs a manual slip / missed objective penalty according to the activity's
  /// configured [PenaltyType] (or an explicit [overrideType]).
  Future<PenaltyOutcome?> logActivityPenalty(
    String activityId, {
    PenaltyType? overrideType,
    int? overrideXp,
  }) async {
    final index = _snapshot.activities.indexWhere((a) => a.id == activityId);
    if (index == -1) return null;

    final activity = _snapshot.activities[index];
    final penaltyType = overrideType ?? activity.penaltyType;
    if (penaltyType == PenaltyType.none) return null;

    final now = DateTime.now();
    final targetAttribute = attributeById(activity.attributeId);

    switch (penaltyType) {
      case PenaltyType.xpLoss:
        return logDirectAttributePenalty(
          attributeId: targetAttribute.id,
          baseXp: overrideXp ?? activity.penaltyXp,
          reason: activity.title,
        );

      case PenaltyType.attributeFatigue:
        final nextSlips = _snapshot.consecutiveSlips + 1;
        final fractures = nextSlips >= 2;
        final updatedAttributes = _snapshot.attributes.map((attr) {
          if (attr.id != targetAttribute.id) return attr;
          return attr.copyWith(isFatigued: true, updatedAt: now);
        }).toList();

        final log = ChronicleEntry(
          id: _generateId('chr'),
          type: ChronicleEventType.penaltyLogged,
          title: 'Fatigue Debuff: ${activity.title}',
          detail:
              '${targetAttribute.name} dimmed (-50% XP until next completion)${fractures ? ' · Fractured Aura' : ''}',
          timestamp: now,
          attributeId: targetAttribute.id,
        );

        _snapshot = _snapshot.copyWith(
          lastModifiedAt: now,
          attributes: updatedAttributes,
          consecutiveSlips: nextSlips,
          isAuraFractured: fractures || _snapshot.isAuraFractured,
          chronicleEntries: _prependChronicle(
            _snapshot.chronicleEntries,
            [log],
          ),
        );
        await _persist();
        await _feedbackService.onPenaltyLogged(_snapshot.settings);

        final summary =
            '${targetAttribute.name} fatigued (-50% XP on next completion)';
        _pushNotice(
          tag: fractures ? 'AURA FRACTURED' : 'ATTRIBUTE FATIGUED',
          message: activity.title,
          detail: summary,
          accentColor: AppColors.penalty,
        );

        return PenaltyOutcome(
          attributeId: targetAttribute.id,
          penaltyType: PenaltyType.attributeFatigue,
          summary: summary,
          triggeredFracturedAura: fractures,
        );

      case PenaltyType.streakReset:
        final nextSlips = _snapshot.consecutiveSlips + 1;
        final fractures = nextSlips >= 2;
        final currentStreak = streakDaysForActivity(activity.id);
        final savedBest = math.max(activity.bestStreak, currentStreak);
        final updatedActivity = activity.copyWith(
          bestStreak: savedBest,
          streakResetAt: now,
          updatedAt: now,
        );
        final updatedActivities = List<Activity>.from(_snapshot.activities);
        updatedActivities[index] = updatedActivity;

        final log = ChronicleEntry(
          id: _generateId('chr'),
          type: ChronicleEventType.penaltyLogged,
          title: 'Streak Reset: ${activity.title}',
          detail: savedBest > 0
              ? 'Current streak reset to 0 (Best record: ${savedBest}d saved)'
              : 'Current streak reset to 0',
          timestamp: now,
          attributeId: targetAttribute.id,
        );

        _snapshot = _snapshot.copyWith(
          lastModifiedAt: now,
          activities: updatedActivities,
          consecutiveSlips: nextSlips,
          isAuraFractured: fractures || _snapshot.isAuraFractured,
          chronicleEntries: _prependChronicle(
            _snapshot.chronicleEntries,
            [log],
          ),
        );
        await _persist();
        await _feedbackService.onPenaltyLogged(_snapshot.settings);

        final summary = savedBest > 0
            ? 'Streak reset to 0 · Best ${savedBest}d preserved'
            : 'Streak reset to 0';
        _pushNotice(
          tag: fractures ? 'AURA FRACTURED' : 'STREAK RESET',
          message: activity.title,
          detail: summary,
          accentColor: AppColors.penalty,
        );

        return PenaltyOutcome(
          attributeId: targetAttribute.id,
          penaltyType: PenaltyType.streakReset,
          summary: summary,
          triggeredFracturedAura: fractures,
        );

      case PenaltyType.none:
        return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Daily System Directives & Focus Chamber
  // ---------------------------------------------------------------------------

  Future<void> claimDailyDirectiveItem(String itemId) async {
    final now = DateTime.now();
    final currentDirective = dailyDirective;
    final idx = currentDirective.items.indexWhere((i) => i.id == itemId);
    if (idx == -1) return;
    final item = currentDirective.items[idx];
    if (!isDailyItemReadyToClaim(item)) return;

    final targetAttribute = attributeByKey(item.rewardAttributeKey);
    final awardResult = _progressionService.awardExperience(
      character: _snapshot.character,
      attribute: targetAttribute,
      xpAmount: item.rewardXp,
      timestamp: now,
    );

    final updatedItems = List<DailyDirectiveItem>.from(currentDirective.items);
    updatedItems[idx] = item.copyWith(isClaimed: true);
    final updatedDirective = currentDirective.copyWith(items: updatedItems);

    final updatedAttributes = _snapshot.attributes.map((attr) {
      return attr.id == targetAttribute.id
          ? awardResult.updatedAttribute
          : attr;
    }).toList();

    final log = ActivityCompletion(
      id: _generateId('cmp'),
      activityId: 'daily_${item.id}',
      activityTitleSnapshot: 'Daily Directive: ${item.title}',
      activityType: ActivityType.task,
      attributeId: targetAttribute.id,
      attributeNameSnapshot: targetAttribute.name,
      xpAwarded: item.rewardXp,
      completedAt: now,
    );

    var nextSnapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      character: awardResult.updatedCharacter,
      attributes: updatedAttributes,
      dailyDirective: updatedDirective,
      completions: [log, ..._snapshot.completions],
    );

    final trialCheck = _evaluateActiveTrialProgress(
      snapshot: nextSnapshot,
      attributeId: targetAttribute.id,
      xpAwarded: item.rewardXp,
      isRealCompletion: false,
      now: now,
    );
    nextSnapshot = trialCheck.snapshot;

    final combinedAwardResult = trialCheck.trialAwardResult == null
        ? awardResult
        : ProgressionAwardResult(
            updatedCharacter: trialCheck.trialAwardResult!.updatedCharacter,
            updatedAttribute: trialCheck.trialAwardResult!.updatedAttribute,
            xpAwarded:
                awardResult.xpAwarded + trialCheck.trialAwardResult!.xpAwarded,
            levelUpEvents: [
              ...awardResult.levelUpEvents,
              ...trialCheck.trialAwardResult!.levelUpEvents,
            ],
          );

    final milestoneCheck = _reconcileMilestones(nextSnapshot, now);
    nextSnapshot = milestoneCheck.snapshot.copyWith(
      chronicleEntries: _prependChronicle(
        milestoneCheck.snapshot.chronicleEntries,
        [
          if (trialCheck.clearedTrial != null)
            ChronicleEntry(
              id: _generateId('chr'),
              type: ChronicleEventType.achievementUnlocked,
              title: 'Challenge Cleared: ${trialCheck.clearedTrial!.title}',
              detail:
                  '+${trialCheck.clearedTrial!.rewardXp} Bonus XP · ${trialCheck.clearedTrial!.attributeNameSnapshot}',
              timestamp: now,
              attributeId: trialCheck.clearedTrial!.attributeId,
              xpDelta: trialCheck.clearedTrial!.rewardXp,
            ),
          ChronicleEntry(
            id: _generateId('chr'),
            type: ChronicleEventType.taskCompleted,
            title: 'Daily Directive: ${item.title}',
            detail: '+${item.rewardXp} XP · ${targetAttribute.name}',
            timestamp: now,
            attributeId: targetAttribute.id,
            xpDelta: item.rewardXp,
          ),
          ..._chronicleEntriesForEvents(
            awardResult: combinedAwardResult,
            newAchievements: milestoneCheck.newAchievements,
            timestamp: now,
          ),
        ],
      ),
    );
    _snapshot = nextSnapshot;

    await _persist();
    if (trialCheck.clearedTrial != null) {
      await _syncNotifications();
    }
    await _dispatchProgressionFeedback(
      awardResult: combinedAwardResult,
      newlyUnlockedAchievements: milestoneCheck.newAchievements,
      newlyUnlockedAuras: milestoneCheck.newAuras,
      newlyUnlockedEnvironments: milestoneCheck.newEnvironments,
      clearedTrial: trialCheck.clearedTrial,
      fallbackNoticeTag: 'DIRECTIVE CLAIMED',
      fallbackNoticeMessage: 'Daily directive reward acquired.',
      fallbackNoticeDetail:
          '+${item.rewardXp} XP · ${targetAttribute.name} & Character',
      accentColor: targetAttribute.color,
    );
  }

  Future<void> claimDailyFullClearBonus() async {
    final now = DateTime.now();
    final currentDirective = dailyDirective;
    if (!currentDirective.allItemsClaimed || currentDirective.fullClearClaimed) {
      return;
    }

    final targetAttribute = attributeByKey('achievement');
    final awardResult = _progressionService.awardExperience(
      character: _snapshot.character,
      attribute: targetAttribute,
      xpAmount: currentDirective.fullClearBonusXp,
      timestamp: now,
    );

    final updatedAttributes = _snapshot.attributes.map((attr) {
      return attr.id == targetAttribute.id
          ? awardResult.updatedAttribute
          : attr;
    }).toList();

    final log = ActivityCompletion(
      id: _generateId('cmp'),
      activityId: 'daily_full_clear',
      activityTitleSnapshot: 'Daily Directive Full Clear Bonus',
      activityType: ActivityType.task,
      attributeId: targetAttribute.id,
      attributeNameSnapshot: targetAttribute.name,
      xpAwarded: currentDirective.fullClearBonusXp,
      completedAt: now,
    );

    var nextSnapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      character: awardResult.updatedCharacter,
      attributes: updatedAttributes,
      dailyDirective: currentDirective.copyWith(fullClearClaimed: true),
      dailyDirectivesCleared: _snapshot.dailyDirectivesCleared + 1,
      completions: [log, ..._snapshot.completions],
    );

    final trialCheck = _evaluateActiveTrialProgress(
      snapshot: nextSnapshot,
      attributeId: targetAttribute.id,
      xpAwarded: currentDirective.fullClearBonusXp,
      isRealCompletion: false,
      now: now,
    );
    nextSnapshot = trialCheck.snapshot;

    final combinedAwardResult = trialCheck.trialAwardResult == null
        ? awardResult
        : ProgressionAwardResult(
            updatedCharacter: trialCheck.trialAwardResult!.updatedCharacter,
            updatedAttribute: trialCheck.trialAwardResult!.updatedAttribute,
            xpAwarded:
                awardResult.xpAwarded + trialCheck.trialAwardResult!.xpAwarded,
            levelUpEvents: [
              ...awardResult.levelUpEvents,
              ...trialCheck.trialAwardResult!.levelUpEvents,
            ],
          );

    final milestoneCheck = _reconcileMilestones(nextSnapshot, now);
    nextSnapshot = milestoneCheck.snapshot;
    if (trialCheck.clearedTrial != null) {
      nextSnapshot = nextSnapshot.copyWith(
        chronicleEntries: _prependChronicle(nextSnapshot.chronicleEntries, [
          ChronicleEntry(
            id: _generateId('chr'),
            type: ChronicleEventType.achievementUnlocked,
            title: 'Challenge Cleared: ${trialCheck.clearedTrial!.title}',
            detail:
                '+${trialCheck.clearedTrial!.rewardXp} Bonus XP · ${trialCheck.clearedTrial!.attributeNameSnapshot}',
            timestamp: now,
            attributeId: trialCheck.clearedTrial!.attributeId,
            xpDelta: trialCheck.clearedTrial!.rewardXp,
          ),
        ]),
      );
    }
    _snapshot = nextSnapshot;

    await _persist();
    if (trialCheck.clearedTrial != null) {
      await _syncNotifications();
    }
    await _dispatchProgressionFeedback(
      awardResult: combinedAwardResult,
      newlyUnlockedAchievements: milestoneCheck.newAchievements,
      newlyUnlockedAuras: milestoneCheck.newAuras,
      newlyUnlockedEnvironments: milestoneCheck.newEnvironments,
      clearedTrial: trialCheck.clearedTrial,
      fallbackNoticeTag: 'DAILY DIRECTIVE CLEARED',
      fallbackNoticeMessage: 'All daily directives completed.',
      fallbackNoticeDetail:
          '+${currentDirective.fullClearBonusXp} Full-Clear Bonus XP acquired.',
      accentColor: AppColors.warning,
    );
  }

  Future<void> completeFocusSession({
    required String activityId,
    required int minutesFocused,
    required bool completeObjective,
  }) async {
    final safeMinutes = minutesFocused < 1 ? 1 : minutesFocused;
    final now = DateTime.now();

    var nextSnapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      totalFocusMinutes: _snapshot.totalFocusMinutes + safeMinutes,
    );

    final milestoneCheck = _reconcileMilestones(nextSnapshot, now);
    _snapshot = milestoneCheck.snapshot;
    await _persist();

    if (completeObjective) {
      final activity =
          _snapshot.activities.where((a) => a.id == activityId).firstOrNull;
      var qty = 1;
      if (activity != null &&
          activity.isHabit &&
          activity.trackingRule.mode == TrackingMode.quantityBased) {
        final unit = (activity.trackingRule.unitLabel ?? '').toLowerCase();
        if (unit.contains('min')) {
          qty = safeMinutes;
        }
      }
      await completeActivity(activityId, quantity: qty);
    } else {
      await _feedbackService.onObjectiveCompleted(_snapshot.settings);
      if (milestoneCheck.newAchievements.isNotEmpty) {
        final first = milestoneCheck.newAchievements.first;
        _pushNotice(
          tag: 'ACHIEVEMENT UNLOCKED',
          message: 'Focus session logged ($safeMinutes min).',
          detail: '${first.title} · Title "${first.rewardTitle}"',
          accentColor: AppColors.warning,
        );
      } else {
        _pushNotice(
          tag: 'FOCUS CHAMBER',
          message: 'Focus session recorded.',
          detail: '+$safeMinutes min added to System Chronicle.',
          accentColor: activeAuraColor,
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Voluntary System Trials
  // ---------------------------------------------------------------------------

  /// Accepts one of the 3 weekly System-offered voluntary Trials.
  ///
  /// Only 1 Trial can be active at a time. Captures the live baseline attribute
  /// level/XP so progress is tracked accurately from acceptance until expiry.
  Future<void> acceptTrial(String trialId, {DateTime? nowOverride}) async {
    final now = nowOverride ?? DateTime.now();
    final board = trialBoard;
    if (board.activeTrial != null) return;

    final offer = board.offers.where((t) => t.id == trialId).firstOrNull;
    if (offer == null || !offer.isOffered) return;

    final attr = attributeById(offer.attributeId);
    final updatedDescription =
        offer.objectiveType == TrialObjectiveType.levelGain
            ? 'Increase ${attr.name} from Lv. ${attr.level} to Lv. ${attr.level + offer.targetValue} within ${offer.durationDays} days.'
            : offer.description;

    final accepted = offer.copyWith(
      description: updatedDescription,
      attributeNameSnapshot: attr.name,
      status: TrialStatus.active,
      baselineAttributeLevel: attr.level,
      baselineAttributeTotalXp: attr.totalXp,
      progressCount: 0,
      acceptedAt: now,
      expiresAt: now.add(Duration(days: offer.durationDays)),
    );

    final updatedOffers = board.offers
        .map((o) => o.id == accepted.id ? accepted : o)
        .toList();

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      trialBoard: board.copyWith(
        offers: updatedOffers,
        activeTrial: accepted,
      ),
    );

    await _persist();
    await _syncNotifications();
    await _feedbackService.onChallengeAccepted(_snapshot.settings);
    _pushNotice(
      tag: 'CHALLENGE ACCEPTED',
      message: accepted.title,
      detail:
          '${accepted.objectiveRequirementText} · ${accepted.durationDays}d limit',
      accentColor: attr.color,
    );
  }

  /// Voluntarily forfeits the currently active System Trial, applying the
  /// contracted penalty (XP loss, Attribute Fatigue, and Fractured Aura).
  Future<void> forfeitActiveTrial({DateTime? nowOverride}) async {
    final now = nowOverride ?? DateTime.now();
    final current = activeTrial;
    if (current == null || !current.isActive) return;

    final resolution = _applyTrialFailure(
      snapshot: _snapshot,
      trial: current,
      isForfeit: true,
      now: now,
    );

    _snapshot = resolution.snapshot;
    await _persist();
    await _syncNotifications();
    await _feedbackService.onPenaltyLogged(_snapshot.settings);
    _pushNotice(
      tag: 'CHALLENGE FORFEITED',
      message: '${current.title} abandoned.',
      detail: resolution.summary,
      accentColor: AppColors.penalty,
    );
  }

  /// Checks whether the active Trial has passed its deadline and applies the
  /// failure penalty if expired. Returns `true` if a Trial failed.
  Future<bool> checkTrialDeadlines({DateTime? nowOverride}) async {
    final now = nowOverride ?? DateTime.now();
    final result = _resolveExpiredTrialIfNeeded(_snapshot, now);
    if (!result.didExpire) return false;

    _snapshot = result.snapshot;
    await _persist();
    await _syncNotifications();
    await _feedbackService.onPenaltyLogged(_snapshot.settings);
    _pushNotice(
      tag: 'CHALLENGE FAILED',
      message: '${result.failedTrial!.title} expired.',
      detail: result.failureSummary,
      accentColor: AppColors.penalty,
    );
    return true;
  }

  /// Refreshes all 3 unaccepted Challenge offers when the 3-day cooldown is
  /// ready and no Challenge is currently active. Returns `true` if rerolled.
  Future<bool> rerollChallengeOffers({DateTime? nowOverride}) async {
    final now = nowOverride ?? DateTime.now();
    final board = trialBoard;
    if (!board.canRerollAt(now)) return false;

    final rerolled = board.rerollOffers(
      attributes: _snapshot.attributes,
      now: now,
    );

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      trialBoard: rerolled,
    );
    await _persist();
    await _feedbackService.onObjectiveRegistered(_snapshot.settings);
    _pushNotice(
      tag: 'CHALLENGES REFRESHED',
      message: '3 new voluntary challenges generated.',
      detail: 'Next reroll available in ${TrialBoardState.rerollCooldown.inDays} days.',
      accentColor: AppColors.iceBlue,
    );
    return true;
  }

  ({
    AppSnapshot snapshot,
    bool didExpire,
    SystemTrial? failedTrial,
    String failureSummary,
  }) _resolveExpiredTrialIfNeeded(AppSnapshot input, DateTime now) {
    final board = input.trialBoard;
    final current = board?.activeTrial;
    if (board == null || current == null || !current.isExpiredAt(now)) {
      return (
        snapshot: input,
        didExpire: false,
        failedTrial: null,
        failureSummary: '',
      );
    }

    final failure = _applyTrialFailure(
      snapshot: input,
      trial: current,
      isForfeit: false,
      now: now,
    );

    return (
      snapshot: failure.snapshot,
      didExpire: true,
      failedTrial: current,
      failureSummary: failure.summary,
    );
  }

  ({AppSnapshot snapshot, String summary}) _applyTrialFailure({
    required AppSnapshot snapshot,
    required SystemTrial trial,
    required bool isForfeit,
    required DateTime now,
  }) {
    final targetAttr = snapshot.attributes.firstWhere(
      (a) => a.id == trial.attributeId,
      orElse: () => snapshot.attributes.first,
    );

    final deduction = _progressionService.deductExperience(
      character: snapshot.character,
      attribute: targetAttr,
      xpPenalty: trial.penaltyXp,
      timestamp: now,
    );

    final fatiguedAttr = deduction.updatedAttribute.copyWith(isFatigued: true);
    final updatedAttributes = snapshot.attributes
        .map((a) => a.id == targetAttr.id ? fatiguedAttr : a)
        .toList();

    final finalStatus = isForfeit ? TrialStatus.forfeited : TrialStatus.failed;
    final finalProgress = switch (trial.objectiveType) {
      TrialObjectiveType.levelGain =>
        (targetAttr.level - trial.baselineAttributeLevel)
            .clamp(0, trial.targetValue),
      TrialObjectiveType.attributeXp =>
        trial.progressCount.clamp(0, trial.targetValue),
      TrialObjectiveType.attributeCompletions =>
        trial.progressCount.clamp(0, trial.targetValue),
    };

    final resolvedTrial = trial.copyWith(
      status: finalStatus,
      progressCount: finalProgress,
      resolvedAt: now,
    );

    final board = snapshot.trialBoard ??
        TrialBoardState.forWeek(attributes: snapshot.attributes, now: now);
    final updatedHistory = [resolvedTrial, ...board.history].take(20).toList();
    final replenishedBoard = board
        .replenishResolvedSlot(
          resolvedTrial: resolvedTrial,
          attributes: updatedAttributes,
          now: now,
        )
        .copyWith(
          clearActiveTrial: true,
          history: updatedHistory,
          trialsFailed: board.trialsFailed + 1,
        );

    final label = isForfeit ? 'Challenge Forfeited' : 'Challenge Failed';
    final deLevelNote = deduction.didAttributeDeLevel
        ? ' · ${targetAttr.name} Lv.${deduction.attributePreviousLevel}→Lv.${deduction.attributeNewLevel}'
        : '';
    final summary =
        '-${deduction.xpDeducted} XP$deLevelNote · ${targetAttr.name} Fatigued · Fractured Aura';

    final newLogs = <ChronicleEntry>[
      ChronicleEntry(
        id: _generateId('chr'),
        type: ChronicleEventType.penaltyLogged,
        title: '$label: ${trial.title}',
        detail: summary,
        timestamp: now,
        attributeId: targetAttr.id,
        xpDelta: -deduction.xpDeducted,
      ),
      if (deduction.didAttributeDeLevel)
        ChronicleEntry(
          id: _generateId('chr'),
          type: ChronicleEventType.levelDown,
          title: '${targetAttr.name} De-leveled',
          detail:
              'Lv. ${deduction.attributePreviousLevel} → Lv. ${deduction.attributeNewLevel} (Challenge Penalty)',
          timestamp: now,
          attributeId: targetAttr.id,
        ),
      if (deduction.didCharacterDeLevel)
        ChronicleEntry(
          id: _generateId('chr'),
          type: ChronicleEventType.levelDown,
          title: 'Character De-leveled',
          detail:
              'Lv. ${deduction.characterPreviousLevel} → Lv. ${deduction.characterNewLevel} (Challenge Penalty)',
          timestamp: now,
        ),
    ];

    final updatedSnapshot = snapshot.copyWith(
      lastModifiedAt: now,
      character: deduction.updatedCharacter,
      attributes: updatedAttributes,
      isAuraFractured: true,
      trialBoard: replenishedBoard,
      chronicleEntries: _prependChronicle(snapshot.chronicleEntries, newLogs),
    );

    return (snapshot: updatedSnapshot, summary: summary);
  }

  ({
    AppSnapshot snapshot,
    SystemTrial? clearedTrial,
    ProgressionAwardResult? trialAwardResult,
  }) _evaluateActiveTrialProgress({
    required AppSnapshot snapshot,
    required String attributeId,
    required int xpAwarded,
    required bool isRealCompletion,
    required DateTime now,
  }) {
    final board = snapshot.trialBoard;
    final current = board?.activeTrial;
    if (board == null || current == null || !current.isActive) {
      return (snapshot: snapshot, clearedTrial: null, trialAwardResult: null);
    }
    if (current.attributeId != attributeId) {
      return (snapshot: snapshot, clearedTrial: null, trialAwardResult: null);
    }

    final attr = snapshot.attributes.firstWhere(
      (a) => a.id == current.attributeId,
      orElse: () => snapshot.attributes.first,
    );

    var nextProgressCount = current.progressCount;
    switch (current.objectiveType) {
      case TrialObjectiveType.levelGain:
        nextProgressCount =
            (attr.level - current.baselineAttributeLevel).clamp(0, current.targetValue);
      case TrialObjectiveType.attributeXp:
        if (xpAwarded > 0) {
          nextProgressCount = current.progressCount + xpAwarded;
        }
      case TrialObjectiveType.attributeCompletions:
        if (isRealCompletion) {
          nextProgressCount = current.progressCount + 1;
        }
    }

    final updatedActive = current.copyWith(progressCount: nextProgressCount);

    // Not yet cleared -> persist updated progress
    if (nextProgressCount < current.targetValue) {
      final updatedOffers = board.offers
          .map((o) => o.id == updatedActive.id ? updatedActive : o)
          .toList();
      return (
        snapshot: snapshot.copyWith(
          trialBoard: board.copyWith(
            offers: updatedOffers,
            activeTrial: updatedActive,
          ),
        ),
        clearedTrial: null,
        trialAwardResult: null,
      );
    }

    // Trial Cleared! Award bonus XP immediately and record victory.
    final rewardAward = _progressionService.awardExperience(
      character: snapshot.character,
      attribute: attr,
      xpAmount: current.rewardXp,
      timestamp: now,
    );

    final updatedAttributes = snapshot.attributes
        .map((a) => a.id == attr.id ? rewardAward.updatedAttribute : a)
        .toList();

    final cleared = updatedActive.copyWith(
      status: TrialStatus.completed,
      progressCount: current.targetValue,
      resolvedAt: now,
    );
    final updatedHistory = [cleared, ...board.history].take(20).toList();
    final replenishedBoard = board
        .replenishResolvedSlot(
          resolvedTrial: cleared,
          attributes: updatedAttributes,
          now: now,
        )
        .copyWith(
          clearActiveTrial: true,
          history: updatedHistory,
          trialsCleared: board.trialsCleared + 1,
        );

    final completionLog = ActivityCompletion(
      id: _generateId('cmp'),
      activityId: 'trial_${cleared.id}',
      activityTitleSnapshot: 'Challenge Cleared: ${cleared.title}',
      activityType: ActivityType.task,
      attributeId: attr.id,
      attributeNameSnapshot: attr.name,
      xpAwarded: cleared.rewardXp,
      completedAt: now,
    );

    final updatedSnapshot = snapshot.copyWith(
      character: rewardAward.updatedCharacter,
      attributes: updatedAttributes,
      completions: [completionLog, ...snapshot.completions],
      trialBoard: replenishedBoard,
    );

    return (
      snapshot: updatedSnapshot,
      clearedTrial: cleared,
      trialAwardResult: rewardAward,
    );
  }

  // ---------------------------------------------------------------------------
  // Overlays & Internal Helpers
  // ---------------------------------------------------------------------------

  void dismissActiveLevelUp() {
    if (_activeLevelUp == null) return;
    _activeLevelUp = null;
    _highlightedAttributeId = null;
    if (_pendingLevelUps.isNotEmpty) {
      _advanceLevelUpQueue();
    } else {
      notifyListeners();
    }
  }

  void dismissNotice(String noticeId) {
    if (_activeNotice?.id == noticeId) {
      _activeNotice = null;
      notifyListeners();
    }
  }

  void dismissXpBurst(String burstId) {
    if (_activeXpBurst?.id == burstId) {
      _activeXpBurst = null;
      notifyListeners();
    }
  }

  ({
    AppSnapshot snapshot,
    List<Achievement> newAchievements,
    List<AuraStyle> newAuras,
    List<EnvironmentScene> newEnvironments,
    List<HonorBadge> newBadges,
    bool changed,
  }) _reconcileMilestones(AppSnapshot input, DateTime now) {
    final rewardedCompletions =
        input.completions.where((c) => c.xpAwarded > 0).length;

    // Calculate best scheduled streak on the candidate snapshot
    var bestStreak = 0;
    for (final act in input.activities) {
      if (!act.isHabit) continue;
      final current = _computeStreakForActivity(
        activity: act,
        completions: input.completions,
        now: now,
      );
      final candidate = math.max(act.bestStreak, current);
      if (candidate > bestStreak) bestStreak = candidate;
    }

    final achEval = _progressionService.evaluateAchievements(
      currentAchievements: input.achievements,
      character: input.character,
      attributes: input.attributes,
      totalCompletions: rewardedCompletions,
      bestHabitStreak: bestStreak,
      dailyDirectivesCleared: input.dailyDirectivesCleared,
      totalFocusMinutes: input.totalFocusMinutes,
      timestamp: now,
    );

    final auraEval = _progressionService.evaluateAuras(
      currentAuras: input.auras,
      character: input.character,
      attributes: input.attributes,
      totalCompletions: rewardedCompletions,
      dailyDirectivesCleared: input.dailyDirectivesCleared,
      timestamp: now,
    );

    final envEval = _progressionService.evaluateEnvironments(
      currentEnvironments: input.environments.isEmpty
          ? EnvironmentScene.catalog(initialUnlockTime: now)
          : input.environments,
      character: input.character,
      attributes: input.attributes,
      timestamp: now,
    );

    final badgeEval = _progressionService.evaluateHonorBadges(
      currentBadges: input.honorBadges,
      character: input.character,
      attributes: input.attributes,
      totalCompletions: rewardedCompletions,
      bestHabitStreak: bestStreak,
      totalFocusMinutes: input.totalFocusMinutes,
      timestamp: now,
    );

    final changed = achEval.newlyUnlocked.isNotEmpty ||
        auraEval.newlyUnlocked.isNotEmpty ||
        envEval.newlyUnlocked.isNotEmpty ||
        badgeEval.newlyUnlocked.isNotEmpty ||
        input.environments.isEmpty;

    return (
      snapshot: input.copyWith(
        achievements: achEval.achievements,
        auras: auraEval.auras,
        environments: envEval.environments,
        honorBadges: badgeEval.badges,
      ),
      newAchievements: achEval.newlyUnlocked,
      newAuras: auraEval.newlyUnlocked,
      newEnvironments: envEval.newlyUnlocked,
      newBadges: badgeEval.newlyUnlocked,
      changed: changed,
    );
  }

  Future<void> _dispatchProgressionFeedback({
    required ProgressionAwardResult awardResult,
    required List<Achievement> newlyUnlockedAchievements,
    required List<AuraStyle> newlyUnlockedAuras,
    List<EnvironmentScene> newlyUnlockedEnvironments = const [],
    SystemTrial? clearedTrial,
    required String fallbackNoticeTag,
    required String fallbackNoticeMessage,
    required String fallbackNoticeDetail,
    required Color accentColor,
  }) async {
    if (awardResult.xpAwarded > 0) {
      _activeXpBurst = XpBurstEvent(
        id: _generateId('xp'),
        xpAmount: awardResult.xpAwarded,
        attributeName: awardResult.updatedAttribute.name,
        color: awardResult.updatedAttribute.color,
      );
    }

    if (awardResult.hasLevelUps) {
      await _feedbackService.onLevelUp(_snapshot.settings);
      for (final event in awardResult.levelUpEvents) {
        _pendingLevelUps.add(event);
      }
      _advanceLevelUpQueue();
    } else if (clearedTrial != null ||
        fallbackNoticeTag == 'DAILY DIRECTIVE CLEARED') {
      await _feedbackService.onChallengeCleared(_snapshot.settings);
    } else {
      await _feedbackService.onObjectiveCompleted(_snapshot.settings);
    }

    if (clearedTrial != null) {
      _pushNotice(
        tag: 'CHALLENGE CLEARED',
        message: '${clearedTrial.title} completed!',
        detail:
            '+${clearedTrial.rewardXp} Bonus XP · ${clearedTrial.attributeNameSnapshot}',
        accentColor: AppColors.warning,
      );
    } else if (newlyUnlockedAchievements.isNotEmpty) {
      final firstUnlock = newlyUnlockedAchievements.first;
      _pushNotice(
        tag: 'ACHIEVEMENT UNLOCKED',
        message: 'New achievement unlocked.',
        detail: '${firstUnlock.title} · Title "${firstUnlock.rewardTitle}"',
        accentColor: AppColors.warning,
      );
    } else if (newlyUnlockedEnvironments.isNotEmpty) {
      final firstEnv = newlyUnlockedEnvironments.first;
      _pushNotice(
        tag: 'SCENE UNLOCKED',
        message: 'New sanctuary environment unlocked.',
        detail: '${firstEnv.name} · Equip in Profile · Scenes',
        accentColor: firstEnv.accentColor,
      );
    } else if (newlyUnlockedAuras.isNotEmpty) {
      final firstAura = newlyUnlockedAuras.first;
      _pushNotice(
        tag: 'AURA UNLOCKED',
        message: 'New character aura acquired.',
        detail: '${firstAura.name} · Equip in Achievements & Titles',
        accentColor: firstAura.accentColor,
      );
    } else {
      _pushNotice(
        tag: fallbackNoticeTag,
        message: fallbackNoticeMessage,
        detail: fallbackNoticeDetail,
        accentColor: accentColor,
      );
    }
  }

  void _advanceLevelUpQueue() {
    if (_activeLevelUp != null || _pendingLevelUps.isEmpty) return;
    _activeLevelUp = _pendingLevelUps.removeFirst();
    _highlightedAttributeId = _activeLevelUp?.attributeId;
    notifyListeners();
  }

  void _pushNotice({
    required String tag,
    required String message,
    String? detail,
    Color accentColor = AppColors.cyan,
  }) {
    _activeNotice = SystemNotice(
      id: _generateId('ntc'),
      tag: tag,
      message: message,
      detail: detail,
      accentColor: accentColor,
    );
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      await _repository.saveSnapshot(_snapshot);
      _errorMessage = null;
    } catch (_) {
      _errorMessage = 'Unable to save changes locally.';
    }
  }

  int _computeStreakForActivity({
    required Activity activity,
    required List<ActivityCompletion> completions,
    required DateTime now,
  }) {
    final resetAt = activity.streakResetAt;
    final dates = completions
        .where(
          (c) =>
              c.activityId == activity.id &&
              (resetAt == null || c.completedAt.isAfter(resetAt)),
        )
        .map(
          (c) => DateTime(
            c.completedAt.year,
            c.completedAt.month,
            c.completedAt.day,
          ),
        )
        .toSet();
    if (dates.isEmpty) return 0;

    var cursor = DateTime(now.year, now.month, now.day);
    if (!dates.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var streak = 0;
    var guard = 0;
    while (guard < 366) {
      guard += 1;
      if (dates.contains(cursor)) {
        streak += 1;
        cursor = cursor.subtract(const Duration(days: 1));
      } else if (!activity.isScheduledForDate(cursor)) {
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  List<ChronicleEntry> _chronicleEntriesForEvents({
    required ProgressionAwardResult awardResult,
    required List<Achievement> newAchievements,
    required DateTime timestamp,
  }) {
    final entries = <ChronicleEntry>[];
    for (final evt in awardResult.levelUpEvents) {
      entries.add(
        ChronicleEntry(
          id: _generateId('chr'),
          type: ChronicleEventType.levelUp,
          title: evt.targetType == LevelUpTargetType.character
              ? '${evt.targetName} Reached LV. ${evt.newLevel}'
              : '${evt.targetName} Leveled Up',
          detail: 'LV. ${evt.previousLevel} → LV. ${evt.newLevel}',
          timestamp: timestamp,
          attributeId: evt.attributeId,
        ),
      );
    }
    for (final ach in newAchievements) {
      entries.add(
        ChronicleEntry(
          id: _generateId('chr'),
          type: ChronicleEventType.achievementUnlocked,
          title: 'Unlocked: ${ach.title}',
          detail: ach.rewardTitle.isNotEmpty
              ? 'Title "${ach.rewardTitle}" acquired'
              : ach.description,
          timestamp: timestamp,
        ),
      );
    }
    return entries;
  }

  List<ChronicleEntry> _prependChronicle(
    List<ChronicleEntry> existing,
    List<ChronicleEntry> additions,
  ) {
    final merged = [...additions, ...existing];
    if (merged.length > 150) {
      return merged.sublist(0, 150);
    }
    return merged;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _generateId(String prefix) {
    final micros = DateTime.now().microsecondsSinceEpoch;
    final salt = _random.nextInt(99999).toString().padLeft(5, '0');
    return '${prefix}_${micros}_$salt';
  }
}
