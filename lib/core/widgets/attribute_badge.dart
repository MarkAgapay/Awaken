import 'package:flutter/material.dart';

import '../constants/attribute_icons.dart';
import '../theme/app_typography.dart';

/// Compact pill displaying an attribute's icon, color, and name.
class AttributeBadge extends StatelessWidget {
  const AttributeBadge({
    super.key,
    required this.name,
    required this.iconKey,
    required this.color,
    this.compact = false,
    this.flexible = false,
  });

  final String name;
  final String iconKey;
  final Color color;
  final bool compact;
  final bool flexible;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: (compact ? AppTypography.caption : AppTypography.bodySmall).copyWith(
        color: color,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
    );

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3.5 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: 0.9,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            AttributeIcons.resolve(iconKey),
            size: compact ? 13 : 15,
            color: color,
          ),
          const SizedBox(width: 5),
          if (flexible) Flexible(child: label) else label,
        ],
      ),
    );
  }
}
