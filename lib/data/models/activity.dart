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

/// Extensible tracking behavior designed to support once-daily, multi-completion,
/// quantity-based, and one-time completion rules in future phases.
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
        targetCount != null && unitLabel != null ? '$targetCount $unitLabel' : 'Quantity',
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'mode': mode.name,
      'targetCount': targetCount,
      'unitLabel': unitLabel,
    };
  }

  factory TrackingRule.fromJson(Map<String, dynamic>? json, ActivityType fallbackType) {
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

/// Represents a user-created Habit or Task linked to a character attribute.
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
    required this.createdAt,
    required this.updatedAt,
  });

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
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCompleted => status == ActivityStatus.completed;
  bool get isHabit => type == ActivityType.habit;
  bool get isTask => type == ActivityType.task;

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
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}
