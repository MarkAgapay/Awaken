import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/ambient_particles.dart';
import '../../../data/models/environment_scene.dart';

/// Full-bleed background environment stage rendered behind [CharacterScreen].
///
/// Renders either the signature procedural `Awakening Void` gradient or an
/// illustrated vertical environment asset paired with:
/// - Smooth crossfade transitions when switching scenes
/// - A calibrated readability scrim (preserving HUD legibility & silhouette pop)
/// - Subtle atmospheric color harmony with the selected attribute or active aura
/// - Scene-matched animated ambient particles honoring motion preferences
class EnvironmentBackdrop extends StatelessWidget {
  const EnvironmentBackdrop({
    super.key,
    required this.environment,
    required this.accentColor,
    required this.particlesEnabled,
    required this.reducedMotion,
    this.isAttributeSelected = false,
  });

  final EnvironmentScene environment;
  final Color accentColor;
  final bool particlesEnabled;
  final bool reducedMotion;
  final bool isAttributeSelected;

  @override
  Widget build(BuildContext context) {
    final fadeDuration = reducedMotion
        ? const Duration(milliseconds: 120)
        : const Duration(milliseconds: 450);

    final isVoid =
        environment.sceneKind == EnvironmentSceneKind.awakeningVoid ||
            environment.assetPath == null;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Base animated environment visual layer
        AnimatedSwitcher(
          duration: fadeDuration,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _EnvironmentVisualLayer(
            key: ValueKey(environment.id),
            environment: environment,
            isVoid: isVoid,
          ),
        ),

        // Calibrated readability scrim so silhouette, aura & HUD stay crisp
        if (!isVoid)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.abyss.withValues(alpha: 0.66),
                      AppColors.abyss.withValues(alpha: 0.28),
                      AppColors.abyss.withValues(alpha: 0.36),
                      AppColors.abyss.withValues(alpha: 0.84),
                    ],
                    stops: const [0.0, 0.26, 0.72, 1.0],
                  ),
                ),
              ),
            ),
          ),

        // Soft center-stage radial shadow for anatomical silhouette contrast
        if (!isVoid)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.02),
                    radius: 0.62,
                    colors: [
                      AppColors.abyss.withValues(alpha: 0.42),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 1.0],
                  ),
                ),
              ),
            ),
          ),

        // Subtle atmospheric tint wash when focusing an attribute or aura
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedContainer(
              duration: fadeDuration,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.08),
                  radius: 0.95,
                  colors: [
                    accentColor.withValues(
                      alpha: isAttributeSelected ? 0.12 : 0.05,
                    ),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),

        // Scene-matched ambient particle layer
        Positioned.fill(
          child: AmbientParticles(
            enabled: particlesEnabled,
            particleCount: _particleCountFor(environment.particleStyle),
            color: isVoid
                ? accentColor
                : (isAttributeSelected ? accentColor : environment.accentColor),
            secondaryColor: isVoid ? accentColor : environment.secondaryColor,
            style: environment.particleStyle,
          ),
        ),
      ],
    );
  }

  int _particleCountFor(EnvironmentParticleStyle style) {
    return switch (style) {
      EnvironmentParticleStyle.rain => 28,
      EnvironmentParticleStyle.fireflies => 14,
      EnvironmentParticleStyle.mist => 14,
      EnvironmentParticleStyle.dust => 18,
      EnvironmentParticleStyle.embers => 18,
      EnvironmentParticleStyle.goldenMotes => 16,
      EnvironmentParticleStyle.astral => 20,
      EnvironmentParticleStyle.cityBokeh => 14,
      EnvironmentParticleStyle.energy => 16,
    };
  }
}

class _EnvironmentVisualLayer extends StatelessWidget {
  const _EnvironmentVisualLayer({
    super.key,
    required this.environment,
    required this.isVoid,
  });

  final EnvironmentScene environment;
  final bool isVoid;

  @override
  Widget build(BuildContext context) {
    if (isVoid || environment.assetPath == null) {
      return const DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.rpgBackdropGradient,
        ),
      );
    }

    final fallbackGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: environment.backdropColors,
    );

    return DecoratedBox(
      decoration: BoxDecoration(gradient: fallbackGradient),
      child: Image.asset(
        environment.assetPath!,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => DecoratedBox(
          decoration: BoxDecoration(gradient: fallbackGradient),
        ),
      ),
    );
  }
}

/// Compact environment preview thumbnail used inside [ProgressionHubSheet].
class EnvironmentThumbnail extends StatelessWidget {
  const EnvironmentThumbnail({
    super.key,
    required this.environment,
    required this.unlocked,
    this.width = 62,
    this.height = 84,
  });

  final EnvironmentScene environment;
  final bool unlocked;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final accent = unlocked ? environment.accentColor : AppColors.textMuted;
    final hasAsset = environment.assetPath != null &&
        environment.sceneKind != EnvironmentSceneKind.awakeningVoid;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: accent.withValues(alpha: unlocked ? 0.65 : 0.25),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: environment.backdropColors,
                ),
              ),
            ),
            if (hasAsset)
              Opacity(
                opacity: unlocked ? 0.95 : 0.42,
                child: Image.asset(
                  environment.assetPath!,
                  fit: BoxFit.cover,
                  cacheWidth: 180,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            // Subtle bottom gradient + status icon
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppColors.abyss.withValues(alpha: unlocked ? 0.48 : 0.72),
                  ],
                ),
              ),
            ),
            Center(
              child: unlocked
                  ? (hasAsset
                      ? const SizedBox.shrink()
                      : Icon(
                          environment.iconData,
                          color: environment.accentColor,
                          size: 22,
                        ))
                  : Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.abyss.withValues(alpha: 0.78),
                        border: Border.all(
                          color: AppColors.textMuted.withValues(alpha: 0.45),
                        ),
                      ),
                      child: const Icon(
                        Icons.lock_outline_rounded,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
