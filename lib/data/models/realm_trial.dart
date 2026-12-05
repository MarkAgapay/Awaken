enum RealmTrialObjectiveType {
  completionsCount,
  xpEarned,
  distinctAttributes,
}

enum RealmTrialStatus {
  available,
  active,
  completed,
  claimed,
}

/// Real-life challenge contract anchored inside a charted World territory.
///
/// Progress advances exclusively through genuine real-life activity completions,
/// habit logs, and Grand Quest milestones after the trial is accepted.
class RealmTrial {
  const RealmTrial({
    required this.id,
    required this.regionId,
    required this.title,
    required this.description,
    required this.objectiveType,
    required this.targetValue,
    required this.currentProgress,
    required this.rewardXp,
    required this.rewardAttributeKey,
    this.rewardBadgeId,
    required this.status,
    this.acceptedAt,
    this.completedAt,
    this.trackedAttributeIds = const [],
  });

  final String id;
  final String regionId;
  final String title;
  final String description;
  final RealmTrialObjectiveType objectiveType;
  final int targetValue;
  final int currentProgress;
  final int rewardXp;
  final String rewardAttributeKey;
  final String? rewardBadgeId;
  final RealmTrialStatus status;
  final DateTime? acceptedAt;
  final DateTime? completedAt;
  final List<String> trackedAttributeIds;

  bool get isAvailable => status == RealmTrialStatus.available;
  bool get isActive => status == RealmTrialStatus.active;
  bool get isReadyToClaim => status == RealmTrialStatus.completed;
  bool get isClaimed => status == RealmTrialStatus.claimed;

  double get progressRatio {
    if (targetValue <= 0) return 0;
    return (currentProgress / targetValue).clamp(0.0, 1.0);
  }

  String get progressLabel {
    return switch (objectiveType) {
      RealmTrialObjectiveType.completionsCount =>
        '$currentProgress / $targetValue objectives',
      RealmTrialObjectiveType.xpEarned =>
        '$currentProgress / $targetValue XP earned',
      RealmTrialObjectiveType.distinctAttributes =>
        '$currentProgress / $targetValue attributes trained',
    };
  }

  static List<RealmTrial> catalog() {
    return const [
      RealmTrial(
        id: 'trial_gate_initiation',
        regionId: 'region_sanctuary',
        title: 'Trial of Initiation',
        description:
            'Prove your awakening by completing 3 real-life objectives after accepting this trial.',
        objectiveType: RealmTrialObjectiveType.completionsCount,
        targetValue: 3,
        currentProgress: 0,
        rewardXp: 80,
        rewardAttributeKey: 'discipline',
        rewardBadgeId: 'badge_gatekeeper',
        status: RealmTrialStatus.available,
      ),
      RealmTrial(
        id: 'trial_gate_balance',
        regionId: 'region_sanctuary',
        title: 'Trial of Equilibrium',
        description:
            'Earn XP across at least 2 distinct Core Attributes to establish balanced growth.',
        objectiveType: RealmTrialObjectiveType.distinctAttributes,
        targetValue: 2,
        currentProgress: 0,
        rewardXp: 95,
        rewardAttributeKey: 'soul',
        status: RealmTrialStatus.available,
      ),
      RealmTrial(
        id: 'trial_rift_surge',
        regionId: 'region_obsidian_rift',
        title: 'Rift Surge Contract',
        description:
            'Generate 150 XP through real-life habits, tasks, or quest milestones.',
        objectiveType: RealmTrialObjectiveType.xpEarned,
        targetValue: 150,
        currentProgress: 0,
        rewardXp: 140,
        rewardAttributeKey: 'strength',
        rewardBadgeId: 'badge_riftbreaker',
        status: RealmTrialStatus.available,
      ),
      RealmTrial(
        id: 'trial_bastion_endurance',
        regionId: 'region_iron_barrier',
        title: 'Bastion Endurance Siege',
        description:
            'Clear 6 real-life objectives or quest milestones to breach the Shattered Bastion.',
        objectiveType: RealmTrialObjectiveType.completionsCount,
        targetValue: 6,
        currentProgress: 0,
        rewardXp: 220,
        rewardAttributeKey: 'discipline',
        rewardBadgeId: 'badge_bastion_aegis',
        status: RealmTrialStatus.available,
      ),
      RealmTrial(
        id: 'trial_spire_ascension',
        regionId: 'region_astral_spire',
        title: 'Ascendant Spire Trial',
        description:
            'Accumulate 400 XP across real-life actions to claim the Astral Spire crest.',
        objectiveType: RealmTrialObjectiveType.xpEarned,
        targetValue: 400,
        currentProgress: 0,
        rewardXp: 350,
        rewardAttributeKey: 'achievement',
        rewardBadgeId: 'badge_astral_crown',
        status: RealmTrialStatus.available,
      ),
    ];
  }

  RealmTrial copyWith({
    int? currentProgress,
    RealmTrialStatus? status,
    DateTime? acceptedAt,
    DateTime? completedAt,
    List<String>? trackedAttributeIds,
  }) {
    return RealmTrial(
      id: id,
      regionId: regionId,
      title: title,
      description: description,
      objectiveType: objectiveType,
      targetValue: targetValue,
      currentProgress: currentProgress ?? this.currentProgress,
      rewardXp: rewardXp,
      rewardAttributeKey: rewardAttributeKey,
      rewardBadgeId: rewardBadgeId,
      status: status ?? this.status,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      completedAt: completedAt ?? this.completedAt,
      trackedAttributeIds: trackedAttributeIds ?? this.trackedAttributeIds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'regionId': regionId,
      'title': title,
      'description': description,
      'objectiveType': objectiveType.name,
      'targetValue': targetValue,
      'currentProgress': currentProgress,
      'rewardXp': rewardXp,
      'rewardAttributeKey': rewardAttributeKey,
      'rewardBadgeId': rewardBadgeId,
      'status': status.name,
      'acceptedAt': acceptedAt?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'trackedAttributeIds': trackedAttributeIds,
    };
  }

  factory RealmTrial.fromJson(Map<String, dynamic> json) {
    final objectiveType = RealmTrialObjectiveType.values.firstWhere(
      (t) => t.name == json['objectiveType'],
      orElse: () => RealmTrialObjectiveType.completionsCount,
    );
    final status = RealmTrialStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => RealmTrialStatus.available,
    );
    return RealmTrial(
      id: json['id'] as String? ?? 'trial_unknown',
      regionId: json['regionId'] as String? ?? 'region_sanctuary',
      title: json['title'] as String? ?? 'Realm Trial',
      description: json['description'] as String? ?? '',
      objectiveType: objectiveType,
      targetValue: (json['targetValue'] as num?)?.toInt() ?? 3,
      currentProgress: (json['currentProgress'] as num?)?.toInt() ?? 0,
      rewardXp: (json['rewardXp'] as num?)?.toInt() ?? 80,
      rewardAttributeKey: json['rewardAttributeKey'] as String? ?? 'discipline',
      rewardBadgeId: json['rewardBadgeId'] as String?,
      status: status,
      acceptedAt: json['acceptedAt'] != null
          ? DateTime.tryParse(json['acceptedAt'] as String)
          : null,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
      trackedAttributeIds: (json['trackedAttributeIds'] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          const [],
    );
  }
}
