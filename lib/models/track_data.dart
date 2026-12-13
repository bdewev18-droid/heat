import 'dart:math' as math;
import 'dart:ui';

/// Représente une ligne de virage officielle sur un circuit.
class TrackCorner {
  const TrackCorner({
    required this.id,
    required this.name,
    required this.afterSpaceNumber,
    required this.speedLimit,
    required this.linePosition,
    this.chicaneGroupId,
    this.isChicaneExit = false,
    this.isPressDefault = false,
  });

  final int id;
  final String name;

  /// Numéro de la case (1..totalSpaces) située juste AVANT la ligne de virage.
  final int afterSpaceNumber;

  /// Limite de vitesse indiquée dans le cercle blanc sur le plateau.
  final int speedLimit;

  /// Position normalisée (x, y) du milieu de la ligne de virage sur l'image.
  final Offset linePosition;

  /// Identifiant partagé par les 2 lignes d'une même chicane (Heavy Rain / Tunnel Vision).
  final String? chicaneGroupId;

  /// True sur la dernière ligne de la chicane (sortie) : reçoit Presse et modificateur secteur.
  final bool isChicaneExit;

  /// True si la Presse est placée par défaut sur ce virage.
  final bool isPressDefault;
}

/// Occurrence d'un virage franchi pendant un tour précis.
class CrossedCornerEvent {
  const CrossedCornerEvent({
    required this.corner,
    required this.spaceBeforeCornerProgress,
  });

  final TrackCorner corner;
  final int spaceBeforeCornerProgress;
}

/// Information de repère calculée entre la voiture et le prochain virage.
class NextCornerInfo {
  const NextCornerInfo({
    required this.corner,
    required this.spacesBeforeCorner,
    required this.markerProgressList,
  });

  final TrackCorner? corner;
  final int spacesBeforeCorner;
  final List<int> markerProgressList;

  int get spacesToCrossCorner => spacesBeforeCorner + 1;
}

/// Représente une case du circuit sur l'image normalisée [0..1] x [0..1].
class TrackSpace {
  const TrackSpace({
    required this.index,
    required this.spaceNumber,
    required this.position,
    required this.angle,
    required this.distanceToNextCorner,
    required this.nextCornerSpeedLimit,
    required this.imageAspectRatio,
  });

  final int index;
  final int spaceNumber;
  final Offset position;
  final double angle;
  final int distanceToNextCorner;
  final int nextCornerSpeedLimit;
  final double imageAspectRatio;

  /// Position centrée sur la case (ou répartie corde/extérieur si 2 voitures).
  Offset positionForLane(int lane, {bool isSharedSpace = false}) {
    if (!isSharedSpace) return position;
    final nx = -math.sin(angle);
    final ny = math.cos(angle);
    final sign = lane == 0 ? 1.0 : -1.0;
    const visualOffset = 0.0105;
    return Offset(
      position.dx + (nx * visualOffset * sign) / imageAspectRatio,
      position.dy + (ny * visualOffset * sign),
    );
  }
}

class TrackSegmentSpec {
  const TrackSegmentSpec({
    required this.spaceCount,
    required this.points,
    required this.nextCornerSpeedLimit,
    required this.countdownEnd,
  });

  final int spaceCount;
  final List<Offset> points;
  final int nextCornerSpeedLimit;
  final int countdownEnd;
}

/// Définition complète d'un circuit Heat (image, géométrie, virages, Heat, Stress).
class TrackConfig {
  TrackConfig({
    required this.id,
    required this.name,
    required this.countryLabel,
    required this.assetPath,
    required this.imageAspectRatio,
    required this.totalSpaces,
    required this.defaultLaps,
    required this.engineHeatCount,
    required this.stressCount,
    required this.corners,
    required List<TrackSegmentSpec> segments,
    this.floodedSpaces = const {},
    this.tunnelSpaces = const {},
    this.aggressiveChevronSpaces = const {},
  }) : spaces = _buildSpaces(segments, imageAspectRatio);

  final String id;
  final String name;
  final String countryLabel;
  final String assetPath;
  final double imageAspectRatio;
  final int totalSpaces;
  final int defaultLaps;
  final int engineHeatCount;
  final int stressCount;
  final List<TrackCorner> corners;
  final List<TrackSpace> spaces;

  /// Cases inondées (Japon) : rétrograder en Étape 1 coûte +1 Heat supplémentaire.
  final Set<int> floodedSpaces;

  /// Cases Tunnel (Espagne) : impossible de défausser des cartes de sa main.
  final Set<int> tunnelSpaces;

  /// Cases marquées de chevrons pour les Légendes agressives (case -> nb chevrons).
  final Map<int, int> aggressiveChevronSpaces;

  Set<int> get pressCornerIds =>
      {for (final c in corners) if (c.isPressDefault) c.id};

  int _spaceNumberForProgress(int progress) =>
      ((progress - 1) % totalSpaces + totalSpaces) % totalSpaces + 1;

  bool isFloodedProgress(int progress) {
    if (progress <= 0 || floodedSpaces.isEmpty) return false;
    return floodedSpaces.contains(_spaceNumberForProgress(progress));
  }

  bool isTunnelProgress(int progress) {
    if (progress <= 0 || tunnelSpaces.isEmpty) return false;
    return tunnelSpaces.contains(_spaceNumberForProgress(progress));
  }

  int aggressiveChevronsAtProgress(int progress) {
    if (progress <= 0 || aggressiveChevronSpaces.isEmpty) return 0;
    return aggressiveChevronSpaces[_spaceNumberForProgress(progress)] ?? 0;
  }

  String get cornersSummary =>
      corners.map((c) => '${c.speedLimit}').join(' • ');

  TrackSpace spaceForProgress(int progress) {
    final idx = ((progress - 1) % totalSpaces + totalSpaces) % totalSpaces;
    return spaces[idx];
  }

  int lapForProgress(int progress) {
    if (progress <= 0) return 1;
    return ((progress - 1) ~/ totalSpaces) + 1;
  }

  NextCornerInfo nextCornerInfo({
    required int progress,
    int? totalLaps,
  }) {
    final laps = totalLaps ?? defaultLaps;
    final finishProgress = laps * totalSpaces;
    if (progress >= finishProgress) {
      return const NextCornerInfo(
        corner: null,
        spacesBeforeCorner: 0,
        markerProgressList: [],
      );
    }

    final markers = <int>[];
    for (var p = progress; p < finishProgress; p++) {
      if (p > 0) {
        final spaceNum = ((p - 1) % totalSpaces) + 1;
        for (final corner in corners) {
          if (corner.afterSpaceNumber == spaceNum) {
            return NextCornerInfo(
              corner: corner,
              spacesBeforeCorner: markers.length,
              markerProgressList: markers,
            );
          }
        }
      }
      markers.add(p + 1);
    }

    return NextCornerInfo(
      corner: null,
      spacesBeforeCorner: markers.length,
      markerProgressList: markers,
    );
  }

  List<CrossedCornerEvent> crossedCorners({
    required int fromProgress,
    required int toProgress,
    int? totalLaps,
  }) {
    if (toProgress <= fromProgress) return const [];
    final laps = totalLaps ?? defaultLaps;
    final finishProgress = laps * totalSpaces;
    final crossed = <CrossedCornerEvent>[];

    for (var p = fromProgress; p < toProgress; p++) {
      if (p >= finishProgress) break;
      if (p <= 0) continue;

      final spaceNum = ((p - 1) % totalSpaces) + 1;
      for (final corner in corners) {
        if (corner.afterSpaceNumber == spaceNum) {
          crossed.add(
            CrossedCornerEvent(
              corner: corner,
              spaceBeforeCornerProgress: p,
            ),
          );
        }
      }
    }
    return crossed;
  }

  static List<TrackSpace> _buildSpaces(
    List<TrackSegmentSpec> segments,
    double imageAspectRatio,
  ) {
    final result = <TrackSpace>[];
    var spaceIdx = 0;

    for (final seg in segments) {
      final rawPts = seg.points;
      final pts = _smoothSplinePoints(rawPts);
      final cumLen = <double>[0.0];
      var totalLen = 0.0;

      for (var i = 0; i < pts.length - 1; i++) {
        final dx = (pts[i + 1].dx - pts[i].dx) * imageAspectRatio;
        final dy = pts[i + 1].dy - pts[i].dy;
        totalLen += math.sqrt(dx * dx + dy * dy);
        cumLen.add(totalLen);
      }

      Offset sampleAt(double targetDist) {
        final d = targetDist.clamp(0.0, totalLen);
        for (var i = 0; i < pts.length - 1; i++) {
          if (d <= cumLen[i + 1] || i == pts.length - 2) {
            final segLen = cumLen[i + 1] - cumLen[i];
            final t = segLen == 0 ? 0.0 : (d - cumLen[i]) / segLen;
            return Offset(
              pts[i].dx + (pts[i + 1].dx - pts[i].dx) * t,
              pts[i].dy + (pts[i + 1].dy - pts[i].dy) * t,
            );
          }
        }
        return pts.last;
      }

      for (var k = 0; k < seg.spaceCount; k++) {
        final dist = ((k + 0.5) / seg.spaceCount) * totalLen;
        final aheadDist = math.min(totalLen, dist + totalLen * 0.04);
        final behindDist = math.max(0.0, dist - totalLen * 0.04);
        final pos = sampleAt(dist);
        final p1 = sampleAt(behindDist);
        final p2 = sampleAt(aheadDist);
        final angle = math.atan2(
          p2.dy - p1.dy,
          (p2.dx - p1.dx) * imageAspectRatio,
        );
        final countdown = seg.countdownEnd + (seg.spaceCount - 1 - k);

        result.add(
          TrackSpace(
            index: spaceIdx,
            spaceNumber: spaceIdx + 1,
            position: pos,
            angle: angle,
            distanceToNextCorner: countdown,
            nextCornerSpeedLimit: seg.nextCornerSpeedLimit,
            imageAspectRatio: imageAspectRatio,
          ),
        );
        spaceIdx++;
      }
    }

    return result;
  }

  /// Lisse une polyligne par spline Catmull-Rom pour suivre fidèlement les virages.
  static List<Offset> _smoothSplinePoints(List<Offset> pts) {
    if (pts.length < 3) return pts;
    final out = <Offset>[];
    const subdivisions = 6;
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i == 0 ? pts[0] : pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : pts[pts.length - 1];
      for (var s = 0; s < subdivisions; s++) {
        final t = s / subdivisions;
        final t2 = t * t;
        final t3 = t2 * t;
        final x = 0.5 *
            ((2 * p1.dx) +
                (-p0.dx + p2.dx) * t +
                (2 * p0.dx - 5 * p1.dx + 4 * p2.dx - p3.dx) * t2 +
                (-p0.dx + 3 * p1.dx - 3 * p2.dx + p3.dx) * t3);
        final y = 0.5 *
            ((2 * p1.dy) +
                (-p0.dy + p2.dy) * t +
                (2 * p0.dy - 5 * p1.dy + 4 * p2.dy - p3.dy) * t2 +
                (-p0.dy + 3 * p1.dy - 3 * p2.dy + p3.dy) * t3);
        out.add(Offset(x.clamp(0.0, 1.0), y.clamp(0.0, 1.0)));
      }
    }
    out.add(pts.last);
    return out;
  }
}

/// Catalogue officiel des 10 circuits Heat disponibles dans l'application.
class TrackCatalog {
  TrackCatalog._();

  static final TrackConfig deutschland = TrackConfig(
    id: 'deutschland',
    name: 'Deutschland',
    countryLabel: 'ALLEMAGNE — DEUTSCHLAND',
    assetPath: 'assets/images/tracks/deutschland.jpg',
    imageAspectRatio: 2048 / 1398,
    totalSpaces: 62,
    defaultLaps: 2,
    engineHeatCount: 5,
    stressCount: 3,
    corners: const [
      TrackCorner(
        id: 1,
        name: 'Virage 1 (Épingle Nord-Ouest)',
        afterSpaceNumber: 11,
        speedLimit: 5,
        linePosition: Offset(0.078, 0.235),
      ),
      TrackCorner(
        id: 2,
        name: 'Virage 2 (Entrée Chicane)',
        afterSpaceNumber: 23,
        speedLimit: 2,
        linePosition: Offset(0.526, 0.185),
        chicaneGroupId: 'de_c1',
      ),
      TrackCorner(
        id: 3,
        name: 'Virage 3 (Sortie Chicane)',
        afterSpaceNumber: 24,
        speedLimit: 2,
        linePosition: Offset(0.578, 0.180),
        chicaneGroupId: 'de_c1',
        isChicaneExit: true,
        isPressDefault: true,
      ),
      TrackCorner(
        id: 4,
        name: 'Virage 4 (Courbe Sud-Est)',
        afterSpaceNumber: 37,
        speedLimit: 6,
        linePosition: Offset(0.870, 0.835),
      ),
      TrackCorner(
        id: 5,
        name: 'Virage 5 (Épingle Sud)',
        afterSpaceNumber: 45,
        speedLimit: 4,
        linePosition: Offset(0.520, 0.840),
        isPressDefault: true,
      ),
      TrackCorner(
        id: 6,
        name: 'Virage 6 (Retour Ligne Droite)',
        afterSpaceNumber: 52,
        speedLimit: 4,
        linePosition: Offset(0.790, 0.705),
      ),
    ],
    segments: const [
      TrackSegmentSpec(
        spaceCount: 11,
        nextCornerSpeedLimit: 5,
        countdownEnd: 0,
        points: [
          Offset(0.457, 0.470),
          Offset(0.325, 0.479),
          Offset(0.210, 0.460),
          Offset(0.112, 0.368),
          Offset(0.078, 0.235),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 12,
        nextCornerSpeedLimit: 2,
        countdownEnd: 0,
        points: [
          Offset(0.078, 0.235),
          Offset(0.092, 0.138),
          Offset(0.165, 0.098),
          Offset(0.300, 0.112),
          Offset(0.440, 0.148),
          Offset(0.526, 0.185),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 1,
        nextCornerSpeedLimit: 2,
        countdownEnd: 0,
        points: [
          Offset(0.526, 0.185),
          Offset(0.578, 0.180),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 13,
        nextCornerSpeedLimit: 6,
        countdownEnd: 0,
        points: [
          Offset(0.578, 0.180),
          Offset(0.670, 0.270),
          Offset(0.780, 0.390),
          Offset(0.840, 0.495),
          Offset(0.870, 0.625),
          Offset(0.882, 0.755),
          Offset(0.870, 0.835),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 8,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.870, 0.835),
          Offset(0.818, 0.885),
          Offset(0.680, 0.903),
          Offset(0.562, 0.893),
          Offset(0.520, 0.840),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 7,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.520, 0.840),
          Offset(0.515, 0.765),
          Offset(0.560, 0.708),
          Offset(0.655, 0.728),
          Offset(0.745, 0.742),
          Offset(0.790, 0.700),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 10,
        nextCornerSpeedLimit: 5,
        countdownEnd: 11,
        points: [
          Offset(0.790, 0.700),
          Offset(0.805, 0.618),
          Offset(0.768, 0.548),
          Offset(0.685, 0.495),
          Offset(0.585, 0.468),
          Offset(0.457, 0.470),
        ],
      ),
    ],
  );

  static final TrackConfig usa = TrackConfig(
    id: 'usa',
    name: 'USA',
    countryLabel: 'ÉTATS-UNIS — USA',
    assetPath: 'assets/images/tracks/usa.jpg',
    imageAspectRatio: 2048 / 1414,
    totalSpaces: 69,
    defaultLaps: 2,
    engineHeatCount: 6,
    stressCount: 3,
    corners: const [
      TrackCorner(
        id: 1,
        name: 'Virage 1 (Sud-Est)',
        afterSpaceNumber: 11,
        speedLimit: 7,
        linePosition: Offset(0.935, 0.835),
      ),
      TrackCorner(
        id: 2,
        name: 'Virage 2 (Sud-Ouest)',
        afterSpaceNumber: 32,
        speedLimit: 3,
        linePosition: Offset(0.085, 0.845),
        isPressDefault: true,
      ),
      TrackCorner(
        id: 3,
        name: 'Virage 3 (Nord)',
        afterSpaceNumber: 48,
        speedLimit: 3,
        linePosition: Offset(0.465, 0.115),
      ),
      TrackCorner(
        id: 4,
        name: 'Virage 4 (Épingle Intérieure)',
        afterSpaceNumber: 56,
        speedLimit: 2,
        linePosition: Offset(0.365, 0.565),
        isPressDefault: true,
      ),
    ],
    segments: const [
      TrackSegmentSpec(
        spaceCount: 11,
        nextCornerSpeedLimit: 7,
        countdownEnd: 0,
        points: [
          Offset(0.745, 0.255),
          Offset(0.845, 0.295),
          Offset(0.910, 0.420),
          Offset(0.935, 0.630),
          Offset(0.935, 0.835),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 21,
        nextCornerSpeedLimit: 3,
        countdownEnd: 0,
        points: [
          Offset(0.935, 0.835),
          Offset(0.840, 0.895),
          Offset(0.550, 0.890),
          Offset(0.250, 0.885),
          Offset(0.085, 0.845),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 16,
        nextCornerSpeedLimit: 3,
        countdownEnd: 0,
        points: [
          Offset(0.085, 0.845),
          Offset(0.075, 0.745),
          Offset(0.180, 0.650),
          Offset(0.275, 0.490),
          Offset(0.365, 0.270),
          Offset(0.465, 0.115),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 8,
        nextCornerSpeedLimit: 2,
        countdownEnd: 0,
        points: [
          Offset(0.465, 0.115),
          Offset(0.515, 0.175),
          Offset(0.475, 0.300),
          Offset(0.390, 0.445),
          Offset(0.365, 0.565),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 13,
        nextCornerSpeedLimit: 7,
        countdownEnd: 11,
        points: [
          Offset(0.365, 0.565),
          Offset(0.405, 0.610),
          Offset(0.475, 0.520),
          Offset(0.560, 0.345),
          Offset(0.640, 0.255),
          Offset(0.745, 0.255),
        ],
      ),
    ],
  );

  static final TrackConfig france = TrackConfig(
    id: 'france',
    name: 'France',
    countryLabel: 'FRANCE',
    assetPath: 'assets/images/tracks/france.jpg',
    imageAspectRatio: 2048 / 1386,
    totalSpaces: 60,
    defaultLaps: 2,
    engineHeatCount: 6,
    stressCount: 3,
    corners: const [
      TrackCorner(
        id: 1,
        name: 'Virage 1 (Ouest)',
        afterSpaceNumber: 12,
        speedLimit: 5,
        linePosition: Offset(0.095, 0.455),
      ),
      TrackCorner(
        id: 2,
        name: 'Virage 2 (Épingle Nord)',
        afterSpaceNumber: 19,
        speedLimit: 2,
        linePosition: Offset(0.395, 0.165),
        isPressDefault: true,
      ),
      TrackCorner(
        id: 3,
        name: 'Virage 3 (Boucle Centrale)',
        afterSpaceNumber: 26,
        speedLimit: 4,
        linePosition: Offset(0.305, 0.565),
      ),
      TrackCorner(
        id: 4,
        name: 'Virage 4 (Nord-Est)',
        afterSpaceNumber: 38,
        speedLimit: 3,
        linePosition: Offset(0.605, 0.125),
        isPressDefault: true,
      ),
      TrackCorner(
        id: 5,
        name: 'Virage 5 (Est)',
        afterSpaceNumber: 46,
        speedLimit: 4,
        linePosition: Offset(0.910, 0.425),
      ),
    ],
    segments: const [
      TrackSegmentSpec(
        spaceCount: 12,
        nextCornerSpeedLimit: 5,
        countdownEnd: 0,
        points: [
          Offset(0.495, 0.855),
          Offset(0.340, 0.830),
          Offset(0.200, 0.720),
          Offset(0.115, 0.575),
          Offset(0.095, 0.455),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 7,
        nextCornerSpeedLimit: 2,
        countdownEnd: 0,
        points: [
          Offset(0.095, 0.455),
          Offset(0.115, 0.350),
          Offset(0.245, 0.275),
          Offset(0.395, 0.165),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 7,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.395, 0.165),
          Offset(0.435, 0.220),
          Offset(0.355, 0.370),
          Offset(0.305, 0.565),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 12,
        nextCornerSpeedLimit: 3,
        countdownEnd: 0,
        points: [
          Offset(0.305, 0.565),
          Offset(0.360, 0.630),
          Offset(0.475, 0.570),
          Offset(0.555, 0.365),
          Offset(0.575, 0.180),
          Offset(0.605, 0.125),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 8,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.605, 0.125),
          Offset(0.695, 0.130),
          Offset(0.750, 0.265),
          Offset(0.830, 0.370),
          Offset(0.910, 0.425),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 14,
        nextCornerSpeedLimit: 5,
        countdownEnd: 12,
        points: [
          Offset(0.910, 0.425),
          Offset(0.910, 0.545),
          Offset(0.805, 0.680),
          Offset(0.675, 0.800),
          Offset(0.495, 0.855),
        ],
      ),
    ],
  );

  static final TrackConfig greatBritain = TrackConfig(
    id: 'great_britain',
    name: 'Great Britain',
    countryLabel: 'GRANDE-BRETAGNE — GREAT BRITAIN',
    assetPath: 'assets/images/tracks/great_britain.jpg',
    imageAspectRatio: 2048 / 1430,
    totalSpaces: 63,
    defaultLaps: 2,
    engineHeatCount: 6,
    stressCount: 3,
    corners: const [
      TrackCorner(
        id: 1,
        name: 'Virage 1 (Nord-Est)',
        afterSpaceNumber: 15,
        speedLimit: 10,
        linePosition: Offset(0.880, 0.115),
      ),
      TrackCorner(
        id: 2,
        name: 'Virage 2 (Sud-Est)',
        afterSpaceNumber: 30,
        speedLimit: 9,
        linePosition: Offset(0.720, 0.885),
      ),
      TrackCorner(
        id: 3,
        name: 'Virage 3 (Épingle Est)',
        afterSpaceNumber: 37,
        speedLimit: 5,
        linePosition: Offset(0.700, 0.475),
        isPressDefault: true,
      ),
      TrackCorner(
        id: 4,
        name: 'Virage 4 (Centre)',
        afterSpaceNumber: 43,
        speedLimit: 4,
        linePosition: Offset(0.415, 0.480),
      ),
      TrackCorner(
        id: 5,
        name: 'Virage 5 (Sud)',
        afterSpaceNumber: 48,
        speedLimit: 3,
        linePosition: Offset(0.580, 0.720),
        isPressDefault: true,
      ),
    ],
    aggressiveChevronSpaces: const {37: 1, 43: 1, 48: 1},
    segments: const [
      TrackSegmentSpec(
        spaceCount: 15,
        nextCornerSpeedLimit: 10,
        countdownEnd: 0,
        points: [
          Offset(0.305, 0.255),
          Offset(0.355, 0.130),
          Offset(0.560, 0.090),
          Offset(0.770, 0.090),
          Offset(0.880, 0.115),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 15,
        nextCornerSpeedLimit: 9,
        countdownEnd: 0,
        points: [
          Offset(0.880, 0.115),
          Offset(0.945, 0.220),
          Offset(0.940, 0.480),
          Offset(0.885, 0.760),
          Offset(0.720, 0.885),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 7,
        nextCornerSpeedLimit: 5,
        countdownEnd: 0,
        points: [
          Offset(0.720, 0.885),
          Offset(0.655, 0.760),
          Offset(0.665, 0.580),
          Offset(0.700, 0.475),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 6,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.700, 0.475),
          Offset(0.625, 0.410),
          Offset(0.500, 0.440),
          Offset(0.415, 0.480),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 5,
        nextCornerSpeedLimit: 3,
        countdownEnd: 0,
        points: [
          Offset(0.415, 0.480),
          Offset(0.440, 0.620),
          Offset(0.560, 0.660),
          Offset(0.580, 0.720),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 15,
        nextCornerSpeedLimit: 10,
        countdownEnd: 15,
        points: [
          Offset(0.580, 0.720),
          Offset(0.545, 0.820),
          Offset(0.380, 0.770),
          Offset(0.270, 0.570),
          Offset(0.270, 0.360),
          Offset(0.305, 0.255),
        ],
      ),
    ],
  );

  static final TrackConfig italia = TrackConfig(
    id: 'italia',
    name: 'Italia',
    countryLabel: 'ITALIE — ITALIA',
    assetPath: 'assets/images/tracks/italia.jpg',
    imageAspectRatio: 2048 / 1408,
    totalSpaces: 54,
    defaultLaps: 3,
    engineHeatCount: 6,
    stressCount: 3,
    corners: const [
      TrackCorner(
        id: 1,
        name: 'Virage 1 (Sud-Est)',
        afterSpaceNumber: 10,
        speedLimit: 5,
        linePosition: Offset(0.585, 0.875),
      ),
      TrackCorner(
        id: 2,
        name: 'Virage 2 (Épingle Village)',
        afterSpaceNumber: 19,
        speedLimit: 2,
        linePosition: Offset(0.440, 0.390),
        isPressDefault: true,
      ),
      TrackCorner(
        id: 3,
        name: 'Virage 3 (Sud-Ouest)',
        afterSpaceNumber: 26,
        speedLimit: 3,
        linePosition: Offset(0.405, 0.845),
        isPressDefault: true,
      ),
    ],
    segments: const [
      TrackSegmentSpec(
        spaceCount: 10,
        nextCornerSpeedLimit: 5,
        countdownEnd: 0,
        points: [
          Offset(0.770, 0.415),
          Offset(0.785, 0.565),
          Offset(0.700, 0.760),
          Offset(0.585, 0.875),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 9,
        nextCornerSpeedLimit: 2,
        countdownEnd: 0,
        points: [
          Offset(0.585, 0.875),
          Offset(0.490, 0.810),
          Offset(0.465, 0.595),
          Offset(0.440, 0.390),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 7,
        nextCornerSpeedLimit: 3,
        countdownEnd: 0,
        points: [
          Offset(0.440, 0.390),
          Offset(0.360, 0.410),
          Offset(0.385, 0.625),
          Offset(0.405, 0.845),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 28,
        nextCornerSpeedLimit: 5,
        countdownEnd: 10,
        points: [
          Offset(0.405, 0.845),
          Offset(0.305, 0.835),
          Offset(0.245, 0.575),
          Offset(0.235, 0.285),
          Offset(0.355, 0.125),
          Offset(0.560, 0.105),
          Offset(0.715, 0.220),
          Offset(0.770, 0.415),
        ],
      ),
    ],
  );

  static final TrackConfig mexico = TrackConfig(
    id: 'mexico',
    name: 'México',
    countryLabel: 'MEXIQUE — MÉXICO',
    assetPath: 'assets/images/tracks/mexico.jpg',
    imageAspectRatio: 2048 / 1390,
    totalSpaces: 60,
    defaultLaps: 3,
    engineHeatCount: 6,
    stressCount: 2,
    corners: const [
      TrackCorner(
        id: 1,
        name: 'Virage 1 (Chicane Ouest 1)',
        afterSpaceNumber: 14,
        speedLimit: 7,
        linePosition: Offset(0.140, 0.410),
        chicaneGroupId: 'mx_c1',
      ),
      TrackCorner(
        id: 2,
        name: 'Virage 2 (Chicane Ouest 2)',
        afterSpaceNumber: 18,
        speedLimit: 7,
        linePosition: Offset(0.165, 0.195),
        chicaneGroupId: 'mx_c1',
        isChicaneExit: true,
        isPressDefault: true,
      ),
      TrackCorner(
        id: 3,
        name: 'Virage 3 (Nord-Est)',
        afterSpaceNumber: 37,
        speedLimit: 6,
        linePosition: Offset(0.910, 0.140),
      ),
      TrackCorner(
        id: 4,
        name: 'Virage 4 (Épingle Est)',
        afterSpaceNumber: 43,
        speedLimit: 4,
        linePosition: Offset(0.760, 0.515),
        isPressDefault: true,
      ),
      TrackCorner(
        id: 5,
        name: 'Virage 5 (Sud-Est)',
        afterSpaceNumber: 51,
        speedLimit: 2,
        linePosition: Offset(0.855, 0.900),
      ),
    ],
    aggressiveChevronSpaces: const {14: 1, 43: 1},
    segments: const [
      TrackSegmentSpec(
        spaceCount: 14,
        nextCornerSpeedLimit: 7,
        countdownEnd: 0,
        points: [
          Offset(0.490, 0.880),
          Offset(0.285, 0.855),
          Offset(0.115, 0.725),
          Offset(0.080, 0.535),
          Offset(0.140, 0.410),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 4,
        nextCornerSpeedLimit: 7,
        countdownEnd: 0,
        points: [
          Offset(0.140, 0.410),
          Offset(0.085, 0.250),
          Offset(0.165, 0.195),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 19,
        nextCornerSpeedLimit: 6,
        countdownEnd: 0,
        points: [
          Offset(0.165, 0.195),
          Offset(0.255, 0.275),
          Offset(0.455, 0.345),
          Offset(0.675, 0.280),
          Offset(0.825, 0.110),
          Offset(0.910, 0.140),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 6,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.910, 0.140),
          Offset(0.875, 0.265),
          Offset(0.770, 0.375),
          Offset(0.760, 0.515),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 8,
        nextCornerSpeedLimit: 2,
        countdownEnd: 0,
        points: [
          Offset(0.760, 0.515),
          Offset(0.885, 0.650),
          Offset(0.935, 0.815),
          Offset(0.855, 0.900),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 9,
        nextCornerSpeedLimit: 7,
        countdownEnd: 14,
        points: [
          Offset(0.855, 0.900),
          Offset(0.720, 0.905),
          Offset(0.585, 0.890),
          Offset(0.490, 0.880),
        ],
      ),
    ],
  );

  static final TrackConfig japan = TrackConfig(
    id: 'japan',
    name: 'Japan',
    countryLabel: 'JAPON — JAPAN',
    assetPath: 'assets/images/tracks/japan.jpg',
    imageAspectRatio: 2048 / 1372,
    totalSpaces: 60,
    defaultLaps: 2,
    engineHeatCount: 7,
    stressCount: 3,
    corners: const [
      TrackCorner(
        id: 1,
        name: 'Virage 1 (Chicane Est 1)',
        afterSpaceNumber: 8,
        speedLimit: 4,
        linePosition: Offset(0.935, 0.618),
        chicaneGroupId: 'jp_c1',
      ),
      TrackCorner(
        id: 2,
        name: 'Virage 2 (Chicane Est 2)',
        afterSpaceNumber: 10,
        speedLimit: 4,
        linePosition: Offset(0.818, 0.515),
        chicaneGroupId: 'jp_c1',
        isChicaneExit: true,
        isPressDefault: true,
      ),
      TrackCorner(
        id: 3,
        name: 'Virage 3 (Nord-Est)',
        afterSpaceNumber: 16,
        speedLimit: 2,
        linePosition: Offset(0.912, 0.105),
      ),
      TrackCorner(
        id: 4,
        name: 'Virage 4 (Sud-Ouest)',
        afterSpaceNumber: 43,
        speedLimit: 5,
        linePosition: Offset(0.072, 0.708),
        isPressDefault: true,
      ),
      TrackCorner(
        id: 5,
        name: 'Virage 5 (Nord-Ouest)',
        afterSpaceNumber: 50,
        speedLimit: 3,
        linePosition: Offset(0.260, 0.238),
      ),
    ],
    floodedSpaces: const {6, 7, 8, 9, 10, 14, 15, 16, 41, 42, 43, 49, 50},
    aggressiveChevronSpaces: const {8: 1, 16: 1},
    segments: const [
      TrackSegmentSpec(
        spaceCount: 8,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.502, 0.515),
          Offset(0.625, 0.548),
          Offset(0.735, 0.652),
          Offset(0.845, 0.698),
          Offset(0.922, 0.672),
          Offset(0.935, 0.618),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 2,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.935, 0.618),
          Offset(0.925, 0.548),
          Offset(0.865, 0.515),
          Offset(0.818, 0.515),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 6,
        nextCornerSpeedLimit: 2,
        countdownEnd: 0,
        points: [
          Offset(0.818, 0.515),
          Offset(0.805, 0.375),
          Offset(0.865, 0.255),
          Offset(0.945, 0.185),
          Offset(0.912, 0.105),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 27,
        nextCornerSpeedLimit: 5,
        countdownEnd: 0,
        points: [
          Offset(0.912, 0.105),
          Offset(0.895, 0.055),
          Offset(0.765, 0.105),
          Offset(0.635, 0.175),
          Offset(0.590, 0.285),
          Offset(0.578, 0.425),
          Offset(0.558, 0.585),
          Offset(0.518, 0.755),
          Offset(0.445, 0.855),
          Offset(0.305, 0.895),
          Offset(0.155, 0.885),
          Offset(0.080, 0.810),
          Offset(0.072, 0.708),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 7,
        nextCornerSpeedLimit: 3,
        countdownEnd: 0,
        points: [
          Offset(0.072, 0.708),
          Offset(0.095, 0.605),
          Offset(0.155, 0.515),
          Offset(0.185, 0.395),
          Offset(0.195, 0.295),
          Offset(0.232, 0.242),
          Offset(0.260, 0.238),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 10,
        nextCornerSpeedLimit: 4,
        countdownEnd: 8,
        points: [
          Offset(0.260, 0.238),
          Offset(0.310, 0.275),
          Offset(0.335, 0.385),
          Offset(0.375, 0.465),
          Offset(0.440, 0.492),
          Offset(0.502, 0.515),
        ],
      ),
    ],
  );

  static final TrackConfig nederland = TrackConfig(
    id: 'nederland',
    name: 'Nederland',
    countryLabel: 'PAYS-BAS — NEDERLAND',
    assetPath: 'assets/images/tracks/nederland.jpg',
    imageAspectRatio: 2048 / 1410,
    totalSpaces: 55,
    defaultLaps: 3,
    engineHeatCount: 6,
    stressCount: 3,
    corners: const [
      TrackCorner(
        id: 1,
        name: 'Virage 1 (Ouest)',
        afterSpaceNumber: 9,
        speedLimit: 5,
        linePosition: Offset(0.095, 0.560),
        chicaneGroupId: 'nl_c1',
      ),
      TrackCorner(
        id: 2,
        name: 'Virage 2 (Chicane Nord-Ouest)',
        afterSpaceNumber: 13,
        speedLimit: 5,
        linePosition: Offset(0.175, 0.365),
        chicaneGroupId: 'nl_c1',
        isChicaneExit: true,
        isPressDefault: true,
      ),
      TrackCorner(
        id: 3,
        name: 'Virage 3 (Nord-Ouest)',
        afterSpaceNumber: 17,
        speedLimit: 3,
        linePosition: Offset(0.185, 0.160),
      ),
      TrackCorner(
        id: 4,
        name: 'Virage 4 (Centre)',
        afterSpaceNumber: 27,
        speedLimit: 8,
        linePosition: Offset(0.580, 0.355),
        isPressDefault: true,
      ),
      TrackCorner(
        id: 5,
        name: 'Virage 5 (Nord-Est)',
        afterSpaceNumber: 35,
        speedLimit: 4,
        linePosition: Offset(0.900, 0.125),
      ),
    ],
    aggressiveChevronSpaces: const {9: 1, 35: 1},
    segments: const [
      TrackSegmentSpec(
        spaceCount: 9,
        nextCornerSpeedLimit: 5,
        countdownEnd: 0,
        points: [
          Offset(0.355, 0.905),
          Offset(0.210, 0.855),
          Offset(0.115, 0.700),
          Offset(0.095, 0.560),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 4,
        nextCornerSpeedLimit: 5,
        countdownEnd: 0,
        points: [
          Offset(0.095, 0.560),
          Offset(0.115, 0.440),
          Offset(0.175, 0.365),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 4,
        nextCornerSpeedLimit: 3,
        countdownEnd: 0,
        points: [
          Offset(0.175, 0.365),
          Offset(0.160, 0.250),
          Offset(0.185, 0.160),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 10,
        nextCornerSpeedLimit: 8,
        countdownEnd: 0,
        points: [
          Offset(0.185, 0.160),
          Offset(0.335, 0.170),
          Offset(0.490, 0.295),
          Offset(0.580, 0.355),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 8,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.580, 0.355),
          Offset(0.690, 0.245),
          Offset(0.815, 0.120),
          Offset(0.900, 0.125),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 20,
        nextCornerSpeedLimit: 5,
        countdownEnd: 9,
        points: [
          Offset(0.900, 0.125),
          Offset(0.925, 0.260),
          Offset(0.815, 0.520),
          Offset(0.675, 0.765),
          Offset(0.520, 0.895),
          Offset(0.355, 0.905),
        ],
      ),
    ],
  );

  static final TrackConfig southAfrica = TrackConfig(
    id: 'south_africa',
    name: 'South Africa',
    countryLabel: 'AFRIQUE DU SUD — SOUTH AFRICA',
    assetPath: 'assets/images/tracks/south_africa.jpg',
    imageAspectRatio: 2048 / 1362,
    totalSpaces: 71,
    defaultLaps: 2,
    engineHeatCount: 7,
    stressCount: 3,
    corners: const [
      TrackCorner(
        id: 1,
        name: 'Virage 1 (Sud-Ouest)',
        afterSpaceNumber: 11,
        speedLimit: 4,
        linePosition: Offset(0.080, 0.795),
      ),
      TrackCorner(
        id: 2,
        name: 'Virage 2 (Ouest)',
        afterSpaceNumber: 18,
        speedLimit: 3,
        linePosition: Offset(0.215, 0.420),
      ),
      TrackCorner(
        id: 3,
        name: 'Virage 3 (Centre)',
        afterSpaceNumber: 24,
        speedLimit: 2,
        linePosition: Offset(0.440, 0.655),
        isPressDefault: true,
      ),
      TrackCorner(
        id: 4,
        name: 'Virage 4 (Nord)',
        afterSpaceNumber: 36,
        speedLimit: 6,
        linePosition: Offset(0.390, 0.120),
      ),
      TrackCorner(
        id: 5,
        name: 'Virage 5 (Épingle Basse)',
        afterSpaceNumber: 45,
        speedLimit: 5,
        linePosition: Offset(0.595, 0.695),
        isPressDefault: true,
      ),
      TrackCorner(
        id: 6,
        name: 'Virage 6 (Nord-Est)',
        afterSpaceNumber: 53,
        speedLimit: 2,
        linePosition: Offset(0.840, 0.255),
      ),
      TrackCorner(
        id: 7,
        name: 'Virage 7 (Sud-Est)',
        afterSpaceNumber: 61,
        speedLimit: 4,
        linePosition: Offset(0.910, 0.795),
      ),
    ],
    segments: const [
      TrackSegmentSpec(
        spaceCount: 11,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.540, 0.905),
          Offset(0.330, 0.915),
          Offset(0.140, 0.900),
          Offset(0.080, 0.795),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 7,
        nextCornerSpeedLimit: 3,
        countdownEnd: 0,
        points: [
          Offset(0.080, 0.795),
          Offset(0.085, 0.595),
          Offset(0.155, 0.435),
          Offset(0.215, 0.420),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 6,
        nextCornerSpeedLimit: 2,
        countdownEnd: 0,
        points: [
          Offset(0.215, 0.420),
          Offset(0.315, 0.560),
          Offset(0.415, 0.680),
          Offset(0.440, 0.655),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 12,
        nextCornerSpeedLimit: 6,
        countdownEnd: 0,
        points: [
          Offset(0.440, 0.655),
          Offset(0.420, 0.560),
          Offset(0.285, 0.340),
          Offset(0.295, 0.145),
          Offset(0.390, 0.120),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 9,
        nextCornerSpeedLimit: 5,
        countdownEnd: 0,
        points: [
          Offset(0.390, 0.120),
          Offset(0.515, 0.170),
          Offset(0.560, 0.380),
          Offset(0.535, 0.595),
          Offset(0.595, 0.695),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 8,
        nextCornerSpeedLimit: 2,
        countdownEnd: 0,
        points: [
          Offset(0.595, 0.695),
          Offset(0.680, 0.600),
          Offset(0.700, 0.340),
          Offset(0.785, 0.215),
          Offset(0.840, 0.255),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 8,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.840, 0.255),
          Offset(0.865, 0.440),
          Offset(0.925, 0.640),
          Offset(0.910, 0.795),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 10,
        nextCornerSpeedLimit: 4,
        countdownEnd: 11,
        points: [
          Offset(0.910, 0.795),
          Offset(0.845, 0.885),
          Offset(0.700, 0.905),
          Offset(0.540, 0.905),
        ],
      ),
    ],
  );

  static final TrackConfig espana = TrackConfig(
    id: 'espana',
    name: 'España',
    countryLabel: 'ESPAGNE — ESPAÑA',
    assetPath: 'assets/images/tracks/espana.jpg',
    imageAspectRatio: 2048 / 1374,
    totalSpaces: 109,
    defaultLaps: 1,
    engineHeatCount: 6,
    stressCount: 3,
    corners: const [
      TrackCorner(
        id: 1,
        name: 'Virage 1 (Sud-Ouest)',
        afterSpaceNumber: 11,
        speedLimit: 5,
        linePosition: Offset(0.200, 0.880),
      ),
      TrackCorner(
        id: 2,
        name: 'Virage 2 (Ouest)',
        afterSpaceNumber: 16,
        speedLimit: 4,
        linePosition: Offset(0.130, 0.575),
      ),
      TrackCorner(
        id: 3,
        name: 'Virage 3 (Nord-Ouest)',
        afterSpaceNumber: 30,
        speedLimit: 2,
        linePosition: Offset(0.080, 0.240),
      ),
      TrackCorner(
        id: 4,
        name: 'Virage 4 (Nord-Est)',
        afterSpaceNumber: 50,
        speedLimit: 5,
        linePosition: Offset(0.880, 0.145),
        isPressDefault: true,
      ),
      TrackCorner(
        id: 5,
        name: 'Virage 5 (Épingle Haute)',
        afterSpaceNumber: 65,
        speedLimit: 4,
        linePosition: Offset(0.560, 0.245),
      ),
      TrackCorner(
        id: 6,
        name: 'Virage 6 (Épingle Centrale)',
        afterSpaceNumber: 77,
        speedLimit: 2,
        linePosition: Offset(0.215, 0.640),
      ),
      TrackCorner(
        id: 7,
        name: 'Virage 7 (Sud-Centre)',
        afterSpaceNumber: 83,
        speedLimit: 3,
        linePosition: Offset(0.520, 0.720),
        chicaneGroupId: 'es_c1',
      ),
      TrackCorner(
        id: 8,
        name: 'Virage 8 (Chicane Basse)',
        afterSpaceNumber: 86,
        speedLimit: 4,
        linePosition: Offset(0.655, 0.695),
        chicaneGroupId: 'es_c1',
        isChicaneExit: true,
        isPressDefault: true,
      ),
      TrackCorner(
        id: 9,
        name: 'Virage 9 (Est Intérieur)',
        afterSpaceNumber: 89,
        speedLimit: 5,
        linePosition: Offset(0.740, 0.560),
      ),
      TrackCorner(
        id: 10,
        name: 'Virage 10 (Sud-Est)',
        afterSpaceNumber: 94,
        speedLimit: 3,
        linePosition: Offset(0.900, 0.740),
      ),
      TrackCorner(
        id: 11,
        name: 'Virage 11 (Dernier Virage)',
        afterSpaceNumber: 109,
        speedLimit: 5,
        linePosition: Offset(0.680, 0.920),
      ),
    ],
    tunnelSpaces: const {
      17, 18, 19, 20, 21, 22, 23, 24,
      52, 53, 54, 55, 56, 57, 58, 59,
      90, 91, 92, 93,
    },
    aggressiveChevronSpaces: const {83: 1, 94: 1},
    segments: const [
      TrackSegmentSpec(
        spaceCount: 11,
        nextCornerSpeedLimit: 5,
        countdownEnd: 0,
        points: [
          Offset(0.680, 0.920),
          Offset(0.440, 0.925),
          Offset(0.245, 0.915),
          Offset(0.200, 0.880),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 5,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.200, 0.880),
          Offset(0.145, 0.740),
          Offset(0.130, 0.575),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 14,
        nextCornerSpeedLimit: 2,
        countdownEnd: 0,
        points: [
          Offset(0.130, 0.575),
          Offset(0.220, 0.450),
          Offset(0.450, 0.415),
          Offset(0.640, 0.350),
          Offset(0.580, 0.255),
          Offset(0.320, 0.310),
          Offset(0.080, 0.285),
          Offset(0.080, 0.240),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 20,
        nextCornerSpeedLimit: 5,
        countdownEnd: 0,
        points: [
          Offset(0.080, 0.240),
          Offset(0.115, 0.145),
          Offset(0.450, 0.130),
          Offset(0.760, 0.105),
          Offset(0.880, 0.145),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 15,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.880, 0.145),
          Offset(0.920, 0.300),
          Offset(0.840, 0.435),
          Offset(0.670, 0.410),
          Offset(0.560, 0.245),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 12,
        nextCornerSpeedLimit: 2,
        countdownEnd: 0,
        points: [
          Offset(0.560, 0.245),
          Offset(0.630, 0.355),
          Offset(0.480, 0.565),
          Offset(0.280, 0.585),
          Offset(0.215, 0.640),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 6,
        nextCornerSpeedLimit: 3,
        countdownEnd: 0,
        points: [
          Offset(0.215, 0.640),
          Offset(0.260, 0.745),
          Offset(0.410, 0.740),
          Offset(0.520, 0.720),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 3,
        nextCornerSpeedLimit: 4,
        countdownEnd: 0,
        points: [
          Offset(0.520, 0.720),
          Offset(0.595, 0.770),
          Offset(0.655, 0.695),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 3,
        nextCornerSpeedLimit: 5,
        countdownEnd: 0,
        points: [
          Offset(0.655, 0.695),
          Offset(0.680, 0.610),
          Offset(0.740, 0.560),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 5,
        nextCornerSpeedLimit: 3,
        countdownEnd: 0,
        points: [
          Offset(0.740, 0.560),
          Offset(0.840, 0.635),
          Offset(0.900, 0.740),
        ],
      ),
      TrackSegmentSpec(
        spaceCount: 15,
        nextCornerSpeedLimit: 5,
        countdownEnd: 11,
        points: [
          Offset(0.900, 0.740),
          Offset(0.875, 0.870),
          Offset(0.765, 0.915),
          Offset(0.680, 0.920),
        ],
      ),
    ],
  );

  static final List<TrackConfig> all = [
    deutschland,
    usa,
    france,
    greatBritain,
    italia,
    mexico,
    japan,
    nederland,
    southAfrica,
    espana,
  ];
}

/// Alias de compatibilité vers le circuit Deutschland.
class DeutschlandTrack {
  DeutschlandTrack._();

  static String get name => TrackCatalog.deutschland.name;
  static int get totalSpaces => TrackCatalog.deutschland.totalSpaces;
  static int get defaultLaps => TrackCatalog.deutschland.defaultLaps;
  static int get engineHeatCount => TrackCatalog.deutschland.engineHeatCount;
  static int get stressCount => TrackCatalog.deutschland.stressCount;
  static double get imageAspectRatio => TrackCatalog.deutschland.imageAspectRatio;
  static List<TrackCorner> get corners => TrackCatalog.deutschland.corners;
  static List<TrackSpace> get spaces => TrackCatalog.deutschland.spaces;

  static TrackSpace spaceForProgress(int progress) =>
      TrackCatalog.deutschland.spaceForProgress(progress);

  static int lapForProgress(int progress) =>
      TrackCatalog.deutschland.lapForProgress(progress);

  static NextCornerInfo nextCornerInfo({
    required int progress,
    int totalLaps = 2,
  }) =>
      TrackCatalog.deutschland.nextCornerInfo(
        progress: progress,
        totalLaps: totalLaps,
      );

  static List<CrossedCornerEvent> crossedCorners({
    required int fromProgress,
    required int toProgress,
    int totalLaps = 2,
  }) =>
      TrackCatalog.deutschland.crossedCorners(
        fromProgress: fromProgress,
        toProgress: toProgress,
        totalLaps: totalLaps,
      );
}
