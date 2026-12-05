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

/// Interactive dark-fantasy illustrated realm map with stylized mountain ridges,
/// arcane ley-lines, glowing territory nodes, and claimable/active trial beacons.
class FantasyRealmMap extends StatelessWidget {
  const FantasyRealmMap({
    super.key,
    required this.regions,
    required this.selectedRegionId,
    required this.characterLevel,
    required this.discoveredRegionIds,
    this.alertRegionIds = const {},
    required this.onSelectRegion,
  });

  final List<RealmRegion> regions;
  final String selectedRegionId;
  final int characterLevel;
  final List<String> discoveredRegionIds;
  final Set<String> alertRegionIds;
  final ValueChanged<RealmRegion> onSelectRegion;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.08,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const RadialGradient(
            center: Alignment(0.0, -0.15),
            radius: 0.98,
            colors: [
              Color(0xFF11264B),
              Color(0xFF081226),
              Color(0xFF04070F),
            ],
          ),
          border: Border.all(
            color: AppColors.cyan.withValues(alpha: 0.34),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.electricBlue.withValues(alpha: 0.18),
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
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _RealmMapPainter(
                        regions: regions,
                        characterLevel: characterLevel,
                        discoveredRegionIds: discoveredRegionIds,
                      ),
                    ),
                  ),

                  // Compass watermark
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.abyss.withValues(alpha: 0.74),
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

                  // Interactive territory nodes
                  for (final region in regions)
                    Positioned(
                      left: (region.position.dx * width) - 26,
                      top: (region.position.dy * height) - 24,
                      child: _MapNodePin(
                        region: region,
                        isSelected: region.id == selectedRegionId,
                        isReachable: characterLevel >= region.requiredLevel,
                        isDiscovered: discoveredRegionIds.contains(region.id),
                        hasAlert: alertRegionIds.contains(region.id),
                        onTap: () => onSelectRegion(region),
                      ),
                    ),

                  // Legend bar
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
                        color: AppColors.abyss.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.borderSubtle.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'SELECT A TERRITORY TO VIEW TRIALS',
                            style: AppTypography.caption.copyWith(
                              fontSize: 9.5,
                              letterSpacing: 1.0,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            'LV. $characterLevel',
                            style: AppTypography.caption.copyWith(
                              fontSize: 9.5,
                              letterSpacing: 1.0,
                              color: AppColors.cyan,
                              fontWeight: FontWeight.w700,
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
    required this.hasAlert,
    required this.onTap,
  });

  final RealmRegion region;
  final bool isSelected;
  final bool isReachable;
  final bool isDiscovered;
  final bool hasAlert;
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
          Stack(
            clipBehavior: Clip.none,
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
              if (hasAlert)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: AppColors.warning,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.abyss, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.warning.withValues(alpha: 0.7),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.abyss.withValues(alpha: 0.86),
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
    required this.discoveredRegionIds,
  });

  final List<RealmRegion> regions;
  final int characterLevel;
  final List<String> discoveredRegionIds;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle arcane grid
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

    // Stylized distant dark mountain ridges
    final ridgeFill = Paint()
      ..color = const Color(0xFF0A1833).withValues(alpha: 0.7)
      ..style = PaintingStyle.fill;
    final ridgeStroke = Paint()
      ..color = AppColors.electricBlue.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final ridgePath = Path()
      ..moveTo(0, size.height * 0.48)
      ..lineTo(size.width * 0.14, size.height * 0.34)
      ..lineTo(size.width * 0.26, size.height * 0.42)
      ..lineTo(size.width * 0.45, size.height * 0.25)
      ..lineTo(size.width * 0.62, size.height * 0.37)
      ..lineTo(size.width * 0.82, size.height * 0.16)
      ..lineTo(size.width, size.height * 0.31)
      ..lineTo(size.width, size.height * 0.56)
      ..lineTo(0, size.height * 0.56)
      ..close();

    canvas.drawPath(ridgePath, ridgeFill);
    canvas.drawPath(ridgePath, ridgeStroke);

    // Topographic contour ovals
    final contourPaint = Paint()
      ..color = AppColors.cyan.withValues(alpha: 0.09)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final center = Offset(size.width * 0.48, size.height * 0.55);
    for (final factor in [0.24, 0.42, 0.62, 0.8]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: size.width * factor * 1.28,
          height: size.height * factor * 0.92,
        ),
        contourPaint,
      );
    }

    // Arcane rift fissure shimmer near Obsidian Rift
    final riftPaint = Paint()
      ..color = AppColors.electricBlue.withValues(alpha: 0.35)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final riftPath = Path()
      ..moveTo(size.width * 0.58, size.height * 0.68)
      ..lineTo(size.width * 0.65, size.height * 0.61)
      ..lineTo(size.width * 0.69, size.height * 0.63)
      ..lineTo(size.width * 0.78, size.height * 0.52);
    canvas.drawPath(riftPath, riftPaint);

    // Connecting pathways between sequential territories
    for (var i = 0; i < regions.length - 1; i++) {
      final a = regions[i];
      final b = regions[i + 1];
      final p1 = Offset(a.position.dx * size.width, a.position.dy * size.height);
      final p2 = Offset(b.position.dx * size.width, b.position.dy * size.height);

      final pathCharted = discoveredRegionIds.contains(b.id);
      final pathReachable = characterLevel >= b.requiredLevel;
      final pathPaint = Paint()
        ..color = pathCharted
            ? AppColors.cyan.withValues(alpha: 0.65)
            : (pathReachable
                ? AppColors.warning.withValues(alpha: 0.55)
                : AppColors.textMuted.withValues(alpha: 0.28))
        ..strokeWidth = pathCharted ? 2.2 : 1.4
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
    return oldDelegate.characterLevel != characterLevel ||
        oldDelegate.discoveredRegionIds != discoveredRegionIds;
  }
}
