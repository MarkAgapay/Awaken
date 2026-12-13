import 'dart:math' as math;
import 'dart:ui';

/// Precomputed, symmetrically mirrored vector paths and metrics for the
/// procedural anatomical System character.
///
/// Built once per layout [size] and cached across animation frames so zero
/// `Path` objects are allocated during the 60 FPS breathing, particle, or
/// shockwave loops.
class AnatomicalBodyGeometry {
  AnatomicalBodyGeometry._({
    required this.size,
    required this.cx,
    required this.topY,
    required this.baseY,
    required this.unit,
    required this.bodySilhouette,
    required this.meridianTier1,
    required this.meridianTier2,
    required this.meridianTier3,
    required this.jointNodes,
    required this.strengthPrimary,
    required this.strengthSecondary,
    required this.strengthCoreSegments,
    required this.intelligenceLattice,
    required this.intelligenceSecondary,
    required this.intelligenceSynapses,
    required this.leftEyePath,
    required this.rightEyePath,
    required this.disciplineAxis,
    required this.disciplineFrame,
    required this.disciplineVertebrae,
    required this.soulCoreDiamond,
    required this.soulChannelsPrimary,
    required this.soulChannelsSecondary,
    required this.soulCoreCenter,
    required this.lowerBodyPrimary,
    required this.lowerBodySecondary,
    required this.lowerBodyJoints,
    required this.shockwaveMetricsBySlot,
    required this.focalPointsBySlot,
  });

  final Size size;
  final double cx;
  final double topY;
  final double baseY;
  final double unit;

  // Layer 1: Outer Silhouette
  final Path bodySilhouette;

  // Layer 2: Internal Skeletal & Meridian Network (tiered by attribute level)
  final Path meridianTier1;
  final Path meridianTier2;
  final Path meridianTier3;
  final List<Offset> jointNodes;

  // Layer 3: Slot 0 — Strength (pectorals, deltoids, arms, abs)
  final Path strengthPrimary;
  final Path strengthSecondary;
  final Path strengthCoreSegments;

  // Layer 3: Slot 1 — Intelligence (cranial neural lattice & glowing eyes)
  final Path intelligenceLattice;
  final Path intelligenceSecondary;
  final List<Offset> intelligenceSynapses;
  final Path leftEyePath;
  final Path rightEyePath;

  // Layer 3: Slot 2 — Discipline (spinal column, posture axis & structural frame)
  final Path disciplineAxis;
  final Path disciplineFrame;
  final List<Path> disciplineVertebrae;

  // Layer 3: Slot 3 — Soul (central chest/heart core reactor & spirit channels)
  final Path soulCoreDiamond;
  final Path soulChannelsPrimary;
  final Path soulChannelsSecondary;
  final Offset soulCoreCenter;

  // Layer 3: Slot 4 — 5th Attribute (quadriceps, calves, kinetic lower-body lines)
  final Path lowerBodyPrimary;
  final Path lowerBodySecondary;
  final List<Offset> lowerBodyJoints;

  // Precomputed PathMetrics for meridian-traveling task completion shockwave
  final Map<int, List<PathMetric>> shockwaveMetricsBySlot;
  final Map<int, Offset> focalPointsBySlot;

  /// Builds the full symmetrical anatomical vector model scaled cleanly within [size].
  factory AnatomicalBodyGeometry.forSize(Size size) {
    final cx = size.width * 0.5;
    // Aspect-locked vertical fit leaving slight headroom & pedestal footing
    final figHeight = math.min(size.height * 0.88, size.width * 1.66);
    final topY = (size.height - figHeight) * 0.46;
    final baseY = topY + figHeight;
    final u = figHeight / 100.0; // Normalized 0..100 anatomical coordinate space

    Offset p(double dx, double dy) => Offset(cx + dx * u, topY + dy * u);

    /// Helper that adds a path drawn in right-half (+dx) coordinates and
    /// automatically mirrors it onto the left half (-dx) for exact symmetry.
    void addMirrored(
      Path target,
      void Function(Path path, double s) drawHalf,
    ) {
      drawHalf(target, 1.0);
      drawHalf(target, -1.0);
    }

    // -------------------------------------------------------------------------
    // LAYER 1: Sharp, Athletic Symmetrical Outer Silhouette
    // -------------------------------------------------------------------------
    final body = _buildAthleticSilhouette(cx, topY, u);

    // -------------------------------------------------------------------------
    // LAYER 2: Internal Skeletal & Geometric Meridian Network
    // -------------------------------------------------------------------------
    final mTier1 = Path();
    final mTier2 = Path();
    final mTier3 = Path();

    // Central spine & neck meridian
    mTier1.moveTo(cx, topY + 13.5 * u);
    mTier1.lineTo(cx, topY + 53.2 * u);

    // Mirrored primary conduits (clavicle -> shoulder -> arm -> hand, torso -> hip -> leg -> ankle)
    addMirrored(mTier1, (path, s) {
      // Clavicle & shoulder lock
      path.moveTo(cx, topY + 21.6 * u);
      path.lineTo(cx + s * 6.8 * u, topY + 21.8 * u);
      path.lineTo(cx + s * 13.4 * u, topY + 24.4 * u);
      // Arm meridian (deltoid -> elbow -> wrist)
      path.lineTo(cx + s * 16.0 * u, topY + 36.8 * u);
      path.lineTo(cx + s * 18.8 * u, topY + 49.4 * u);
      // Upper torso structural V-frame to hip
      path.moveTo(cx + s * 11.4 * u, topY + 25.0 * u);
      path.lineTo(cx + s * 8.2 * u, topY + 37.5 * u);
      path.lineTo(cx + s * 6.6 * u, topY + 49.2 * u);
      // Leg central kinetic meridian (hip -> knee -> ankle)
      path.lineTo(cx + s * 7.6 * u, topY + 72.5 * u);
      path.lineTo(cx + s * 7.8 * u, topY + 95.0 * u);
    });

    // Tier 2: Secondary geometric branches & rib/limb triangulation
    addMirrored(mTier2, (path, s) {
      // Ribcage geometric brackets
      path.moveTo(cx + s * 1.4 * u, topY + 27.2 * u);
      path.lineTo(cx + s * 8.6 * u, topY + 29.0 * u);
      path.lineTo(cx + s * 7.4 * u, topY + 34.4 * u);
      path.lineTo(cx + s * 1.6 * u, topY + 35.4 * u);
      // Oblique waist struts
      path.moveTo(cx + s * 7.0 * u, topY + 39.0 * u);
      path.lineTo(cx + s * 3.8 * u, topY + 46.8 * u);
      // Forearm dual conduit
      path.moveTo(cx + s * 14.5 * u, topY + 36.2 * u);
      path.lineTo(cx + s * 17.4 * u, topY + 48.2 * u);
      // Thigh outer stabilizer
      path.moveTo(cx + s * 8.8 * u, topY + 51.8 * u);
      path.lineTo(cx + s * 9.8 * u, topY + 64.0 * u);
      path.lineTo(cx + s * 8.2 * u, topY + 72.2 * u);
      // Shin outer stabilizer
      path.moveTo(cx + s * 8.4 * u, topY + 74.2 * u);
      path.lineTo(cx + s * 9.4 * u, topY + 83.2 * u);
      path.lineTo(cx + s * 8.2 * u, topY + 93.8 * u);
    });

    // Tier 3: High-level fine anatomical micro-circuits
    addMirrored(mTier3, (path, s) {
      // Neck trapezius harmonics
      path.moveTo(cx + s * 2.2 * u, topY + 17.0 * u);
      path.lineTo(cx + s * 6.8 * u, topY + 20.6 * u);
      // Deltoid geometric facets
      path.moveTo(cx + s * 11.2 * u, topY + 22.8 * u);
      path.lineTo(cx + s * 15.0 * u, topY + 27.6 * u);
      path.lineTo(cx + s * 13.0 * u, topY + 31.2 * u);
      // Inner thigh & calf harmonics
      path.moveTo(cx + s * 4.2 * u, topY + 54.0 * u);
      path.lineTo(cx + s * 5.6 * u, topY + 67.0 * u);
      path.lineTo(cx + s * 6.0 * u, topY + 82.0 * u);
    });

    final jointNodes = <Offset>[
      p(0, 17.5), // Throat / cervical node
      p(0, 21.6), // Clavicle center
      p(0, 30.2), // Heart / sternum core
      p(0, 42.5), // Solar plexus
      p(0, 52.8), // Pelvic anchor
      for (final s in [-1.0, 1.0]) ...[
        p(s * 13.4, 24.4), // Shoulder
        p(s * 16.0, 36.8), // Elbow
        p(s * 18.8, 49.4), // Wrist
        p(s * 6.6, 49.2), // Hip
        p(s * 7.6, 72.5), // Knee
        p(s * 7.8, 95.0), // Ankle
      ],
    ];

    // -------------------------------------------------------------------------
    // LAYER 3 · SLOT 0 — STRENGTH (Pectorals, Deltoids, Arms & Abs)
    // -------------------------------------------------------------------------
    final strPrimary = Path();
    final strSecondary = Path();
    final strCore = Path();

    addMirrored(strPrimary, (path, s) {
      // Sculpted pectoral plate
      path.moveTo(cx + s * 1.1 * u, topY + 24.2 * u);
      path.lineTo(cx + s * 9.8 * u, topY + 24.6 * u);
      path.quadraticBezierTo(
        cx + s * 11.4 * u,
        topY + 28.4 * u,
        cx + s * 9.8 * u,
        topY + 32.0 * u,
      );
      path.lineTo(cx + s * 2.2 * u, topY + 33.0 * u);
      path.lineTo(cx + s * 1.1 * u, topY + 31.0 * u);
      path.close();

      // Sculpted deltoid cap
      path.moveTo(cx + s * 9.8 * u, topY + 21.4 * u);
      path.quadraticBezierTo(
        cx + s * 15.6 * u,
        topY + 22.6 * u,
        cx + s * 16.2 * u,
        topY + 29.2 * u,
      );
      path.lineTo(cx + s * 12.2 * u, topY + 30.8 * u);
      path.lineTo(cx + s * 10.6 * u, topY + 25.0 * u);
      path.close();

      // Bicep & forearm kinetic muscle line
      path.moveTo(cx + s * 14.4 * u, topY + 29.8 * u);
      path.quadraticBezierTo(
        cx + s * 16.9 * u,
        topY + 35.0 * u,
        cx + s * 16.0 * u,
        topY + 38.6 * u,
      );
      path.quadraticBezierTo(
        cx + s * 18.8 * u,
        topY + 43.2 * u,
        cx + s * 19.6 * u,
        topY + 50.8 * u,
      );
    });

    addMirrored(strSecondary, (path, s) {
      // Inner bicep & brachialis definition
      path.moveTo(cx + s * 12.6 * u, topY + 31.2 * u);
      path.lineTo(cx + s * 14.5 * u, topY + 37.8 * u);
      path.lineTo(cx + s * 17.4 * u, topY + 48.2 * u);
      // Serratus / oblique athletic ribs
      for (var i = 0; i < 3; i++) {
        final y = topY + (34.8 + i * 3.0) * u;
        path.moveTo(cx + s * 8.8 * u, y);
        path.lineTo(cx + s * 5.6 * u, y + 1.4 * u);
      }
    });

    // 6-pack abdominal geometric armor plates
    addMirrored(strCore, (path, s) {
      for (var row = 0; row < 3; row++) {
        final yTop = topY + (34.8 + row * 4.1) * u;
        final wTop = (4.1 - row * 0.35) * u;
        final wBot = (3.8 - row * 0.35) * u;
        path.moveTo(cx + s * 0.8 * u, yTop);
        path.lineTo(cx + s * wTop, yTop + 0.5 * u);
        path.lineTo(cx + s * wBot, yTop + 3.0 * u);
        path.lineTo(cx + s * 0.8 * u, yTop + 3.2 * u);
        path.close();
      }
    });

    // -------------------------------------------------------------------------
    // LAYER 3 · SLOT 1 — INTELLIGENCE (Cranial Neural Lattice & Eye Glow)
    // -------------------------------------------------------------------------
    final intLattice = Path();
    final intSecondary = Path();
    final intSynapses = <Offset>[
      p(0, 4.4),
      p(0, 7.2),
      p(0, 9.4),
    ];

    addMirrored(intLattice, (path, s) {
      // Cranial hemisphere circuit contour
      path.moveTo(cx + s * 0.6 * u, topY + 4.2 * u);
      path.cubicTo(
        cx + s * 4.4 * u, topY + 4.0 * u,
        cx + s * 5.0 * u, topY + 8.6 * u,
        cx + s * 3.4 * u, topY + 10.6 * u,
      );
      path.lineTo(cx + s * 0.8 * u, topY + 9.4 * u);
      // Neural cross-links
      path.moveTo(cx, topY + 7.2 * u);
      path.lineTo(cx + s * 3.6 * u, topY + 6.4 * u);
      path.lineTo(cx + s * 4.2 * u, topY + 9.0 * u);

      intSynapses.addAll([
        p(s * 3.6, 6.4),
        p(s * 4.2, 9.0),
        p(s * 2.4, 5.1),
      ]);
    });

    addMirrored(intSecondary, (path, s) {
      // Temple & mental focus projection lines
      path.moveTo(cx + s * 4.6 * u, topY + 7.6 * u);
      path.lineTo(cx + s * 6.8 * u, topY + 6.4 * u);
      path.moveTo(cx + s * 3.2 * u, topY + 4.4 * u);
      path.lineTo(cx + s * 5.6 * u, topY + 2.8 * u);
    });

    // Sharp anime-fantasy hunter eyes (clean angled diamond-slit silhouettes)
    Path buildEye(double s) {
      return Path()
        ..moveTo(cx + s * 1.1 * u, topY + 10.6 * u)
        ..lineTo(cx + s * 3.4 * u, topY + 10.0 * u)
        ..lineTo(cx + s * 3.0 * u, topY + 10.9 * u)
        ..lineTo(cx + s * 1.3 * u, topY + 11.0 * u)
        ..close();
    }

    final leftEye = buildEye(-1.0);
    final rightEye = buildEye(1.0);

    // -------------------------------------------------------------------------
    // LAYER 3 · SLOT 2 — DISCIPLINE (Spine, Central Axis & Posture Frame)
    // -------------------------------------------------------------------------
    final discAxis = Path()
      ..moveTo(cx, topY + 15.8 * u)
      ..lineTo(cx, topY + 54.4 * u);

    final discFrame = Path();
    addMirrored(discFrame, (path, s) {
      // Clavicle & scapular structural frame
      path.moveTo(cx, topY + 21.4 * u);
      path.lineTo(cx + s * 11.8 * u, topY + 22.8 * u);
      path.lineTo(cx + s * 9.8 * u, topY + 26.2 * u);
      // Parallel spine reinforcement rails
      path.moveTo(cx + s * 1.8 * u, topY + 19.6 * u);
      path.lineTo(cx + s * 1.8 * u, topY + 50.2 * u);
      // Pelvic keystone stabilizer
      path.moveTo(cx, topY + 54.0 * u);
      path.lineTo(cx + s * 8.4 * u, topY + 49.4 * u);
      path.lineTo(cx + s * 7.2 * u, topY + 46.8 * u);
      path.lineTo(cx, topY + 49.4 * u);
    });

    final discVertebrae = <Path>[];
    for (var i = 0; i < 9; i++) {
      final vy = topY + (18.8 + i * 3.9) * u;
      final vw = (i <= 2 ? 2.4 : (i <= 5 ? 2.0 : 2.3)) * u;
      final vh = 1.35 * u;
      discVertebrae.add(
        Path()
          ..moveTo(cx, vy - vh)
          ..lineTo(cx + vw, vy)
          ..lineTo(cx, vy + vh)
          ..lineTo(cx - vw, vy)
          ..close(),
      );
    }

    // -------------------------------------------------------------------------
    // LAYER 3 · SLOT 3 — SOUL (Heart Core Reactor & Inner Spirit Channels)
    // -------------------------------------------------------------------------
    final soulCenter = Offset(cx, topY + 30.2 * u);
    final soulDiamond = Path()
      ..moveTo(soulCenter.dx, soulCenter.dy - 4.4 * u)
      ..lineTo(soulCenter.dx + 3.2 * u, soulCenter.dy)
      ..lineTo(soulCenter.dx, soulCenter.dy + 5.0 * u)
      ..lineTo(soulCenter.dx - 3.2 * u, soulCenter.dy)
      ..close();

    final soulPrimary = Path();
    final soulSecondary = Path();
    addMirrored(soulPrimary, (path, s) {
      // Radiating chest-to-collarbone spirit channels
      path.moveTo(soulCenter.dx + s * 2.6 * u, soulCenter.dy - 1.4 * u);
      path.quadraticBezierTo(
        cx + s * 6.8 * u,
        topY + 26.6 * u,
        cx + s * 10.6 * u,
        topY + 24.4 * u,
      );
      // Lateral chest resonance filaments
      path.moveTo(soulCenter.dx + s * 3.0 * u, soulCenter.dy + 0.6 * u);
      path.quadraticBezierTo(
        cx + s * 6.6 * u,
        topY + 32.0 * u,
        cx + s * 9.2 * u,
        topY + 35.6 * u,
      );
      // Downward core-to-solar-plexus channel
      path.moveTo(soulCenter.dx + s * 1.4 * u, soulCenter.dy + 3.4 * u);
      path.lineTo(cx + s * 2.8 * u, topY + 41.2 * u);
      path.lineTo(cx, topY + 44.4 * u);
    });

    addMirrored(soulSecondary, (path, s) {
      // Fine harmonic chest arcs
      path.moveTo(soulCenter.dx, soulCenter.dy - 5.4 * u);
      path.lineTo(cx + s * 4.8 * u, topY + 22.8 * u);
      path.moveTo(soulCenter.dx + s * 4.2 * u, soulCenter.dy - 0.5 * u);
      path.lineTo(cx + s * 7.8 * u, topY + 29.8 * u);
    });

    // -------------------------------------------------------------------------
    // LAYER 3 · SLOT 4 — 5TH ATTRIBUTE (Quads, Calves & Lower-Body Kinetic Lines)
    // -------------------------------------------------------------------------
    final lowerPrimary = Path();
    final lowerSecondary = Path();
    final lowerJoints = <Offset>[];

    addMirrored(lowerPrimary, (path, s) {
      // Sculpted quadriceps sweep
      path.moveTo(cx + s * 8.4 * u, topY + 51.6 * u);
      path.quadraticBezierTo(
        cx + s * 10.6 * u,
        topY + 60.5 * u,
        cx + s * 8.8 * u,
        topY + 71.2 * u,
      );
      path.lineTo(cx + s * 5.6 * u, topY + 70.6 * u);
      path.quadraticBezierTo(
        cx + s * 4.6 * u,
        topY + 61.5 * u,
        cx + s * 5.0 * u,
        topY + 54.0 * u,
      );
      path.close();

      // Sculpted calf & shin kinetic conduit
      path.moveTo(cx + s * 8.6 * u, topY + 74.2 * u);
      path.quadraticBezierTo(
        cx + s * 10.4 * u,
        topY + 82.0 * u,
        cx + s * 8.4 * u,
        topY + 95.4 * u,
      );
      path.lineTo(cx + s * 6.4 * u, topY + 95.2 * u);
      path.quadraticBezierTo(
        cx + s * 5.6 * u,
        topY + 83.2 * u,
        cx + s * 6.2 * u,
        topY + 74.6 * u,
      );
      path.close();

      lowerJoints.addAll([
        p(s * 7.4, 72.5), // Knee focus
        p(s * 7.6, 95.2), // Ankle focus
      ]);
    });

    addMirrored(lowerSecondary, (path, s) {
      // High-speed outer kinetic velocity streaks along legs
      path.moveTo(cx + s * 9.6 * u, topY + 54.5 * u);
      path.lineTo(cx + s * 11.4 * u, topY + 66.0 * u);
      path.moveTo(cx + s * 9.8 * u, topY + 76.5 * u);
      path.lineTo(cx + s * 11.2 * u, topY + 90.0 * u);
      // Inner shin channel
      path.moveTo(cx + s * 7.2 * u, topY + 56.0 * u);
      path.lineTo(cx + s * 7.5 * u, topY + 95.0 * u);
    });

    // -------------------------------------------------------------------------
    // MERIDIAN SHOCKWAVE SURGE PATHS (Per Attribute Slot, cached PathMetrics)
    // -------------------------------------------------------------------------
    List<PathMetric> metricsFor(List<Path> paths) {
      final result = <PathMetric>[];
      for (final item in paths) {
        result.addAll(item.computeMetrics());
      }
      return result;
    }

    // Slot 0 (Strength): Core -> clavicles -> deltoids -> down both arms
    final strWavePaths = [
      for (final s in [-1.0, 1.0])
        Path()
          ..moveTo(cx, topY + 38.0 * u)
          ..lineTo(cx, topY + 23.0 * u)
          ..lineTo(cx + s * 13.4 * u, topY + 24.4 * u)
          ..lineTo(cx + s * 16.0 * u, topY + 36.8 * u)
          ..lineTo(cx + s * 19.2 * u, topY + 50.2 * u),
    ];

    // Slot 1 (Intelligence): Spine core -> neck -> cranial hemisphere circuits
    final intWavePaths = [
      for (final s in [-1.0, 1.0])
        Path()
          ..moveTo(cx, topY + 34.0 * u)
          ..lineTo(cx, topY + 15.0 * u)
          ..lineTo(cx + s * 3.8 * u, topY + 9.2 * u)
          ..lineTo(cx + s * 3.6 * u, topY + 5.6 * u)
          ..lineTo(cx, topY + 4.2 * u),
    ];

    // Slot 2 (Discipline): Pelvis -> full vertical spinal column -> shoulders
    final discWavePaths = [
      Path()
        ..moveTo(cx, topY + 54.4 * u)
        ..lineTo(cx, topY + 15.8 * u),
      for (final s in [-1.0, 1.0])
        Path()
          ..moveTo(cx, topY + 49.4 * u)
          ..lineTo(cx + s * 8.4 * u, topY + 49.4 * u)
          ..moveTo(cx, topY + 21.4 * u)
          ..lineTo(cx + s * 11.8 * u, topY + 22.8 * u),
    ];

    // Slot 3 (Soul): Pedestal/core convergence -> heart reactor -> chest filaments
    final soulWavePaths = [
      for (final s in [-1.0, 1.0])
        Path()
          ..moveTo(cx, topY + 48.0 * u)
          ..lineTo(soulCenter.dx, soulCenter.dy)
          ..quadraticBezierTo(
            cx + s * 6.8 * u,
            topY + 26.6 * u,
            cx + s * 10.6 * u,
            topY + 24.4 * u,
          ),
      for (final s in [-1.0, 1.0])
        Path()
          ..moveTo(soulCenter.dx, soulCenter.dy)
          ..quadraticBezierTo(
            cx + s * 6.6 * u,
            topY + 32.0 * u,
            cx + s * 9.2 * u,
            topY + 35.6 * u,
          ),
    ];

    // Slot 4 (5th Attribute): Hips -> quads -> knees -> calves -> grounded feet
    final lowerWavePaths = [
      for (final s in [-1.0, 1.0])
        Path()
          ..moveTo(cx, topY + 48.0 * u)
          ..lineTo(cx + s * 7.2 * u, topY + 51.0 * u)
          ..lineTo(cx + s * 7.6 * u, topY + 72.5 * u)
          ..lineTo(cx + s * 7.8 * u, topY + 96.5 * u),
    ];

    return AnatomicalBodyGeometry._(
      size: size,
      cx: cx,
      topY: topY,
      baseY: baseY,
      unit: u,
      bodySilhouette: body,
      meridianTier1: mTier1,
      meridianTier2: mTier2,
      meridianTier3: mTier3,
      jointNodes: jointNodes,
      strengthPrimary: strPrimary,
      strengthSecondary: strSecondary,
      strengthCoreSegments: strCore,
      intelligenceLattice: intLattice,
      intelligenceSecondary: intSecondary,
      intelligenceSynapses: intSynapses,
      leftEyePath: leftEye,
      rightEyePath: rightEye,
      disciplineAxis: discAxis,
      disciplineFrame: discFrame,
      disciplineVertebrae: discVertebrae,
      soulCoreDiamond: soulDiamond,
      soulChannelsPrimary: soulPrimary,
      soulChannelsSecondary: soulSecondary,
      soulCoreCenter: soulCenter,
      lowerBodyPrimary: lowerPrimary,
      lowerBodySecondary: lowerSecondary,
      lowerBodyJoints: lowerJoints,
      shockwaveMetricsBySlot: {
        0: metricsFor(strWavePaths),
        1: metricsFor(intWavePaths),
        2: metricsFor(discWavePaths),
        3: metricsFor(soulWavePaths),
        4: metricsFor(lowerWavePaths),
      },
      focalPointsBySlot: {
        0: p(0, 29.5),
        1: p(0, 8.6),
        2: p(0, 35.5),
        3: soulCenter,
        4: p(0, 72.5),
      },
    );
  }

  /// Sharp, athletic dark-fantasy human silhouette with sculpted shoulders,
  /// V-taper torso, poised muscular arms, and planted athletic legs.
  static Path _buildAthleticSilhouette(double cx, double topY, double u) {
    final p = Path();
    // Crown center
    p.moveTo(cx, topY + 2.6 * u);

    // RIGHT HALF (Crown -> Head -> Sharp Jaw -> Neck -> Traps -> Deltoid -> Arm -> Torso -> Leg -> Foot)
    p.cubicTo(
      cx + 5.2 * u, topY + 2.6 * u,
      cx + 5.8 * u, topY + 8.6 * u,
      cx + 4.4 * u, topY + 12.6 * u,
    );
    // Sharp athletic jawline
    p.lineTo(cx + 2.8 * u, topY + 14.9 * u);
    p.lineTo(cx + 2.6 * u, topY + 17.8 * u);
    // Strong neck & trapezius slope
    p.quadraticBezierTo(
      cx + 5.2 * u, topY + 19.6 * u,
      cx + 10.4 * u, topY + 20.6 * u,
    );
    // Broad sculpted deltoid cap
    p.cubicTo(
      cx + 14.8 * u, topY + 21.2 * u,
      cx + 17.0 * u, topY + 24.4 * u,
      cx + 16.8 * u, topY + 29.4 * u,
    );
    // Outer bicep -> elbow -> sculpted forearm
    p.cubicTo(
      cx + 18.0 * u, topY + 34.0 * u,
      cx + 19.6 * u, topY + 41.2 * u,
      cx + 21.2 * u, topY + 48.2 * u,
    );
    // Poised hand silhouette
    p.lineTo(cx + 22.0 * u, topY + 52.6 * u);
    p.quadraticBezierTo(
      cx + 20.8 * u, topY + 55.6 * u,
      cx + 19.0 * u, topY + 54.6 * u,
    );
    p.lineTo(cx + 17.8 * u, topY + 50.8 * u);
    // Inner forearm -> inner bicep -> armpit crease
    p.cubicTo(
      cx + 15.8 * u, topY + 44.0 * u,
      cx + 13.8 * u, topY + 36.8 * u,
      cx + 11.6 * u, topY + 30.8 * u,
    );
    // Sharp V-taper lats -> athletic waist -> hip crest
    p.cubicTo(
      cx + 10.8 * u, topY + 37.2 * u,
      cx + 8.2 * u, topY + 43.2 * u,
      cx + 9.4 * u, topY + 49.4 * u,
    );
    // Sculpted outer quadricep sweep -> knee
    p.cubicTo(
      cx + 11.8 * u, topY + 57.5 * u,
      cx + 11.2 * u, topY + 66.8 * u,
      cx + 9.8 * u, topY + 73.6 * u,
    );
    // Defined outer calf -> ankle
    p.cubicTo(
      cx + 11.4 * u, topY + 80.5 * u,
      cx + 10.6 * u, topY + 88.8 * u,
      cx + 9.4 * u, topY + 95.8 * u,
    );
    // Planted right boot/foot
    p.lineTo(cx + 11.6 * u, topY + 98.4 * u);
    p.lineTo(cx + 10.6 * u, topY + 99.6 * u);
    p.lineTo(cx + 5.2 * u, topY + 99.6 * u);
    p.lineTo(cx + 5.0 * u, topY + 95.6 * u);
    // Inner calf -> knee -> inner thigh -> pelvis center
    p.cubicTo(
      cx + 4.4 * u, topY + 87.2 * u,
      cx + 4.4 * u, topY + 79.4 * u,
      cx + 4.8 * u, topY + 72.8 * u,
    );
    p.cubicTo(
      cx + 3.6 * u, topY + 66.0 * u,
      cx + 2.2 * u, topY + 58.6 * u,
      cx + 0.8 * u, topY + 55.0 * u,
    );

    // Pelvis bridge
    p.lineTo(cx - 0.8 * u, topY + 55.0 * u);

    // LEFT HALF (Exact symmetrical mirror back to Crown)
    p.cubicTo(
      cx - 2.2 * u, topY + 58.6 * u,
      cx - 3.6 * u, topY + 66.0 * u,
      cx - 4.8 * u, topY + 72.8 * u,
    );
    p.cubicTo(
      cx - 4.4 * u, topY + 79.4 * u,
      cx - 4.4 * u, topY + 87.2 * u,
      cx - 5.0 * u, topY + 95.6 * u,
    );
    p.lineTo(cx - 5.2 * u, topY + 99.6 * u);
    p.lineTo(cx - 10.6 * u, topY + 99.6 * u);
    p.lineTo(cx - 11.6 * u, topY + 98.4 * u);
    p.lineTo(cx - 9.4 * u, topY + 95.8 * u);
    p.cubicTo(
      cx - 10.6 * u, topY + 88.8 * u,
      cx - 11.4 * u, topY + 80.5 * u,
      cx - 9.8 * u, topY + 73.6 * u,
    );
    p.cubicTo(
      cx - 11.2 * u, topY + 66.8 * u,
      cx - 11.8 * u, topY + 57.5 * u,
      cx - 9.4 * u, topY + 49.4 * u,
    );
    p.cubicTo(
      cx - 8.2 * u, topY + 43.2 * u,
      cx - 10.8 * u, topY + 37.2 * u,
      cx - 11.6 * u, topY + 30.8 * u,
    );
    p.cubicTo(
      cx - 13.8 * u, topY + 36.8 * u,
      cx - 15.8 * u, topY + 44.0 * u,
      cx - 17.8 * u, topY + 50.8 * u,
    );
    p.lineTo(cx - 19.0 * u, topY + 54.6 * u);
    p.quadraticBezierTo(
      cx - 20.8 * u, topY + 55.6 * u,
      cx - 22.0 * u, topY + 52.6 * u,
    );
    p.lineTo(cx - 21.2 * u, topY + 48.2 * u);
    p.cubicTo(
      cx - 19.6 * u, topY + 41.2 * u,
      cx - 18.0 * u, topY + 34.0 * u,
      cx - 16.8 * u, topY + 29.4 * u,
    );
    p.cubicTo(
      cx - 17.0 * u, topY + 24.4 * u,
      cx - 14.8 * u, topY + 21.2 * u,
      cx - 10.4 * u, topY + 20.6 * u,
    );
    p.quadraticBezierTo(
      cx - 5.2 * u, topY + 19.6 * u,
      cx - 2.6 * u, topY + 17.8 * u,
    );
    p.lineTo(cx - 2.8 * u, topY + 14.9 * u);
    p.lineTo(cx - 4.4 * u, topY + 12.6 * u);
    p.cubicTo(
      cx - 5.8 * u, topY + 8.6 * u,
      cx - 5.2 * u, topY + 2.6 * u,
      cx, topY + 2.6 * u,
    );
    p.close();
    return p;
  }
}
