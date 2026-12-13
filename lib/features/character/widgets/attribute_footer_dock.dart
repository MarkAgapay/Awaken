import 'package:flutter/material.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models/character_attribute.dart';

/// Fixed 5-slot attribute dock anchored at the bottom of the portrait Status HUD.
///
/// Displays each attribute's customizable icon, short code, and live level
/// (e.g., `STR 12`) so all 5 fit comfortably on narrow mobile viewports without
/// wrapping or overflow. Long-pressing a slot opens attribute customization.
class AttributeFooterDock extends StatelessWidget {
  const AttributeFooterDock({
    super.key,
    required this.attributes,
    required this.selectedAttributeId,
    required this.onSelectAttribute,
    required this.onCustomizeAttribute,
  });

  final List<CharacterAttribute> attributes;
  final String? selectedAttributeId;
  final ValueChanged<CharacterAttribute> onSelectAttribute;
  final ValueChanged<CharacterAttribute> onCustomizeAttribute;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.abyss.withValues(alpha: 0.94),
        border: Border(
          top: BorderSide(
            color: AppColors.electricBlue.withValues(alpha: 0.32),
            width: 1.0,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: attributes.take(5).map((attr) {
              final selected = attr.id == selectedAttributeId;
              final accent = attr.color;

              return Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: ValueKey('dock_attr_${attr.key}'),
                    onTap: () => onSelectAttribute(attr),
                    onLongPress: () => onCustomizeAttribute(attr),
                    splashColor: accent.withValues(alpha: 0.18),
                    highlightColor: accent.withValues(alpha: 0.08),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: selected
                            ? LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  accent.withValues(alpha: 0.16),
                                  Colors.transparent,
                                ],
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: selected ? 28 : 0,
                            height: 2.5,
                            margin: const EdgeInsets.only(bottom: 5),
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(2),
                              boxShadow: selected
                                  ? [
                                      BoxShadow(
                                        color: accent.withValues(alpha: 0.85),
                                        blurRadius: 8,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                          Icon(
                            AttributeIcons.resolve(attr.iconKey),
                            size: 21,
                            color: selected
                                ? accent
                                : accent.withValues(alpha: 0.72),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${attr.shortCode} ${attr.level}',
                              maxLines: 1,
                              style: AppTypography.statValue.copyWith(
                                fontSize: 11,
                                letterSpacing: 0.4,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: selected
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
