import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../data/models/equipment_slot.dart';

/// Placeholder cosmetic equipment & appearance showcase architected for future
/// unlockable cosmetics (purely visual, never pay-to-win or stat-skewing).
class EquipmentSection extends StatelessWidget {
  const EquipmentSection({
    super.key,
    required this.slots,
    required this.onSlotTapped,
  });

  final List<EquipmentSlot> slots;
  final ValueChanged<EquipmentSlot> onSlotTapped;

  @override
  Widget build(BuildContext context) {
    return SystemFrame(
      accentColor: AppColors.electricBlue,
      glowIntensity: 0.16,
      showCornerAccents: false,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_fix_high_rounded,
                size: 16,
                color: AppColors.cyan,
              ),
              const SizedBox(width: 8),
              Text(
                'APPEARANCE & EQUIPMENT',
                style: AppTypography.systemTag.copyWith(fontSize: 10.5),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.abyss.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Text(
                  'COSMETIC',
                  style: AppTypography.caption.copyWith(
                    fontSize: 9.5,
                    letterSpacing: 1.0,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: slots.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.15,
            ),
            itemBuilder: (context, index) {
              final slot = slots[index];
              final equipped = slot.hasEquippedItem;
              return InkWell(
                onTap: () => onSlotTapped(slot),
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.abyss.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: equipped
                          ? AppColors.cyan.withValues(alpha: 0.45)
                          : AppColors.borderSubtle,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: equipped
                              ? AppColors.cyan.withValues(alpha: 0.14)
                              : AppColors.surfaceCleanElevated,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          _iconForSlot(slot.type),
                          size: 17,
                          color: equipped
                              ? AppColors.cyan
                              : AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              slot.label.toUpperCase(),
                              style: AppTypography.caption.copyWith(
                                fontSize: 9.5,
                                letterSpacing: 1.0,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              equipped ? slot.equippedItemName! : 'Empty Slot',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 12,
                                color: equipped
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                                fontWeight: equipped
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  IconData _iconForSlot(EquipmentSlotType type) {
    return switch (type) {
      EquipmentSlotType.weapon => Icons.gavel_rounded,
      EquipmentSlotType.armor => Icons.shield_outlined,
      EquipmentSlotType.cloak => Icons.checkroom_rounded,
      EquipmentSlotType.aura => Icons.flare_rounded,
    };
  }
}
