import 'package:flutter/material.dart';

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
    this.imageAsset,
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

  /// Nom / sous-titre (ex. nom de Sponsor ou carte Amélioration Garage).
  final String? subtitle;

  /// Chemin d'asset de la photo réelle de la carte (si disponible).
  final String? imageAsset;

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
        if (subtitle != null && subtitle!.isNotEmpty) {
          return '$subtitle (${speedValue ?? '+'})';
        }
        return 'Amélioration ${speedValue ?? '+'}';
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
        'imageAsset': imageAsset,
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
      imageAsset: json['imageAsset'] as String?,
    );
  }
}

/// Convertit la couleur d'un pilote/bot en clé de dossier de cartes (`green`, `red`, `black`, `grey`, `blue`, `yellow`).
String cardColorKeyFromColor(Color color) {
  final argb = color.toARGB32();
  switch (argb) {
    case 0xFF2E7D32:
      return 'green';
    case 0xFF1565C0:
      return 'blue';
    case 0xFFD8231D:
    case 0xFFE65100:
      return 'red';
    case 0xFFC79100:
      return 'yellow';
    case 0xFF37474F:
    case 0xFF7B1FA2:
      return 'black';
    case 0xFF546E7A:
      return 'grey';
  }
  final r = (color.r * 255).round();
  final g = (color.g * 255).round();
  final b = (color.b * 255).round();
  if (g > r + 25 && g > b + 25) return 'green';
  if (b > r + 25 && b > g + 15) return 'blue';
  if (r > g + 45 && r > b + 45) return 'red';
  if (r > 150 && g > 110 && b < 80) return 'yellow';
  if (r < 85 && g < 85 && b < 95) return 'black';
  return 'grey';
}

/// Résout le chemin d'image réel pour une carte donnée et une couleur de pilote.
String? resolveCardImageAsset(HeatCard card, {String colorKey = 'green'}) {
  if (card.imageAsset != null && card.imageAsset!.isNotEmpty) {
    return card.imageAsset;
  }
  switch (card.type) {
    case HeatCardType.basic:
      final v = card.speedValue;
      if (v != null && v >= 1 && v <= 4) {
        return 'assets/images/cards/base/${colorKey}_$v.jpg';
      }
      return null;
    case HeatCardType.upgradeSpeed:
      if (card.isStartingUpgrade &&
          (card.speedValue == 0 || card.speedValue == 5)) {
        return 'assets/images/cards/base/${colorKey}_${card.speedValue}.jpg';
      }
      return null;
    case HeatCardType.heat:
      if (card.isStartingUpgrade) {
        return 'assets/images/cards/base/${colorKey}_heat.jpg';
      }
      return 'assets/images/cards/garage/heat_upgrade.jpg';
    case HeatCardType.bonus:
      if (card.id == 'bonus_white_slipstream_1') {
        return 'assets/images/cards/garage/rpm_1_red.jpg';
      }
      return null;
    case HeatCardType.sponsor:
    case HeatCardType.stress:
      return null;
  }
}

/// Carte Bonus Deckbuild de Green Hornet :
/// Carte blanche R.P.M. 1, vitesse 1, coûte 1 Heat à jouer, +3 en Aspiration (en plus des +2).
HeatCard createWhiteSlipstreamBonusCard() {
  return const HeatCard(
    id: 'bonus_white_slipstream_1',
    type: HeatCardType.bonus,
    speedValue: 1,
    heatCost: 1,
    slipstreamBonus: 3,
    subtitle: 'R.P.M. 1',
    imageAsset: 'assets/images/cards/garage/rpm_1_red.jpg',
  );
}

/// Paquet complet des 46 cartes Amélioration du Module Garage (Draft du jeu de base)
/// avec leurs visuels photo authentiques.
List<HeatCard> createGarageUpgradeDeck() {
  return const [
    // CARROSSERIE (6)
    HeatCard(
      id: 'gar_carrosserie_1',
      type: HeatCardType.upgradeSpeed,
      speedValue: 1,
      reduceStressValue: 3,
      subtitle: 'Carrosserie 1',
      imageAsset: 'assets/images/cards/garage/carrosserie_1.jpg',
    ),
    HeatCard(
      id: 'gar_carrosserie_2_slip',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      reduceStressValue: 1,
      slipstreamBonus: 1,
      subtitle: 'Carrosserie 2 (Asp.)',
      imageAsset: 'assets/images/cards/garage/carrosserie_2_slip.jpg',
    ),
    HeatCard(
      id: 'gar_carrosserie_2_cool',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      reduceStressValue: 1,
      cooldownValue: 1,
      scrapCount: 1,
      subtitle: 'Carrosserie 2 (Refr.)',
      imageAsset: 'assets/images/cards/garage/carrosserie_2_cool.jpg',
    ),
    HeatCard(
      id: 'gar_carrosserie_3',
      type: HeatCardType.upgradeSpeed,
      speedValue: 3,
      reduceStressValue: 2,
      subtitle: 'Carrosserie 3',
      imageAsset: 'assets/images/cards/garage/carrosserie_3.jpg',
    ),
    HeatCard(
      id: 'gar_carrosserie_5',
      type: HeatCardType.upgradeSpeed,
      speedValue: 5,
      reduceStressValue: 1,
      subtitle: 'Carrosserie 5',
      imageAsset: 'assets/images/cards/garage/carrosserie_5.jpg',
    ),
    HeatCard(
      id: 'gar_carrosserie_6',
      type: HeatCardType.upgradeSpeed,
      speedValue: 6,
      heatCost: 1,
      reduceStressValue: 3,
      subtitle: 'Carrosserie 6',
      imageAsset: 'assets/images/cards/garage/carrosserie_6.jpg',
    ),
    // FREINS (4)
    HeatCard(
      id: 'gar_freins_1234',
      type: HeatCardType.upgradeSpeed,
      speedValue: 4,
      heatCost: 1,
      subtitle: 'Freins 1|2|3|4',
      imageAsset: 'assets/images/cards/garage/freins_1234.jpg',
    ),
    HeatCard(
      id: 'gar_freins_13',
      type: HeatCardType.upgradeSpeed,
      speedValue: 3,
      subtitle: 'Freins 1|3',
      imageAsset: 'assets/images/cards/garage/freins_13.jpg',
    ),
    HeatCard(
      id: 'gar_freins_24',
      type: HeatCardType.upgradeSpeed,
      speedValue: 4,
      subtitle: 'Freins 2|4',
      imageAsset: 'assets/images/cards/garage/freins_24.jpg',
    ),
    HeatCard(
      id: 'gar_freins_15',
      type: HeatCardType.upgradeSpeed,
      speedValue: 5,
      subtitle: 'Freins 1|5',
      imageAsset: 'assets/images/cards/garage/freins_15.jpg',
    ),
    // SYSTÈME DE REFROIDISSEMENT (4)
    HeatCard(
      id: 'gar_refroidissement_1',
      type: HeatCardType.upgradeSpeed,
      speedValue: 1,
      cooldownValue: 3,
      subtitle: 'Refroidissement 1',
      imageAsset: 'assets/images/cards/garage/refroidissement_1.jpg',
    ),
    HeatCard(
      id: 'gar_refroidissement_3',
      type: HeatCardType.upgradeSpeed,
      speedValue: 3,
      cooldownValue: 1,
      subtitle: 'Refroidissement 3',
      imageAsset: 'assets/images/cards/garage/refroidissement_3.jpg',
    ),
    HeatCard(
      id: 'gar_refroidissement_4',
      type: HeatCardType.upgradeSpeed,
      speedValue: 4,
      cooldownValue: 2,
      scrapCount: 1,
      subtitle: 'Refroidissement 4',
      imageAsset: 'assets/images/cards/garage/refroidissement_4.jpg',
    ),
    HeatCard(
      id: 'gar_refroidissement_6',
      type: HeatCardType.upgradeSpeed,
      speedValue: 6,
      heatCost: 1,
      cooldownValue: 2,
      subtitle: 'Refroidissement 6',
      imageAsset: 'assets/images/cards/garage/refroidissement_6.jpg',
    ),
    // PNEUS (6)
    HeatCard(
      id: 'gar_pneus_plus',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      speedLimitAdjust: 1,
      slipstreamBonus: 2,
      cooldownValue: 1,
      subtitle: 'Pneus +',
      imageAsset: 'assets/images/cards/garage/pneus_plus.jpg',
    ),
    HeatCard(
      id: 'gar_pneus_plusplus',
      type: HeatCardType.upgradeSpeed,
      speedValue: 4,
      speedLimitAdjust: 2,
      subtitle: 'Pneus ++',
      imageAsset: 'assets/images/cards/garage/pneus_plusplus.jpg',
    ),
    HeatCard(
      id: 'gar_pneus_2_orange',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      speedLimitAdjust: 1,
      scrapCount: 1,
      subtitle: 'Pneus 2 (+1 Lim.)',
      imageAsset: 'assets/images/cards/garage/pneus_2_orange.jpg',
    ),
    HeatCard(
      id: 'gar_pneus_2_white',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      speedLimitAdjust: -1,
      cooldownValue: 3,
      subtitle: 'Pneus 2 (Refr. 3)',
      imageAsset: 'assets/images/cards/garage/pneus_2_white.jpg',
    ),
    HeatCard(
      id: 'gar_pneus_1',
      type: HeatCardType.upgradeSpeed,
      speedValue: 1,
      speedLimitAdjust: 1,
      scrapCount: 1,
      subtitle: 'Pneus 1 (+1 Lim.)',
      imageAsset: 'assets/images/cards/garage/pneus_1.jpg',
    ),
    HeatCard(
      id: 'gar_pneus_3',
      type: HeatCardType.upgradeSpeed,
      speedValue: 3,
      speedLimitAdjust: -1,
      cooldownValue: 2,
      subtitle: 'Pneus 3 (Refr. 2)',
      imageAsset: 'assets/images/cards/garage/pneus_3.jpg',
    ),
    // PÉDALE DES GAZ (5)
    HeatCard(
      id: 'gar_pedale_1_clean',
      type: HeatCardType.upgradeSpeed,
      speedValue: 1,
      boostCount: 1,
      scrapCount: 1,
      subtitle: 'Pédale des Gaz 1',
      imageAsset: 'assets/images/cards/garage/pedale_1_clean.jpg',
    ),
    HeatCard(
      id: 'gar_pedale_1_dots',
      type: HeatCardType.upgradeSpeed,
      speedValue: 1,
      boostCount: 1,
      slipstreamBonus: 1,
      subtitle: 'Pédale des Gaz 1+',
      imageAsset: 'assets/images/cards/garage/pedale_1_dots.jpg',
    ),
    HeatCard(
      id: 'gar_pedale_2',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      boostCount: 1,
      scrapCount: 1,
      subtitle: 'Pédale des Gaz 2',
      imageAsset: 'assets/images/cards/garage/pedale_2.jpg',
    ),
    HeatCard(
      id: 'gar_pedale_3',
      type: HeatCardType.upgradeSpeed,
      speedValue: 3,
      boostCount: 1,
      scrapCount: 1,
      subtitle: 'Pédale des Gaz 3',
      imageAsset: 'assets/images/cards/garage/pedale_3.jpg',
    ),
    HeatCard(
      id: 'gar_pedale_4',
      type: HeatCardType.upgradeSpeed,
      speedValue: 4,
      heatCost: 1,
      boostCount: 1,
      cooldownValue: 1,
      subtitle: 'Pédale des Gaz 4',
      imageAsset: 'assets/images/cards/garage/pedale_4.jpg',
    ),
    // R.P.M. (6)
    HeatCard(
      id: 'gar_rpm_plus',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      slipstreamBonus: 3,
      subtitle: 'R.P.M. +',
      imageAsset: 'assets/images/cards/garage/rpm_plus.jpg',
    ),
    HeatCard(
      id: 'gar_rpm_1_red',
      type: HeatCardType.upgradeSpeed,
      speedValue: 1,
      heatCost: 1,
      slipstreamBonus: 3,
      subtitle: 'R.P.M. 1 (+3 Asp.)',
      imageAsset: 'assets/images/cards/garage/rpm_1_red.jpg',
    ),
    HeatCard(
      id: 'gar_rpm_1_black',
      type: HeatCardType.upgradeSpeed,
      speedValue: 1,
      slipstreamBonus: 2,
      subtitle: 'R.P.M. 1 (+2 Asp.)',
      imageAsset: 'assets/images/cards/garage/rpm_1_black.jpg',
    ),
    HeatCard(
      id: 'gar_rpm_12',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      slipstreamBonus: 1,
      subtitle: 'R.P.M. 1|2',
      imageAsset: 'assets/images/cards/garage/rpm_12.jpg',
    ),
    HeatCard(
      id: 'gar_rpm_2',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      slipstreamBonus: 2,
      subtitle: 'R.P.M. 2',
      imageAsset: 'assets/images/cards/garage/rpm_2.jpg',
    ),
    HeatCard(
      id: 'gar_rpm_3',
      type: HeatCardType.upgradeSpeed,
      speedValue: 3,
      slipstreamBonus: 2,
      subtitle: 'R.P.M. 3',
      imageAsset: 'assets/images/cards/garage/rpm_3.jpg',
    ),
    // TURBO COMPRESSEUR (2)
    HeatCard(
      id: 'gar_turbo_8',
      type: HeatCardType.upgradeSpeed,
      speedValue: 8,
      heatCost: 1,
      scrapCount: 6,
      subtitle: 'Turbo Compresseur 8',
      imageAsset: 'assets/images/cards/garage/turbo_8.jpg',
    ),
    HeatCard(
      id: 'gar_turbo_7',
      type: HeatCardType.upgradeSpeed,
      speedValue: 7,
      heatCost: 2,
      cooldownValue: 2,
      subtitle: 'Turbo Compresseur 7',
      imageAsset: 'assets/images/cards/garage/turbo_7.jpg',
    ),
    // CARBURANT (2)
    HeatCard(
      id: 'gar_carburant_plus',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      scrapCount: 2,
      cooldownValue: 1,
      subtitle: 'Carburant +',
      imageAsset: 'assets/images/cards/garage/carburant_plus.jpg',
    ),
    HeatCard(
      id: 'gar_carburant_2',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      scrapCount: 2,
      subtitle: 'Carburant 2',
      imageAsset: 'assets/images/cards/garage/carburant_2.jpg',
    ),
    // 4 ROUES MOTRICES (4)
    HeatCard(
      id: 'gar_4rm_plus_cool',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      cooldownValue: 3,
      subtitle: '4 Roues Motrices +',
      imageAsset: 'assets/images/cards/garage/4rm_plus_cool.jpg',
    ),
    HeatCard(
      id: 'gar_4rm_plusplusplus',
      type: HeatCardType.upgradeSpeed,
      speedValue: 6,
      subtitle: '4 Roues Motrices +++',
      imageAsset: 'assets/images/cards/garage/4rm_plusplusplus.jpg',
    ),
    HeatCard(
      id: 'gar_4rm_plus_boost',
      type: HeatCardType.upgradeSpeed,
      speedValue: 3,
      boostCount: 1,
      subtitle: '4 Roues Motrices (+1)',
      imageAsset: 'assets/images/cards/garage/4rm_plus_boost.jpg',
    ),
    HeatCard(
      id: 'gar_4rm_4plus',
      type: HeatCardType.upgradeSpeed,
      speedValue: 5,
      subtitle: '4 Roues Motrices 4+',
      imageAsset: 'assets/images/cards/garage/4rm_4plus.jpg',
    ),
    // AILERON (3)
    HeatCard(
      id: 'gar_aileron_3',
      type: HeatCardType.upgradeSpeed,
      speedValue: 3,
      heatCost: 1,
      scrapCount: 2,
      speedLimitAdjust: 2,
      subtitle: 'Aileron 3',
      imageAsset: 'assets/images/cards/garage/aileron_3.jpg',
    ),
    HeatCard(
      id: 'gar_aileron_4',
      type: HeatCardType.upgradeSpeed,
      speedValue: 4,
      heatCost: 1,
      scrapCount: 2,
      speedLimitAdjust: 2,
      subtitle: 'Aileron 4',
      imageAsset: 'assets/images/cards/garage/aileron_4.jpg',
    ),
    HeatCard(
      id: 'gar_aileron_6',
      type: HeatCardType.upgradeSpeed,
      speedValue: 6,
      heatCost: 2,
      speedLimitAdjust: 3,
      subtitle: 'Aileron 6',
      imageAsset: 'assets/images/cards/garage/aileron_6.jpg',
    ),
    // SUSPENSION (4)
    HeatCard(
      id: 'gar_suspension_1',
      type: HeatCardType.upgradeSpeed,
      speedValue: 1,
      slipstreamBonus: 1,
      hasRefresh: true,
      subtitle: 'Suspension 1',
      imageAsset: 'assets/images/cards/garage/suspension_1.jpg',
    ),
    HeatCard(
      id: 'gar_suspension_2_blue',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      cooldownValue: 1,
      hasRefresh: true,
      subtitle: 'Suspension 2 (Refr.)',
      imageAsset: 'assets/images/cards/garage/suspension_2_blue.jpg',
    ),
    HeatCard(
      id: 'gar_suspension_2_gold',
      type: HeatCardType.upgradeSpeed,
      speedValue: 2,
      reduceStressValue: 1,
      hasRefresh: true,
      subtitle: 'Suspension 2 (Stress)',
      imageAsset: 'assets/images/cards/garage/suspension_2_gold.jpg',
    ),
    HeatCard(
      id: 'gar_suspension_4',
      type: HeatCardType.upgradeSpeed,
      speedValue: 4,
      hasRefresh: true,
      subtitle: 'Suspension 4',
      imageAsset: 'assets/images/cards/garage/suspension_4.jpg',
    ),
  ];
}

/// Paquet de cartes Sponsor à usage unique (Presse + extensions Heavy Rain & Tunnel Vision).
List<HeatCard> createSponsorDeck() {
  return [
    // 5 cartes Sponsor officielles du jeu de base avec visuels photo authentiques
    const HeatCard(
      id: 'sp_fredo_cs',
      type: HeatCardType.sponsor,
      speedValue: 4,
      cooldownValue: 2,
      subtitle: 'FREDO & F.LLO',
      imageAsset: 'assets/images/cards/sponsor/fredo_cs.jpg',
    ),
    const HeatCard(
      id: 'sp_lord_tb',
      type: HeatCardType.sponsor,
      speedValue: 6,
      subtitle: 'LORD & Co. T.B.',
      imageAsset: 'assets/images/cards/sponsor/lord_tb.jpg',
    ),
    const HeatCard(
      id: 'sp_aperault_rpm',
      type: HeatCardType.sponsor,
      speedValue: 1,
      slipstreamBonus: 2,
      subtitle: 'APERAULT RPM Cie',
      imageAsset: 'assets/images/cards/sponsor/aperault_rpm.jpg',
    ),
    const HeatCard(
      id: 'sp_dramdo_brakes',
      type: HeatCardType.sponsor,
      speedValue: 4,
      subtitle: 'DRAMDO BRAKES',
      imageAsset: 'assets/images/cards/sponsor/dramdo_brakes.jpg',
    ),
    const HeatCard(
      id: 'sp_de_angeli_wings',
      type: HeatCardType.sponsor,
      speedValue: 3,
      speedLimitAdjust: 1,
      subtitle: 'DE ANGELI WINGS Inc.',
      imageAsset: 'assets/images/cards/sponsor/de_angeli_wings.jpg',
    ),
    const HeatCard(
      id: 'sp_moquette_progrip',
      type: HeatCardType.sponsor,
      speedValue: 2,
      boostCount: 1,
      subtitle: 'MOQUETTE PROGRIP',
      imageAsset: 'assets/images/cards/sponsor/moquette_progrip.jpg',
    ),
    const HeatCard(
      id: 'sp_beewee_racecraft',
      type: HeatCardType.sponsor,
      speedValue: 4,
      scrapCount: 2,
      subtitle: 'BEEWEE RACECRAFT',
      imageAsset: 'assets/images/cards/sponsor/beewee_racecraft.jpg',
    ),
    const HeatCard(
      id: 'sp_noctie_motorsport',
      type: HeatCardType.sponsor,
      speedValue: 7,
      speedLimitAdjust: -1,
      subtitle: 'NOCTIE MOTORSPORT',
      imageAsset: 'assets/images/cards/sponsor/noctie_motorsport.jpg',
    ),
    // Cartes Sponsor des extensions (Heavy Rain & Tunnel Vision)
    const HeatCard(
      id: 'sp_mercury_air',
      type: HeatCardType.sponsor,
      speedValue: 0,
      superCoolValue: 2,
      subtitle: 'E. MERCURY AIR',
    ),
    const HeatCard(
      id: 'sp_eole_wings',
      type: HeatCardType.sponsor,
      speedValue: 5,
      draftValue: 2,
      subtitle: 'EOLE WINGS',
    ),
    const HeatCard(
      id: 'sp_alpine_cryo',
      type: HeatCardType.sponsor,
      speedValue: 2,
      superCoolValue: 1,
      cooldownValue: 1,
      subtitle: 'ALPINE CRYO',
    ),
    const HeatCard(
      id: 'sp_pyrenees_draft',
      type: HeatCardType.sponsor,
      speedValue: 3,
      draftValue: 3,
      subtitle: 'PYRENEES DRAFT',
    ),
    const HeatCard(
      id: 'sp_suzuka_rain',
      type: HeatCardType.sponsor,
      speedValue: 2,
      superCoolValue: 2,
      subtitle: 'SUZUKA CRYO',
    ),
    const HeatCard(
      id: 'sp_draft_aero',
      type: HeatCardType.sponsor,
      speedValue: 4,
      draftValue: 2,
      subtitle: 'VORTEX AERO',
    ),
    const HeatCard(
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
