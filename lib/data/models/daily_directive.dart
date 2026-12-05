enum DailyObjectiveType {
  completionsToday,
  xpToday,
}

/// A single daily system objective inside the player's Daily Directive.
class DailyDirectiveItem {
  const DailyDirectiveItem({
    required this.id,
    required this.title,
    required this.objectiveType,
    required this.targetValue,
    required this.rewardXp,
    required this.rewardAttributeKey,
    required this.isClaimed,
  });

  final String id;
  final String title;
  final DailyObjectiveType objectiveType;
  final int targetValue;
  final int rewardXp;
  final String rewardAttributeKey;
  final bool isClaimed;

  DailyDirectiveItem copyWith({bool? isClaimed}) {
    return DailyDirectiveItem(
      id: id,
      title: title,
      objectiveType: objectiveType,
      targetValue: targetValue,
      rewardXp: rewardXp,
      rewardAttributeKey: rewardAttributeKey,
      isClaimed: isClaimed ?? this.isClaimed,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'objectiveType': objectiveType.name,
      'targetValue': targetValue,
      'rewardXp': rewardXp,
      'rewardAttributeKey': rewardAttributeKey,
      'isClaimed': isClaimed,
    };
  }

  factory DailyDirectiveItem.fromJson(Map<String, dynamic> json) {
    final type = DailyObjectiveType.values.firstWhere(
      (t) => t.name == json['objectiveType'],
      orElse: () => DailyObjectiveType.completionsToday,
    );
    return DailyDirectiveItem(
      id: json['id'] as String? ?? 'daily_item',
      title: json['title'] as String? ?? 'Daily Objective',
      objectiveType: type,
      targetValue: (json['targetValue'] as num?)?.toInt() ?? 1,
      rewardXp: (json['rewardXp'] as num?)?.toInt() ?? 25,
      rewardAttributeKey: json['rewardAttributeKey'] as String? ?? 'discipline',
      isClaimed: json['isClaimed'] as bool? ?? false,
    );
  }
}

/// Daily System Directive bundle resetting cleanly each local calendar day.
///
/// Missing a day never deducts XP or levels—directives only reward action.
class DailyDirectiveState {
  const DailyDirectiveState({
    required this.dateKey,
    required this.items,
    required this.fullClearBonusXp,
    required this.fullClearClaimed,
  });

  final String dateKey;
  final List<DailyDirectiveItem> items;
  final int fullClearBonusXp;
  final bool fullClearClaimed;

  bool get allItemsClaimed =>
      items.isNotEmpty && items.every((item) => item.isClaimed);

  static String dateKeyFor(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  factory DailyDirectiveState.forDate(DateTime date) {
    return DailyDirectiveState(
      dateKey: dateKeyFor(date),
      fullClearBonusXp: 75,
      fullClearClaimed: false,
      items: const [
        DailyDirectiveItem(
          id: 'daily_first_action',
          title: 'First Strike: Complete 1 objective today',
          objectiveType: DailyObjectiveType.completionsToday,
          targetValue: 1,
          rewardXp: 25,
          rewardAttributeKey: 'discipline',
          isClaimed: false,
        ),
        DailyDirectiveItem(
          id: 'daily_xp_surge',
          title: 'Energy Surge: Acquire 50 XP today',
          objectiveType: DailyObjectiveType.xpToday,
          targetValue: 50,
          rewardXp: 40,
          rewardAttributeKey: 'achievement',
          isClaimed: false,
        ),
        DailyDirectiveItem(
          id: 'daily_three_clears',
          title: 'Relentless Pace: Complete 3 objectives today',
          objectiveType: DailyObjectiveType.completionsToday,
          targetValue: 3,
          rewardXp: 60,
          rewardAttributeKey: 'discipline',
          isClaimed: false,
        ),
      ],
    );
  }

  DailyDirectiveState copyWith({
    List<DailyDirectiveItem>? items,
    bool? fullClearClaimed,
  }) {
    return DailyDirectiveState(
      dateKey: dateKey,
      items: items ?? this.items,
      fullClearBonusXp: fullClearBonusXp,
      fullClearClaimed: fullClearClaimed ?? this.fullClearClaimed,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dateKey': dateKey,
      'items': items.map((e) => e.toJson()).toList(),
      'fullClearBonusXp': fullClearBonusXp,
      'fullClearClaimed': fullClearClaimed,
    };
  }

  factory DailyDirectiveState.fromJson(Map<String, dynamic>? json, DateTime now) {
    final todayKey = dateKeyFor(now);
    if (json == null || json['dateKey'] != todayKey) {
      return DailyDirectiveState.forDate(now);
    }
    final rawItems = (json['items'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .map(DailyDirectiveItem.fromJson)
            .toList() ??
        DailyDirectiveState.forDate(now).items;
    return DailyDirectiveState(
      dateKey: todayKey,
      items: rawItems.isEmpty ? DailyDirectiveState.forDate(now).items : rawItems,
      fullClearBonusXp: (json['fullClearBonusXp'] as num?)?.toInt() ?? 75,
      fullClearClaimed: json['fullClearClaimed'] as bool? ?? false,
    );
  }
}
