import '../../core/constants/progression_config.dart';
import 'aura_style.dart';
import 'environment_scene.dart';

/// Core player character identity and overall progression state.
class CharacterProfile {
  const CharacterProfile({
    required this.id,
    required this.name,
    required this.level,
    required this.currentXp,
    required this.totalXp,
    required this.activeTitle,
    this.activeAuraId = AuraStyle.defaultAuraId,
    this.activeEnvironmentId = EnvironmentScene.defaultEnvironmentId,
    this.profileImageBase64,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final int level;
  final int currentXp;
  final int totalXp;
  final String activeTitle;
  final String activeAuraId;
  final String activeEnvironmentId;

  /// Optional compressed custom profile picture encoded as Base64 so it
  /// persists offline across platforms and survives JSON backup/restore.
  final String? profileImageBase64;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasProfileImage =>
      profileImageBase64 != null && profileImageBase64!.isNotEmpty;

  factory CharacterProfile.initial({DateTime? now}) {
    final timestamp = now ?? DateTime.now();
    return CharacterProfile(
      id: 'character_primary',
      name: 'Awakened',
      level: ProgressionConfig.startingLevel,
      currentXp: 0,
      totalXp: 0,
      activeTitle: 'The Awakened',
      activeAuraId: AuraStyle.defaultAuraId,
      activeEnvironmentId: EnvironmentScene.defaultEnvironmentId,
      profileImageBase64: null,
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
    String? activeAuraId,
    String? activeEnvironmentId,
    String? profileImageBase64,
    bool clearProfileImage = false,
    DateTime? updatedAt,
  }) {
    return CharacterProfile(
      id: id,
      name: name ?? this.name,
      level: level ?? this.level,
      currentXp: currentXp ?? this.currentXp,
      totalXp: totalXp ?? this.totalXp,
      activeTitle: activeTitle ?? this.activeTitle,
      activeAuraId: activeAuraId ?? this.activeAuraId,
      activeEnvironmentId: activeEnvironmentId ?? this.activeEnvironmentId,
      profileImageBase64: clearProfileImage
          ? null
          : (profileImageBase64 ?? this.profileImageBase64),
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
      'activeAuraId': activeAuraId,
      'activeEnvironmentId': activeEnvironmentId,
      'profileImageBase64': profileImageBase64,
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
      activeAuraId:
          json['activeAuraId'] as String? ?? AuraStyle.defaultAuraId,
      activeEnvironmentId: json['activeEnvironmentId'] as String? ??
          EnvironmentScene.defaultEnvironmentId,
      profileImageBase64: json['profileImageBase64'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}
