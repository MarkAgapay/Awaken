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
import '../../data/models/daily_directive.dart';
import '../../data/models/honor_badge.dart';
import '../../data/models/system_settings.dart';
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
  List<Achievement> get achievements => List.unmodifiable(_snapshot.achievements);
  List<AuraStyle> get auras => List.unmodifiable(_snapshot.auras);
  List<HonorBadge> get honorBadges => List.unmodifiable(_snapshot.honorBadges);
  int get totalFocusMinutes => _snapshot.totalFocusMinutes;
  int get dailyDirectivesCleared => _snapshot.dailyDirectivesCleared;
  SystemSettings get settings => _snapshot.settings;

  DailyDirectiveState get dailyDirective {
    final todayKey = DailyDirectiveState.dateKeyFor(DateTime.now());
    if (_snapshot.dailyDirective.dateKey != todayKey) {
      return DailyDirectiveState.forDate(DateTime.now());
    }
    return _snapshot.dailyDirective;
  }

  /// Counts today's genuine activity completions (excluding directive rewards)
  /// so Daily Directives cannot self-trigger.
  int get _directiveEligibleCompletionsToday {
    final now = DateTime.now();
    return _snapshot.completions.where((c) {
      return _isSameDay(c.completedAt, now) &&
          c.xpAwarded > 0 &&
          !c.activityId.startsWith('daily_');
    }).length;
  }

  int get _directiveEligibleXpToday {
    final now = DateTime.now();
    return _snapshot.completions
        .where(
          (c) =>
              _isSameDay(c.completedAt, now) &&
              !c.activityId.startsWith('daily_'),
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
  int streakDaysForActivity(String activityId) {
    final activity =
        _snapshot.activities.where((a) => a.id == activityId).firstOrNull;
    final dates = _snapshot.completions
        .where((c) => c.activityId == activityId)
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
      final s = streakDaysForActivity(activity.id);
      if (s > best) best = s;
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
      final reconciled = _reconcileMilestones(_snapshot, DateTime.now());
      if (reconciled.changed) {
        _snapshot = reconciled.snapshot;
        await _persist();
      }
      await _notificationService.initialize();
      await _syncNotifications();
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
    required String avatarStyleKey,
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
        avatarStyleKey: avatarStyleKey,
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
    String? avatarStyleKey,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final now = DateTime.now();
    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      character: _snapshot.character.copyWith(
        name: trimmed,
        activeTitle: activeTitle ?? _snapshot.character.activeTitle,
        avatarStyleKey: avatarStyleKey ?? _snapshot.character.avatarStyleKey,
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

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: DateTime.now(),
      settings: nextSettings,
    );
    await _persist();
    await _syncNotifications();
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
  }

  /// Exports full local progression state as a portable JSON backup string.
  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert(_snapshot.toJson());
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
  }) async {
    final now = DateTime.now();
    final safeXp = xpReward.clamp(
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
  }) async {
    final now = DateTime.now();
    final safeXp = xpReward.clamp(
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

    final awardResult = _progressionService.awardExperience(
      character: _snapshot.character,
      attribute: targetAttribute,
      xpAmount: xpToAward,
      timestamp: now,
    );

    final updatedActivity = activity.copyWith(
      status: activity.isTask ? ActivityStatus.completed : ActivityStatus.active,
      completionCount: activity.completionCount + 1,
      lastCompletedAt: now,
      updatedAt: now,
    );

    final updatedActivities = List<Activity>.from(_snapshot.activities);
    updatedActivities[index] = updatedActivity;

    final updatedAttributes = _snapshot.attributes.map((attr) {
      return attr.id == targetAttribute.id
          ? awardResult.updatedAttribute
          : attr;
    }).toList();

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

    var nextSnapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      character: awardResult.updatedCharacter,
      attributes: updatedAttributes,
      activities: updatedActivities,
      completions: updatedCompletions,
    );

    final milestoneCheck = _reconcileMilestones(nextSnapshot, now);
    nextSnapshot = milestoneCheck.snapshot;
    _snapshot = nextSnapshot;

    await _persist();
    if (activity.isTask && activity.hasReminder) {
      await _syncNotifications();
    }
    await _dispatchProgressionFeedback(
      awardResult: awardResult,
      newlyUnlockedAchievements: milestoneCheck.newAchievements,
      newlyUnlockedAuras: milestoneCheck.newAuras,
      fallbackNoticeTag: partialProgressDetail != null
          ? 'PROGRESS LOGGED'
          : 'OBJECTIVE COMPLETED',
      fallbackNoticeMessage: partialProgressDetail != null
          ? 'Objective progress updated.'
          : 'Objective completed.',
      fallbackNoticeDetail: partialProgressDetail ??
          '+${awardResult.xpAwarded} XP · ${targetAttribute.name} & Character',
      accentColor: targetAttribute.color,
    );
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

    final milestoneCheck = _reconcileMilestones(nextSnapshot, now);
    nextSnapshot = milestoneCheck.snapshot;
    _snapshot = nextSnapshot;

    await _persist();
    await _dispatchProgressionFeedback(
      awardResult: awardResult,
      newlyUnlockedAchievements: milestoneCheck.newAchievements,
      newlyUnlockedAuras: milestoneCheck.newAuras,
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

    final milestoneCheck = _reconcileMilestones(nextSnapshot, now);
    nextSnapshot = milestoneCheck.snapshot;
    _snapshot = nextSnapshot;

    await _persist();
    await _dispatchProgressionFeedback(
      awardResult: awardResult,
      newlyUnlockedAchievements: milestoneCheck.newAchievements,
      newlyUnlockedAuras: milestoneCheck.newAuras,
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
    List<HonorBadge> newBadges,
    bool changed,
  }) _reconcileMilestones(AppSnapshot input, DateTime now) {
    final rewardedCompletions =
        input.completions.where((c) => c.xpAwarded > 0).length;

    // Calculate best scheduled streak on the candidate snapshot
    var bestStreak = 0;
    for (final act in input.activities) {
      if (!act.isHabit) continue;
      final dates = input.completions
          .where((c) => c.activityId == act.id)
          .map((c) => DateTime(c.completedAt.year, c.completedAt.month, c.completedAt.day))
          .toSet();
      if (dates.isEmpty) continue;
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
        } else if (!act.isScheduledForDate(cursor)) {
          cursor = cursor.subtract(const Duration(days: 1));
        } else {
          break;
        }
      }
      if (streak > bestStreak) bestStreak = streak;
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
        badgeEval.newlyUnlocked.isNotEmpty;

    return (
      snapshot: input.copyWith(
        achievements: achEval.achievements,
        auras: auraEval.auras,
        honorBadges: badgeEval.badges,
      ),
      newAchievements: achEval.newlyUnlocked,
      newAuras: auraEval.newlyUnlocked,
      newBadges: badgeEval.newlyUnlocked,
      changed: changed,
    );
  }

  Future<void> _dispatchProgressionFeedback({
    required ProgressionAwardResult awardResult,
    required List<Achievement> newlyUnlockedAchievements,
    required List<AuraStyle> newlyUnlockedAuras,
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
    } else {
      await _feedbackService.onObjectiveCompleted(_snapshot.settings);
    }

    if (newlyUnlockedAchievements.isNotEmpty) {
      final firstUnlock = newlyUnlockedAchievements.first;
      _pushNotice(
        tag: 'ACHIEVEMENT UNLOCKED',
        message: 'New achievement unlocked.',
        detail: '${firstUnlock.title} · Title "${firstUnlock.rewardTitle}"',
        accentColor: AppColors.warning,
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

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _generateId(String prefix) {
    final micros = DateTime.now().microsecondsSinceEpoch;
    final salt = _random.nextInt(99999).toString().padLeft(5, '0');
    return '${prefix}_${micros}_$salt';
  }
}
