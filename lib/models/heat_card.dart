/// Types de cartes du jeu de base Heat: Pedal to the Metal + cartes Bonus Deckbuild.
enum HeatCardType {
  /// Cartes Vitesse de base (1 à 4), identifiées par le symbole tachymètre.
  basic,

  /// Cartes Amélioration de départ à valeur fixe (0 et 5) — chevrons jaunes.
  /// Ne comptent PAS comme des cartes Basic lors d'un symbole (+).
  upgradeSpeed,

  /// Carte Bonus Deckbuild (ex: carte blanche vitesse 1, coût 1 Heat, +3 Aspiration).
  bonus,

  /// Carte Sponsor à usage unique gagnée via la Presse (retirée après utilisation).
  sponsor,

  /// Cartes Stress (+) — impossible à défausser.
  stress,

  /// Cartes Heat (Surchauffe) — impossible à défausser ni à jouer normalement.
  heat,
}

/// Représente une carte du paquet joueur.
class HeatCard {
  const HeatCard({
    required this.id,
    required this.type,
    this.speedValue,
    this.isStartingUpgrade = false,
    this.heatCost = 0,
    this.slipstreamBonus = 0,
    this.cooldownValue = 0,
    this.boostCount = 0,
    this.superCoolValue = 0,
    this.draftValue = 0,
    this.reduceStressValue = 0,
    this.scrapCount = 0,
    this.speedLimitAdjust = 0,
    this.hasRefresh = false,
    this.subtitle,
  });

  final String id;
  final HeatCardType type;

  /// Valeur de vitesse (1..4 pour basic, 0 ou 5 pour upgradeSpeed, 1 pour bonus, 0..6 pour sponsor).
  final int? speedValue;

  /// Indique si la carte porte les chevrons d'amélioration de départ.
  final bool isStartingUpgrade;

  /// Coût en Heat (Moteur → Défausse) pour jouer cette carte.
  final int heatCost;

  /// Bonus d'aspiration supplémentaire (en plus des +2 du jeu de base).
  final int slipstreamBonus;

  /// Symbole Refroidissement (Étape 5).
  final int cooldownValue;

  /// Symbole Boost gratuit (Étape 5).
  final int boostCount;

  /// Symbole Super Cool # (Heavy Rain, Étape 5) : renvoie jusqu'à # Heat de la défausse vers le moteur.
  final int superCoolValue;

  /// Symbole Draft # (Tunnel Vision, Étape 5) : avance jusqu'à # cases libres derrière une voiture.
  final int draftValue;

  /// Symbole Réduire Stress # (Étape 5) : défausse jusqu'à # cartes Stress de sa main.
  final int reduceStressValue;

  /// Symbole Épurer / Scrap # (obligatoire, Étape 5) : défausse # cartes du haut de la pioche.
  final int scrapCount;

  /// Symbole Ajuster Limite ±# (obligatoire, Étape 7) : modifie la limite de vitesse des virages ce tour.
  final int speedLimitAdjust;

  /// Symbole Rafraîchir / Refresh (optionnel, Étape 5) : remet la carte sur le haut de la pioche.
  final bool hasRefresh;

  /// Nom / sous-titre (ex. nom de Sponsor).
  final String? subtitle;

  bool get isBasic => type == HeatCardType.basic;
  bool get isBonus => type == HeatCardType.bonus;
  bool get isSponsor => type == HeatCardType.sponsor;
  bool get isHeat => type == HeatCardType.heat;
  bool get isStress => type == HeatCardType.stress;

  /// Règle p. 6 : on ne peut jamais choisir de défausser une carte Stress ou Heat.
  bool get canDiscard => !isStress && !isHeat;

  /// Règle p. 4 & 7 : on peut jouer toutes les cartes sauf les cartes Heat
  /// (sauf en cas de main encombrée / Cluttered Hand).
  bool get canPlayNormally => !isHeat;

  String get shortLabel {
    switch (type) {
      case HeatCardType.basic:
      case HeatCardType.upgradeSpeed:
      case HeatCardType.bonus:
      case HeatCardType.sponsor:
        return '${speedValue ?? 0}';
      case HeatCardType.stress:
        return '+';
      case HeatCardType.heat:
        return 'HEAT';
    }
  }

  String get displayName {
    switch (type) {
      case HeatCardType.basic:
        return 'Vitesse $speedValue';
      case HeatCardType.upgradeSpeed:
        return 'Amélioration $speedValue';
      case HeatCardType.bonus:
        return 'Bonus Blanche $speedValue (🔥$heatCost, +$slipstreamBonus Asp.)';
      case HeatCardType.sponsor:
        final effects = <String>[
          if (cooldownValue > 0) '❄️+$cooldownValue',
          if (superCoolValue > 0) '🟣SuperCool $superCoolValue',
          if (draftValue > 0) '⬆️Draft $draftValue',
          if (slipstreamBonus > 0) '+$slipstreamBonus Asp.',
          if (boostCount > 0) 'Boost',
          if (reduceStressValue > 0) '-$reduceStressValue Stress',
          if (scrapCount > 0) 'Épurer $scrapCount',
          if (speedLimitAdjust != 0)
            'Lim ${speedLimitAdjust > 0 ? "+$speedLimitAdjust" : "$speedLimitAdjust"}',
          if (hasRefresh) 'Refresh',
        ];
        final fx = effects.isEmpty ? '' : ' (${effects.join(', ')})';
        return 'Sponsor ${subtitle ?? ''} ${speedValue ?? 0}$fx'.trim();
      case HeatCardType.stress:
        return 'Stress (+)';
      case HeatCardType.heat:
        return isStartingUpgrade ? 'Heat (Départ)' : 'Heat';
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'speedValue': speedValue,
        'isStartingUpgrade': isStartingUpgrade,
        'heatCost': heatCost,
        'slipstreamBonus': slipstreamBonus,
        'cooldownValue': cooldownValue,
        'boostCount': boostCount,
        'superCoolValue': superCoolValue,
        'draftValue': draftValue,
        'reduceStressValue': reduceStressValue,
        'scrapCount': scrapCount,
        'speedLimitAdjust': speedLimitAdjust,
        'hasRefresh': hasRefresh,
        'subtitle': subtitle,
      };

  factory HeatCard.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? 'basic';
    final parsedType = HeatCardType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => HeatCardType.basic,
    );
    return HeatCard(
      id: json['id'] as String? ?? 'card',
      type: parsedType,
      speedValue: json['speedValue'] as int?,
      isStartingUpgrade: json['isStartingUpgrade'] as bool? ?? false,
      heatCost: json['heatCost'] as int? ?? 0,
      slipstreamBonus: json['slipstreamBonus'] as int? ?? 0,
      cooldownValue: json['cooldownValue'] as int? ?? 0,
      boostCount: json['boostCount'] as int? ?? 0,
      superCoolValue: json['superCoolValue'] as int? ?? 0,
      draftValue: json['draftValue'] as int? ?? 0,
      reduceStressValue: json['reduceStressValue'] as int? ?? 0,
      scrapCount: json['scrapCount'] as int? ?? 0,
      speedLimitAdjust: json['speedLimitAdjust'] as int? ?? 0,
      hasRefresh: json['hasRefresh'] as bool? ?? false,
      subtitle: json['subtitle'] as String?,
    );
  }
}

/// Carte Bonus Deckbuild de Green Hornet :
/// Carte blanche, vitesse noire 1, coûte 1 Heat à jouer, +3 en Aspiration (en plus des +2).
HeatCard createWhiteSlipstreamBonusCard() {
  return const HeatCard(
    id: 'bonus_white_slipstream_1',
    type: HeatCardType.bonus,
    speedValue: 1,
    heatCost: 1,
    slipstreamBonus: 3,
  );
}

/// Paquet de cartes Sponsor à usage unique (Presse + extensions Heavy Rain & Tunnel Vision).
List<HeatCard> createSponsorDeck() {
  return [
    const HeatCard(
      id: 'sp_fredo_cs',
      type: HeatCardType.sponsor,
      speedValue: 4,
      cooldownValue: 1,
      reduceStressValue: 1,
      subtitle: 'FREDO & F.LLO',
    ),
    const HeatCard(
      id: 'sp_mercury_air',
      type: HeatCardType.sponsor,
      speedValue: 0,
      superCoolValue: 2,
      subtitle: 'E. MERCURY AIR',
    ),
    HeatCard(
      id: 'sp_eole_wings',
      type: HeatCardType.sponsor,
      speedValue: 5,
      draftValue: 2,
      subtitle: 'EOLE WINGS',
    ),
    HeatCard(
      id: 'sp_apex_cooling',
      type: HeatCardType.sponsor,
      speedValue: 1,
      cooldownValue: 2,
      subtitle: 'APEX COOLING',
    ),
    HeatCard(
      id: 'sp_nitro_oil',
      type: HeatCardType.sponsor,
      speedValue: 6,
      subtitle: 'NITRO OIL',
    ),
    HeatCard(
      id: 'sp_slipstream_co',
      type: HeatCardType.sponsor,
      speedValue: 3,
      slipstreamBonus: 2,
      subtitle: 'AERO STREAM',
    ),
    HeatCard(
      id: 'sp_turbo_spark',
      type: HeatCardType.sponsor,
      speedValue: 4,
      boostCount: 1,
      subtitle: 'TURBO SPARK',
    ),
    HeatCard(
      id: 'sp_alpine_cryo',
      type: HeatCardType.sponsor,
      speedValue: 2,
      superCoolValue: 1,
      cooldownValue: 1,
      subtitle: 'ALPINE CRYO',
    ),
    HeatCard(
      id: 'sp_pyrenees_draft',
      type: HeatCardType.sponsor,
      speedValue: 3,
      draftValue: 3,
      subtitle: 'PYRENEES DRAFT',
    ),
    HeatCard(
      id: 'sp_monza_sprint',
      type: HeatCardType.sponsor,
      speedValue: 5,
      cooldownValue: 1,
      subtitle: 'MONZA SPRINT',
    ),
    HeatCard(
      id: 'sp_suzuka_rain',
      type: HeatCardType.sponsor,
      speedValue: 2,
      superCoolValue: 2,
      subtitle: 'SUZUKA CRYO',
    ),
    HeatCard(
      id: 'sp_draft_aero',
      type: HeatCardType.sponsor,
      speedValue: 4,
      draftValue: 2,
      subtitle: 'VORTEX AERO',
    ),
    HeatCard(
      id: 'sp_zero_brake',
      type: HeatCardType.sponsor,
      speedValue: 0,
      cooldownValue: 3,
      speedLimitAdjust: 1,
      subtitle: 'CARBON BRAKE',
    ),
    HeatCard(
      id: 'sp_body_safe',
      type: HeatCardType.sponsor,
      speedValue: 3,
      reduceStressValue: 1,
      hasRefresh: true,
      subtitle: 'BODY SAFE',
    ),
  ];
}

/// Construit le paquet de départ pour un circuit donné :
/// - Mode Compétition (`includeStartingUpgrades: false`, par défaut) :
///   12 cartes Basic (3x1, 3x2, 3x3, 3x4) + `stressCount` Stress.
/// - Mode Initiation (`includeStartingUpgrades: true`) :
///   ajoute les 3 cartes Amélioration de départ (0, 5 et +1 Heat).
/// - `includeBonusCards: true` : ajoute la carte Bonus Blanche (vitesse 1, -1 Heat, +3 Asp.).
List<HeatCard> createDeutschlandStarterDeck({
  bool includeStartingUpgrades = false,
  bool includeBonusCards = false,
  int stressCount = 3,
}) {
  final cards = <HeatCard>[];
  var index = 0;

  for (var value = 1; value <= 4; value++) {
    for (var copy = 0; copy < 3; copy++) {
      cards.add(
        HeatCard(
          id: 'basic_${value}_${index++}',
          type: HeatCardType.basic,
          speedValue: value,
        ),
      );
    }
  }

  if (includeStartingUpgrades) {
    cards.add(
      HeatCard(
        id: 'upgrade_0_${index++}',
        type: HeatCardType.upgradeSpeed,
        speedValue: 0,
        isStartingUpgrade: true,
      ),
    );
    cards.add(
      HeatCard(
        id: 'upgrade_5_${index++}',
        type: HeatCardType.upgradeSpeed,
        speedValue: 5,
        isStartingUpgrade: true,
      ),
    );
    cards.add(
      HeatCard(
        id: 'upgrade_heat_${index++}',
        type: HeatCardType.heat,
        isStartingUpgrade: true,
      ),
    );
  }

  if (includeBonusCards) {
    cards.add(createWhiteSlipstreamBonusCard());
  }

  for (var copy = 0; copy < stressCount; copy++) {
    cards.add(
      HeatCard(
        id: 'stress_${index++}',
        type: HeatCardType.stress,
      ),
    );
  }

  return cards;
}

/// Construit les cartes Heat placées dans le Moteur selon le circuit (5, 6 ou 7).
List<HeatCard> createDeutschlandEngineHeat({int heatCount = 5}) {
  return List.generate(
    heatCount,
    (i) => HeatCard(
      id: 'engine_heat_$i',
      type: HeatCardType.heat,
    ),
  );
}

/// Réserve de cartes Stress en cas de tête-à-queue (Spin Out, prévue jusqu'à 8 pilotes).
List<HeatCard> createStressReserve() {
  return List.generate(
    45,
    (i) => HeatCard(
      id: 'reserve_stress_$i',
      type: HeatCardType.stress,
    ),
  );
}
