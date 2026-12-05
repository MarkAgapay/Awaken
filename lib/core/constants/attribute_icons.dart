import 'package:flutter/material.dart';

/// Maps persisted icon keys to Material icons so attributes can be customized
/// and synchronized without serializing framework-specific IconData directly.
abstract final class AttributeIcons {
  static const Map<String, IconData> registry = {
    'strength': Icons.fitness_center_rounded,
    'intelligence': Icons.psychology_rounded,
    'discipline': Icons.shield_rounded,
    'soul': Icons.auto_awesome_rounded,
    'achievement': Icons.military_tech_rounded,
    'bolt': Icons.bolt_rounded,
    'flame': Icons.local_fire_department_rounded,
    'book': Icons.menu_book_rounded,
    'compass': Icons.explore_rounded,
    'star': Icons.stars_rounded,
  };

  static IconData resolve(String iconKey) {
    return registry[iconKey] ?? Icons.hexagon_rounded;
  }
}
