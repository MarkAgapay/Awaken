import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Centralized typography styles designed to work 100% offline with crisp
/// geometric hierarchy, wide-tracked System headers, and tabular numerals.
abstract final class AppTypography {
  static const List<FontFeature> _tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  /// Authoritative System label (e.g., "SYSTEM", "STATUS WINDOW").
  static const TextStyle systemTag = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.2,
    color: AppColors.cyan,
    height: 1.2,
  );

  /// Dramatic RPG screen title / modal headline.
  static const TextStyle displayLarge = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.4,
    color: AppColors.textPrimary,
    height: 1.15,
  );

  /// Prominent numeric values (e.g., Character Level).
  static const TextStyle levelNumber = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w900,
    letterSpacing: 0.5,
    color: AppColors.textPrimary,
    height: 1.0,
    fontFeatures: _tabularFigures,
  );

  /// Section title across RPG and Productivity screens.
  static const TextStyle titleLarge = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
    color: AppColors.textPrimary,
    height: 1.25,
  );

  static const TextStyle titleMedium = TextStyle(
    fontSize: 15.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    color: AppColors.textPrimary,
    height: 1.3,
  );

  static const TextStyle titleSmall = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.3,
    color: AppColors.textPrimary,
    height: 1.3,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.45,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  /// Tabular numeric label for XP readouts and counters.
  static const TextStyle statValue = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.4,
    color: AppColors.textPrimary,
    fontFeatures: _tabularFigures,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.4,
    color: AppColors.textMuted,
    height: 1.25,
  );

  static const TextStyle button = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.9,
    color: AppColors.textPrimary,
  );
}
