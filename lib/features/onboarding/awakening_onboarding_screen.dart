import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/ambient_particles.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/system_frame.dart';
import '../../data/models/activity.dart';
import '../../state/app_scope.dart';

class _StarterHabitOption {
  const _StarterHabitOption({
    required this.id,
    required this.title,
    required this.description,
    required this.attributeKey,
    required this.xpReward,
    required this.trackingRule,
    required this.icon,
    required this.color,
  });

  final String id;
  final String title;
  final String description;
  final String attributeKey;
  final int xpReward;
  final TrackingRule trackingRule;
  final IconData icon;
  final Color color;
}

/// First-launch (and replayable) 3-step System Awakening onboarding experience.
class AwakeningOnboardingScreen extends StatefulWidget {
  const AwakeningOnboardingScreen({
    super.key,
    this.isReplay = false,
  });

  final bool isReplay;

  @override
  State<AwakeningOnboardingScreen> createState() =>
      _AwakeningOnboardingScreenState();
}

class _AwakeningOnboardingScreenState extends State<AwakeningOnboardingScreen> {
  static const List<_StarterHabitOption> _starterOptions = [
    _StarterHabitOption(
      id: 'starter_workout',
      title: 'Physical Training',
      description: 'Exercise, conditioning, or movement session.',
      attributeKey: 'strength',
      xpReward: 30,
      trackingRule: TrackingRule(mode: TrackingMode.dailyOnce),
      icon: Icons.fitness_center_rounded,
      color: Color(AppColors.strengthHex),
    ),
    _StarterHabitOption(
      id: 'starter_read',
      title: 'Focused Reading',
      description: 'Read 15 pages to sharpen intellect.',
      attributeKey: 'intelligence',
      xpReward: 25,
      trackingRule: TrackingRule(
        mode: TrackingMode.quantityBased,
        targetCount: 15,
        unitLabel: 'pages',
      ),
      icon: Icons.menu_book_rounded,
      color: Color(AppColors.intelligenceHex),
    ),
    _StarterHabitOption(
      id: 'starter_routine',
      title: 'Morning Discipline Routine',
      description: 'Start the day with structure and focus.',
      attributeKey: 'discipline',
      xpReward: 20,
      trackingRule: TrackingRule(mode: TrackingMode.dailyOnce),
      icon: Icons.shield_rounded,
      color: Color(AppColors.disciplineHex),
    ),
    _StarterHabitOption(
      id: 'starter_reflect',
      title: 'Evening Reflection',
      description: 'Clear your mind and review today\'s wins.',
      attributeKey: 'soul',
      xpReward: 20,
      trackingRule: TrackingRule(mode: TrackingMode.dailyOnce),
      icon: Icons.auto_awesome_rounded,
      color: Color(AppColors.soulHex),
    ),
  ];

  final ImagePicker _picker = ImagePicker();
  int _step = 0;
  late TextEditingController _nameController;
  String? _profileImageBase64;
  final Set<String> _selectedStarterIds = {};
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final controller = AppScope.read(context);
      _nameController = TextEditingController(
        text: controller.character.name == 'Awakened'
            ? ''
            : controller.character.name,
      );
      _profileImageBase64 = controller.character.profileImageBase64;
      _initialized = true;
    }
  }

  Future<void> _pickOnboardingPhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 82,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted || bytes.isEmpty) return;
      setState(() => _profileImageBase64 = base64Encode(bytes));
    } catch (_) {
      // Gracefully ignore if gallery is unavailable.
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final controller = AppScope.read(context);
    final chosenStarters = _starterOptions
        .where((opt) => _selectedStarterIds.contains(opt.id))
        .map(
          (opt) => (
            title: opt.title,
            description: opt.description,
            attributeKey: opt.attributeKey,
            xpReward: opt.xpReward,
            trackingRule: opt.trackingRule,
          ),
        )
        .toList();

    await controller.completeOnboarding(
      characterName: _nameController.text.trim().isEmpty
          ? controller.character.name
          : _nameController.text.trim(),
      profileImageBase64: _profileImageBase64,
      starterHabits: chosenStarters,
    );

    if (widget.isReplay && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final settings = controller.settings;

    return Scaffold(
      backgroundColor: AppColors.abyss,
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.rpgBackdropGradient,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: AmbientParticles(
                enabled:
                    settings.visualEffectsEnabled && !settings.reducedMotion,
                particleCount: 22,
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                child: Column(
                  children: [
                    // Step indicator bar
                    Row(
                      children: [
                        if (widget.isReplay)
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(3, (i) {
                              final active = i <= _step;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                width: i == _step ? 34 : 18,
                                height: 4,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  color: active
                                      ? AppColors.cyan
                                      : AppColors.borderSubtle,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              );
                            }),
                          ),
                        ),
                        if (widget.isReplay) const SizedBox(width: 40),
                      ],
                    ),

                    const Spacer(),

                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: switch (_step) {
                        0 => _buildWelcomeStep(),
                        1 => _buildIdentityStep(),
                        _ => _buildStartersStep(),
                      },
                    ),

                    const Spacer(),

                    // Bottom action buttons
                    Row(
                      children: [
                        if (_step > 0) ...[
                          OutlinedButton(
                            onPressed: () => setState(() => _step -= 1),
                            child: const Text('BACK'),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              if (_step < 2) {
                                setState(() => _step += 1);
                              } else {
                                _finish();
                              }
                            },
                            child: Text(
                              switch (_step) {
                                0 => 'ACCEPT AWAKENING',
                                1 => 'CONTINUE',
                                _ => _selectedStarterIds.isEmpty
                                    ? 'ENTER SYSTEM'
                                    : 'ENTER WITH ${_selectedStarterIds.length} HABIT${_selectedStarterIds.length > 1 ? 'S' : ''}',
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeStep() {
    return SystemFrame(
      key: const ValueKey('step_welcome'),
      accentColor: AppColors.cyan,
      glowIntensity: 0.45,
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.cyan.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.cyan.withValues(alpha: 0.55)),
            ),
            child: const Text(
              'SYSTEM NOTIFICATION',
              style: AppTypography.systemTag,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'AWAKENING PROTOCOL',
            textAlign: TextAlign.center,
            style: AppTypography.displayLarge.copyWith(
              fontSize: 24,
              letterSpacing: 2.2,
              shadows: [
                Shadow(
                  color: AppColors.cyan.withValues(alpha: 0.55),
                  blurRadius: 16,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'You have qualified to become a Player.\n\nEvery real-life habit, task, and milestone you conquer will forge your five Core Attributes and elevate your Character Level.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.abyss.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Text(
              'LAW OF PROGRESSION: Earned XP and Levels are permanent and never decrease.',
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                color: AppColors.iceBlue,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdentityStep() {
    return SystemFrame(
      key: const ValueKey('step_identity'),
      accentColor: AppColors.electricBlue,
      glowIntensity: 0.3,
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('STEP 2 · DESIGNATION', style: AppTypography.systemTag),
          const SizedBox(height: 6),
          Text('Register Your Identity', style: AppTypography.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Choose the name and optional profile photo displayed on your Status Window.',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              GestureDetector(
                onTap: _pickOnboardingPhoto,
                child: ProfileAvatar(
                  name: _nameController.text.trim().isEmpty
                      ? 'Awakened'
                      : _nameController.text,
                  imageBase64: _profileImageBase64,
                  accentColor: AppColors.cyan,
                  size: 56,
                  showEditOverlay: true,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PROFILE PICTURE (OPTIONAL)',
                      style: AppTypography.caption.copyWith(
                        letterSpacing: 1.1,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: _pickOnboardingPhoto,
                          icon: const Icon(Icons.photo_library_outlined, size: 15),
                          label: Text(
                            _profileImageBase64 != null
                                ? 'Change Photo'
                                : 'Upload Photo',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        if (_profileImageBase64 != null)
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () =>
                                setState(() => _profileImageBase64 = null),
                            child: const Text(
                              'Remove',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.danger,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            maxLength: 24,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Character Designation',
              hintText: 'e.g., Jin, Aria, Awakened',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartersStep() {
    return SystemFrame(
      key: const ValueKey('step_starters'),
      accentColor: AppColors.cyan,
      glowIntensity: 0.25,
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('STEP 3 · OPTIONAL HABITS', style: AppTypography.systemTag),
          const SizedBox(height: 6),
          Text('Initial Directives', style: AppTypography.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Optionally pre-register starter habits (or leave unselected to build your own list from scratch).',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: 14),
          for (final opt in _starterOptions) ...[
            Builder(
              builder: (_) {
                final selected = _selectedStarterIds.contains(opt.id);
                return InkWell(
                  onTap: () {
                    setState(() {
                      if (selected) {
                        _selectedStarterIds.remove(opt.id);
                      } else {
                        _selectedStarterIds.add(opt.id);
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(11),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? opt.color.withValues(alpha: 0.14)
                          : AppColors.abyss.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: selected
                            ? opt.color.withValues(alpha: 0.8)
                            : AppColors.borderSubtle,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(opt.icon, size: 19, color: opt.color),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(opt.title, style: AppTypography.titleSmall),
                              Text(
                                '${opt.description} (+${opt.xpReward} XP)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 20,
                          color: selected ? opt.color : AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
