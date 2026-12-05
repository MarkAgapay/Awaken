import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/progression_config.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/achievement.dart';
import '../../data/models/activity.dart';
import '../../data/models/activity_completion.dart';
import '../../data/models/app_snapshot.dart';
import '../../data/models/character_attribute.dart';
import '../../data/models/character_profile.dart';
import '../../data/models/equipment_slot.dart';
import '../../data/models/system_settings.dart';
import '../../data/repositories/app_data_repository.dart';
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

/// Primary application state controller coordinating persistence, progression,
/// activity lifecycle, System notices, and Level-Up events.
class AppController extends ChangeNotifier {
  AppController({
    required this._repository,
    this._progressionService = const ProgressionService(),
    this._feedbackService = const SystemFeedbackService(),
  });

  final AppDataRepository _repository;
  final ProgressionService _progressionService;
  final SystemFeedbackService _feedbackService;
  final math.Random _random = math.Random();

  AppSnapshot _snapshot = AppSnapshot.initial();
  bool _isLoading = true;
  String? _errorMessage;

  final Queue<LevelUpEvent> _pendingLevelUps = Queue<LevelUpEvent>();
  LevelUpEvent? _activeLevelUp;
  SystemNotice? _activeNotice;
  String? _highlightedAttributeId;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  ProgressionService get progression => _progressionService;
  CharacterProfile get character => _snapshot.character;
  List<CharacterAttribute> get attributes =>
      List.unmodifiable(_snapshot.attributes);
  List<Activity> get activities => List.unmodifiable(_snapshot.activities);
  List<ActivityCompletion> get completions =>
      List.unmodifiable(_snapshot.completions);
  List<Achievement> get achievements => List.unmodifiable(_snapshot.achievements);
  List<EquipmentSlot> get equipmentSlots =>
      List.unmodifiable(_snapshot.equipmentSlots);
  SystemSettings get settings => _snapshot.settings;

  LevelUpEvent? get activeLevelUp => _activeLevelUp;
  SystemNotice? get activeNotice => _activeNotice;
  String? get highlightedAttributeId => _highlightedAttributeId;

  List<Activity> get activeActivities => _snapshot.activities
      .where((a) => a.status == ActivityStatus.active)
      .toList();

  List<Activity> get completedTaskActivities => _snapshot.activities
      .where((a) => a.status == ActivityStatus.completed)
      .toList();

  CharacterAttribute attributeById(String id) {
    return _snapshot.attributes.firstWhere(
      (a) => a.id == id,
      orElse: () => _snapshot.attributes.first,
    );
  }

  int completionsTodayForActivity(String activityId) {
    final now = DateTime.now();
    return _snapshot.completions.where((c) {
      return c.activityId == activityId &&
          c.completedAt.year == now.year &&
          c.completedAt.month == now.month &&
          c.completedAt.day == now.day;
    }).length;
  }

  int get totalCompletionsToday {
    final now = DateTime.now();
    return _snapshot.completions.where((c) {
      return c.completedAt.year == now.year &&
          c.completedAt.month == now.month &&
          c.completedAt.day == now.day;
    }).length;
  }

  int get xpEarnedToday {
    final now = DateTime.now();
    return _snapshot.completions.where((c) {
      return c.completedAt.year == now.year &&
          c.completedAt.month == now.month &&
          c.completedAt.day == now.day;
    }).fold<int>(0, (sum, c) => sum + c.xpAwarded);
  }

  List<String> get unlockedTitles {
    final titles = <String>['The Awakened'];
    for (final ach in _snapshot.achievements) {
      if (ach.isUnlocked && ach.rewardTitle.isNotEmpty) {
        titles.add(ach.rewardTitle);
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
    } catch (_) {
      _errorMessage = 'Failed to load local System data. Using fresh profile.';
      _snapshot = AppSnapshot.initial();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateCharacterIdentity({
    required String name,
    String? activeTitle,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final now = DateTime.now();
    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      character: _snapshot.character.copyWith(
        name: trimmed,
        activeTitle: activeTitle ?? _snapshot.character.activeTitle,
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

  Future<void> updateSettings(SystemSettings updatedSettings) async {
    _snapshot = _snapshot.copyWith(
      lastModifiedAt: DateTime.now(),
      settings: updatedSettings,
    );
    await _persist();
    notifyListeners();
  }

  Future<void> createActivity({
    required String title,
    required String description,
    required ActivityType type,
    required String attributeId,
    required int xpReward,
    TrackingRule? trackingRule,
  }) async {
    final now = DateTime.now();
    final safeXp = xpReward.clamp(
      ProgressionConfig.minActivityXp,
      ProgressionConfig.maxActivityXp,
    );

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
      createdAt: now,
      updatedAt: now,
    );

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      activities: [activity, ..._snapshot.activities],
    );

    await _persist();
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
  }) async {
    final now = DateTime.now();
    final safeXp = xpReward.clamp(
      ProgressionConfig.minActivityXp,
      ProgressionConfig.maxActivityXp,
    );

    final updatedList = _snapshot.activities.map((activity) {
      if (activity.id != activityId) return activity;
      return activity.copyWith(
        title: title.trim(),
        description: description.trim(),
        type: type,
        attributeId: attributeId,
        xpReward: safeXp,
        trackingRule: trackingRule ?? activity.trackingRule,
        updatedAt: now,
      );
    }).toList();

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      activities: updatedList,
    );

    await _persist();
    _pushNotice(
      tag: 'SYSTEM',
      message: 'Objective parameters updated.',
      detail: title.trim(),
    );
  }

  /// Deletes an activity without ever deducting previously earned XP.
  Future<void> deleteActivity(String activityId) async {
    final now = DateTime.now();
    final updatedList =
        _snapshot.activities.where((a) => a.id != activityId).toList();
    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      activities: updatedList,
    );

    await _persist();
    _pushNotice(
      tag: 'SYSTEM',
      message: 'Objective removed.',
      detail: 'All previously acquired XP has been retained.',
    );
  }

  /// Completes an activity, logs an immutable completion record, awards XP to
  /// both the assigned attribute and overall character, evaluates achievements,
  /// and triggers System notifications / Level-Up overlays.
  Future<void> completeActivity(String activityId) async {
    final index = _snapshot.activities.indexWhere((a) => a.id == activityId);
    if (index == -1) return;

    final activity = _snapshot.activities[index];
    if (activity.isTask && activity.isCompleted) return;

    final now = DateTime.now();
    final targetAttribute = attributeById(activity.attributeId);

    final awardResult = _progressionService.awardExperience(
      character: _snapshot.character,
      attribute: targetAttribute,
      xpAmount: activity.xpReward,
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
    );

    final updatedCompletions = [completionRecord, ..._snapshot.completions];

    final achEval = _progressionService.evaluateAchievements(
      currentAchievements: _snapshot.achievements,
      character: awardResult.updatedCharacter,
      attributes: updatedAttributes,
      totalCompletions: updatedCompletions.length,
      timestamp: now,
    );

    _snapshot = _snapshot.copyWith(
      lastModifiedAt: now,
      character: awardResult.updatedCharacter,
      attributes: updatedAttributes,
      activities: updatedActivities,
      completions: updatedCompletions,
      achievements: achEval.achievements,
    );

    await _persist();

    if (awardResult.hasLevelUps) {
      await _feedbackService.onLevelUp(_snapshot.settings);
      for (final event in awardResult.levelUpEvents) {
        _pendingLevelUps.add(event);
      }
      _advanceLevelUpQueue();
    } else {
      await _feedbackService.onObjectiveCompleted(_snapshot.settings);
    }

    if (achEval.newlyUnlocked.isNotEmpty) {
      final firstUnlock = achEval.newlyUnlocked.first;
      _pushNotice(
        tag: 'ACHIEVEMENT UNLOCKED',
        message: 'New achievement unlocked.',
        detail: '${firstUnlock.title} · Title "${firstUnlock.rewardTitle}"',
        accentColor: AppColors.warning,
      );
    } else {
      _pushNotice(
        tag: 'OBJECTIVE COMPLETED',
        message: 'Objective completed.',
        detail: '+${awardResult.xpAwarded} XP · ${targetAttribute.name} & Character',
        accentColor: targetAttribute.color,
      );
    }
  }

  /// Dismisses the currently displayed Level-Up overlay and advances to the
  /// next queued level-up event if multiple occurred from a single completion.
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

  String _generateId(String prefix) {
    final micros = DateTime.now().microsecondsSinceEpoch;
    final salt = _random.nextInt(99999).toString().padLeft(5, '0');
    return '${prefix}_${micros}_$salt';
  }
}
