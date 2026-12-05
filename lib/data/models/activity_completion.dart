import 'activity.dart';

/// Immutable record of an activity completion and its earned XP.
///
/// Storing completion snapshots guarantees that deleting or editing an
/// activity never erases the player's progression history or earned XP.
class ActivityCompletion {
  const ActivityCompletion({
    required this.id,
    required this.activityId,
    required this.activityTitleSnapshot,
    required this.activityType,
    required this.attributeId,
    required this.attributeNameSnapshot,
    required this.xpAwarded,
    required this.completedAt,
    this.quantity = 1,
  });

  final String id;
  final String activityId;
  final String activityTitleSnapshot;
  final ActivityType activityType;
  final String attributeId;
  final String attributeNameSnapshot;
  final int xpAwarded;
  final DateTime completedAt;
  final int quantity;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'activityId': activityId,
      'activityTitleSnapshot': activityTitleSnapshot,
      'activityType': activityType.name,
      'attributeId': attributeId,
      'attributeNameSnapshot': attributeNameSnapshot,
      'xpAwarded': xpAwarded,
      'completedAt': completedAt.toIso8601String(),
      'quantity': quantity,
    };
  }

  factory ActivityCompletion.fromJson(Map<String, dynamic> json) {
    final type = ActivityType.values.firstWhere(
      (t) => t.name == json['activityType'],
      orElse: () => ActivityType.task,
    );
    return ActivityCompletion(
      id: json['id'] as String,
      activityId: json['activityId'] as String? ?? '',
      activityTitleSnapshot: json['activityTitleSnapshot'] as String? ?? 'Objective',
      activityType: type,
      attributeId: json['attributeId'] as String? ?? 'attr_discipline',
      attributeNameSnapshot: json['attributeNameSnapshot'] as String? ?? 'Attribute',
      xpAwarded: (json['xpAwarded'] as num?)?.toInt() ?? 0,
      completedAt: DateTime.tryParse(json['completedAt'] as String? ?? '') ?? DateTime.now(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }
}
