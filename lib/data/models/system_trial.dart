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
    this.isGrowthEdge = false,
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

  /// True when this offer intentionally targets an under-trained attribute to
  /// encourage well-rounded personal growth.
  final bool isGrowthEdge;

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
    bool? isGrowthEdge,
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
      isGrowthEdge: isGrowthEdge ?? this.isGrowthEdge,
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
      'isGrowthEdge': isGrowthEdge,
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
      isGrowthEdge: json['isGrowthEdge'] as bool? ?? false,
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

/// Persisted state for the voluntary 3-choice Challenges board, active
/// challenge, reroll cooldown, and resolution record.
class TrialBoardState {
  const TrialBoardState({
    required this.weekKey,
    required this.offers,
    this.activeTrial,
    this.history = const [],
    this.trialsCleared = 0,
    this.trialsFailed = 0,
    this.offerCycle = 0,
    this.lastRerollAt,
  });

  static const Duration rerollCooldown = Duration(days: 3);

  final String weekKey;
  final List<SystemTrial> offers;
  final SystemTrial? activeTrial;
  final List<SystemTrial> history;
  final int trialsCleared;
  final int trialsFailed;
  final int offerCycle;
  final DateTime? lastRerollAt;

  bool canRerollAt(DateTime now) {
    if (activeTrial != null) return false;
    if (lastRerollAt == null) return true;
    return !now.isBefore(lastRerollAt!.add(rerollCooldown));
  }

  String rerollCooldownLabel(DateTime now) {
    if (lastRerollAt == null) return 'READY';
    final nextReady = lastRerollAt!.add(rerollCooldown);
    final diff = nextReady.difference(now);
    if (diff.isNegative || diff.inMinutes <= 0) return 'READY';
    if (diff.inDays >= 1) {
      final hours = diff.inHours % 24;
      return hours > 0 ? '${diff.inDays}d ${hours}h' : '${diff.inDays}d';
    }
    if (diff.inHours >= 1) {
      final mins = diff.inMinutes % 60;
      return mins > 0 ? '${diff.inHours}h ${mins}m' : '${diff.inHours}h';
    }
    return '${math.max(1, diff.inMinutes)}m';
  }

  /// Canonical Monday date key (`YYYY-MM-DD`) so weekly offers remain stable
  /// across restarts during the same calendar week.
  static String weekKeyFor(DateTime date) {
    final localDay = DateTime(date.year, date.month, date.day);
    final monday = localDay.subtract(Duration(days: localDay.weekday - 1));
    final m = monday.month.toString().padLeft(2, '0');
    final d = monday.day.toString().padLeft(2, '0');
    return '${monday.year}-$m-$d';
  }

  /// Builds the initial 3-choice Challenge board for [now].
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

  /// Generates 3 distinct voluntary System-offered Challenges:
  /// 1. Signature `+1 Level` Ascension Challenge (duration scales at high levels)
  /// 2. Attribute Mastery XP Challenge (7 days, scaled to attribute level)
  /// 3. `GROWTH EDGE` Exercise Challenge targeting an under-trained attribute
  static List<SystemTrial> generateWeeklyOffers({
    required List<CharacterAttribute> attributes,
    required DateTime now,
    int cycle = 0,
    Set<String> avoidGrowthAttrIds = const {},
    Set<String> avoidPrimaryAttrIds = const {},
  }) {
    final safeAttrs = attributes.isNotEmpty
        ? attributes
        : CharacterAttribute.defaults(now: now);
    final key = weekKeyFor(now);

    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final weekIndex = (monday.millisecondsSinceEpoch ~/
            const Duration(days: 7).inMilliseconds)
        .abs();
    final seed = weekIndex + cycle;

    // Slot 3 (Growth Edge): pick lowest-level attribute (tie-broken by totalXp,
    // then rotated by seed so even uniform Lv. 1 profiles stay varied).
    final growthCandidates = List<CharacterAttribute>.from(safeAttrs)
      ..sort((a, b) {
        final lvCmp = a.level.compareTo(b.level);
        if (lvCmp != 0) return lvCmp;
        final xpCmp = a.totalXp.compareTo(b.totalXp);
        if (xpCmp != 0) return xpCmp;
        final idxA = (safeAttrs.indexOf(a) + seed) % safeAttrs.length;
        final idxB = (safeAttrs.indexOf(b) + seed) % safeAttrs.length;
        return idxA.compareTo(idxB);
      });

    final attrC = growthCandidates
            .where((a) => !avoidGrowthAttrIds.contains(a.id))
            .firstOrNull ??
        growthCandidates.first;

    // Slots 1 & 2: pick two distinct attributes from the remaining pool,
    // rotating deterministically by seed and avoiding immediate repeats on reroll.
    final remaining = safeAttrs.where((a) => a.id != attrC.id).toList();
    final rotated = <CharacterAttribute>[
      for (var i = 0; i < remaining.length; i++)
        remaining[(i + seed) % remaining.length],
    ];
    final preferred = rotated
        .where((a) => !avoidPrimaryAttrIds.contains(a.id))
        .toList();
    final orderedPool = [
      ...preferred,
      ...rotated.where((a) => avoidPrimaryAttrIds.contains(a.id)),
    ];

    final attrA = orderedPool.isNotEmpty ? orderedPool.first : safeAttrs.first;
    final attrB = orderedPool.length > 1
        ? orderedPool[1]
        : safeAttrs[(safeAttrs.indexOf(attrA) + 1) % safeAttrs.length];

    return [
      _buildLevelOffer(attr: attrA, weekKey: key, cycle: cycle),
      _buildXpOffer(attr: attrB, weekKey: key, cycle: cycle),
      _buildGrowthExerciseOffer(attr: attrC, weekKey: key, cycle: cycle),
    ];
  }

  static SystemTrial _buildLevelOffer({
    required CharacterAttribute attr,
    required String weekKey,
    required int cycle,
  }) {
    final levelDuration =
        attr.level >= 20 ? 14 : (attr.level >= 10 ? 10 : 7);
    final levelRewardXp = _roundTo5(
      (90 + (attr.level - 1) * 12).clamp(90, 260),
    );
    final levelPenaltyXp = _roundTo5((levelRewardXp * 0.5).round());
    final cycleTag = cycle > 0 ? '_c$cycle' : '';

    return SystemTrial(
      id: 'trial_$weekKey${cycleTag}_level_${attr.key}',
      weekKey: weekKey,
      title: _levelTrialTitle(attr.key, attr.name),
      description:
          'Increase ${attr.name} from Lv. ${attr.level} to Lv. ${attr.level + 1} within $levelDuration days.',
      objectiveType: TrialObjectiveType.levelGain,
      attributeKey: attr.key,
      attributeId: attr.id,
      attributeNameSnapshot: attr.name,
      targetValue: 1,
      durationDays: levelDuration,
      rewardXp: levelRewardXp,
      penaltyXp: levelPenaltyXp,
      baselineAttributeLevel: attr.level,
      baselineAttributeTotalXp: attr.totalXp,
    );
  }

  static SystemTrial _buildXpOffer({
    required CharacterAttribute attr,
    required String weekKey,
    required int cycle,
  }) {
    final nextLevelXp = ProgressionConfig.attributeXpForNextLevel(attr.level);
    final targetXp = _roundTo10((nextLevelXp * 0.65).round().clamp(60, 600));
    final xpRewardXp = _roundTo5((targetXp * 0.55).round().clamp(75, 220));
    final xpPenaltyXp = _roundTo5((xpRewardXp * 0.5).round());
    final cycleTag = cycle > 0 ? '_c$cycle' : '';

    return SystemTrial(
      id: 'trial_$weekKey${cycleTag}_xp_${attr.key}',
      weekKey: weekKey,
      title: _xpTrialTitle(attr.key, attr.name),
      description:
          'Accumulate +$targetXp ${attr.name} XP through real objectives within 7 days.',
      objectiveType: TrialObjectiveType.attributeXp,
      attributeKey: attr.key,
      attributeId: attr.id,
      attributeNameSnapshot: attr.name,
      targetValue: targetXp,
      durationDays: 7,
      rewardXp: xpRewardXp,
      penaltyXp: xpPenaltyXp,
      baselineAttributeLevel: attr.level,
      baselineAttributeTotalXp: attr.totalXp,
    );
  }

  static SystemTrial _buildGrowthExerciseOffer({
    required CharacterAttribute attr,
    required String weekKey,
    required int cycle,
  }) {
    // Low-level under-trained attributes start with a welcoming 3-session drill,
    // scaling to 5 sessions once Lv. 3+.
    final targetSessions = attr.level <= 2 ? 3 : 5;
    final sessionRewardXp = _roundTo5(
      (75 + (attr.level - 1) * 6).clamp(75, 180),
    );
    final sessionPenaltyXp = _roundTo5((sessionRewardXp * 0.5).round());
    final cycleTag = cycle > 0 ? '_c$cycle' : '';

    return SystemTrial(
      id: 'trial_$weekKey${cycleTag}_sessions_${attr.key}',
      weekKey: weekKey,
      title: _sessionTrialTitle(attr.key, attr.name),
      description:
          'Complete $targetSessions ${attr.name} objectives within 7 days to build your under-trained stat.',
      objectiveType: TrialObjectiveType.attributeCompletions,
      attributeKey: attr.key,
      attributeId: attr.id,
      attributeNameSnapshot: attr.name,
      targetValue: targetSessions,
      durationDays: 7,
      rewardXp: sessionRewardXp,
      penaltyXp: sessionPenaltyXp,
      isGrowthEdge: true,
      baselineAttributeLevel: attr.level,
      baselineAttributeTotalXp: attr.totalXp,
    );
  }

  /// Replaces a single resolved challenge slot immediately with a fresh offer
  /// (Option A: instant slot replenishment), keeping all 3 slots live and distinct.
  TrialBoardState replenishResolvedSlot({
    required SystemTrial resolvedTrial,
    required List<CharacterAttribute> attributes,
    required DateTime now,
  }) {
    final safeAttrs = attributes.isNotEmpty
        ? attributes
        : CharacterAttribute.defaults(now: now);
    final key = weekKeyFor(now);
    final nextCycle = offerCycle + 1;

    final slotIndex = offers.indexWhere((o) => o.id == resolvedTrial.id);
    if (slotIndex == -1) {
      return copyWith(offerCycle: nextCycle);
    }

    final occupiedAttrIds = {
      for (var i = 0; i < offers.length; i++)
        if (i != slotIndex) offers[i].attributeId,
    };
    final excludedIds = {...occupiedAttrIds, resolvedTrial.attributeId};

    CharacterAttribute pickNextAttribute({required bool preferLowest}) {
      final pool = safeAttrs.where((a) => !excludedIds.contains(a.id)).toList();
      final fallbackPool =
          safeAttrs.where((a) => !occupiedAttrIds.contains(a.id)).toList();
      final candidates = pool.isNotEmpty
          ? pool
          : (fallbackPool.isNotEmpty ? fallbackPool : safeAttrs);

      if (preferLowest) {
        final sorted = List<CharacterAttribute>.from(candidates)
          ..sort((a, b) {
            final lvCmp = a.level.compareTo(b.level);
            if (lvCmp != 0) return lvCmp;
            return a.totalXp.compareTo(b.totalXp);
          });
        return sorted.first;
      }
      return candidates[nextCycle % candidates.length];
    }

    final replacement = switch (resolvedTrial.objectiveType) {
      TrialObjectiveType.levelGain => _buildLevelOffer(
          attr: pickNextAttribute(preferLowest: false),
          weekKey: key,
          cycle: nextCycle,
        ),
      TrialObjectiveType.attributeXp => _buildXpOffer(
          attr: pickNextAttribute(preferLowest: false),
          weekKey: key,
          cycle: nextCycle,
        ),
      TrialObjectiveType.attributeCompletions => _buildGrowthExerciseOffer(
          attr: pickNextAttribute(preferLowest: true),
          weekKey: key,
          cycle: nextCycle,
        ),
    };

    final updatedOffers = List<SystemTrial>.from(offers);
    updatedOffers[slotIndex] = replacement;

    return copyWith(
      weekKey: key,
      offers: updatedOffers,
      offerCycle: nextCycle,
    );
  }

  /// Rerolls all 3 unaccepted offers to fresh choices and starts the 3-day
  /// reroll cooldown. Keeps Slot 3 focused on an under-trained attribute.
  TrialBoardState rerollOffers({
    required List<CharacterAttribute> attributes,
    required DateTime now,
  }) {
    final key = weekKeyFor(now);
    final nextCycle = offerCycle + 1;
    final prevGrowthIds = offers
        .where((o) => o.isGrowthEdge)
        .map((o) => o.attributeId)
        .toSet();
    final prevPrimaryIds = offers
        .where((o) => !o.isGrowthEdge)
        .map((o) => o.attributeId)
        .toSet();

    final freshOffers = generateWeeklyOffers(
      attributes: attributes,
      now: now,
      cycle: nextCycle,
      avoidGrowthAttrIds: prevGrowthIds,
      avoidPrimaryAttrIds: prevPrimaryIds,
    );

    return copyWith(
      weekKey: key,
      offers: freshOffers,
      offerCycle: nextCycle,
      lastRerollAt: now,
    );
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
    int? offerCycle,
    DateTime? lastRerollAt,
  }) {
    return TrialBoardState(
      weekKey: weekKey ?? this.weekKey,
      offers: offers ?? this.offers,
      activeTrial: clearActiveTrial ? null : (activeTrial ?? this.activeTrial),
      history: history ?? this.history,
      trialsCleared: trialsCleared ?? this.trialsCleared,
      trialsFailed: trialsFailed ?? this.trialsFailed,
      offerCycle: offerCycle ?? this.offerCycle,
      lastRerollAt: lastRerollAt ?? this.lastRerollAt,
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
      'offerCycle': offerCycle,
      'lastRerollAt': lastRerollAt?.toIso8601String(),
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
      offerCycle: (json['offerCycle'] as num?)?.toInt() ?? 0,
      lastRerollAt: json['lastRerollAt'] != null
          ? DateTime.tryParse(json['lastRerollAt'] as String)
          : null,
    );

    return board.refreshForWeekIfNeeded(attributes: attributes, now: now);
  }
}
