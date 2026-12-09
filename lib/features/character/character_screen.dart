import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ambient_particles.dart';
import '../../../data/models/character_attribute.dart';
import '../../../data/models/equipment_slot.dart';
import '../../../state/app_scope.dart';
import '../onboarding/awakening_onboarding_screen.dart';
import 'widgets/attribute_radar_card.dart';
import 'widgets/attribute_status_card.dart';
import 'widgets/character_header_card.dart';
import 'widgets/customize_attribute_sheet.dart';
import 'widgets/edit_character_dialog.dart';
import 'widgets/equipment_section.dart';
import 'widgets/system_chronicle_sheet.dart';

/// Primary RPG Status Window screen displaying character level, XP,
/// five customizable core attributes, active title, and cosmetic equipment.
class CharacterScreen extends StatelessWidget {
  const CharacterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final character = controller.character;
    final attributes = controller.attributes;
    final progression = controller.progression;
    final settings = controller.settings;
    final auraColor = controller.activeAuraColor;

    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.rpgBackdropGradient,
      ),
      child: Stack(
        children: [
          // Restrained atmospheric particles tinted by active cosmetic Aura
          Positioned.fill(
            child: AmbientParticles(
              enabled: settings.visualEffectsEnabled && !settings.reducedMotion,
              particleCount: 16,
              color: auraColor,
            ),
          ),

          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Top System Bar
                      Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '[ STATUS WINDOW ]',
                                style: AppTypography.systemTag.copyWith(
                                  color: auraColor,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Project Awakening',
                                style: AppTypography.titleLarge.copyWith(
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'System Chronicle (7-Day Analytics)',
                            onPressed: () => _showChronicleSheet(context),
                            style: IconButton.styleFrom(
                              backgroundColor:
                                  AppColors.surfaceRpg.withValues(alpha: 0.85),
                              side: const BorderSide(
                                color: AppColors.borderSubtle,
                              ),
                            ),
                            icon: Icon(
                              Icons.bar_chart_rounded,
                              size: 20,
                              color: auraColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'System Preferences & Backup',
                            onPressed: () => _showSettingsSheet(context),
                            style: IconButton.styleFrom(
                              backgroundColor:
                                  AppColors.surfaceRpg.withValues(alpha: 0.85),
                              side: const BorderSide(
                                color: AppColors.borderSubtle,
                              ),
                            ),
                            icon: const Icon(
                              Icons.tune_rounded,
                              size: 20,
                              color: AppColors.iceBlue,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Character Level, Emblem, Title & Overall XP
                      CharacterHeaderCard(
                        character: character,
                        rankLabel: progression.characterRankLabel(character),
                        xpToNextLevel:
                            progression.characterXpToNextLevel(character.level),
                        progressRatio:
                            progression.characterProgressRatio(character),
                        xpEarnedToday: controller.xpEarnedToday,
                        completionsToday: controller.totalCompletionsToday,
                        auraColor: auraColor,
                        onEditIdentity: () => _showEditIdentityDialog(context),
                      ),

                      const SizedBox(height: 14),

                      // Attribute Balance Pentagon Radar Chart
                      AttributeRadarCard(
                        attributes: attributes,
                        progression: progression,
                        auraColor: auraColor,
                      ),

                      const SizedBox(height: 22),

                      // Core Attributes section header
                      Row(
                        children: [
                          Container(
                            width: 3,
                            height: 15,
                            decoration: BoxDecoration(
                              color: auraColor,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'CORE ATTRIBUTES',
                            style: AppTypography.systemTag.copyWith(
                              fontSize: 11,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'TAP TO CUSTOMIZE',
                            style: AppTypography.caption.copyWith(
                              fontSize: 10,
                              letterSpacing: 0.9,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Five Core Attribute Cards
                      for (final attr in attributes) ...[
                        AttributeStatusCard(
                          attribute: attr,
                          xpToNextLevel:
                              progression.attributeXpToNextLevel(attr.level),
                          progressRatio:
                              progression.attributeProgressRatio(attr),
                          isHighlighted:
                              controller.highlightedAttributeId == attr.id,
                          onTap: () => _showCustomizeAttributeSheet(context, attr),
                        ),
                        const SizedBox(height: 10),
                      ],

                      const SizedBox(height: 10),

                      // Visual Layered Avatar & Cosmetic Equipment Stage
                      EquipmentSection(
                        slots: controller.equipmentSlots,
                        cosmetics: controller.cosmetics,
                        auraColor: auraColor,
                        characterLevel: character.level,
                        settings: settings,
                        onSlotTapped: (slot) =>
                            _showEquipmentSelector(context, slot),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showEditIdentityDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => const EditCharacterDialog(),
    );
  }

  void _showChronicleSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const SystemChronicleSheet(),
    );
  }

  void _showCustomizeAttributeSheet(
    BuildContext context,
    CharacterAttribute attribute,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CustomizeAttributeSheet(attribute: attribute),
    );
  }

  void _showEquipmentSelector(BuildContext context, EquipmentSlot slot) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
            ),
            child: Builder(
              builder: (innerContext) {
                final controller = AppScope.of(innerContext);
                final liveSlot = controller.equipmentSlots.firstWhere(
                  (s) => s.id == slot.id,
                  orElse: () => slot,
                );
                final slotCosmetics = controller.cosmetics
                    .where((c) => c.slotType == slot.type)
                    .toList();

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                  child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'COSMETIC SLOT · ${slot.label.toUpperCase()}',
                                style: AppTypography.systemTag,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Select ${slot.label} Cosmetic',
                                style: AppTypography.titleLarge,
                              ),
                            ],
                          ),
                        ),
                        if (liveSlot.hasEquippedItem)
                          TextButton(
                            onPressed: () async {
                              await controller.unequipCosmeticSlot(slot.type);
                            },
                            child: const Text('UNEQUIP'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Purely cosmetic presentation — never alters XP or gameplay balance.',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    for (final item in slotCosmetics) ...[
                      Builder(
                        builder: (_) {
                          final equipped =
                              liveSlot.equippedItemName == item.name;
                          final unlocked = item.isUnlocked;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceRpg.withValues(
                                alpha: unlocked ? 0.94 : 0.55,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: equipped
                                    ? item.accentColor.withValues(alpha: 0.8)
                                    : AppColors.borderSubtle,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: (unlocked
                                            ? item.accentColor
                                            : AppColors.textMuted)
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    unlocked
                                        ? AttributeIcons.resolve(item.iconKey)
                                        : Icons.lock_outline_rounded,
                                    size: 20,
                                    color: unlocked
                                        ? item.accentColor
                                        : AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: AppTypography.titleSmall.copyWith(
                                          color: unlocked
                                              ? AppColors.textPrimary
                                              : AppColors.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        unlocked
                                            ? item.description
                                            : 'Unlock: ${item.unlockRequirement}',
                                        style: AppTypography.caption.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (unlocked)
                                  equipped
                                      ? Text(
                                          'ACTIVE',
                                          style: AppTypography.caption.copyWith(
                                            color: item.accentColor,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        )
                                      : TextButton(
                                          onPressed: () async {
                                            await controller
                                                .equipCosmetic(item.id);
                                          },
                                          child: const Text('EQUIP'),
                                        ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              );
              },
            ),
          ),
        );
      },
    );
  }

  void _showSettingsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
            ),
            child: Builder(
              builder: (innerContext) {
                final controller = AppScope.of(innerContext);
                final settings = controller.settings;
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                  child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SYSTEM PREFERENCES',
                      style: AppTypography.systemTag,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Presentation & Feedback',
                      style: AppTypography.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Visual Effects & Particles'),
                      subtitle: const Text(
                        'Ambient energy motes and animated System rings.',
                        style: AppTypography.bodySmall,
                      ),
                      value: settings.visualEffectsEnabled,
                      activeThumbColor: AppColors.cyan,
                      onChanged: (v) {
                        controller.updateSettings(
                          settings.copyWith(visualEffectsEnabled: v),
                        );
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('System Sound Effects'),
                      subtitle: const Text(
                        'Audio cues on objective completion and level-ups.',
                        style: AppTypography.bodySmall,
                      ),
                      value: settings.soundEffectsEnabled,
                      activeThumbColor: AppColors.cyan,
                      onChanged: (v) {
                        controller.updateSettings(
                          settings.copyWith(soundEffectsEnabled: v),
                        );
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Reduced Motion'),
                      subtitle: const Text(
                        'Shorter transitions and static atmospheric backgrounds.',
                        style: AppTypography.bodySmall,
                      ),
                      value: settings.reducedMotion,
                      activeThumbColor: AppColors.cyan,
                      onChanged: (v) {
                        controller.updateSettings(
                          settings.copyWith(reducedMotion: v),
                        );
                      },
                    ),
                    const Divider(height: 24),
                    const Text(
                      'LOCAL SYSTEM REMINDERS',
                      style: AppTypography.systemTag,
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Daily Directive Reminder'),
                      subtitle: Text(
                        settings.dailyReminderEnabled
                            ? 'Scheduled daily at ${settings.formattedDailyReminderTime}'
                            : 'Receive a daily System alert to check your directives.',
                        style: AppTypography.bodySmall,
                      ),
                      value: settings.dailyReminderEnabled,
                      activeThumbColor: AppColors.cyan,
                      onChanged: (v) {
                        controller.updateSettings(
                          settings.copyWith(dailyReminderEnabled: v),
                        );
                      },
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: innerContext,
                                initialTime: TimeOfDay(
                                  hour: settings.dailyReminderHour,
                                  minute: settings.dailyReminderMinute,
                                ),
                              );
                              if (picked != null) {
                                await controller.updateSettings(
                                  settings.copyWith(
                                    dailyReminderEnabled: true,
                                    dailyReminderHour: picked.hour,
                                    dailyReminderMinute: picked.minute,
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.schedule_rounded, size: 16),
                            label: Text(settings.formattedDailyReminderTime),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await controller.sendTestSystemNotification();
                            },
                            icon: const Icon(
                              Icons.notifications_active_outlined,
                              size: 16,
                            ),
                            label: const Text('TEST ALERT'),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    const Text(
                      'OFFLINE DATA BACKUP',
                      style: AppTypography.systemTag,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Export your full character progression as JSON or restore from a previous backup.',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final json = controller.exportBackupJson();
                              await Clipboard.setData(ClipboardData(text: json));
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Backup JSON copied to clipboard.',
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('COPY BACKUP'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              _showRestoreBackupDialog(context);
                            },
                            icon: const Icon(Icons.restore_rounded, size: 16),
                            label: const Text('RESTORE'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const AwakeningOnboardingScreen(
                                isReplay: true,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                        label: const Text('REPLAY AWAKENING INTRO'),
                      ),
                    ),
                  ],
                ),
              );
              },
            ),
          ),
        );
      },
    );
  }

  void _showRestoreBackupDialog(BuildContext context) {
    final textController = TextEditingController();
    String? errorText;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('SYSTEM · RESTORE', style: AppTypography.systemTag),
                  const SizedBox(height: 6),
                  Text('Restore Backup JSON', style: AppTypography.titleLarge),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paste a previously exported Project Awakening JSON backup below. Current local state will be replaced upon validation.',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: textController,
                      maxLines: 5,
                      style: const TextStyle(fontSize: 12),
                      decoration: InputDecoration(
                        hintText: '{"schemaVersion": 3, ...}',
                        errorText: errorText,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('CANCEL'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final controller = AppScope.read(context);
                    final error =
                        await controller.importBackupJson(textController.text);
                    if (error != null) {
                      setDialogState(() => errorText = error);
                    } else if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: const Text('RESTORE DATA'),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(textController.dispose);
  }
}
