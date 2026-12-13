import '../../core/constants/progression_config.dart';
import 'aura_style.dart';

/// Core player character identity and overall progression state.
class CharacterProfile {
  const CharacterProfile({
    required this.id,
    required this.name,
    required this.level,
    required this.currentXp,
    required this.totalXp,
    required this.activeTitle,
    required this.avatarStyleKey,
    this.activeAuraId = AuraStyle.defaultAuraId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final int level;
  final int currentXp;
  final int totalXp;
  final String activeTitle;
  final String avatarStyleKey;
  final String activeAuraId;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory CharacterProfile.initial({DateTime? now}) {
    final timestamp = now ?? DateTime.now();
    return CharacterProfile(
      id: 'character_primary',
      name: 'Awakened',
      level: ProgressionConfig.startingLevel,
      currentXp: 0,
      totalXp: 0,
      activeTitle: 'The Awakened',
      avatarStyleKey: 'sentinel_crest',
      activeAuraId: AuraStyle.defaultAuraId,
      createdAt: timestamp,
      updatedAt: timestamp,
    );
  }

  CharacterProfile copyWith({
    String? name,
    int? level,
    int? currentXp,
    int? totalXp,
    String? activeTitle,
    String? avatarStyleKey,
    String? activeAuraId,
    DateTime? updatedAt,
  }) {
    return CharacterProfile(
      id: id,
      name: name ?? this.name,
      level: level ?? this.level,
      currentXp: currentXp ?? this.currentXp,
      totalXp: totalXp ?? this.totalXp,
      activeTitle: activeTitle ?? this.activeTitle,
      avatarStyleKey: avatarStyleKey ?? this.avatarStyleKey,
      activeAuraId: activeAuraId ?? this.activeAuraId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'level': level,
      'currentXp': currentXp,
      'totalXp': totalXp,
      'activeTitle': activeTitle,
      'avatarStyleKey': avatarStyleKey,
      'activeAuraId': activeAuraId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory CharacterProfile.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return CharacterProfile(
      id: json['id'] as String? ?? 'character_primary',
      name: json['name'] as String? ?? 'Awakened',
      level: (json['level'] as num?)?.toInt() ?? ProgressionConfig.startingLevel,
      currentXp: (json['currentXp'] as num?)?.toInt() ?? 0,
      totalXp: (json['totalXp'] as num?)?.toInt() ?? 0,
      activeTitle: json['activeTitle'] as String? ?? 'The Awakened',
      avatarStyleKey: json['avatarStyleKey'] as String? ?? 'sentinel_crest',
      activeAuraId:
          json['activeAuraId'] as String? ?? AuraStyle.defaultAuraId,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}
