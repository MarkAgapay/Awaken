/// A single milestone step inside a long-term [GrandQuest].
class QuestMilestone {
  const QuestMilestone({
    required this.id,
    required this.title,
    required this.xpReward,
    required this.isCompleted,
    this.completedAt,
  });

  final String id;
  final String title;
  final int xpReward;
  final bool isCompleted;
  final DateTime? completedAt;

  QuestMilestone copyWith({
    String? title,
    int? xpReward,
    bool? isCompleted,
    DateTime? completedAt,
  }) {
    return QuestMilestone(
      id: id,
      title: title ?? this.title,
      xpReward: xpReward ?? this.xpReward,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'xpReward': xpReward,
      'isCompleted': isCompleted,
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  factory QuestMilestone.fromJson(Map<String, dynamic> json) {
    return QuestMilestone(
      id: json['id'] as String? ?? 'ms_unknown',
      title: json['title'] as String? ?? 'Milestone',
      xpReward: (json['xpReward'] as num?)?.toInt() ?? 40,
      isCompleted: json['isCompleted'] as bool? ?? false,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
    );
  }
}

enum GrandQuestStatus {
  active,
  completed,
}

/// Long-term real-life goal divided into ordered milestones with a completion
/// bonus XP reward.
class GrandQuest {
  const GrandQuest({
    required this.id,
    required this.title,
    required this.description,
    required this.attributeId,
    required this.bonusXp,
    required this.milestones,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });

  final String id;
  final String title;
  final String description;
  final String attributeId;
  final int bonusXp;
  final List<QuestMilestone> milestones;
  final GrandQuestStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  bool get isCompleted => status == GrandQuestStatus.completed;

  int get completedMilestoneCount =>
      milestones.where((m) => m.isCompleted).length;

  double get progressRatio {
    if (milestones.isEmpty) return isCompleted ? 1.0 : 0.0;
    return (completedMilestoneCount / milestones.length).clamp(0.0, 1.0);
  }

  int get totalPotentialXp {
    final milestoneSum = milestones.fold<int>(0, (sum, m) => sum + m.xpReward);
    return milestoneSum + bonusXp;
  }

  GrandQuest copyWith({
    String? title,
    String? description,
    String? attributeId,
    int? bonusXp,
    List<QuestMilestone>? milestones,
    GrandQuestStatus? status,
    DateTime? updatedAt,
    DateTime? completedAt,
  }) {
    return GrandQuest(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      attributeId: attributeId ?? this.attributeId,
      bonusXp: bonusXp ?? this.bonusXp,
      milestones: milestones ?? this.milestones,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'attributeId': attributeId,
      'bonusXp': bonusXp,
      'milestones': milestones.map((m) => m.toJson()).toList(),
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  factory GrandQuest.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final status = GrandQuestStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => GrandQuestStatus.active,
    );
    final rawMilestones = (json['milestones'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(QuestMilestone.fromJson)
            .toList() ??
        <QuestMilestone>[];

    return GrandQuest(
      id: json['id'] as String? ?? 'quest_unknown',
      title: json['title'] as String? ?? 'Grand Quest',
      description: json['description'] as String? ?? '',
      attributeId: json['attributeId'] as String? ?? 'attr_achievement',
      bonusXp: (json['bonusXp'] as num?)?.toInt() ?? 100,
      milestones: rawMilestones,
      status: status,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
    );
  }
}
