import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glow_progress_bar.dart';
import '../../../state/app_scope.dart';
import 'attribute_radar_card.dart';
import 'system_chronicle_sheet.dart';

/// Clean floating modal overlay toggled from the Top-Right Radar icon button,
/// switching seamlessly between the 5-Attribute Radar Chart and System Chronicle.
class RadarChronicleModal extends StatefulWidget {
  const RadarChronicleModal({
    super.key,
    this.initialTab = 0,
  });

  final int initialTab;

  @override
  State<RadarChronicleModal> createState() => _RadarChronicleModalState();
}

class _RadarChronicleModalState extends State<RadarChronicleModal> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final auraColor = controller.activeAuraColor;
    final attributes = controller.attributes;
    final progression = controller.progression;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
          maxWidth: 460,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.backgroundElevated.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: auraColor.withValues(alpha: 0.55),
                  width: 1.15,
                ),
                boxShadow: [
                  BoxShadow(
                    color: auraColor.withValues(alpha: 0.18),
                    blurRadius: 24,
                    spreadRadius: -6,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header & Switcher
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: AppColors.abyss.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: Row(
                              children: [
                                _SwitchTab(
                                  label: 'Radar',
                                  icon: Icons.radar_rounded,
                                  selected: _tabIndex == 0,
                                  accentColor: auraColor,
                                  onTap: () => setState(() => _tabIndex = 0),
                                ),
                                _SwitchTab(
                                  label: 'Chronicle',
                                  icon: Icons.bar_chart_rounded,
                                  selected: _tabIndex == 1,
                                  accentColor: auraColor,
                                  onTap: () => setState(() => _tabIndex = 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1),

                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                      child: _tabIndex == 0
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AttributeRadarCard(
                                  attributes: attributes,
                                  progression: progression,
                                  auraColor: auraColor,
                                ),
                                const SizedBox(height: 12),
                                for (final attr in attributes) ...[
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceRpg
                                          .withValues(alpha: 0.85),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: attr.color.withValues(alpha: 0.3),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          AttributeIcons.resolve(attr.iconKey),
                                          size: 18,
                                          color: attr.color,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      attr.name,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: AppTypography
                                                          .titleSmall,
                                                    ),
                                                  ),
                                                  Text(
                                                    'LV. ${attr.level}',
                                                    style: AppTypography
                                                        .statValue
                                                        .copyWith(
                                                      color: attr.color,
                                                      fontSize: 11.5,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 5),
                                              GlowProgressBar(
                                                progress: progression
                                                    .attributeProgressRatio(
                                                  attr,
                                                ),
                                                color: attr.color,
                                                height: 4.5,
                                                showGlow: false,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            )
                          : const SystemChronicleContent(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchTab extends StatelessWidget {
  const _SwitchTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? accentColor.withValues(alpha: 0.2)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? accentColor.withValues(alpha: 0.7)
                  : Colors.transparent,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: selected ? accentColor : AppColors.textMuted,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: selected
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
