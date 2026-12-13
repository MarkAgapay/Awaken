import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Displays the player's custom uploaded profile picture (decoded & cached in
/// memory to prevent flicker) or a sleek initial/silhouette fallback.
class ProfileAvatar extends StatefulWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    required this.accentColor,
    this.imageBase64,
    this.size = 44,
    this.showEditOverlay = false,
  });

  final String name;
  final Color accentColor;
  final String? imageBase64;
  final double size;
  final bool showEditOverlay;

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  String? _cachedSource;
  Uint8List? _cachedBytes;

  @override
  void initState() {
    super.initState();
    _syncBytes();
  }

  @override
  void didUpdateWidget(covariant ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageBase64 != widget.imageBase64) {
      _syncBytes();
    }
  }

  void _syncBytes() {
    final raw = widget.imageBase64;
    if (raw == null || raw.isEmpty) {
      _cachedSource = null;
      _cachedBytes = null;
      return;
    }
    if (raw == _cachedSource && _cachedBytes != null) return;
    try {
      _cachedBytes = base64Decode(raw);
      _cachedSource = raw;
    } catch (_) {
      _cachedSource = null;
      _cachedBytes = null;
    }
  }

  String get _initial {
    final trimmed = widget.name.trim();
    if (trimmed.isEmpty) return 'A';
    return trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.size * 0.28;
    final bytes = _cachedBytes;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            color: AppColors.surfaceRpgElevated,
            border: Border.all(
              color: widget.accentColor.withValues(alpha: 0.72),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.accentColor.withValues(alpha: 0.24),
                blurRadius: 10,
                spreadRadius: -2,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius - 1),
            child: bytes != null
                ? Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => _buildPlaceholder(),
                  )
                : _buildPlaceholder(),
          ),
        ),
        if (widget.showEditOverlay)
          Positioned(
            right: -3,
            bottom: -3,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.accentColor,
                border: Border.all(color: AppColors.abyss, width: 1.5),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 11,
                color: AppColors.abyss,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.accentColor.withValues(alpha: 0.22),
            AppColors.abyss,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        _initial,
        style: AppTypography.titleMedium.copyWith(
          fontSize: widget.size * 0.42,
          color: widget.accentColor,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
