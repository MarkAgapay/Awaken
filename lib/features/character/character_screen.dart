import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/attribute_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glow_progress_bar.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../../data/models/activity.dart';
import '../../../data/models/character_attribute.dart';
import '../../../state/app_scope.dart';
import '../onboarding/awakening_onboarding_screen.dart';
import '../tasks/widgets/activity_form_sheet.dart';
import '../tasks/widgets/focus_chamber_sheet.dart';
import 'widgets/anatomical_avatar_stage.dart';
import 'widgets/attribute_footer_dock.dart';
import 'widgets/attribute_task_overlay.dart';
import 'widgets/customize_attribute_sheet.dart';
import 'widgets/edit_character_dialog.dart';
import 'widgets/environment_backdrop.dart';
import 'widgets/log_slip_sheet.dart';
import 'widgets/progression_hub_sheet.dart';
import 'widgets/radar_chronicle_modal.dart';

/// Portrait-only "Anatomical Character Status" primary screen.
///
/// Unifies Character Evolution, editable 5-attribute inspection, two-stage
/// floating pill / translucent task drawer, and completion shockwave feedback
/// into a single focused screen.
class CharacterScreen extends StatefulWidget {
  const CharacterScreen({super.key});

  @override
  State<CharacterScreen> createState() => _CharacterScreenState();
}

class _CharacterScreenState extends State<CharacterScreen> {
  String? _selectedAttributeId;
  bool _isDrawerExpanded = false;
  bool _isPenaltyMode = false;
  bool _isShockwaveFading = false;
  int _shockwaveTrigger = 0;
  Color? _shockwaveColor;
  int? _shockwaveSlot;
  int _penaltyTrigger = 0;
  int? _penaltySlot;
  Timer? _shockwaveTimer;

  @override
  void dispose() {
    _shockwaveTimer?.cancel();
    super.dispose();
  }

  void _handleSelectAttribute(CharacterAttribute attr) {
    setState(() {
      if (_selectedAttributeId == attr.id) {
        // Tapping active attribute again deselects it and hides pill/drawer
        _selectedAttributeId = null;
        _isDrawerExpanded = false;
        _isPenaltyMode = false;
      } else {
        _selectedAttributeId = attr.id;
        if (!_isDrawerExpanded) {
          _isDrawerExpanded = false;
          _isPenaltyMode = false;
        }
      }
    });
  }

  void _deselectAttribute() {
    if (_selectedAttributeId == null && !_isDrawerExpanded) return;
    setState(() {
      _selectedAttributeId = null;
      _isDrawerExpanded = false;
      _isPenaltyMode = false;
    });
  }

  void _handlePenaltyModeChanged(bool enablePenaltyMode) {
    setState(() {
      _isPenaltyMode = enablePenaltyMode;
      if (enablePenaltyMode) {
        // Switching to − (penalty mode) transitions directly into Phase 2 Task Selection
        _isDrawerExpanded = true;
      }
    });
  }

  void _triggerCompletionShockwave(CharacterAttribute attr) {
    final controller = AppScope.read(context);
    final holdDuration = controller.settings.reducedMotion
        ? const Duration(milliseconds: 700)
        : const Duration(milliseconds: 1500);

    _shockwaveTimer?.cancel();
    setState(() {
      _shockwaveTrigger += 1;
      _shockwaveColor = attr.color;
      _shockwaveSlot = anatomicalSlotForAttribute(attr);
      if (_isDrawerExpanded) {
        _isShockwaveFading = true;
      }
    });

    _shockwaveTimer = Timer(holdDuration, () {
      if (!mounted) return;
      setState(() => _isShockwaveFading = false);
    });
  }

  void _triggerPenaltyFlicker(CharacterAttribute attr) {
    final controller = AppScope.read(context);
    final holdDuration = controller.settings.reducedMotion
        ? const Duration(milliseconds: 450)
        : const Duration(milliseconds: 900);

    _shockwaveTimer?.cancel();
    setState(() {
      _penaltyTrigger += 1;
      _penaltySlot = anatomicalSlotForAttribute(attr);
      if (_isDrawerExpanded) {
        _isShockwaveFading = true;
      }
    });

    _shockwaveTimer = Timer(holdDuration, () {
      if (!mounted) return;
      setState(() => _isShockwaveFading = false);
    });
  }

  Future<void> _handleCompleteActivity(
    Activity activity,
    CharacterAttribute attr,
  ) async {
    final controller = AppScope.read(context);
    _triggerCompletionShockwave(attr);
    await controller.completeActivity(activity.id);
  }

  Future<void> _handleLogPenalty(
    BuildContext context,
    Activity? activity,
    CharacterAttribute attr,
  ) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => LogSlipSheet(
        attribute: attr,
        activity: activity,
      ),
    );
    if (confirmed == true && mounted) {
      _triggerPenaltyFlicker(attr);
    }
  }

  Future<void> _showLogQuantitySheet(
    BuildContext context,
    Activity activity,
    CharacterAttribute attr,
  ) async {
    final controller = AppScope.read(context);
    final textController = TextEditingController(text: '1');
    final unit = activity.trackingRule.unitLabel?.trim().isNotEmpty == true
        ? activity.trackingRule.unitLabel!.trim()
        : 'units';
    final target = activity.trackingRule.targetCount ?? 1;
    final currentToday = controller.quantityTodayForActivity(activity.id);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LOG QUANTITY · ${attr.name.toUpperCase()}',
                    style: AppTypography.systemTag.copyWith(color: attr.color),
                  ),
                  const SizedBox(height: 6),
                  Text(activity.title, style: AppTypography.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    'Today: $currentToday / $target $unit (+${activity.xpReward} XP per completed set)',
                    style: AppTypography.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: {1, 5, 10, target}.map((preset) {
                      return ActionChip(
                        label: Text('+$preset $unit'),
                        onPressed: () {
                          textController.text = '$preset';
                        },
                        backgroundColor: AppColors.surfaceInput,
                        side: BorderSide(
                          color: attr.color.withValues(alpha: 0.5),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: textController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Amount ($unit)',
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        final qty = int.tryParse(textController.text.trim()) ?? 1;
                        Navigator.of(sheetContext).pop();
                        _triggerCompletionShockwave(attr);
                        await controller.completeActivity(
                          activity.id,
                          quantity: qty < 1 ? 1 : qty,
                        );
                      },
                      child: const Text('LOG PROGRESS'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ).whenComplete(textController.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final character = controller.character;
    final attributes = controller.attributes;
    final progression = controller.progression;
    final settings = controller.settings;
    final activeAura = controller.activeAura;
    final activeEnvironment = controller.activeEnvironment;
    final activeTrial = controller.activeTrial;
    final auraColor = activeAura.accentColor;
    final claimableDaily = controller.claimableDailyDirectiveCount;

    final selectedAttribute = _selectedAttributeId == null
        ? null
        : attributes
            .where((a) => a.id == _selectedAttributeId)
            .firstOrNull;

    final rankLabel = progression.characterRankLabel(character);
    final charProgress = progression.characterProgressRatio(character);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Full-bleed Sanctuary Environment Backdrop + Scene-Matched Particles
        Positioned.fill(
          child: EnvironmentBackdrop(
            key: const ValueKey('character_environment_backdrop'),
            environment: activeEnvironment,
            accentColor: selectedAttribute?.color ?? auraColor,
            isAttributeSelected: selectedAttribute != null,
            particlesEnabled:
                settings.visualEffectsEnabled && !settings.reducedMotion,
            reducedMotion: settings.reducedMotion,
          ),
        ),

        Column(
          children: [
            // Main Portrait Viewport (Top HUD + Centered Silhouette + Stage 1/2 Overlay)
            Expanded(
              child: Stack(
                children: [
                  // Center Stage: Full-height anatomical silhouette
                // - Empty background tap deselects attribute
                // - Character tap opens Radar & Chronicle (or collapses expanded drawer first)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _deselectAttribute,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 78, bottom: 26),
                      child: AnatomicalAvatarStage(
                        activeAura: activeAura,
                        characterLevel: character.level,
                        attributes: attributes,
                        settings: settings,
                        selectedAttribute: selectedAttribute,
                        shockwaveTrigger: _shockwaveTrigger,
                        shockwaveColor: _shockwaveColor,
                        shockwaveSlot: _shockwaveSlot,
                        penaltyTrigger: _penaltyTrigger,
                        penaltySlot: _penaltySlot,
                        isAuraFractured: controller.isAuraFractured,
                        onCharacterTap: () {
                          if (_isDrawerExpanded) {
                            setState(() => _isDrawerExpanded = false);
                          } else {
                            _showRadarChronicleModal(context);
                          }
                        },
                      ),
                    ),
                  ),
                ),

                // Top-Left & Top-Right Portrait HUD (+ compact Active Challenge card
                // anchored cleanly below the top-right buttons, flush with Profile height)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 12, 0),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // TOP-LEFT HUD: Player Name, Level badge, Rank & Active Title
                            Expanded(
                              child: GestureDetector(
                                key: const ValueKey('top_left_identity_hud'),
                              onTap: () => _showEditIdentityDialog(context),
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(11, 8, 11, 9),
                                decoration: BoxDecoration(
                                  color: AppColors.abyss.withValues(alpha: 0.62),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: auraColor.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Top Row: Profile Picture (left) + Name/Level/Rank/Title (right)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        ProfileAvatar(
                                          key: const ValueKey(
                                            'home_profile_avatar',
                                          ),
                                          name: character.name,
                                          imageBase64:
                                              character.profileImageBase64,
                                          accentColor:
                                              controller.isAuraFractured
                                                  ? AppColors.penalty
                                                  : auraColor,
                                          size: 42,
                                        ),
                                        const SizedBox(width: 9),
                                        Expanded(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      character.name,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: AppTypography
                                                          .titleMedium
                                                          .copyWith(
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 6,
                                                      vertical: 1.5,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          auraColor.withValues(
                                                        alpha: 0.18,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        6,
                                                      ),
                                                      border: Border.all(
                                                        color: auraColor
                                                            .withValues(
                                                          alpha: 0.72,
                                                        ),
                                                      ),
                                                    ),
                                                    child: Text(
                                                      'LV. ${character.level}',
                                                      style: AppTypography
                                                          .statValue
                                                          .copyWith(
                                                        fontSize: 10,
                                                        color: auraColor,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 2.5),
                                              Text(
                                                rankLabel,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.systemTag
                                                    .copyWith(
                                                  fontSize: 9.2,
                                                  letterSpacing: 1.1,
                                                  color: auraColor,
                                                ),
                                              ),
                                              const SizedBox(height: 1.5),
                                              Text(
                                                character.activeTitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.caption
                                                    .copyWith(
                                                  fontSize: 10.8,
                                                  color:
                                                      AppColors.textSecondary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 7),
                                    // Full-width Progress / EXP Bar anchored cleanly below avatar & identity
                                    GlowProgressBar(
                                      progress: charProgress,
                                      color: controller.isAuraFractured
                                          ? AppColors.penalty
                                          : auraColor,
                                      height: 3.5,
                                      showGlow: false,
                                    ),
                                    if (controller.isAuraFractured) ...[
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.penalty
                                              .withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: AppColors.penalty
                                                .withValues(alpha: 0.65),
                                          ),
                                        ),
                                        child: Text(
                                          'FRACTURED AURA · 1.5× PENALTY',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.caption.copyWith(
                                            fontSize: 9,
                                            color: AppColors.penalty,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          // TOP-RIGHT HUD: Minimal Icon Buttons + optional compact Challenge notifier
                          // Sized to match the two buttons' width and never exceed Profile card height.
                          SizedBox(
                            width: 92,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    _HudIconButton(
                                      key: const ValueKey(
                                        'hud_achievements_button',
                                      ),
                                      tooltip:
                                          'Titles, Auras, Challenges & Daily',
                                      icon: Icons.emoji_events_outlined,
                                      accentColor: AppColors.warning,
                                      showNotificationDot: claimableDaily > 0,
                                      onPressed: () =>
                                          _showProgressionHub(context),
                                    ),
                                    _HudIconButton(
                                      key: const ValueKey('hud_settings_button'),
                                      tooltip: 'Settings & Backup',
                                      icon: Icons.settings_outlined,
                                      accentColor: AppColors.iceBlue,
                                      onPressed: () =>
                                          _showSettingsSheet(context),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Expanded(
                                  child: activeTrial != null
                                      ? Builder(
                                          builder: (context) {
                                            final trialAttr = controller
                                                .attributeById(
                                              activeTrial.attributeId,
                                            );
                                            final trialProgress = controller
                                                .trialProgressFor(activeTrial);
                                            final trialRatio = controller
                                                .trialProgressRatio(
                                              activeTrial,
                                            );
                                            final remaining = activeTrial
                                                .remainingLabel(DateTime.now());
                                            final isUrgent = activeTrial
                                                        .expiresAt !=
                                                    null &&
                                                activeTrial.expiresAt!
                                                        .difference(
                                                          DateTime.now(),
                                                        ) <=
                                                    const Duration(hours: 24);
                                            final pillColor = isUrgent
                                                ? AppColors.penalty
                                                : trialAttr.color;

                                            return GestureDetector(
                                              key: const ValueKey(
                                                'active_trial_hud_pill',
                                              ),
                                              onTap: () => _showProgressionHub(
                                                context,
                                                initialTab: 2,
                                              ),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 3.5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.abyss
                                                      .withValues(alpha: 0.72),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: pillColor
                                                        .withValues(
                                                      alpha: 0.58,
                                                    ),
                                                  ),
                                                ),
                                                child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Flexible(
                                                      child: FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Icon(
                                                              AttributeIcons
                                                                  .resolve(
                                                                trialAttr
                                                                    .iconKey,
                                                              ),
                                                              size: 11,
                                                              color: pillColor,
                                                            ),
                                                            const SizedBox(
                                                              width: 3,
                                                            ),
                                                            Text(
                                                              '${trialAttr.shortCode} $trialProgress/${activeTrial.targetValue}',
                                                              style: AppTypography
                                                                  .caption
                                                                  .copyWith(
                                                                fontSize: 9.2,
                                                                height: 1.1,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w800,
                                                                color: AppColors
                                                                    .textPrimary,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 1.5),
                                                    Flexible(
                                                      child: FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        child: Text(
                                                          remaining
                                                              .toUpperCase(),
                                                          style: AppTypography
                                                              .caption
                                                              .copyWith(
                                                            fontSize: 8.2,
                                                            height: 1.1,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: isUrgent
                                                                ? AppColors
                                                                    .penalty
                                                                : AppColors
                                                                    .warning,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2.5),
                                                    GlowProgressBar(
                                                      progress: trialRatio,
                                                      color: pillColor,
                                                      height: 2.2,
                                                      showGlow: false,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        )
                                      : GestureDetector(
                                          key: const ValueKey(
                                            'idle_challenge_hud_pill',
                                          ),
                                          onTap: () => _showProgressionHub(
                                            context,
                                            initialTab: 2,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 3.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.abyss
                                                  .withValues(alpha: 0.68),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: auraColor.withValues(
                                                  alpha: 0.42,
                                                ),
                                              ),
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Flexible(
                                                  child: FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .local_fire_department_rounded,
                                                          size: 10.5,
                                                          color: auraColor,
                                                        ),
                                                        const SizedBox(width: 2.5),
                                                        Text(
                                                          'CHALLENGE',
                                                          style: AppTypography
                                                              .caption
                                                              .copyWith(
                                                            fontSize: 8.6,
                                                            height: 1.1,
                                                            letterSpacing: 0.4,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: AppColors
                                                                .textPrimary,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 1.5),
                                                Flexible(
                                                  child: FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Text(
                                                      'OPEN',
                                                      style: AppTypography
                                                          .caption
                                                          .copyWith(
                                                        fontSize: 8.4,
                                                        height: 1.1,
                                                        letterSpacing: 0.9,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: auraColor,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      ),
                    ),
                  ),
                ),

                // Stage 1 Floating HUD Pill / Stage 2 Translucent Task Drawer
                if (selectedAttribute != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: AttributeTaskOverlay(
                      attribute: selectedAttribute,
                      isExpanded: _isDrawerExpanded,
                      isPenaltyMode: _isPenaltyMode,
                      isShockwaveFading: _isShockwaveFading,
                      onModeChanged: _handlePenaltyModeChanged,
                      onExpandDrawer: () =>
                          setState(() => _isDrawerExpanded = true),
                      onCollapseDrawer: () => setState(() {
                        _isDrawerExpanded = false;
                        _isPenaltyMode = false;
                      }),
                      onQuickCreateTask: () => _showActivityForm(
                        context,
                        initialAttributeId: selectedAttribute.id,
                      ),
                      onQuickLogSlip: () => _handleLogPenalty(
                        context,
                        null,
                        selectedAttribute,
                      ),
                      onCustomizeAttribute: () => _showCustomizeAttributeSheet(
                        context,
                        selectedAttribute,
                      ),
                      onCompleteActivity: (activity) =>
                          _handleCompleteActivity(activity, selectedAttribute),
                      onLogPenalty: (activity) => _handleLogPenalty(
                        context,
                        activity,
                        selectedAttribute,
                      ),
                      onLogQuantity: (activity) => _showLogQuantitySheet(
                        context,
                        activity,
                        selectedAttribute,
                      ),
                      onEditActivity: (activity) => _showActivityForm(
                        context,
                        existingActivity: activity,
                      ),
                      onDeleteActivity: (activity) =>
                          _confirmDeleteActivity(context, activity),
                      onStartFocus: (activity) => _showFocusChamber(
                        context,
                        activity,
                        selectedAttribute,
                      ),
                      onReopenTask: (activity) =>
                          controller.reopenCompletedTask(activity.id),
                    ),
                  ),
              ],
            ),
          ),

          // Fixed 5-Slot Editable Attribute Footer Dock
          AttributeFooterDock(
            attributes: attributes,
            selectedAttributeId: _selectedAttributeId,
            onSelectAttribute: _handleSelectAttribute,
            onCustomizeAttribute: (attr) =>
                _showCustomizeAttributeSheet(context, attr),
          ),
        ],
      ),
      ],
    );
  }

  void _showEditIdentityDialog(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const EditCharacterDialog(),
    );
  }

  void _showRadarChronicleModal(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.62),
      builder: (_) => const RadarChronicleModal(),
    );
  }

  void _showProgressionHub(
    BuildContext context, {
    int initialTab = 0,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ProgressionHubSheet(
        initialTab: initialTab,
      ),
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

  void _showActivityForm(
    BuildContext context, {
    Activity? existingActivity,
    String? initialAttributeId,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ActivityFormSheet(
        existingActivity: existingActivity,
        initialAttributeId: initialAttributeId,
      ),
    );
  }

  void _showFocusChamber(
    BuildContext context,
    Activity activity,
    CharacterAttribute attr,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FocusChamberSheet(
        activity: activity,
        attribute: attr,
      ),
    );
  }

  Future<void> _confirmDeleteActivity(
    BuildContext context,
    Activity activity,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Remove Objective?'),
          content: Text(
            'Remove "${activity.title}"? All previously earned XP and levels are permanently retained.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger.withValues(alpha: 0.2),
                side: const BorderSide(color: AppColors.danger),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(
                'REMOVE',
                style: TextStyle(color: AppColors.danger),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await AppScope.read(context).deleteActivity(activity.id);
    }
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
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: AppColors.borderSubtle,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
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
                          'Ambient energy motes and animated Aura rings.',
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
                          'Shorter shockwave transitions and static backgrounds.',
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
                              icon:
                                  const Icon(Icons.schedule_rounded, size: 16),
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
                        'Save your full progression as a .json file or import a saved backup anytime — no clipboard limits.',
                        style: AppTypography.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const ValueKey('settings_export_backup_file'),
                              onPressed: () => _handleExportBackupFile(
                                context,
                                sheetContext,
                              ),
                              icon: const Icon(
                                Icons.download_rounded,
                                size: 16,
                              ),
                              label: const Text('EXPORT FILE'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              key: const ValueKey('settings_import_backup_file'),
                              onPressed: () => _handleImportBackupFile(
                                context,
                                sheetContext,
                              ),
                              icon: const Icon(
                                Icons.upload_file_rounded,
                                size: 16,
                              ),
                              label: const Text('IMPORT FILE'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            _showRestoreBackupDialog(context);
                          },
                          child: Text(
                            'Paste JSON manually',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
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
                          icon: const Icon(
                            Icons.auto_awesome_rounded,
                            size: 16,
                          ),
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

  Future<void> _handleExportBackupFile(
    BuildContext rootContext,
    BuildContext sheetContext,
  ) async {
    final controller = AppScope.read(rootContext);
    final fileName = controller.suggestedBackupFileName();
    final bytes = Uint8List.fromList(utf8.encode(controller.exportBackupJson()));

    try {
      final savedUri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: 'application/json',
        dialogTitle: 'Save Awaken Backup',
      );
      if (savedUri == null) return; // User canceled

      if (sheetContext.mounted) {
        Navigator.of(sheetContext).pop();
      }
      if (rootContext.mounted) {
        ScaffoldMessenger.of(rootContext).showSnackBar(
          SnackBar(
            content: Text('Backup saved: $fileName'),
          ),
        );
      }
    } catch (_) {
      if (rootContext.mounted) {
        ScaffoldMessenger.of(rootContext).showSnackBar(
          const SnackBar(
            content: Text('Could not save backup file on this device.'),
          ),
        );
      }
    }
  }

  Future<void> _handleImportBackupFile(
    BuildContext rootContext,
    BuildContext sheetContext,
  ) async {
    final controller = AppScope.read(rootContext);

    try {
      // Use FileType.any so Android OEM file managers never gray out .json files;
      // importBackupJson validates the exact JSON backup schema safely.
      final picked = await FilePicker.pickFile(
        type: FileType.any,
        dialogTitle: 'Select Awaken Backup (.json)',
      );
      if (picked == null) return; // User canceled

      final bytes = await picked.readAsBytes();
      final rawJson = utf8.decode(bytes);
      final error = await controller.importBackupJson(rawJson);

      if (error != null) {
        if (rootContext.mounted) {
          ScaffoldMessenger.of(rootContext).showSnackBar(
            SnackBar(content: Text(error)),
          );
        }
        return;
      }

      if (sheetContext.mounted) {
        Navigator.of(sheetContext).pop();
      }
    } catch (_) {
      if (rootContext.mounted) {
        ScaffoldMessenger.of(rootContext).showSnackBar(
          const SnackBar(
            content: Text('Could not read the selected backup file.'),
          ),
        );
      }
    }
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
                      'Paste a previously exported Awaken JSON backup below. Current local state will be replaced upon validation.',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: textController,
                      maxLines: 5,
                      style: const TextStyle(fontSize: 12),
                      decoration: InputDecoration(
                        hintText: '{"schemaVersion": 8, ...}',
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

class _HudIconButton extends StatelessWidget {
  const _HudIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.accentColor,
    required this.onPressed,
    this.showNotificationDot = false,
  });

  final String tooltip;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onPressed;
  final bool showNotificationDot;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          padding: const EdgeInsets.all(8),
          constraints: const BoxConstraints.tightFor(width: 42, height: 38),
          style: IconButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: AppColors.abyss.withValues(alpha: 0.72),
            side: BorderSide(
              color: accentColor.withValues(alpha: 0.42),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: Icon(icon, size: 19, color: accentColor),
        ),
        if (showNotificationDot)
          Positioned(
            top: 4,
            right: 4,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.warning,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.warning.withValues(alpha: 0.8),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
