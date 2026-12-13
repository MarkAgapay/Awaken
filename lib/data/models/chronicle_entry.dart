/// Categorizes events recorded in the timestamped System Chronicle log.
enum ChronicleEventType {
  taskCompleted,
  levelUp,
  levelDown,
  achievementUnlocked,
  penaltyLogged,
}

/// Immutable timestamped event displayed in the Status Radar & Chronicle modal.
class ChronicleEntry {
  const ChronicleEntry({
    required this.id,
    required this.type,
    required this.title,
    required this.detail,
    required this.timestamp,
    this.attributeId,
    this.xpDelta = 0,
  });

  final String id;
  final ChronicleEventType type;
  final String title;
  final String detail;
  final DateTime timestamp;
  final String? attributeId;
  final int xpDelta;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'title': title,
      'detail': detail,
      'timestamp': timestamp.toIso8601String(),
      'attributeId': attributeId,
      'xpDelta': xpDelta,
    };
  }

  factory ChronicleEntry.fromJson(Map<String, dynamic> json) {
    final type = ChronicleEventType.values.firstWhere(
      (t) => t.name == json['type'],
      orElse: () => ChronicleEventType.taskCompleted,
    );
    return ChronicleEntry(
      id: json['id'] as String? ?? 'chr_unknown',
      type: type,
      title: json['title'] as String? ?? 'System Event',
      detail: json['detail'] as String? ?? '',
      timestamp:
          DateTime.tryParse(json['timestamp'] as String? ?? '') ?? DateTime.now(),
      attributeId: json['attributeId'] as String?,
      xpDelta: (json['xpDelta'] as num?)?.toInt() ?? 0,
    );
  }
}
