import 'package:flutter/material.dart';

import '../../core/constants/progression_config.dart';
import '../../core/theme/app_colors.dart';

/// Represents one independently progressing character attribute.
///
/// Metadata fields ([name], [description], [iconKey], [colorHex]) are stored
/// as data so players can customize them in future updates without altering
/// progression or activity references (which link via stable [id]).
class CharacterAttribute {
  const CharacterAttribute({
    required this.id,
    required this.key,
    required this.name,
    required this.description,
    required this.iconKey,
    required this.colorHex,
    required this.level,
    required this.currentXp,
    required this.totalXp,
    required this.sortOrder,
    this.isFatigued = false,
    required this.updatedAt,
  });

  final String id;
  final String key;
  final String name;
  final String description;
  final String iconKey;
  final int colorHex;
  final int level;
  final int currentXp;
  final int totalXp;
  final int sortOrder;

  /// Active Fatigue debuff from a logged manual penalty: dims anatomical glow
  /// and halves XP earned until the next completion on this attribute.
  final bool isFatigued;
  final DateTime updatedAt;

  Color get color => Color(colorHex);

  /// Compact 3-letter uppercase code (e.g. `STR`, `INT`, `DIS`, `SOU`, `ACH`)
  /// so all 5 attribute slots fit comfortably in the portrait bottom dock even
  /// after custom user renaming.
  String get shortCode {
    final cleaned = name.trim().replaceAll(RegExp(r'[^A-Za-z0-9 ]'), '');
    if (cleaned.isEmpty) return 'ATR';
    final words = cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length >= 2) {
      final initials = words.take(3).map((w) => w[0]).join();
      if (initials.length >= 2) {
        return initials.toUpperCase();
      }
    }
    final upper = words.first.toUpperCase();
    return upper.length <= 3 ? upper : upper.substring(0, 3);
  }

  static List<CharacterAttribute> defaults({DateTime? now}) {
    final timestamp = now ?? DateTime.now();
    return [
      CharacterAttribute(
        id: 'attr_strength',
        key: 'strength',
        name: 'Strength',
        description: 'Physical development, exercise, and fitness',
        iconKey: 'strength',
        colorHex: AppColors.strengthHex,
        level: ProgressionConfig.startingLevel,
        currentXp: 0,
        totalXp: 0,
        sortOrder: 0,
        updatedAt: timestamp,
      ),
      CharacterAttribute(
        id: 'attr_intelligence',
        key: 'intelligence',
        name: 'Intelligence',
        description: 'Learning, knowledge, and creativity',
        iconKey: 'intelligence',
        colorHex: AppColors.intelligenceHex,
        level: ProgressionConfig.startingLevel,
        currentXp: 0,
        totalXp: 0,
        sortOrder: 1,
        updatedAt: timestamp,
      ),
      CharacterAttribute(
        id: 'attr_discipline',
        key: 'discipline',
        name: 'Discipline',
        description: 'Consistency, routines, and self-control',
        iconKey: 'discipline',
        colorHex: AppColors.disciplineHex,
        level: ProgressionConfig.startingLevel,
        currentXp: 0,
        totalXp: 0,
        sortOrder: 2,
        updatedAt: timestamp,
      ),
      CharacterAttribute(
        id: 'attr_soul',
        key: 'soul',
        name: 'Soul',
        description: 'Emotional well-being and personal development',
        iconKey: 'soul',
        colorHex: AppColors.soulHex,
        level: ProgressionConfig.startingLevel,
        currentXp: 0,
        totalXp: 0,
        sortOrder: 3,
        updatedAt: timestamp,
      ),
      CharacterAttribute(
        id: 'attr_achievement',
        key: 'achievement',
        name: 'Achievement',
        description: 'Accomplishments, goals, and tangible results',
        iconKey: 'achievement',
        colorHex: AppColors.achievementHex,
        level: ProgressionConfig.startingLevel,
        currentXp: 0,
        totalXp: 0,
        sortOrder: 4,
        updatedAt: timestamp,
      ),
    ];
  }

  CharacterAttribute copyWith({
    String? name,
    String? description,
    String? iconKey,
    int? colorHex,
    int? level,
    int? currentXp,
    int? totalXp,
    int? sortOrder,
    bool? isFatigued,
    DateTime? updatedAt,
  }) {
    return CharacterAttribute(
      id: id,
      key: key,
      name: name ?? this.name,
      description: description ?? this.description,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      level: level ?? this.level,
      currentXp: currentXp ?? this.currentXp,
      totalXp: totalXp ?? this.totalXp,
      sortOrder: sortOrder ?? this.sortOrder,
      isFatigued: isFatigued ?? this.isFatigued,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'key': key,
      'name': name,
      'description': description,
      'iconKey': iconKey,
      'colorHex': colorHex,
      'level': level,
      'currentXp': currentXp,
      'totalXp': totalXp,
      'sortOrder': sortOrder,
      'isFatigued': isFatigued,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory CharacterAttribute.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return CharacterAttribute(
      id: json['id'] as String,
      key: json['key'] as String? ?? json['id'] as String,
      name: json['name'] as String? ?? 'Attribute',
      description: json['description'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'bolt',
      colorHex: (json['colorHex'] as num?)?.toInt() ?? AppColors.electricBlue.toARGB32(),
      level: (json['level'] as num?)?.toInt() ?? ProgressionConfig.startingLevel,
      currentXp: (json['currentXp'] as num?)?.toInt() ?? 0,
      totalXp: (json['totalXp'] as num?)?.toInt() ?? 0,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      isFatigued: json['isFatigued'] as bool? ?? false,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}
