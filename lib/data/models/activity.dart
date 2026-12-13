/// High-level category for user-defined activities.
enum ActivityType {
  habit,
  task,
}

/// Lifecycle state of an activity.
enum ActivityStatus {
  active,
  completed,
  cancelled,
}

/// Optional manual penalty triggered when the player explicitly logs a slip/miss.
enum PenaltyType {
  none,
  xpLoss,
  attributeFatigue,
  streakReset,
}

extension PenaltyTypeDisplay on PenaltyType {
  String get label => switch (this) {
        PenaltyType.none => 'None / Leave It',
        PenaltyType.xpLoss => 'Attribute XP Loss',
        PenaltyType.attributeFatigue => 'Attribute Fatigue',
        PenaltyType.streakReset => 'Streak Reset',
      };

  String get shortLabel => switch (this) {
        PenaltyType.none => 'No Penalty',
        PenaltyType.xpLoss => 'XP Loss',
        PenaltyType.attributeFatigue => 'Fatigue Debuff',
        PenaltyType.streakReset => 'Streak Reset',
      };
}

/// Extensible tracking behavior supporting once-daily, multi-completion,
/// quantity-based, and one-time completion rules.
enum TrackingMode {
  singleCompletion,
  dailyOnce,
  dailyMultiple,
  quantityBased,
}

class TrackingRule {
  const TrackingRule({
    required this.mode,
    this.targetCount,
    this.unitLabel,
  });

  final TrackingMode mode;
  final int? targetCount;
  final String? unitLabel;

  factory TrackingRule.defaultFor(ActivityType type) {
    return switch (type) {
      ActivityType.habit => const TrackingRule(mode: TrackingMode.dailyMultiple),
      ActivityType.task => const TrackingRule(mode: TrackingMode.singleCompletion),
    };
  }

  String get displayLabel {
    return switch (mode) {
      TrackingMode.singleCompletion => 'Objective',
      TrackingMode.dailyOnce => 'Daily · Once',
      TrackingMode.dailyMultiple => 'Recurring Habit',
      TrackingMode.quantityBased =>
        targetCount != null && unitLabel != null
            ? '$targetCount $unitLabel'
            : 'Quantity',
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'mode': mode.name,
      'targetCount': targetCount,
      'unitLabel': unitLabel,
    };
  }

  factory TrackingRule.fromJson(
    Map<String, dynamic>? json,
    ActivityType fallbackType,
  ) {
    if (json == null) return TrackingRule.defaultFor(fallbackType);
    final modeName = json['mode'] as String?;
    final mode = TrackingMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => TrackingRule.defaultFor(fallbackType).mode,
    );
    return TrackingRule(
      mode: mode,
      targetCount: (json['targetCount'] as num?)?.toInt(),
      unitLabel: json['unitLabel'] as String?,
    );
  }
}

/// Represents a user-created Habit or Task linked to a character attribute,
/// with optional weekday scheduling and local reminder time.
class Activity {
  const Activity({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.attributeId,
    required this.xpReward,
    required this.trackingRule,
    required this.status,
    required this.completionCount,
    this.lastCompletedAt,
    this.dueDate,
    this.scheduledWeekdays = allWeekdays,
    this.reminderHour,
    this.reminderMinute,
    this.penaltyType = PenaltyType.none,
    this.penaltyXp = 20,
    this.bestStreak = 0,
    this.streakResetAt,
    required this.createdAt,
    required this.updatedAt,
  });

  static const List<int> allWeekdays = [1, 2, 3, 4, 5, 6, 7];

  final String id;
  final String title;
  final String description;
  final ActivityType type;
  final String attributeId;
  final int xpReward;
  final TrackingRule trackingRule;
  final ActivityStatus status;
  final int completionCount;
  final DateTime? lastCompletedAt;
  final DateTime? dueDate;

  /// Days of week this Habit is scheduled (1 = Mon .. 7 = Sun).
  /// Empty or all 7 days means Every Day.
  final List<int> scheduledWeekdays;

  /// Optional daily/scheduled local notification reminder time (24h clock).
  final int? reminderHour;
  final int? reminderMinute;

  /// Optional manual penalty configuration (defaults to [PenaltyType.none]).
  final PenaltyType penaltyType;
  final int penaltyXp;

  /// Preserved highest streak record (retained even if current streak is reset).
  final int bestStreak;

  /// Timestamp of the last manual streak reset; completions prior to this date
  /// are excluded from the active streak count while keeping completion history.
  final DateTime? streakResetAt;

  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasPenalty => penaltyType != PenaltyType.none;

  bool get isCompleted => status == ActivityStatus.completed;
  bool get isHabit => type == ActivityType.habit;
  bool get isTask => type == ActivityType.task;

  bool get isScheduledEveryDay {
    if (scheduledWeekdays.isEmpty) return true;
    final unique = scheduledWeekdays.toSet();
    return unique.length >= 7;
  }

  bool isScheduledForDate(DateTime date) {
    if (!isHabit) return true;
    if (scheduledWeekdays.isEmpty) return true;
    return scheduledWeekdays.contains(date.weekday);
  }

  bool get isScheduledToday => isScheduledForDate(DateTime.now());

  bool get hasReminder => reminderHour != null && reminderMinute != null;

  String? get formattedReminderTime {
    if (!hasReminder) return null;
    final h = reminderHour!;
    final m = reminderMinute!.toString().padLeft(2, '0');
    final period = h >= 12 ? 'PM' : 'AM';
    final displayH = h % 12 == 0 ? 12 : h % 12;
    return '$displayH:$m $period';
  }

  String get scheduleSummary {
    if (!isHabit || isScheduledEveryDay) return 'Daily';
    final sorted = scheduledWeekdays.toSet().toList()..sort();
    if (sorted.length == 5 &&
        sorted.first == 1 &&
        sorted.last == 5) {
      return 'Weekdays';
    }
    if (sorted.length == 2 && sorted.contains(6) && sorted.contains(7)) {
      return 'Weekends';
    }
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return sorted
        .where((d) => d >= 1 && d <= 7)
        .map((d) => labels[d - 1])
        .join(' · ');
  }

  Activity copyWith({
    String? title,
    String? description,
    ActivityType? type,
    String? attributeId,
    int? xpReward,
    TrackingRule? trackingRule,
    ActivityStatus? status,
    int? completionCount,
    DateTime? lastCompletedAt,
    DateTime? dueDate,
    bool clearDueDate = false,
    List<int>? scheduledWeekdays,
    int? reminderHour,
    int? reminderMinute,
    bool clearReminder = false,
    PenaltyType? penaltyType,
    int? penaltyXp,
    int? bestStreak,
    DateTime? streakResetAt,
    DateTime? updatedAt,
  }) {
    return Activity(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      attributeId: attributeId ?? this.attributeId,
      xpReward: xpReward ?? this.xpReward,
      trackingRule: trackingRule ?? this.trackingRule,
      status: status ?? this.status,
      completionCount: completionCount ?? this.completionCount,
      lastCompletedAt: lastCompletedAt ?? this.lastCompletedAt,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      scheduledWeekdays: scheduledWeekdays ?? this.scheduledWeekdays,
      reminderHour: clearReminder ? null : (reminderHour ?? this.reminderHour),
      reminderMinute:
          clearReminder ? null : (reminderMinute ?? this.reminderMinute),
      penaltyType: penaltyType ?? this.penaltyType,
      penaltyXp: penaltyXp ?? this.penaltyXp,
      bestStreak: bestStreak ?? this.bestStreak,
      streakResetAt: streakResetAt ?? this.streakResetAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'type': type.name,
      'attributeId': attributeId,
      'xpReward': xpReward,
      'trackingRule': trackingRule.toJson(),
      'status': status.name,
      'completionCount': completionCount,
      'lastCompletedAt': lastCompletedAt?.toIso8601String(),
      'dueDate': dueDate?.toIso8601String(),
      'scheduledWeekdays': scheduledWeekdays,
      'reminderHour': reminderHour,
      'reminderMinute': reminderMinute,
      'penaltyType': penaltyType.name,
      'penaltyXp': penaltyXp,
      'bestStreak': bestStreak,
      'streakResetAt': streakResetAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Activity.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final type = ActivityType.values.firstWhere(
      (t) => t.name == json['type'],
      orElse: () => ActivityType.task,
    );
    final status = ActivityStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => ActivityStatus.active,
    );
    final penaltyType = PenaltyType.values.firstWhere(
      (p) => p.name == json['penaltyType'],
      orElse: () => PenaltyType.none,
    );

    final rawDays = (json['scheduledWeekdays'] as List<dynamic>?)
            ?.whereType<num>()
            .map((n) => n.toInt())
            .where((d) => d >= 1 && d <= 7)
            .toList() ??
        allWeekdays;

    return Activity(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Untitled Objective',
      description: json['description'] as String? ?? '',
      type: type,
      attributeId: json['attributeId'] as String? ?? 'attr_discipline',
      xpReward: (json['xpReward'] as num?)?.toInt() ?? 20,
      trackingRule: TrackingRule.fromJson(
        json['trackingRule'] as Map<String, dynamic>?,
        type,
      ),
      status: status,
      completionCount: (json['completionCount'] as num?)?.toInt() ?? 0,
      lastCompletedAt: json['lastCompletedAt'] != null
          ? DateTime.tryParse(json['lastCompletedAt'] as String)
          : null,
      dueDate: json['dueDate'] != null
          ? DateTime.tryParse(json['dueDate'] as String)
          : null,
      scheduledWeekdays: rawDays.isEmpty ? allWeekdays : rawDays,
      reminderHour: (json['reminderHour'] as num?)?.toInt(),
      reminderMinute: (json['reminderMinute'] as num?)?.toInt(),
      penaltyType: penaltyType,
      penaltyXp: (json['penaltyXp'] as num?)?.toInt() ?? 20,
      bestStreak: (json['bestStreak'] as num?)?.toInt() ?? 0,
      streakResetAt: json['streakResetAt'] != null
          ? DateTime.tryParse(json['streakResetAt'] as String)
          : null,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}
