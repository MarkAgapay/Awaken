import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

class RealmRegion {
  const RealmRegion({
    required this.id,
    required this.name,
    required this.category,
    required this.requiredLevel,
    required this.description,
    required this.position,
    required this.icon,
    required this.accentColor,
  });

  final String id;
  final String name;
  final String category;
  final int requiredLevel;
  final String description;
  final Offset position;
  final IconData icon;
  final Color accentColor;
}

/// Interactive dark-fantasy illustrated map placeholder reserving spatial
/// anchors for locations, dungeons, obstacles, and unlockable realms.
class FantasyRealmMap extends StatelessWidget {
  const FantasyRealmMap({
    super.key,
    required this.regions,
    required this.selectedRegionId,
    required this.characterLevel,
    required this.discoveredRegionIds,
    required this.onSelectRegion,
  });

  final List<RealmRegion> regions;
  final String selectedRegionId;
  final int characterLevel;
  final List<String> discoveredRegionIds;
  final ValueChanged<RealmRegion> onSelectRegion;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.08,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const RadialGradient(
            center: Alignment(0.0, -0.1),
            radius: 0.95,
            colors: [
              Color(0xFF102242),
              Color(0xFF081123),
              Color(0xFF04070F),
            ],
          ),
          border: Border.all(
            color: AppColors.cyan.withValues(alpha: 0.32),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.electricBlue.withValues(alpha: 0.16),
              blurRadius: 24,
              spreadRadius: -4,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final height = constraints.maxHeight;

              return Stack(
                children: [
                  // Stylized dark-fantasy terrain contours & arcane pathways
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _RealmMapPainter(
                        regions: regions,
                        characterLevel: characterLevel,
                      ),
                    ),
                  ),

                  // Compass rose watermark
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.abyss.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.explore_outlined,
                            size: 14,
                            color: AppColors.cyan,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'REALM CHART',
                            style: AppTypography.caption.copyWith(
                              fontSize: 9.5,
                              letterSpacing: 1.1,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Interactive region pins
                  for (final region in regions)
                    Positioned(
                      left: (region.position.dx * width) - 24,
                      top: (region.position.dy * height) - 24,
                      child: _MapNodePin(
                        region: region,
                        isSelected: region.id == selectedRegionId,
                        isReachable: characterLevel >= region.requiredLevel,
                        isDiscovered: discoveredRegionIds.contains(region.id),
                        onTap: () => onSelectRegion(region),
                      ),
                    ),

                  // Map footer legend
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.abyss.withValues(alpha: 0.76),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.borderSubtle.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'TAP A LOCATION NODE TO INSPECT',
                            style: AppTypography.caption.copyWith(
                              fontSize: 9.5,
                              letterSpacing: 1.0,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '2D MAP PREVIEW',
                            style: AppTypography.caption.copyWith(
                              fontSize: 9.5,
                              letterSpacing: 1.0,
                              color: AppColors.cyan,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MapNodePin extends StatelessWidget {
  const _MapNodePin({
    required this.region,
    required this.isSelected,
    required this.isReachable,
    required this.isDiscovered,
    required this.onTap,
  });

  final RealmRegion region;
  final bool isSelected;
  final bool isReachable;
  final bool isDiscovered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isDiscovered
        ? region.accentColor
        : (isReachable ? AppColors.warning : AppColors.textMuted);

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: isSelected ? 46 : 40,
            height: isSelected ? 46 : 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceRpg.withValues(alpha: 0.94),
              border: Border.all(
                color: isSelected
                    ? AppColors.cyan
                    : color.withValues(alpha: isReachable ? 0.85 : 0.45),
                width: isSelected ? 2.0 : 1.3,
              ),
              boxShadow: [
                if (isSelected || isReachable)
                  BoxShadow(
                    color: (isSelected ? AppColors.cyan : color)
                        .withValues(alpha: isSelected ? 0.55 : 0.28),
                    blurRadius: isSelected ? 18 : 10,
                  ),
              ],
            ),
            child: Icon(
              isReachable ? region.icon : Icons.lock_outline_rounded,
              size: isSelected ? 21 : 18,
              color: isSelected ? AppColors.cyan : color,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.abyss.withValues(alpha: 0.84),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: isSelected
                    ? AppColors.cyan.withValues(alpha: 0.7)
                    : AppColors.borderSubtle,
                width: 0.7,
              ),
            ),
            child: Text(
              region.name,
              style: AppTypography.caption.copyWith(
                fontSize: 9.5,
                color: isSelected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RealmMapPainter extends CustomPainter {
  const _RealmMapPainter({
    required this.regions,
    required this.characterLevel,
  });

  final List<RealmRegion> regions;
  final int characterLevel;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle coordinate grid
    final gridPaint = Paint()
      ..color = AppColors.electricBlue.withValues(alpha: 0.06)
      ..strokeWidth = 0.8;

    const gridSteps = 6;
    for (var i = 1; i < gridSteps; i++) {
      final x = (size.width / gridSteps) * i;
      final y = (size.height / gridSteps) * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Stylized topographic contour rings
    final contourPaint = Paint()
      ..color = AppColors.cyan.withValues(alpha: 0.09)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final center = Offset(size.width * 0.48, size.height * 0.52);
    for (final factor in [0.22, 0.38, 0.56, 0.76]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: size.width * factor * 1.3,
          height: size.height * factor,
        ),
        contourPaint,
      );
    }

    // Connecting realm pathways between sequential nodes
    for (var i = 0; i < regions.length - 1; i++) {
      final a = regions[i];
      final b = regions[i + 1];
      final p1 = Offset(a.position.dx * size.width, a.position.dy * size.height);
      final p2 = Offset(b.position.dx * size.width, b.position.dy * size.height);

      final pathUnlocked = characterLevel >= b.requiredLevel;
      final pathPaint = Paint()
        ..color = pathUnlocked
            ? AppColors.cyan.withValues(alpha: 0.55)
            : AppColors.textMuted.withValues(alpha: 0.3)
        ..strokeWidth = pathUnlocked ? 2.0 : 1.4
        ..style = PaintingStyle.stroke;

      final control = Offset(
        (p1.dx + p2.dx) / 2,
        ((p1.dy + p2.dy) / 2) - 18,
      );
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..quadraticBezierTo(control.dx, control.dy, p2.dx, p2.dy);

      canvas.drawPath(path, pathPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RealmMapPainter oldDelegate) {
    return oldDelegate.characterLevel != characterLevel;
  }
}
