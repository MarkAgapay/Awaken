import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/ambient_particles.dart';
import '../../../data/models/equipment_slot.dart';
import '../../../state/app_scope.dart';
import 'widgets/attribute_status_card.dart';
import 'widgets/character_header_card.dart';
import 'widgets/edit_character_dialog.dart';
import 'widgets/equipment_section.dart';

/// Primary RPG Status Window screen displaying character level, XP,
/// five core attributes, active title, and cosmetic equipment foundation.
class CharacterScreen extends StatelessWidget {
  const CharacterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final character = controller.character;
    final attributes = controller.attributes;
    final progression = controller.progression;
    final settings = controller.settings;

    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.rpgBackdropGradient,
      ),
      child: Stack(
        children: [
          // Restrained atmospheric particles
          Positioned.fill(
            child: AmbientParticles(
              enabled: settings.visualEffectsEnabled && !settings.reducedMotion,
              particleCount: 16,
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
                              const Text(
                                '[ STATUS WINDOW ]',
                                style: AppTypography.systemTag,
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
                            tooltip: 'System Preferences',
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
                        onEditIdentity: () => _showEditIdentityDialog(context),
                      ),

                      const SizedBox(height: 22),

                      // Core Attributes section header
                      Row(
                        children: [
                          Container(
                            width: 3,
                            height: 15,
                            decoration: BoxDecoration(
                              color: AppColors.cyan,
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
                            '5 ACTIVE',
                            style: AppTypography.caption.copyWith(
                              letterSpacing: 1.1,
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
                        ),
                        const SizedBox(height: 10),
                      ],

                      const SizedBox(height: 10),

                      // Cosmetic Equipment & Appearance Foundation
                      EquipmentSection(
                        slots: controller.equipmentSlots,
                        onSlotTapped: (slot) => _showEquipmentInfo(context, slot),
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

  void _showEquipmentInfo(BuildContext context, EquipmentSlot slot) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'COSMETIC SLOT · ${slot.label.toUpperCase()}',
                  style: AppTypography.systemTag,
                ),
                const SizedBox(height: 8),
                Text(
                  slot.hasEquippedItem
                      ? slot.equippedItemName!
                      : 'No Cosmetic Equipped',
                  style: AppTypography.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  '${slot.unlockHint}. Cosmetic equipment alters visual presentation only and never grants gameplay advantages.',
                  style: AppTypography.bodyMedium,
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('CLOSE'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSettingsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Builder(
            builder: (innerContext) {
              final controller = AppScope.of(innerContext);
              final settings = controller.settings;
              return Padding(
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
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
