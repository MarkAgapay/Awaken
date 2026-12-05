import 'package:flutter/material.dart';

/// Maps persisted icon keys to Material icons and curated accent colors
/// so attributes can be customized and synchronized cleanly.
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
    'code': Icons.code_rounded,
    'music': Icons.music_note_rounded,
    'heart': Icons.favorite_rounded,
    'target': Icons.track_changes_rounded,
    'sprint': Icons.directions_run_rounded,
  };

  static const List<int> colorPalette = [
    0xFFFF5A6E, // Ember Coral (Strength default)
    0xFF00D4FF, // Electric Cyan (Intelligence default)
    0xFF4F8BFF, // Cobalt Blue (Discipline default)
    0xFFA77BFF, // Arcane Violet (Soul default)
    0xFFF5B841, // Solar Gold (Achievement default)
    0xFF22D3A6, // Emerald Pulse
    0xFFFF8A4C, // Forge Orange
    0xFFF472B6, // Neon Rose
  ];

  static IconData resolve(String iconKey) {
    return registry[iconKey] ?? Icons.hexagon_rounded;
  }
}
