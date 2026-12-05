/// Cosmetic character equipment slot foundation.
///
/// Equipment provides purely visual identity and prestige—never gameplay
/// stat advantages.
enum EquipmentSlotType {
  weapon,
  armor,
  cloak,
  aura,
}

class EquipmentSlot {
  const EquipmentSlot({
    required this.id,
    required this.type,
    required this.label,
    this.equippedItemName,
    required this.unlockHint,
  });

  final String id;
  final EquipmentSlotType type;
  final String label;
  final String? equippedItemName;
  final String unlockHint;

  bool get hasEquippedItem => equippedItemName != null && equippedItemName!.isNotEmpty;

  static List<EquipmentSlot> defaults() {
    return const [
      EquipmentSlot(
        id: 'slot_weapon',
        type: EquipmentSlotType.weapon,
        label: 'Weapon',
        unlockHint: 'Cosmetic relic unlocked in upcoming phases',
      ),
      EquipmentSlot(
        id: 'slot_armor',
        type: EquipmentSlotType.armor,
        label: 'Attire',
        unlockHint: 'Cosmetic attire unlocked via milestones',
      ),
      EquipmentSlot(
        id: 'slot_cloak',
        type: EquipmentSlotType.cloak,
        label: 'Mantle',
        unlockHint: 'Cosmetic mantle unlocked via Grand Quests',
      ),
      EquipmentSlot(
        id: 'slot_aura',
        type: EquipmentSlotType.aura,
        label: 'Aura',
        equippedItemName: 'Azure Spark',
        unlockHint: 'Standard Awakening resonance',
      ),
    ];
  }

  EquipmentSlot copyWith({
    String? equippedItemName,
    bool clearEquipped = false,
  }) {
    return EquipmentSlot(
      id: id,
      type: type,
      label: label,
      equippedItemName:
          clearEquipped ? null : (equippedItemName ?? this.equippedItemName),
      unlockHint: unlockHint,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'label': label,
      'equippedItemName': equippedItemName,
      'unlockHint': unlockHint,
    };
  }

  factory EquipmentSlot.fromJson(Map<String, dynamic> json) {
    final type = EquipmentSlotType.values.firstWhere(
      (t) => t.name == json['type'],
      orElse: () => EquipmentSlotType.aura,
    );
    return EquipmentSlot(
      id: json['id'] as String? ?? 'slot_${type.name}',
      type: type,
      label: json['label'] as String? ?? 'Slot',
      equippedItemName: json['equippedItemName'] as String?,
      unlockHint: json['unlockHint'] as String? ?? '',
    );
  }
}
