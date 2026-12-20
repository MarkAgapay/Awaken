import 'dart:math' as math;

import '../../core/constants/progression_config.dart';
import 'character_attribute.dart';

/// Supported voluntary System Trial objective formats.
enum TrialObjectiveType {
  /// Signature Trial: raise target attribute by +1 Level within the deadline.
  levelGain,

  /// Scaled Mastery Trial: earn +X XP in the target attribute within 7 days.
  attributeXp,

  /// Consistency Exercise Trial: complete N objectives in the target attribute within 7 days.
  attributeCompletions,
}

/// Lifecycle state of a voluntary System Trial.
enum TrialStatus {
  offered,
  active,
  completed,
  failed,
  forfeited,
}

/// A voluntary, timed RPG challenge offered by the System.
///
/// Users choose whether to accept a Trial; succeeding grants bonus XP and a
/// permanent Chronicle record, while failing (deadline expiry) or forfeiting
/// applies XP deduction, Attribute Fatigue, and Fractured Aura.
class SystemTrial {
  const SystemTrial({
    required this.id,
    required this.weekKey,
    required this.title,
    required this.description,
    required this.objectiveType,
    required this.attributeKey,
    required this.attributeId,
    required this.attributeNameSnapshot,
    required this.targetValue,
    required this.durationDays,
    required this.rewardXp,
    required this.penaltyXp,
    this.status = TrialStatus.offered,
    this.baselineAttributeLevel = 1,
    this.baselineAttributeTotalXp = 0,
    this.progressCount = 0,
    this.acceptedAt,
    this.expiresAt,
    this.resolvedAt,
  });

  final String id;
  final String weekKey;
  final String title;
  final String description;
  final TrialObjectiveType objectiveType;
  final String attributeKey;
  final String attributeId;
  final String attributeNameSnapshot;
  final int targetValue;
  final int durationDays;
  final int rewardXp;
  final int penaltyXp;
  final TrialStatus status;

  /// Attribute level snapshot captured when the trial was accepted.
  final int baselineAttributeLevel;

  /// Attribute total XP snapshot captured when the trial was accepted.
  final int baselineAttributeTotalXp;

  /// Accumulated XP or completion count recorded while active (or final value).
  final int progressCount;
  final DateTime? acceptedAt;
  final DateTime? expiresAt;
  final DateTime? resolvedAt;

  bool get isOffered => status == TrialStatus.offered;
  bool get isActive => status == TrialStatus.active;
  bool get isCompleted => status == TrialStatus.completed;
  bool get isFailed => status == TrialStatus.failed;
  bool get isForfeited => status == TrialStatus.forfeited;
  bool get isResolved => isCompleted || isFailed || isForfeited;

  bool isExpiredAt(DateTime now) {
    return isActive && expiresAt != null && !now.isBefore(expiresAt!);
  }

  String get typeBadgeLabel => switch (objectiveType) {
        TrialObjectiveType.levelGain => 'ASCENSION CHALLENGE',
        TrialObjectiveType.attributeXp => 'MASTERY CHALLENGE',
        TrialObjectiveType.attributeCompletions => 'EXERCISE CHALLENGE',
      };

  String get shortObjectiveLabel => switch (objectiveType) {
        TrialObjectiveType.levelGain => '+$targetValue LVL',
        TrialObjectiveType.attributeXp => '+$targetValue XP',
        TrialObjectiveType.attributeCompletions => '$targetValue TASKS',
      };

  String get objectiveRequirementText => switch (objectiveType) {
        TrialObjectiveType.levelGain =>
          'Increase $attributeNameSnapshot by +$targetValue Level',
        TrialObjectiveType.attributeXp =>
          'Earn +$targetValue $attributeNameSnapshot XP',
        TrialObjectiveType.attributeCompletions =>
          'Complete $targetValue $attributeNameSnapshot objectives',
      };

  String get penaltySummary =>
      '-$penaltyXp XP · Attribute Fatigue · Fractured Aura';

  /// Formats remaining time before [expiresAt] as a compact HUD label.
  String remainingLabel(DateTime now) {
    if (expiresAt == null) return '${durationDays}d';
    final diff = expiresAt!.difference(now);
    if (diff.isNegative || diff.inMinutes <= 0) return 'EXPIRED';
    if (diff.inDays >= 1) {
      final hours = diff.inHours % 24;
      return hours > 0 ? '${diff.inDays}d ${hours}h left' : '${diff.inDays}d left';
    }
    if (diff.inHours >= 1) {
      final mins = diff.inMinutes % 60;
      return mins > 0 ? '${diff.inHours}h ${mins}m left' : '${diff.inHours}h left';
    }
    return '${math.max(1, diff.inMinutes)}m left';
  }

  SystemTrial copyWith({
    String? description,
    String? attributeNameSnapshot,
    TrialStatus? status,
    int? baselineAttributeLevel,
    int? baselineAttributeTotalXp,
    int? progressCount,
    DateTime? acceptedAt,
    DateTime? expiresAt,
    DateTime? resolvedAt,
  }) {
    return SystemTrial(
      id: id,
      weekKey: weekKey,
      title: title,
      description: description ?? this.description,
      objectiveType: objectiveType,
      attributeKey: attributeKey,
      attributeId: attributeId,
      attributeNameSnapshot:
          attributeNameSnapshot ?? this.attributeNameSnapshot,
      targetValue: targetValue,
      durationDays: durationDays,
      rewardXp: rewardXp,
      penaltyXp: penaltyXp,
      status: status ?? this.status,
      baselineAttributeLevel:
          baselineAttributeLevel ?? this.baselineAttributeLevel,
      baselineAttributeTotalXp:
          baselineAttributeTotalXp ?? this.baselineAttributeTotalXp,
      progressCount: progressCount ?? this.progressCount,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'weekKey': weekKey,
      'title': title,
      'description': description,
      'objectiveType': objectiveType.name,
      'attributeKey': attributeKey,
      'attributeId': attributeId,
      'attributeNameSnapshot': attributeNameSnapshot,
      'targetValue': targetValue,
      'durationDays': durationDays,
      'rewardXp': rewardXp,
      'penaltyXp': penaltyXp,
      'status': status.name,
      'baselineAttributeLevel': baselineAttributeLevel,
      'baselineAttributeTotalXp': baselineAttributeTotalXp,
      'progressCount': progressCount,
      'acceptedAt': acceptedAt?.toIso8601String(),
      'expiresAt': expiresAt?.toIso8601String(),
      'resolvedAt': resolvedAt?.toIso8601String(),
    };
  }

  factory SystemTrial.fromJson(Map<String, dynamic> json) {
    final objectiveType = TrialObjectiveType.values.firstWhere(
      (t) => t.name == json['objectiveType'],
      orElse: () => TrialObjectiveType.levelGain,
    );
    final status = TrialStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => TrialStatus.offered,
    );
    return SystemTrial(
      id: json['id'] as String? ?? 'trial_unknown',
      weekKey: json['weekKey'] as String? ?? '',
      title: json['title'] as String? ?? 'System Challenge',
      description: json['description'] as String? ?? '',
      objectiveType: objectiveType,
      attributeKey: json['attributeKey'] as String? ?? 'strength',
      attributeId: json['attributeId'] as String? ?? 'attr_strength',
      attributeNameSnapshot:
          json['attributeNameSnapshot'] as String? ?? 'Strength',
      targetValue: (json['targetValue'] as num?)?.toInt() ?? 1,
      durationDays: (json['durationDays'] as num?)?.toInt() ?? 7,
      rewardXp: (json['rewardXp'] as num?)?.toInt() ?? 80,
      penaltyXp: (json['penaltyXp'] as num?)?.toInt() ?? 40,
      status: status,
      baselineAttributeLevel:
          (json['baselineAttributeLevel'] as num?)?.toInt() ?? 1,
      baselineAttributeTotalXp:
          (json['baselineAttributeTotalXp'] as num?)?.toInt() ?? 0,
      progressCount: (json['progressCount'] as num?)?.toInt() ?? 0,
      acceptedAt: json['acceptedAt'] != null
          ? DateTime.tryParse(json['acceptedAt'] as String)
          : null,
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'] as String)
          : null,
      resolvedAt: json['resolvedAt'] != null
          ? DateTime.tryParse(json['resolvedAt'] as String)
          : null,
    );
  }
}

/// Persisted state for the voluntary 3-choice System Trials board, active trial,
/// and resolution record.
class TrialBoardState {
  const TrialBoardState({
    required this.weekKey,
    required this.offers,
    this.activeTrial,
    this.history = const [],
    this.trialsCleared = 0,
    this.trialsFailed = 0,
  });

  final String weekKey;
  final List<SystemTrial> offers;
  final SystemTrial? activeTrial;
  final List<SystemTrial> history;
  final int trialsCleared;
  final int trialsFailed;

  /// Canonical Monday date key (`YYYY-MM-DD`) so weekly offers remain stable
  /// across restarts during the same calendar week.
  static String weekKeyFor(DateTime date) {
    final localDay = DateTime(date.year, date.month, date.day);
    final monday = localDay.subtract(Duration(days: localDay.weekday - 1));
    final m = monday.month.toString().padLeft(2, '0');
    final d = monday.day.toString().padLeft(2, '0');
    return '${monday.year}-$m-$d';
  }

  /// Builds the initial 3-choice System Trial board for [now].
  factory TrialBoardState.forWeek({
    required List<CharacterAttribute> attributes,
    required DateTime now,
  }) {
    final key = weekKeyFor(now);
    return TrialBoardState(
      weekKey: key,
      offers: generateWeeklyOffers(attributes: attributes, now: now),
    );
  }

  /// Generates 3 distinct voluntary System-offered Trials for the week:
  /// 1. Signature `+1 Level` Ascension Trial (duration scales cleanly at high levels)
  /// 2. Attribute Mastery XP Trial (7 days, scaled to current attribute level)
  /// 3. Attribute Exercise / Session Trial (7 days, 5 objectives)
  static List<SystemTrial> generateWeeklyOffers({
    required List<CharacterAttribute> attributes,
    required DateTime now,
  }) {
    final safeAttrs = attributes.isNotEmpty
        ? attributes
        : CharacterAttribute.defaults(now: now);
    final key = weekKeyFor(now);

    // Deterministic weekly rotation across the user's attributes
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final weekIndex = (monday.millisecondsSinceEpoch ~/
            const Duration(days: 7).inMilliseconds)
        .abs();

    final count = safeAttrs.length;
    final attrA = safeAttrs[weekIndex % count];
    final attrB = safeAttrs[(weekIndex + 2) % count];
    final attrC = safeAttrs[(weekIndex + 3) % count];

    // 1) Signature +1 Level Trial (scales timeframe at higher levels so it stays fair)
    final levelDuration = attrA.level >= 20
        ? 14
        : (attrA.level >= 10 ? 10 : 7);
    final levelRewardXp = _roundTo5(
      (90 + (attrA.level - 1) * 12).clamp(90, 260),
    );
    final levelPenaltyXp = _roundTo5((levelRewardXp * 0.5).round());

    final levelTrial = SystemTrial(
      id: 'trial_${key}_level_${attrA.key}',
      weekKey: key,
      title: _levelTrialTitle(attrA.key, attrA.name),
      description:
          'Increase ${attrA.name} from Lv. ${attrA.level} to Lv. ${attrA.level + 1} within $levelDuration days.',
      objectiveType: TrialObjectiveType.levelGain,
      attributeKey: attrA.key,
      attributeId: attrA.id,
      attributeNameSnapshot: attrA.name,
      targetValue: 1,
      durationDays: levelDuration,
      rewardXp: levelRewardXp,
      penaltyXp: levelPenaltyXp,
      baselineAttributeLevel: attrA.level,
      baselineAttributeTotalXp: attrA.totalXp,
    );

    // 2) Scaled Attribute XP Trial (7 days)
    final nextLevelXp = ProgressionConfig.attributeXpForNextLevel(attrB.level);
    final targetXp = _roundTo10((nextLevelXp * 0.65).round().clamp(60, 600));
    final xpRewardXp = _roundTo5((targetXp * 0.55).round().clamp(75, 220));
    final xpPenaltyXp = _roundTo5((xpRewardXp * 0.5).round());

    final xpTrial = SystemTrial(
      id: 'trial_${key}_xp_${attrB.key}',
      weekKey: key,
      title: _xpTrialTitle(attrB.key, attrB.name),
      description:
          'Accumulate +$targetXp ${attrB.name} XP through real objectives within 7 days.',
      objectiveType: TrialObjectiveType.attributeXp,
      attributeKey: attrB.key,
      attributeId: attrB.id,
      attributeNameSnapshot: attrB.name,
      targetValue: targetXp,
      durationDays: 7,
      rewardXp: xpRewardXp,
      penaltyXp: xpPenaltyXp,
      baselineAttributeLevel: attrB.level,
      baselineAttributeTotalXp: attrB.totalXp,
    );

    // 3) Consistency Exercise Trial (5 objectives in 7 days)
    const targetSessions = 5;
    final sessionRewardXp = _roundTo5(
      (75 + (attrC.level - 1) * 6).clamp(75, 180),
    );
    final sessionPenaltyXp = _roundTo5((sessionRewardXp * 0.5).round());

    final sessionTrial = SystemTrial(
      id: 'trial_${key}_sessions_${attrC.key}',
      weekKey: key,
      title: _sessionTrialTitle(attrC.key, attrC.name),
      description:
          'Complete $targetSessions ${attrC.name} objectives within 7 days to clear the challenge.',
      objectiveType: TrialObjectiveType.attributeCompletions,
      attributeKey: attrC.key,
      attributeId: attrC.id,
      attributeNameSnapshot: attrC.name,
      targetValue: targetSessions,
      durationDays: 7,
      rewardXp: sessionRewardXp,
      penaltyXp: sessionPenaltyXp,
      baselineAttributeLevel: attrC.level,
      baselineAttributeTotalXp: attrC.totalXp,
    );

    return [levelTrial, xpTrial, sessionTrial];
  }

  static int _roundTo5(int value) => ((value + 2) ~/ 5) * 5;
  static int _roundTo10(int value) => ((value + 5) ~/ 10) * 10;

  static String _levelTrialTitle(String key, String name) {
    return switch (key) {
      'strength' => 'Combat Readiness Challenge',
      'intelligence' => 'Arcane Breakthrough Challenge',
      'discipline' => 'Iron Will Ascension',
      'soul' => 'Spirit Awakening Challenge',
      'achievement' => 'Vanguard Milestone Challenge',
      _ => '$name Ascension Challenge',
    };
  }

  static String _xpTrialTitle(String key, String name) {
    return switch (key) {
      'strength' => 'Physical Forge Surge',
      'intelligence' => 'Deep Study Protocol',
      'discipline' => 'Order & Focus Surge',
      'soul' => 'Soul Tempering Challenge',
      'achievement' => 'Glory Pursuit Challenge',
      _ => '$name Mastery Challenge',
    };
  }

  static String _sessionTrialTitle(String key, String name) {
    return switch (key) {
      'strength' => 'Combat Training Drill',
      'intelligence' => 'Scholar Cadence Exercise',
      'discipline' => 'Unbroken Routine Drill',
      'soul' => 'Mindful Sanctuary Drill',
      'achievement' => 'Execution Sprint Exercise',
      _ => '$name Field Exercise',
    };
  }

  /// Refreshes the 3 weekly offers when a new calendar week starts, while
  /// preserving any currently active trial and past history.
  TrialBoardState refreshForWeekIfNeeded({
    required List<CharacterAttribute> attributes,
    required DateTime now,
  }) {
    final currentKey = weekKeyFor(now);
    if (weekKey == currentKey && offers.length == 3) {
      return this;
    }
    return copyWith(
      weekKey: currentKey,
      offers: generateWeeklyOffers(attributes: attributes, now: now),
    );
  }

  TrialBoardState copyWith({
    String? weekKey,
    List<SystemTrial>? offers,
    SystemTrial? activeTrial,
    bool clearActiveTrial = false,
    List<SystemTrial>? history,
    int? trialsCleared,
    int? trialsFailed,
  }) {
    return TrialBoardState(
      weekKey: weekKey ?? this.weekKey,
      offers: offers ?? this.offers,
      activeTrial: clearActiveTrial ? null : (activeTrial ?? this.activeTrial),
      history: history ?? this.history,
      trialsCleared: trialsCleared ?? this.trialsCleared,
      trialsFailed: trialsFailed ?? this.trialsFailed,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weekKey': weekKey,
      'offers': offers.map((e) => e.toJson()).toList(),
      'activeTrial': activeTrial?.toJson(),
      'history': history.map((e) => e.toJson()).toList(),
      'trialsCleared': trialsCleared,
      'trialsFailed': trialsFailed,
    };
  }

  factory TrialBoardState.fromJson(
    Map<String, dynamic>? json, {
    required List<CharacterAttribute> attributes,
    required DateTime now,
  }) {
    if (json == null) {
      return TrialBoardState.forWeek(attributes: attributes, now: now);
    }

    final savedWeekKey = json['weekKey'] as String? ?? '';
    final parsedOffers = (json['offers'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(SystemTrial.fromJson)
            .toList() ??
        <SystemTrial>[];
    final parsedActive = json['activeTrial'] is Map<String, dynamic>
        ? SystemTrial.fromJson(json['activeTrial'] as Map<String, dynamic>)
        : null;
    final parsedHistory = (json['history'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(SystemTrial.fromJson)
            .toList() ??
        <SystemTrial>[];

    final board = TrialBoardState(
      weekKey: savedWeekKey,
      offers: parsedOffers,
      activeTrial: parsedActive,
      history: parsedHistory,
      trialsCleared: (json['trialsCleared'] as num?)?.toInt() ?? 0,
      trialsFailed: (json['trialsFailed'] as num?)?.toInt() ?? 0,
    );

    return board.refreshForWeekIfNeeded(attributes: attributes, now: now);
  }
}
