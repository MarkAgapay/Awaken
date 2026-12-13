import 'package:flutter/material.dart';

/// Centralized color palette for Project Awakening.
///
/// Supports two cohesive visual personalities:
/// - RPG surfaces: deep obsidian/navy with electric blue & cyan holographic accents.
/// - Productivity surfaces: clean dark slate with restrained borders for clarity.
abstract final class AppColors {
  // Base backgrounds
  static const Color abyss = Color(0xFF04070F);
  static const Color background = Color(0xFF070C18);
  static const Color backgroundElevated = Color(0xFF0C1324);

  // Surface layers
  static const Color surfaceRpg = Color(0xFF0E172B);
  static const Color surfaceRpgElevated = Color(0xFF13203A);
  static const Color surfaceClean = Color(0xFF101827);
  static const Color surfaceCleanElevated = Color(0xFF162033);
  static const Color surfaceInput = Color(0xFF0A1120);

  // Primary System accents (Electric Blue & Cyan)
  static const Color electricBlue = Color(0xFF2E8BFF);
  static const Color cyan = Color(0xFF00E5FF);
  static const Color iceBlue = Color(0xFF7DD3FC);
  static const Color deepBlueGlow = Color(0xFF1A4B9C);

  // Borders & dividers
  static const Color borderSubtle = Color(0xFF1E2D4A);
  static const Color borderSystem = Color(0xFF2563EB);
  static const Color borderCyan = Color(0xFF0EA5E9);

  // Text hierarchy
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textSystem = Color(0xFF7CE8FF);

  // Semantic colors
  static const Color success = Color(0xFF22D3A6);
  static const Color warning = Color(0xFFF5B841);
  static const Color danger = Color(0xFFFF5C72);

  // Dedicated Penalty Mode signature tone (muted hazard crimson-amber)
  // Deliberately separated from Strength's neon coral (#FF5A6E) and all
  // attribute palette swatches so Penalty Mode never visually clashes.
  static const Color penalty = Color(0xFFDD5E36);
  static const Color penaltyDeep = Color(0xFF9E3820);

  // Default attribute accent colors (customizable per-attribute in data models)
  static const int strengthHex = 0xFFFF5A6E;
  static const int intelligenceHex = 0xFF00D4FF;
  static const int disciplineHex = 0xFF4F8BFF;
  static const int soulHex = 0xFFA77BFF;
  static const int achievementHex = 0xFFF5B841;

  // Gradients
  static const LinearGradient rpgBackdropGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF0A152C),
      Color(0xFF060B17),
      Color(0xFF04070F),
    ],
    stops: [0.0, 0.45, 1.0],
  );

  static const LinearGradient systemBarGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      electricBlue,
      cyan,
    ],
  );

  static const LinearGradient holographicPanelGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF12213F),
      Color(0xFF0B1427),
      Color(0xFF091122),
    ],
  );
}
