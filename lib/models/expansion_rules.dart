import 'dart:math';

import 'track_data.dart';

/// Effet de mise en place voiture d'un jeton Météo (p. 7 & 12).
enum WeatherCarSetupType {
  addStressToDeck,
  removeStressFromDeck,
  addHeatToEngine,
  removeHeatFromEngine,
  shuffleThreeHeatToDeck,
  placeThreeHeatToDiscard,
}

/// Effet appliqué aux secteurs portant le jeton État de la piste "Météo" (p. 7 & 12).
enum WeatherSectorEffectType {
  slipstreamPlusTwo,
  noSlipstream,
  coolingBonus,
  noCooling,
}

class WeatherToken {
  const WeatherToken({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.carSetup,
    required this.sectorEffect,
    required this.carSetupDescription,
    required this.sectorEffectDescription,
  });

  final String id;
  final String name;
  final String shortLabel;
  final WeatherCarSetupType carSetup;
  final WeatherSectorEffectType sectorEffect;
  final String carSetupDescription;
  final String sectorEffectDescription;

  String get description => '$carSetupDescription • Secteurs Météo : $sectorEffectDescription';

  /// Les 6 jetons Météo officiels (p. 7 & 12).
  static const List<WeatherToken> all = [
    WeatherToken(
      id: 'w_sunny_heat_cool',
      name: 'Soleil & Brise',
      shortLabel: '☀️ +1🔥 / ❄️+1',
      carSetup: WeatherCarSetupType.addHeatToEngine,
      sectorEffect: WeatherSectorEffectType.coolingBonus,
      carSetupDescription: '+1 Heat dans le moteur au départ',
      sectorEffectDescription: '+1 Refroidissement en Étape 5',
    ),
    WeatherToken(
      id: 'w_cloudy_stress_slip',
      name: 'Nuageux & Vent',
      shortLabel: '☁️ +1(+) / +2 Asp',
      carSetup: WeatherCarSetupType.addStressToDeck,
      sectorEffect: WeatherSectorEffectType.slipstreamPlusTwo,
      carSetupDescription: '+1 Stress dans la pioche au départ',
      sectorEffectDescription: '+2 cases en Aspiration',
    ),
    WeatherToken(
      id: 'w_rain_no_cool',
      name: 'Pluie Battante',
      shortLabel: '🌧️ -1🔥 / 🚫❄️',
      carSetup: WeatherCarSetupType.removeHeatFromEngine,
      sectorEffect: WeatherSectorEffectType.noCooling,
      carSetupDescription: '-1 Heat du moteur au départ',
      sectorEffectDescription: 'Aucun refroidissement autorisé',
    ),
    WeatherToken(
      id: 'w_storm_no_slip',
      name: 'Orage',
      shortLabel: '⛈️ -1(+) / 🚫Asp',
      carSetup: WeatherCarSetupType.removeStressFromDeck,
      sectorEffect: WeatherSectorEffectType.noSlipstream,
      carSetupDescription: '-1 Stress de la pioche au départ',
      sectorEffectDescription: 'Impossible de démarrer une Aspiration',
    ),
    WeatherToken(
      id: 'w_heatwave_3deck',
      name: 'Canicule',
      shortLabel: '🔥 3🔥→Pioche / 🚫❄️',
      carSetup: WeatherCarSetupType.shuffleThreeHeatToDeck,
      sectorEffect: WeatherSectorEffectType.noCooling,
      carSetupDescription: '3 cartes Heat mélangées dans la pioche',
      sectorEffectDescription: 'Aucun refroidissement autorisé',
    ),
    WeatherToken(
      id: 'w_wind_3discard',
      name: 'Grand Vent',
      shortLabel: '💨 3🔥→Déf. / +2 Asp',
      carSetup: WeatherCarSetupType.placeThreeHeatToDiscard,
      sectorEffect: WeatherSectorEffectType.slipstreamPlusTwo,
      carSetupDescription: '3 cartes Heat placées en défausse',
      sectorEffectDescription: '+2 cases en Aspiration',
    ),
  ];
}

/// Les 6 types de jetons État de la piste (12 jetons au total, p. 7 & 12).
enum RoadConditionType {
  speedPlusOne,
  speedMinusOne,
  overheat,
  sectorSlipstreamPlusOne,
  sectorHeatControl,
  sectorWeather,
}

class RoadConditionToken {
  const RoadConditionToken({
    required this.type,
    required this.shortLabel,
    required this.description,
    required this.isSectorModifier,
  });

  final RoadConditionType type;
  final String shortLabel;
  final String description;

  /// True si le jeton porte la flèche Secteur (modifie le secteur après le virage/chicane).
  final bool isSectorModifier;

  /// Paquet officiel de 12 jetons État de la piste (2 de chaque type).
  static const List<RoadConditionToken> officialDeck = [
    RoadConditionToken(
      type: RoadConditionType.speedPlusOne,
      shortLabel: '+1 Vit.',
      description: 'Virage : limite de vitesse +1 (obligatoire).',
      isSectorModifier: false,
    ),
    RoadConditionToken(
      type: RoadConditionType.speedPlusOne,
      shortLabel: '+1 Vit.',
      description: 'Virage : limite de vitesse +1 (obligatoire).',
      isSectorModifier: false,
    ),
    RoadConditionToken(
      type: RoadConditionType.speedMinusOne,
      shortLabel: '-1 Vit.',
      description: 'Virage : limite de vitesse -1 (obligatoire).',
      isSectorModifier: false,
    ),
    RoadConditionToken(
      type: RoadConditionType.speedMinusOne,
      shortLabel: '-1 Vit.',
      description: 'Virage : limite de vitesse -1 (obligatoire).',
      isSectorModifier: false,
    ),
    RoadConditionToken(
      type: RoadConditionType.overheat,
      shortLabel: '🔥+1',
      description: 'Surchauffe : +1 Heat à payer si vitesse > limite (obligatoire).',
      isSectorModifier: false,
    ),
    RoadConditionToken(
      type: RoadConditionType.overheat,
      shortLabel: '🔥+1',
      description: 'Surchauffe : +1 Heat à payer si vitesse > limite (obligatoire).',
      isSectorModifier: false,
    ),
    RoadConditionToken(
      type: RoadConditionType.sectorSlipstreamPlusOne,
      shortLabel: 'Sect.+1 Asp',
      description: 'Secteur : +1 case en Aspiration.',
      isSectorModifier: true,
    ),
    RoadConditionToken(
      type: RoadConditionType.sectorSlipstreamPlusOne,
      shortLabel: 'Sect.+1 Asp',
      description: 'Secteur : +1 case en Aspiration.',
      isSectorModifier: true,
    ),
    RoadConditionToken(
      type: RoadConditionType.sectorHeatControl,
      shortLabel: 'Boost 0🔥',
      description: 'Secteur Contrôle Heat : Boost gratuit (0 Heat).',
      isSectorModifier: true,
    ),
    RoadConditionToken(
      type: RoadConditionType.sectorHeatControl,
      shortLabel: 'Boost 0🔥',
      description: 'Secteur Contrôle Heat : Boost gratuit (0 Heat).',
      isSectorModifier: true,
    ),
    RoadConditionToken(
      type: RoadConditionType.sectorWeather,
      shortLabel: 'Sect. Météo',
      description: 'Secteur Météo : applique l\'effet du jeton Météo de la course.',
      isSectorModifier: true,
    ),
    RoadConditionToken(
      type: RoadConditionType.sectorWeather,
      shortLabel: 'Sect. Météo',
      description: 'Secteur Météo : applique l\'effet du jeton Météo de la course.',
      isSectorModifier: true,
    ),
  ];
}

/// Configuration Météo & État de la piste tirée pour une course.
class TrackWeatherSetup {
  const TrackWeatherSetup({
    required this.weather,
    required this.cornerTokens,
    required this.sectorTokens,
  });

  final WeatherToken weather;

  /// Modificateurs appliqués directement aux lignes de virage (clé = corner.id).
  final Map<int, RoadConditionToken> cornerTokens;

  /// Modificateurs de secteur appliqués après un virage / sortie de chicane (clé = corner.id).
  final Map<int, RoadConditionToken> sectorTokens;

  factory TrackWeatherSetup.empty() => const TrackWeatherSetup(
        weather: WeatherToken(
          id: 'standard',
          name: 'Standard',
          shortLabel: '☀️ Standard',
          carSetup: WeatherCarSetupType.addHeatToEngine,
          sectorEffect: WeatherSectorEffectType.coolingBonus,
          carSetupDescription: 'Standard',
          sectorEffectDescription: 'Aucun',
        ),
        cornerTokens: {},
        sectorTokens: {},
      );

  factory TrackWeatherSetup.generate(TrackConfig track, Random random) {
    final weather =
        WeatherToken.all[random.nextInt(WeatherToken.all.length)];
    final deck = List<RoadConditionToken>.from(RoadConditionToken.officialDeck)
      ..shuffle(random);
    var deckIdx = 0;

    final cornerTokens = <int, RoadConditionToken>{};
    final sectorTokens = <int, RoadConditionToken>{};
    final drawnChicanes = <String, RoadConditionToken>{};

    for (final corner in track.corners) {
      RoadConditionToken token;
      final chicaneId = corner.chicaneGroupId;
      if (chicaneId != null && drawnChicanes.containsKey(chicaneId)) {
        token = drawnChicanes[chicaneId]!;
      } else {
        token = deck[deckIdx % deck.length];
        deckIdx++;
        if (chicaneId != null) {
          drawnChicanes[chicaneId] = token;
        }
      }

      if (token.isSectorModifier) {
        if (chicaneId == null || corner.isChicaneExit) {
          sectorTokens[corner.id] = token;
        }
      } else {
        cornerTokens[corner.id] = token;
      }
    }

    return TrackWeatherSetup(
      weather: weather,
      cornerTokens: cornerTokens,
      sectorTokens: sectorTokens,
    );
  }

  /// Delta de limite de vitesse imposé par le jeton État de la piste sur ce virage (+1, -1 ou 0).
  int cornerSpeedLimitDelta(TrackCorner corner) {
    final token = cornerTokens[corner.id];
    if (token == null) return 0;
    switch (token.type) {
      case RoadConditionType.speedPlusOne:
        return 1;
      case RoadConditionType.speedMinusOne:
        return -1;
      default:
        return 0;
    }
  }

  int effectiveSpeedLimit(TrackCorner corner) {
    return max(0, corner.speedLimit + cornerSpeedLimitDelta(corner));
  }

  /// Coût Heat supplémentaire (Surchauffe / Overheat) si vitesse > limite du virage.
  int overheatExtraHeat(TrackCorner corner) {
    return cornerTokens[corner.id]?.type == RoadConditionType.overheat ? 1 : 0;
  }

  TrackCorner? _previousCornerForProgress(TrackConfig track, int progress) {
    if (progress <= 0 || track.corners.isEmpty) return null;
    final spaceNum = ((progress - 1) % track.totalSpaces) + 1;
    TrackCorner? prev;
    for (final c in track.corners) {
      if (c.afterSpaceNumber < spaceNum) {
        prev = c;
      }
    }
    return prev ?? track.corners.last;
  }

  RoadConditionToken? sectorTokenAtProgress(TrackConfig track, int progress) {
    final prev = _previousCornerForProgress(track, progress);
    if (prev == null) return null;
    return sectorTokens[prev.id];
  }

  int slipstreamBonusAtProgress(TrackConfig track, int progress) {
    final sToken = sectorTokenAtProgress(track, progress);
    if (sToken == null) return 0;
    if (sToken.type == RoadConditionType.sectorSlipstreamPlusOne) return 1;
    if (sToken.type == RoadConditionType.sectorWeather &&
        weather.sectorEffect == WeatherSectorEffectType.slipstreamPlusTwo) {
      return 2;
    }
    return 0;
  }

  bool isSlipstreamForbiddenAtProgress(TrackConfig track, int progress) {
    final sToken = sectorTokenAtProgress(track, progress);
    return sToken?.type == RoadConditionType.sectorWeather &&
        weather.sectorEffect == WeatherSectorEffectType.noSlipstream;
  }

  bool isFreeBoostAtProgress(TrackConfig track, int progress) {
    final sToken = sectorTokenAtProgress(track, progress);
    return sToken?.type == RoadConditionType.sectorHeatControl;
  }

  int cooldownBonusAtProgress(TrackConfig track, int progress) {
    final sToken = sectorTokenAtProgress(track, progress);
    if (sToken?.type == RoadConditionType.sectorWeather &&
        weather.sectorEffect == WeatherSectorEffectType.coolingBonus) {
      return 1;
    }
    return 0;
  }

  bool isCooldownForbiddenAtProgress(TrackConfig track, int progress) {
    final sToken = sectorTokenAtProgress(track, progress);
    return sToken?.type == RoadConditionType.sectorWeather &&
        weather.sectorEffect == WeatherSectorEffectType.noCooling;
  }

  Map<String, dynamic> toJson() => {
        'weatherId': weather.id,
        'cornerTokens': {
          for (final e in cornerTokens.entries) '${e.key}': e.value.type.name,
        },
        'sectorTokens': {
          for (final e in sectorTokens.entries) '${e.key}': e.value.type.name,
        },
      };

  factory TrackWeatherSetup.fromJson(Map<String, dynamic> json) {
    final wId = json['weatherId'] as String?;
    final weather = WeatherToken.all.firstWhere(
      (w) => w.id == wId,
      orElse: () => TrackWeatherSetup.empty().weather,
    );
    RoadConditionToken? tokenForName(String name) {
      for (final t in RoadConditionToken.officialDeck) {
        if (t.type.name == name) return t;
      }
      return null;
    }

    final rawCorner = json['cornerTokens'] as Map<String, dynamic>? ?? {};
    final rawSector = json['sectorTokens'] as Map<String, dynamic>? ?? {};
    final cMap = <int, RoadConditionToken>{};
    for (final e in rawCorner.entries) {
      final k = int.tryParse(e.key);
      final tok = tokenForName(e.value as String? ?? '');
      if (k != null && tok != null) cMap[k] = tok;
    }
    final sMap = <int, RoadConditionToken>{};
    for (final e in rawSector.entries) {
      final k = int.tryParse(e.key);
      final tok = tokenForName(e.value as String? ?? '');
      if (k != null && tok != null) sMap[k] = tok;
    }
    return TrackWeatherSetup(
      weather: weather,
      cornerTokens: cMap,
      sectorTokens: sMap,
    );
  }
}
