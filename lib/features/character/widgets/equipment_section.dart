import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/system_frame.dart';
import '../../../data/models/cosmetic_item.dart';
import '../../../data/models/equipment_slot.dart';
import '../../../data/models/system_settings.dart';
import 'layered_avatar_stage.dart';

/// Visual character appearance & equipment showcase arranging the 4 cosmetic
/// equipment slots symmetrically around a live layered 2D character avatar.
class EquipmentSection extends StatelessWidget {
  const EquipmentSection({
    super.key,
    required this.slots,
    required this.cosmetics,
    required this.auraColor,
    required this.characterLevel,
    required this.settings,
    required this.onSlotTapped,
  });

  final List<EquipmentSlot> slots;
  final List<CosmeticItem> cosmetics;
  final Color auraColor;
  final int characterLevel;
  final SystemSettings settings;
  final ValueChanged<EquipmentSlot> onSlotTapped;

  EquipmentSlot _slotFor(EquipmentSlotType type) {
    return slots.firstWhere(
      (s) => s.type == type,
      orElse: () => EquipmentSlot.defaults().firstWhere((s) => s.type == type),
    );
  }

  CosmeticItem? _equippedCosmeticFor(EquipmentSlot slot) {
    if (!slot.hasEquippedItem) return null;
    for (final item in cosmetics) {
      if (item.slotType == slot.type && item.name == slot.equippedItemName) {
        return item;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final weaponSlot = _slotFor(EquipmentSlotType.weapon);
    final armorSlot = _slotFor(EquipmentSlotType.armor);
    final cloakSlot = _slotFor(EquipmentSlotType.cloak);
    final auraSlot = _slotFor(EquipmentSlotType.aura);

    final equippedWeapon = _equippedCosmeticFor(weaponSlot);
    final equippedAttire = _equippedCosmeticFor(armorSlot);
    final equippedMantle = _equippedCosmeticFor(cloakSlot);
    final equippedAura = _equippedCosmeticFor(auraSlot);

    return SystemFrame(
      accentColor: auraColor,
      glowIntensity: 0.2,
      showCornerAccents: true,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_fix_high_rounded,
                size: 16,
                color: auraColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'APPEARANCE & EQUIPMENT',
                  style: AppTypography.systemTag.copyWith(
                    fontSize: 10.5,
                    color: auraColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.abyss.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Text(
                  'TAP SLOT',
                  style: AppTypography.caption.copyWith(
                    fontSize: 9.2,
                    letterSpacing: 0.9,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Left Slots | Central Layered Character Avatar | Right Slots
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    _EquipmentNodeCard(
                      slot: weaponSlot,
                      equippedItem: equippedWeapon,
                      icon: Icons.gavel_rounded,
                      onTap: () => onSlotTapped(weaponSlot),
                    ),
                    const SizedBox(height: 12),
                    _EquipmentNodeCard(
                      slot: armorSlot,
                      equippedItem: equippedAttire,
                      icon: Icons.shield_outlined,
                      onTap: () => onSlotTapped(armorSlot),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: LayeredAvatarStage(
                  auraColor: auraColor,
                  characterLevel: characterLevel,
                  settings: settings,
                  equippedWeapon: equippedWeapon,
                  equippedAttire: equippedAttire,
                  equippedMantle: equippedMantle,
                  equippedAura: equippedAura,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    _EquipmentNodeCard(
                      slot: cloakSlot,
                      equippedItem: equippedMantle,
                      icon: Icons.checkroom_rounded,
                      onTap: () => onSlotTapped(cloakSlot),
                    ),
                    const SizedBox(height: 12),
                    _EquipmentNodeCard(
                      slot: auraSlot,
                      equippedItem: equippedAura,
                      icon: Icons.flare_rounded,
                      onTap: () => onSlotTapped(auraSlot),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EquipmentNodeCard extends StatelessWidget {
  const _EquipmentNodeCard({
    required this.slot,
    required this.equippedItem,
    required this.icon,
    required this.onTap,
  });

  final EquipmentSlot slot;
  final CosmeticItem? equippedItem;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final equipped = slot.hasEquippedItem;
    final accent = equippedItem?.accentColor ?? AppColors.cyan;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.abyss.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: equipped
                ? accent.withValues(alpha: 0.65)
                : AppColors.borderSubtle,
            width: equipped ? 1.2 : 1.0,
          ),
          boxShadow: equipped
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.16),
                    blurRadius: 10,
                    spreadRadius: -2,
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: equipped
                    ? accent.withValues(alpha: 0.16)
                    : AppColors.surfaceCleanElevated,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: equipped
                      ? accent.withValues(alpha: 0.55)
                      : Colors.transparent,
                ),
              ),
              child: Icon(
                icon,
                size: 18,
                color: equipped ? accent : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              slot.label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                fontSize: 8.8,
                letterSpacing: 0.9,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              equipped ? slot.equippedItemName! : 'Empty',
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                fontSize: 10.5,
                height: 1.15,
                color: equipped ? AppColors.textPrimary : AppColors.textSecondary,
                fontWeight: equipped ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
