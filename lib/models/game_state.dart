import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

import '../services/race_save_service.dart';
import '../theme/heat_theme.dart';
import 'expansion_rules.dart';
import 'heat_card.dart';
import 'shadow_bot.dart';
import 'track_data.dart';

/// Étapes officielles d'un tour (livret p. 4–6) + tour d'un bot + arrivée.
enum RoundStep {
  shiftGears(1, 'Changer de vitesse', true),
  playCards(2, 'Jouer des cartes', true),
  botTurn(3, 'Tour adverse', true),
  revealAndMove(3, 'Révéler & Avancer', true),
  adrenaline(4, 'Adrénaline', false),
  react(5, 'Réagir', false),
  slipstream(6, 'Aspiration', false),
  checkCorner(7, 'Vérifier les virages', false),
  discard(8, 'Défausser', false),
  replenishHand(9, 'Compléter sa main', true),
  finished(10, 'Arrivée', true);

  const RoundStep(this.number, this.label, this.isMandatory);

  final int number;
  final String label;
  final bool isMandatory;
}

/// Entrée dans la file d'ordre de passage de la manche (du 1er au dernier).
class TurnOrderEntry {
  const TurnOrderEntry({
    required this.racerId,
    required this.name,
    required this.color,
    required this.isHuman,
  });

  final String racerId;
  final String name;
  final Color color;
  final bool isHuman;
}

/// Résultat d'évaluation d'un virage franchi pendant le tour.
class CornerCheckResult {
  const CornerCheckResult({
    required this.corner,
    required this.effectiveLimit,
    required this.speed,
    required this.heatRequired,
    required this.heatPaid,
    required this.spunOut,
    required this.stressTaken,
    this.overheatExtra = 0,
    this.modifierSummary,
  });

  final TrackCorner corner;
  final int effectiveLimit;
  final int speed;
  final int heatRequired;
  final int heatPaid;
  final bool spunOut;
  final int stressTaken;
  final int overheatExtra;
  final String? modifierSummary;
}

/// Entrée structurée du récapitulatif des actions (cartes jouées, levier de
/// vitesse, Heat restant / dépensé / manquant, refroidissement).
class RaceRecapEntry {
  const RaceRecapEntry({
    required this.roundNumber,
    required this.racerId,
    required this.racerName,
    required this.racerColor,
    required this.isHuman,
    required this.previousGear,
    required this.finalGear,
    required this.shiftHeatPaid,
    required this.cards,
    required this.speed,
    required this.spaceNumber,
    required this.engineHeatRemaining,
    required this.heatSpent,
    required this.heatMissing,
    required this.cooledHeat,
    required this.spunOut,
    required this.details,
  });

  final int roundNumber;
  final String racerId;
  final String racerName;
  final Color racerColor;
  final bool isHuman;
  final int previousGear;
  final int finalGear;
  final int shiftHeatPaid;
  final List<HeatCard> cards;
  final int speed;
  final int spaceNumber;
  final int engineHeatRemaining;
  final int heatSpent;
  final int heatMissing;
  final int cooledHeat;
  final bool spunOut;
  final List<String> details;

  String get cardsFormula {
    if (cards.isEmpty) return '0';
    return '${cards.map((c) => c.shortLabel).join(' + ')} = $speed';
  }
}

/// Instantané complet du jeu permettant d'annuler une action ou de recommencer la manche.
class _GameSnapshot {
  const _GameSnapshot({
    required this.roundNumber,
    required this.carProgress,
    required this.carLane,
    required this.playerDiceRoll,
    required this.diceRolled,
    required this.playerFinished,
    required this.playerFinishRank,
    required this.roundStartProgress,
    required this.moveFloorProgress,
    required this.pendingStepsToMove,
    required this.turnSpacesMoved,
    required this.turnSpeed,
    required this.gear,
    required this.roundStartGear,
    required this.selectedTargetGear,
    required this.step,
    required this.turnOrderQueue,
    required this.activeTurnIndex,
    required this.playerClutteredThisRound,
    required this.activeBotOutcome,
    required this.adrenalineEligible,
    required this.adrenalineEnabled,
    required this.adrenalineSpeedUsed,
    required this.boostUsed,
    required this.slipstreamUsed,
    required this.cooldownsUsed,
    required this.superCoolUsed,
    required this.draftUsed,
    required this.reduceStressUsed,
    required this.flippedCardsThisRound,
    required this.chosenSpeedByCardId,
    required this.scrapResolvedCount,
    required this.salvageUsed,
    required this.accelerationUsedCount,
    required this.declinedRefreshCardIds,
    required this.cornersResolved,
    required this.lastCornerResults,
    required this.lastHeatNotice,
    required this.lastHeatNoticeIsCooldown,
    required this.drawPile,
    required this.hand,
    required this.playArea,
    required this.discardPile,
    required this.engineHeat,
    required this.stressReserve,
    required this.adrenalineRacerIds,
    required this.selectedCardIds,
    required this.eventLog,
    required this.recapEntries,
    required this.playerShiftHeatPaid,
    required this.playerHeatSpentThisRound,
    required this.playerHeatMissingThisRound,
    required this.playerCooledThisRound,
    required this.playerSpunOutThisRound,
    required this.playerRoundDetails,
    required this.botSnapshots,
  });

  final int roundNumber;
  final int carProgress;
  final int carLane;
  final int playerDiceRoll;
  final bool diceRolled;
  final bool playerFinished;
  final int? playerFinishRank;
  final int roundStartProgress;
  final int moveFloorProgress;
  final int pendingStepsToMove;
  final int turnSpacesMoved;
  final int turnSpeed;
  final int gear;
  final int roundStartGear;
  final int selectedTargetGear;
  final RoundStep step;
  final List<TurnOrderEntry> turnOrderQueue;
  final int activeTurnIndex;
  final bool playerClutteredThisRound;
  final BotTurnOutcome? activeBotOutcome;
  final bool adrenalineEligible;
  final bool adrenalineEnabled;
  final bool adrenalineSpeedUsed;
  final bool boostUsed;
  final bool slipstreamUsed;
  final int cooldownsUsed;
  final int superCoolUsed;
  final int draftUsed;
  final int reduceStressUsed;
  final int flippedCardsThisRound;
  final Map<String, int> chosenSpeedByCardId;
  final int scrapResolvedCount;
  final int salvageUsed;
  final int accelerationUsedCount;
  final Set<String> declinedRefreshCardIds;
  final bool cornersResolved;
  final List<CornerCheckResult> lastCornerResults;
  final String? lastHeatNotice;
  final bool lastHeatNoticeIsCooldown;
  final List<HeatCard> drawPile;
  final List<HeatCard> hand;
  final List<HeatCard> playArea;
  final List<HeatCard> discardPile;
  final List<HeatCard> engineHeat;
  final List<HeatCard> stressReserve;
  final Set<String> adrenalineRacerIds;
  final Set<String> selectedCardIds;
  final List<String> eventLog;
  final List<RaceRecapEntry> recapEntries;
  final int playerShiftHeatPaid;
  final int playerHeatSpentThisRound;
  final int playerHeatMissingThisRound;
  final int playerCooledThisRound;
  final bool playerSpunOutThisRound;
  final List<String> playerRoundDetails;
  final List<ShadowBotSnapshot> botSnapshots;
}

/// Moteur complet des règles de base de Heat (circuit Deutschland) :
/// - Joueur : Green Hornet (Vert), position fixe ou aléatoire choisie avant le départ
/// - 1 à 8 joueurs (0 à 7 bots réels sans triche)
/// - Mode Compétition (sans 0/5 par défaut) & Cartes Bonus Deckbuild
/// - Annulation action par action + Recommencer la manche en cours
class HeatGameController extends ChangeNotifier {
  HeatGameController({
    TrackConfig? track,
    int? totalLaps,
    bool includeStartingUpgrades = false,
    bool includeBonusCards = false,
    bool enableWeatherAndPress = true,
    int playerCount = 3,
    int? fixedStartPosition,
    List<HeatCard> initialExtraDeckCards = const [],
    this.startingSponsorCount = 0,
    this.doublePressSponsors = false,
    this.slowPressSponsors = false,
    Random? random,
  })  : _track = track ?? TrackCatalog.deutschland,
        _totalLaps = totalLaps ?? (track ?? TrackCatalog.deutschland).defaultLaps,
        _includeStartingUpgrades = includeStartingUpgrades,
        _includeBonusCards = includeBonusCards,
        _enableWeatherAndPress = enableWeatherAndPress,
        _playerCount = playerCount.clamp(1, 8),
        _fixedStartPosition = fixedStartPosition,
        _initialExtraDeckCards = List<HeatCard>.from(initialExtraDeckCards),
        _random = random ?? Random() {
    resetRace(
      track: _track,
      totalLaps: _totalLaps,
      includeStartingUpgrades: includeStartingUpgrades,
      includeBonusCards: includeBonusCards,
      enableWeatherAndPress: enableWeatherAndPress,
      playerCount: _playerCount,
      fixedStartPosition: fixedStartPosition,
    );
  }

  static const String playerDisplayName = 'Green Hornet';

  final Random _random;
  TrackConfig _track;
  int _totalLaps;
  bool _includeStartingUpgrades;
  bool _includeBonusCards;
  bool _enableWeatherAndPress;
  int _playerCount;
  int? _fixedStartPosition;
  final List<HeatCard> _initialExtraDeckCards;
  final int startingSponsorCount;
  final bool doublePressSponsors;
  final bool slowPressSponsors;
  int _playerStartPosition = 1;
  TrackWeatherSetup _weatherSetup = TrackWeatherSetup.empty();
  Set<int> _pressCornerIds = {};
  List<HeatCard> _sponsorDeck = [];
  bool _startedOnFloodedSpace = false;
  HeatCard? _lastWonSponsorCard;
  String? _lastWonSponsorReason;
  bool enableAutoSave = false;

  // État piste & voiture du joueur
  int _roundNumber = 1;
  int _carProgress = 0;
  int _carLane = 0;
  int _playerDiceRoll = 0;
  bool _diceRolled = false;
  bool _playerFinished = false;
  int? _playerFinishRank;

  int _roundStartProgress = 0;
  int _moveFloorProgress = 0;
  int _pendingStepsToMove = 0;
  int _turnSpacesMoved = 0;
  int _turnSpeed = 0;

  // Boîte de vitesses
  int _gear = 1;
  int _roundStartGear = 1;
  int _selectedTargetGear = 1;

  // Étape en cours & ordre de passage de la manche
  RoundStep _step = RoundStep.shiftGears;
  List<TurnOrderEntry> _turnOrderQueue = [];
  int _activeTurnIndex = -1;
  bool _playerClutteredThisRound = false;

  // Animation pas à pas du bot actif
  Timer? _botAnimTimer;
  BotTurnOutcome? _activeBotOutcome;
  int _botAnimStepIdx = 0;
  bool _isBotAnimating = false;

  bool _adrenalineEligible = false;
  bool _adrenalineEnabled = false;
  bool _adrenalineSpeedUsed = false;
  bool _boostUsed = false;
  bool _slipstreamUsed = false;
  int _cooldownsUsed = 0;
  int _superCoolUsed = 0;
  int _draftUsed = 0;
  int _reduceStressUsed = 0;
  int _flippedCardsThisRound = 0;
  Map<String, int> _chosenSpeedByCardId = {};
  int _scrapResolvedCount = 0;
  int _salvageUsed = 0;
  int _accelerationUsedCount = 0;
  Set<String> _declinedRefreshCardIds = {};
  bool _cornersResolved = false;
  List<CornerCheckResult> _lastCornerResults = const [];

  String? _lastHeatNotice;
  bool _lastHeatNoticeIsCooldown = false;

  // Cartes du joueur
  List<HeatCard> _drawPile = [];
  List<HeatCard> _hand = [];
  List<HeatCard> _playArea = [];
  List<HeatCard> _discardPile = [];
  List<HeatCard> _engineHeat = [];
  List<HeatCard> _stressReserve = [];

  // Bots adverses (0 à 7)
  late List<ShadowBot> _bots;
  Set<String> _adrenalineRacerIdsThisRound = {};

  final Set<String> _selectedCardIds = {};
  final List<String> _eventLog = [];
  final List<RaceRecapEntry> _recapEntries = [];

  int _playerShiftHeatPaid = 0;
  int _playerHeatSpentThisRound = 0;
  int _playerHeatMissingThisRound = 0;
  int _playerCooledThisRound = 0;
  bool _playerSpunOutThisRound = false;
  final List<String> _playerRoundDetails = [];

  // Historique d'annulation (action précédente & début de la manche en cours)
  final List<_GameSnapshot> _undoStack = [];
  _GameSnapshot? _roundStartSnapshot;

  @override
  void dispose() {
    _botAnimTimer?.cancel();
    super.dispose();
  }

  // Getters publics
  TrackConfig get track => _track;
  int get totalLaps => _totalLaps;
  bool get includeStartingUpgrades => _includeStartingUpgrades;
  bool get includeBonusCards => _includeBonusCards;
  bool get enableWeatherAndPress => _enableWeatherAndPress;
  TrackWeatherSetup get weatherSetup => _weatherSetup;
  Set<int> get pressCornerIds => Set.unmodifiable(_pressCornerIds);
  int get sponsorDeckCount => _sponsorDeck.length;
  HeatCard? get lastWonSponsorCard => _lastWonSponsorCard;
  String? get lastWonSponsorReason => _lastWonSponsorReason;
  bool get isOnFloodedSpace => _track.isFloodedProgress(_carProgress);
  bool get startedOnFloodedSpace => _startedOnFloodedSpace;
  bool get isInTunnel => _track.isTunnelProgress(_carProgress);
  bool get isCooldownForbidden =>
      _enableWeatherAndPress &&
      _weatherSetup.isCooldownForbiddenAtProgress(_track, _carProgress);
  bool get isSlipstreamForbidden =>
      _enableWeatherAndPress &&
      _weatherSetup.isSlipstreamForbiddenAtProgress(_track, _carProgress);
  bool get isFreeBoost =>
      _enableWeatherAndPress &&
      _weatherSetup.isFreeBoostAtProgress(_track, _carProgress);
  List<HeatCard> get unusedSponsorCards => [
        ..._hand.where((c) => c.isSponsor),
        ..._drawPile.where((c) => c.isSponsor),
        ..._discardPile.where((c) => c.isSponsor),
        ..._playArea.where((c) => c.isSponsor),
      ];

  int get playerCount => _playerCount;
  int? get fixedStartPosition => _fixedStartPosition;
  int get startPosition => _playerStartPosition;
  int get botCount => _bots.length;
  int get finishProgress => _totalLaps * _track.totalSpaces;
  int get finishLineDistance => max(0, _carProgress - finishProgress);
  int get roundNumber => _roundNumber;
  int get carProgress => _carProgress;
  int get carLane => _carLane;
  int get playerDiceRoll => _playerDiceRoll;
  bool get diceRolled => _diceRolled;
  int get pendingStepsToMove => _pendingStepsToMove;
  int get turnSpacesMoved => _turnSpacesMoved;
  int get turnSpeed => _turnSpeed;
  int get gear => _gear;
  int get roundStartGear => _roundStartGear;
  int get selectedTargetGear => _selectedTargetGear;
  RoundStep get step => _step;

  List<TurnOrderEntry> get turnOrderQueue => List.unmodifiable(_turnOrderQueue);
  int get activeTurnIndex => _activeTurnIndex;
  BotTurnOutcome? get activeBotOutcome => _activeBotOutcome;
  bool get isBotAnimating => _isBotAnimating;

  bool get adrenalineEligible => _adrenalineEligible;
  bool get adrenalineEnabled => _adrenalineEnabled;
  bool get adrenalineSpeedUsed => _adrenalineSpeedUsed;
  bool get boostUsed => _boostUsed;
  bool get slipstreamUsed => _slipstreamUsed;
  bool get cornersResolved => _cornersResolved;
  List<CornerCheckResult> get lastCornerResults =>
      List.unmodifiable(_lastCornerResults);

  String? get lastHeatNotice => _lastHeatNotice;
  bool get lastHeatNoticeIsCooldown => _lastHeatNoticeIsCooldown;

  List<HeatCard> get drawPile => List.unmodifiable(_drawPile);
  List<HeatCard> get hand => List.unmodifiable(_hand);
  List<HeatCard> get playArea => List.unmodifiable(_playArea);
  List<HeatCard> get discardPile => List.unmodifiable(_discardPile);
  List<HeatCard> get engineHeat => List.unmodifiable(_engineHeat);
  List<HeatCard> get stressReserve => List.unmodifiable(_stressReserve);
  Set<String> get selectedCardIds => Set.unmodifiable(_selectedCardIds);
  List<String> get eventLog => List.unmodifiable(_eventLog);
  List<RaceRecapEntry> get recapEntries => List.unmodifiable(_recapEntries);

  bool get canUndo =>
      _undoStack.isNotEmpty && _step != RoundStep.finished;

  bool get canRestartRound =>
      _roundStartSnapshot != null &&
      _undoStack.isNotEmpty &&
      _step != RoundStep.finished;

  List<RacerTrackState> get opponentStates =>
      _bots.map((b) => b.toTrackState()).toList();

  TrackSpace get currentSpace => _track.spaceForProgress(_carProgress);
  int get currentLap => _track.lapForProgress(_carProgress);
  bool get hasCrossedFinishLine => _carProgress >= finishProgress;
  int? get playerFinishRank => _playerFinishRank;

  int get heatCardsInHandCount => _hand.where((c) => c.isHeat).length;

  bool get canCooldownNow =>
      _step == RoundStep.react &&
      remainingCooldowns > 0 &&
      heatCardsInHandCount > 0;

  NextCornerInfo get nextCornerInfo => _track.nextCornerInfo(
        progress: _carProgress,
        totalLaps: _totalLaps,
      );

  List<RacerTrackState> get standings {
    final list = <RacerTrackState>[
      RacerTrackState(
        id: 'player',
        name: playerDisplayName,
        color: HeatColors.trackGreen,
        isHuman: true,
        progress: _carProgress,
        lane: _carLane,
        diceRoll: _playerDiceRoll,
        gear: _gear,
        previousGear: _roundStartGear,
        shiftHeatPaid: _playerShiftHeatPaid,
        engineHeatCount: _engineHeat.length,
        drawPileCount: _drawPile.length,
        discardPileCount: _discardPile.length,
        discardPile: List.unmodifiable(_discardPile),
        topDiscardCard: _discardPile.isEmpty ? null : _discardPile.last,
        revealedCardsThisRound: List.unmodifiable(_playArea),
        turnSpeed: _turnSpeed,
        lastHeatSpent: _playerHeatSpentThisRound,
        lastHeatMissing: _playerHeatMissingThisRound,
        lastCooledHeat: _playerCooledThisRound,
        lastSpunOut: _playerSpunOutThisRound,
        finished: _playerFinished,
        finishRank: _playerFinishRank,
      ),
      ..._bots.map((b) => b.toTrackState()),
    ];

    list.sort((a, b) {
      if (a.finishRank != null && b.finishRank != null) {
        return a.finishRank!.compareTo(b.finishRank!);
      }
      if (a.finishRank != null) return -1;
      if (b.finishRank != null) return 1;
      if (a.progress != b.progress) {
        return b.progress.compareTo(a.progress);
      }
      return a.lane.compareTo(b.lane);
    });
    return list;
  }

  List<TurnOrderEntry> get displayedTurnOrder {
    if (_turnOrderQueue.isNotEmpty) return _turnOrderQueue;
    return standings
        .where((r) => !r.finished)
        .map(
          (r) => TurnOrderEntry(
            racerId: r.id,
            name: r.name,
            color: r.color,
            isHuman: r.isHuman,
          ),
        )
        .toList();
  }

  TurnOrderEntry? get nextDriverInQueue {
    final nextIdx = _activeTurnIndex + 1;
    if (nextIdx >= 0 && nextIdx < _turnOrderQueue.length) {
      return _turnOrderQueue[nextIdx];
    }
    return null;
  }

  int get totalCooldownAvailable {
    if (isCooldownForbidden) return 0;
    var base = 0;
    if (_gear == 1) base = 3;
    if (_gear == 2) base = 1;
    if (_adrenalineEnabled) base += 1;
    base += _playArea.fold<int>(0, (s, c) => s + c.cooldownValue);
    if (_enableWeatherAndPress) {
      base += _weatherSetup.cooldownBonusAtProgress(_track, _carProgress);
    }
    return max(0, base);
  }

  int get remainingCooldowns =>
      max(0, totalCooldownAvailable - _cooldownsUsed);

  int get superCoolAvailable =>
      _playArea.fold<int>(0, (s, c) => s + c.superCoolValue);

  int get remainingSuperCool => max(0, superCoolAvailable - _superCoolUsed);

  bool get canUseSuperCool =>
      _step == RoundStep.react &&
      remainingSuperCool > 0 &&
      _discardPile.any((c) => c.isHeat);

  int get draftAvailable => _playArea.fold<int>(0, (s, c) => s + c.draftValue);

  int get remainingDraft => max(0, draftAvailable - _draftUsed);

  /// Retourne la case d'arrivée valide pour l'action Draft (cases libres jusqu'à
  /// se placer juste derrière une autre voiture, ne compte pas comme vitesse).
  int? get draftLandingProgress {
    if (remainingDraft <= 0) return null;
    final occupied = <int>{
      for (final b in _bots)
        if (b.progress > 0) b.progress,
    };
    for (var dist = 1; dist <= remainingDraft; dist++) {
      final candidate = _carProgress + dist;
      // Toutes les cases traversées et la case d'arrivée doivent être libres de voitures
      if (occupied.contains(candidate)) break;
      // La case juste devant doit contenir au moins une voiture
      if (occupied.contains(candidate + 1)) {
        return candidate;
      }
    }
    return null;
  }

  int get reduceStressAvailable =>
      _playArea.fold<int>(0, (s, c) => s + c.reduceStressValue);

  int get remainingReduceStress =>
      max(0, reduceStressAvailable - _reduceStressUsed);

  bool get canReduceStress =>
      _step == RoundStep.react &&
      remainingReduceStress > 0 &&
      _hand.any((c) => c.isStress);

  bool get canUseDraft =>
      _step == RoundStep.react &&
      _pendingStepsToMove == 0 &&
      draftLandingProgress != null;

  /// Nombre de cartes retournées cette manche (Stress, Amélioration + ou Boost).
  int get flippedCardsThisRound => _flippedCardsThisRound;

  /// Cartes à choix multiple de vitesse (ex: Freins 1|2|3|4) en attente d'un choix en Étape 3.
  List<HeatCard> get pendingSpeedChoiceCards => _playArea
      .where(
        (c) => c.hasSpeedChoices && !_chosenSpeedByCardId.containsKey(c.id),
      )
      .toList();

  Map<String, int> get chosenSpeedByCardId =>
      Map.unmodifiable(_chosenSpeedByCardId);

  /// Rebuts (obligatoire, Étape 5) : # premières cartes de la pioche → défausse.
  int get totalScrapRequired =>
      _playArea.fold<int>(0, (s, c) => s + c.scrapCount);

  int get pendingScrapCount => max(0, totalScrapRequired - _scrapResolvedCount);

  bool get hasPendingScrap =>
      _step == RoundStep.react && pendingScrapCount > 0;

  /// Sauvetage (optionnel, Étape 5) : jusqu'à # cartes de la défausse → mélangées dans la pioche.
  int get salvageAvailable =>
      _playArea.fold<int>(0, (s, c) => s + c.salvageValue);

  int get remainingSalvage => max(0, salvageAvailable - _salvageUsed);

  bool get canUseSalvage =>
      _step == RoundStep.react &&
      remainingSalvage > 0 &&
      _discardPile.isNotEmpty;

  /// Jeu direct (optionnel, Étape 5) : cartes jouables directement depuis la main.
  List<HeatCard> get directPlayableCardsInHand {
    if (_step != RoundStep.react || _pendingStepsToMove > 0) return const [];
    return _hand
        .where((c) => c.hasDirectPlay && _engineHeat.length >= c.heatCost)
        .toList();
  }

  bool canDirectPlayCard(HeatCard card) =>
      _step == RoundStep.react &&
      _pendingStepsToMove == 0 &&
      card.hasDirectPlay &&
      _hand.any((c) => c.id == card.id) &&
      _engineHeat.length >= card.heatCost;

  /// Accélération (optionnel, Étape 5) : +1 vitesse par carte retournée cette manche.
  int get accelerationCardsCount =>
      _playArea.where((c) => c.hasAcceleration).length;

  int get remainingAccelerationUses =>
      max(0, accelerationCardsCount - _accelerationUsedCount);

  bool get canUseAcceleration =>
      _step == RoundStep.react &&
      _pendingStepsToMove == 0 &&
      remainingAccelerationUses > 0 &&
      _flippedCardsThisRound > 0;

  /// Récupération (optionnel, fin d'Étape 5) : replacer les cartes concernées sur la pioche.
  List<HeatCard> get refreshablePlayedCards =>
      _playArea.where((c) => c.hasRefresh).toList();

  bool isRefreshEnabledFor(String cardId) =>
      !_declinedRefreshCardIds.contains(cardId);

  /// Ajustement total de la limite de vitesse des virages apporté par les cartes jouées.
  int get cardSpeedLimitAdjust =>
      _playArea.fold<int>(0, (sum, c) => sum + c.speedLimitAdjust);

  /// Limite de vitesse effective d'un virage pour le joueur (virage + état piste + cartes jouées).
  int effectiveCornerSpeedLimit(TrackCorner corner) {
    final tokenDelta = _enableWeatherAndPress
        ? _weatherSetup.cornerSpeedLimitDelta(corner)
        : 0;
    return max(0, corner.speedLimit + tokenDelta + cardSpeedLimitAdjust);
  }

  /// Coût Heat supplémentaire (Virage dangereux 🔥+1) si la vitesse dépasse la limite effective.
  int cornerOverheatExtra(TrackCorner corner) {
    if (!_enableWeatherAndPress) return 0;
    return _weatherSetup.overheatExtraHeat(corner);
  }

  /// Résumé lisible des modificateurs appliqués à un virage (ex: "base 4, -1 État piste, +1 Cartes").
  String? cornerModifierSummary(TrackCorner corner) {
    final parts = <String>[];
    final tokenDelta = _enableWeatherAndPress
        ? _weatherSetup.cornerSpeedLimitDelta(corner)
        : 0;
    if (tokenDelta != 0) {
      parts.add('${tokenDelta > 0 ? '+$tokenDelta' : '$tokenDelta'} État piste');
    }
    final cardDelta = cardSpeedLimitAdjust;
    if (cardDelta != 0) {
      parts.add('${cardDelta > 0 ? '+$cardDelta' : '$cardDelta'} Cartes');
    }
    final overheat = cornerOverheatExtra(corner);
    if (overheat > 0) {
      parts.add('🔥+$overheat Virage dangereux');
    }
    if (parts.isEmpty) return null;
    return 'base ${corner.speedLimit}, ${parts.join(', ')}';
  }

  List<CrossedCornerEvent> get crossedCornersThisTurn =>
      _track.crossedCorners(
        fromProgress: _roundStartProgress,
        toProgress: _carProgress,
        totalLaps: _totalLaps,
      );

  int get playableCardsInHandCount =>
      _hand.where((c) => c.canPlayNormally).length;

  bool get isClutteredHand => playableCardsInHandCount < _gear;

  int shiftHeatCost(int targetGear) {
    final diff = (targetGear - _roundStartGear).abs();
    if (diff > 2) return 99;
    var cost = diff == 2 ? 1 : 0;
    if (_startedOnFloodedSpace && targetGear < _roundStartGear) {
      cost += 1;
    }
    return cost;
  }

  bool canSelectGear(int targetGear) {
    if (targetGear < 1 || targetGear > 4) return false;
    final diff = (targetGear - _roundStartGear).abs();
    if (diff > 2) return false;
    return _engineHeat.length >= shiftHeatCost(targetGear);
  }

  bool get hasRealSlipstreamTarget =>
      _hasSlipstreamTargetFor('player', _carProgress);

  /// Bonus supplémentaire d'aspiration provenant des cartes Bonus jouées ce tour.
  int get bonusSlipstreamFromCards =>
      _playArea.fold(0, (sum, c) => sum + c.slipstreamBonus);

  /// Distance totale d'aspiration (+2 de base + bonus cartes + bonus météo/secteur).
  int get slipstreamDistance =>
      2 +
      bonusSlipstreamFromCards +
      (_enableWeatherAndPress
          ? _weatherSetup.slipstreamBonusAtProgress(_track, _carProgress)
          : 0);

  bool get canUseSlipstream {
    if (_step != RoundStep.slipstream || _slipstreamUsed) return false;
    if (_pendingStepsToMove > 0) return false;
    if (isSlipstreamForbidden) return false;
    if (!hasRealSlipstreamTarget) return false;
    if (_carProgress + slipstreamDistance >= finishProgress) return false;
    return true;
  }

  // ---------------------------------------------------------------------------
  // Snapshots : Annuler la dernière action / Recommencer la manche en cours
  // ---------------------------------------------------------------------------

  _GameSnapshot _captureSnapshot() => _GameSnapshot(
        roundNumber: _roundNumber,
        carProgress: _carProgress,
        carLane: _carLane,
        playerDiceRoll: _playerDiceRoll,
        diceRolled: _diceRolled,
        playerFinished: _playerFinished,
        playerFinishRank: _playerFinishRank,
        roundStartProgress: _roundStartProgress,
        moveFloorProgress: _moveFloorProgress,
        pendingStepsToMove: _pendingStepsToMove,
        turnSpacesMoved: _turnSpacesMoved,
        turnSpeed: _turnSpeed,
        gear: _gear,
        roundStartGear: _roundStartGear,
        selectedTargetGear: _selectedTargetGear,
        step: _step,
        turnOrderQueue: List<TurnOrderEntry>.from(_turnOrderQueue),
        activeTurnIndex: _activeTurnIndex,
        playerClutteredThisRound: _playerClutteredThisRound,
        activeBotOutcome: _activeBotOutcome,
        adrenalineEligible: _adrenalineEligible,
        adrenalineEnabled: _adrenalineEnabled,
        adrenalineSpeedUsed: _adrenalineSpeedUsed,
        boostUsed: _boostUsed,
        slipstreamUsed: _slipstreamUsed,
        cooldownsUsed: _cooldownsUsed,
        superCoolUsed: _superCoolUsed,
        draftUsed: _draftUsed,
        reduceStressUsed: _reduceStressUsed,
        flippedCardsThisRound: _flippedCardsThisRound,
        chosenSpeedByCardId: Map<String, int>.from(_chosenSpeedByCardId),
        scrapResolvedCount: _scrapResolvedCount,
        salvageUsed: _salvageUsed,
        accelerationUsedCount: _accelerationUsedCount,
        declinedRefreshCardIds: Set<String>.from(_declinedRefreshCardIds),
        cornersResolved: _cornersResolved,
        lastCornerResults: List<CornerCheckResult>.from(_lastCornerResults),
        lastHeatNotice: _lastHeatNotice,
        lastHeatNoticeIsCooldown: _lastHeatNoticeIsCooldown,
        drawPile: List<HeatCard>.from(_drawPile),
        hand: List<HeatCard>.from(_hand),
        playArea: List<HeatCard>.from(_playArea),
        discardPile: List<HeatCard>.from(_discardPile),
        engineHeat: List<HeatCard>.from(_engineHeat),
        stressReserve: List<HeatCard>.from(_stressReserve),
        adrenalineRacerIds: Set<String>.from(_adrenalineRacerIdsThisRound),
        selectedCardIds: Set<String>.from(_selectedCardIds),
        eventLog: List<String>.from(_eventLog),
        recapEntries: List<RaceRecapEntry>.from(_recapEntries),
        playerShiftHeatPaid: _playerShiftHeatPaid,
        playerHeatSpentThisRound: _playerHeatSpentThisRound,
        playerHeatMissingThisRound: _playerHeatMissingThisRound,
        playerCooledThisRound: _playerCooledThisRound,
        playerSpunOutThisRound: _playerSpunOutThisRound,
        playerRoundDetails: List<String>.from(_playerRoundDetails),
        botSnapshots: _bots.map((b) => b.captureSnapshot()).toList(),
      );

  void _restoreSnapshot(_GameSnapshot s) {
    _botAnimTimer?.cancel();
    _isBotAnimating = false;
    _botAnimStepIdx = 0;

    _roundNumber = s.roundNumber;
    _carProgress = s.carProgress;
    _carLane = s.carLane;
    _playerDiceRoll = s.playerDiceRoll;
    _diceRolled = s.diceRolled;
    _playerFinished = s.playerFinished;
    _playerFinishRank = s.playerFinishRank;
    _roundStartProgress = s.roundStartProgress;
    _moveFloorProgress = s.moveFloorProgress;
    _pendingStepsToMove = s.pendingStepsToMove;
    _turnSpacesMoved = s.turnSpacesMoved;
    _turnSpeed = s.turnSpeed;
    _gear = s.gear;
    _roundStartGear = s.roundStartGear;
    _selectedTargetGear = s.selectedTargetGear;
    _step = s.step;
    _turnOrderQueue = List<TurnOrderEntry>.from(s.turnOrderQueue);
    _activeTurnIndex = s.activeTurnIndex;
    _playerClutteredThisRound = s.playerClutteredThisRound;
    _activeBotOutcome = s.activeBotOutcome;
    _adrenalineEligible = s.adrenalineEligible;
    _adrenalineEnabled = s.adrenalineEnabled;
    _adrenalineSpeedUsed = s.adrenalineSpeedUsed;
    _boostUsed = s.boostUsed;
    _slipstreamUsed = s.slipstreamUsed;
    _cooldownsUsed = s.cooldownsUsed;
    _superCoolUsed = s.superCoolUsed;
    _draftUsed = s.draftUsed;
    _reduceStressUsed = s.reduceStressUsed;
    _flippedCardsThisRound = s.flippedCardsThisRound;
    _chosenSpeedByCardId = Map<String, int>.from(s.chosenSpeedByCardId);
    _scrapResolvedCount = s.scrapResolvedCount;
    _salvageUsed = s.salvageUsed;
    _accelerationUsedCount = s.accelerationUsedCount;
    _declinedRefreshCardIds = Set<String>.from(s.declinedRefreshCardIds);
    _cornersResolved = s.cornersResolved;
    _lastCornerResults = List<CornerCheckResult>.from(s.lastCornerResults);
    _lastHeatNotice = s.lastHeatNotice;
    _lastHeatNoticeIsCooldown = s.lastHeatNoticeIsCooldown;
    _drawPile = List<HeatCard>.from(s.drawPile);
    _hand = List<HeatCard>.from(s.hand);
    _playArea = List<HeatCard>.from(s.playArea);
    _discardPile = List<HeatCard>.from(s.discardPile);
    _engineHeat = List<HeatCard>.from(s.engineHeat);
    _stressReserve = List<HeatCard>.from(s.stressReserve);
    _adrenalineRacerIdsThisRound = Set<String>.from(s.adrenalineRacerIds);
    _selectedCardIds
      ..clear()
      ..addAll(s.selectedCardIds);
    _eventLog
      ..clear()
      ..addAll(s.eventLog);
    _recapEntries
      ..clear()
      ..addAll(s.recapEntries);
    _playerShiftHeatPaid = s.playerShiftHeatPaid;
    _playerHeatSpentThisRound = s.playerHeatSpentThisRound;
    _playerHeatMissingThisRound = s.playerHeatMissingThisRound;
    _playerCooledThisRound = s.playerCooledThisRound;
    _playerSpunOutThisRound = s.playerSpunOutThisRound;
    _playerRoundDetails
      ..clear()
      ..addAll(s.playerRoundDetails);

    for (var i = 0; i < _bots.length && i < s.botSnapshots.length; i++) {
      _bots[i].restoreSnapshot(s.botSnapshots[i]);
    }
  }

  void _pushUndoSnapshot() {
    _undoStack.add(_captureSnapshot());
    if (_undoStack.length > 35) {
      _undoStack.removeAt(0);
    }
  }

  void _markRoundStartSnapshot() {
    _undoStack.clear();
    _roundStartSnapshot = _captureSnapshot();
  }

  /// Annule la dernière action effectuée (ex: Boost, Adrénaline, changement de vitesse…).
  void undoLastAction() {
    if (!canUndo) return;
    final previous = _undoStack.removeLast();
    _restoreSnapshot(previous);
    notifyListeners();
  }

  /// Revient complètement au début de la manche en cours (Étape 1 : Changer de vitesse).
  void restartCurrentRound() {
    if (!canRestartRound) return;
    final start = _roundStartSnapshot!;
    _restoreSnapshot(start);
    _undoStack.clear();
    _log('Retour au début de la manche #$_roundNumber (Étape 1).');
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Initialisation de la course
  // ---------------------------------------------------------------------------

  void resetRace({
    TrackConfig? track,
    int? totalLaps,
    bool? includeStartingUpgrades,
    bool? includeBonusCards,
    bool? enableWeatherAndPress,
    int? playerCount,
    int? fixedStartPosition,
  }) {
    _botAnimTimer?.cancel();
    if (track != null) _track = track;
    if (totalLaps != null) _totalLaps = totalLaps;
    if (includeStartingUpgrades != null) {
      _includeStartingUpgrades = includeStartingUpgrades;
    }
    if (includeBonusCards != null) _includeBonusCards = includeBonusCards;
    if (enableWeatherAndPress != null) {
      _enableWeatherAndPress = enableWeatherAndPress;
    }
    if (playerCount != null) _playerCount = playerCount.clamp(1, 8);
    if (fixedStartPosition != null) {
      _fixedStartPosition = fixedStartPosition.clamp(1, _playerCount);
    }

    _weatherSetup = _enableWeatherAndPress
        ? TrackWeatherSetup.generate(_track, _random)
        : TrackWeatherSetup.empty();
    _pressCornerIds = _enableWeatherAndPress ? _track.pressCornerIds : {};
    _sponsorDeck = createSponsorDeck()..shuffle(_random);
    _startedOnFloodedSpace = false;

    _roundNumber = 1;
    _carProgress = 0;
    _carLane = 0;
    _playerDiceRoll = 0;
    _diceRolled = true;
    _playerFinished = false;
    _playerFinishRank = null;

    _roundStartProgress = 0;
    _moveFloorProgress = 0;
    _pendingStepsToMove = 0;
    _turnSpacesMoved = 0;
    _turnSpeed = 0;

    _gear = 1;
    _roundStartGear = 1;
    _selectedTargetGear = 1;
    _turnOrderQueue = [];
    _activeTurnIndex = -1;
    _playerClutteredThisRound = false;
    _activeBotOutcome = null;
    _botAnimStepIdx = 0;
    _isBotAnimating = false;

    _adrenalineEligible = false;
    _adrenalineEnabled = false;
    _adrenalineSpeedUsed = false;
    _boostUsed = false;
    _slipstreamUsed = false;
    _cooldownsUsed = 0;
    _superCoolUsed = 0;
    _draftUsed = 0;
    _reduceStressUsed = 0;
    _flippedCardsThisRound = 0;
    _chosenSpeedByCardId = {};
    _scrapResolvedCount = 0;
    _salvageUsed = 0;
    _accelerationUsedCount = 0;
    _declinedRefreshCardIds = {};
    _startedOnFloodedSpace = _track.isFloodedProgress(_carProgress);
    _cornersResolved = false;
    _lastCornerResults = const [];
    _lastHeatNotice = null;
    _lastHeatNoticeIsCooldown = false;
    _selectedCardIds.clear();
    _adrenalineRacerIdsThisRound = {};

    var stressDelta = 0;
    var heatDelta = 0;
    var shuffleHeatToDeck = 0;
    var placeHeatToDiscard = 0;
    if (_enableWeatherAndPress) {
      switch (_weatherSetup.weather.carSetup) {
        case WeatherCarSetupType.addStressToDeck:
          stressDelta = 1;
        case WeatherCarSetupType.removeStressFromDeck:
          stressDelta = -1;
        case WeatherCarSetupType.addHeatToEngine:
          heatDelta = 1;
        case WeatherCarSetupType.removeHeatFromEngine:
          heatDelta = -1;
        case WeatherCarSetupType.shuffleThreeHeatToDeck:
          shuffleHeatToDeck = 3;
        case WeatherCarSetupType.placeThreeHeatToDiscard:
          placeHeatToDiscard = 3;
      }
    }

    _drawPile = createDeutschlandStarterDeck(
      includeStartingUpgrades: _includeStartingUpgrades,
      includeBonusCards: _includeBonusCards,
      stressCount: max(0, _track.stressCount + stressDelta),
    );
    _drawPile.addAll(_initialExtraDeckCards);
    for (var i = 0; i < shuffleHeatToDeck; i++) {
      _drawPile.add(HeatCard(id: 'w_heat_deck_$i', type: HeatCardType.heat));
    }
    _drawPile.shuffle(_random);

    _engineHeat = createDeutschlandEngineHeat(
      heatCount: max(0, _track.engineHeatCount + heatDelta),
    );
    _stressReserve = createStressReserve();
    _hand = [];
    _playArea = [];
    _discardPile = [
      for (var i = 0; i < placeHeatToDiscard; i++)
        HeatCard(id: 'w_heat_disc_$i', type: HeatCardType.heat),
    ];
    _eventLog.clear();
    _recapEntries.clear();
    _playerShiftHeatPaid = 0;
    _playerHeatSpentThisRound = 0;
    _playerHeatMissingThisRound = 0;
    _playerCooledThisRound = 0;
    _playerSpunOutThisRound = false;
    _playerRoundDetails.clear();
    _undoStack.clear();
    _roundStartSnapshot = null;

    _bots = createOpponentBots(
      botCount: _playerCount - 1,
      random: _random,
      includeStartingUpgrades: _includeStartingUpgrades,
      track: _track,
    );

    for (var i = 0; i < startingSponsorCount; i++) {
      if (_sponsorDeck.isNotEmpty) {
        _hand.add(_sponsorDeck.removeAt(0));
      }
    }
    _drawUpToSeven();
    _assignStartingGrid();

    final modeLabel = _includeStartingUpgrades
        ? 'Avec cartes 0/5'
        : 'Compétition (sans 0/5)';
    final bonusLabel = _includeBonusCards ? ' • Carte Bonus Blanche' : '';

    _step = RoundStep.shiftGears;
    _log(
      'Départ sur ${_track.name} ($_totalLaps tours • $_playerCount joueurs • '
      '$modeLabel$bonusLabel) — $playerDisplayName part P$_playerStartPosition !',
    );
    _markRoundStartSnapshot();
    notifyListeners();
  }

  /// Place tous les pilotes sur la grille (position fixe ou aléatoire décidée avant le départ).
  void _assignStartingGrid() {
    final orderedIds = <String>[];
    if (_bots.isEmpty) {
      _playerStartPosition = 1;
      orderedIds.add('player');
    } else if (_fixedStartPosition != null) {
      final pos = _fixedStartPosition!.clamp(1, _playerCount);
      _playerStartPosition = pos;
      final botIds = _bots.map((b) => b.id).toList()..shuffle(_random);
      var botIdx = 0;
      for (var slot = 1; slot <= _playerCount; slot++) {
        if (slot == pos) {
          orderedIds.add('player');
        } else {
          orderedIds.add(botIds[botIdx++]);
        }
      }
    } else {
      final allIds = <String>['player', ..._bots.map((b) => b.id)]
        ..shuffle(_random);
      orderedIds.addAll(allIds);
      _playerStartPosition = orderedIds.indexOf('player') + 1;
    }

    for (var i = 0; i < orderedIds.length; i++) {
      final gridProgress = -(i ~/ 2);
      final gridLane = i % 2;
      if (orderedIds[i] == 'player') {
        _carProgress = gridProgress;
        _carLane = gridLane;
        _roundStartProgress = _carProgress;
        _moveFloorProgress = _carProgress;
      } else {
        final bot = _bots.firstWhere((b) => b.id == orderedIds[i]);
        bot.progress = gridProgress;
        bot.lane = gridLane;
      }
    }
  }

  // ---------------------------------------------------------------------------
  // ÉTAPE 1 : Changer de vitesse
  // ---------------------------------------------------------------------------

  void selectTargetGear(int targetGear) {
    if (_step != RoundStep.shiftGears) return;
    if (!canSelectGear(targetGear)) return;
    _selectedTargetGear = targetGear;
    notifyListeners();
  }

  void confirmShiftGear() {
    if (_step != RoundStep.shiftGears) return;
    final cost = shiftHeatCost(_selectedTargetGear);
    if (cost > _engineHeat.length) return;

    _pushUndoSnapshot();
    _lastHeatNotice = null;
    _playerShiftHeatPaid = cost;
    if (cost > 0) {
      _payHeat(
        cost,
        reason: 'Changement de vitesse ±2 ($_roundStartGear → $_selectedTargetGear)',
      );
      _playerRoundDetails.add(
        'Levier V$_roundStartGear → V$_selectedTargetGear : 🔥 -1 Heat',
      );
    } else if (_selectedTargetGear != _roundStartGear) {
      _log('Étape 1 : Vitesse $_roundStartGear → $_selectedTargetGear.');
      _playerRoundDetails.add('Levier V$_roundStartGear → V$_selectedTargetGear');
    } else {
      _playerRoundDetails.add('Levier maintenu en V$_selectedTargetGear');
      _log('Étape 1 : Maintien en vitesse $_selectedTargetGear.');
    }

    _gear = _selectedTargetGear;
    _selectedCardIds.clear();
    _step = RoundStep.playCards;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // ÉTAPE 2 : Jouer des cartes (simultané) → ordre de passage
  // ---------------------------------------------------------------------------

  bool canToggleCardInHand(HeatCard card) {
    if (_step == RoundStep.playCards) {
      if (_selectedCardIds.contains(card.id)) return true;
      if (_selectedCardIds.length >= _gear) return false;
      if (card.heatCost > 0) {
        final alreadySelectedHeatCost = _hand
            .where((c) => _selectedCardIds.contains(c.id))
            .fold<int>(0, (sum, c) => sum + c.heatCost);
        if (_engineHeat.length < alreadySelectedHeatCost + card.heatCost) {
          return false;
        }
      }
      if (card.canPlayNormally) return true;
      if (isClutteredHand) {
        final selectedPlayable = _hand
            .where((c) => _selectedCardIds.contains(c.id) && c.canPlayNormally)
            .length;
        return selectedPlayable == playableCardsInHandCount;
      }
      return false;
    }

    if (_step == RoundStep.react) {
      return card.isHeat && remainingCooldowns > 0;
    }

    if (_step == RoundStep.discard) {
      return card.canDiscard;
    }

    return false;
  }

  void onHandCardTapped(HeatCard card) {
    if (_step == RoundStep.playCards) {
      if (_selectedCardIds.contains(card.id)) {
        _selectedCardIds.remove(card.id);
        notifyListeners();
        return;
      }
      if (!canToggleCardInHand(card)) return;
      _selectedCardIds.add(card.id);
      notifyListeners();
      return;
    }

    if (_step == RoundStep.react) {
      if (card.isHeat && remainingCooldowns > 0) {
        _pushUndoSnapshot();
        _cooldownHeatCard(card);
      }
      return;
    }

    if (_step == RoundStep.discard) {
      if (!card.canDiscard) return;
      if (_selectedCardIds.contains(card.id)) {
        _selectedCardIds.remove(card.id);
      } else {
        _selectedCardIds.add(card.id);
      }
      notifyListeners();
    }
  }

  bool get canConfirmPlayCards =>
      _step == RoundStep.playCards && _selectedCardIds.length == _gear;

  void confirmPlayCards() {
    if (!canConfirmPlayCards) return;

    _pushUndoSnapshot();

    // 1. Les bots planifient simultanément leurs vraies cartes
    for (final bot in _bots) {
      if (!bot.finished) {
        bot.planTurn(
          totalLaps: _totalLaps,
          weatherSetup: _enableWeatherAndPress ? _weatherSetup : null,
        );
      }
    }

    // 2. Jouer les cartes du joueur face cachée dans _playArea
    final chosen = _hand.where((c) => _selectedCardIds.contains(c.id)).toList();
    _hand.removeWhere((c) => _selectedCardIds.contains(c.id));
    _playArea.addAll(chosen);
    _selectedCardIds.clear();
    _playerClutteredThisRound = chosen.any((c) => c.isHeat);

    // Coût en Heat (Surchauffe obligatoire) des cartes Amélioration / Bonus jouées
    final cardHeatCost = chosen.fold<int>(0, (sum, c) => sum + c.heatCost);
    if (cardHeatCost > 0) {
      final heatCardNames = chosen
          .where((c) => c.heatCost > 0)
          .map((c) => c.displayName)
          .join(', ');
      _payHeat(cardHeatCost, reason: 'Surchauffe ($heatCardNames)');
    }

    // 3. Figer l'ordre de résolution : TOUJOURS le pilote devant qui commence !
    final activeOrder = standings.where((r) => !r.finished).toList();

    // Règle officielle p. 5 : Adrénaline pour le dernier pilote (ou les 2 derniers si >= 5 joueurs au départ)
    _adrenalineRacerIdsThisRound = {};
    if (_playerCount >= 2 && activeOrder.isNotEmpty) {
      final adrCount = _playerCount >= 5 ? 2 : 1;
      for (var k = 0; k < adrCount && k < activeOrder.length; k++) {
        _adrenalineRacerIdsThisRound.add(
          activeOrder[activeOrder.length - 1 - k].id,
        );
      }
    }
    _adrenalineEligible = _adrenalineRacerIdsThisRound.contains('player');

    _turnOrderQueue = activeOrder
        .map(
          (r) => TurnOrderEntry(
            racerId: r.id,
            name: r.name,
            color: r.color,
            isHuman: r.isHuman,
          ),
        )
        .toList();
    _activeTurnIndex = 0;

    _beginTurnForCurrentQueueIndex();
  }

  void _beginTurnForCurrentQueueIndex() {
    _botAnimTimer?.cancel();
    _isBotAnimating = false;
    _activeBotOutcome = null;

    if (_activeTurnIndex < 0 || _activeTurnIndex >= _turnOrderQueue.length) {
      _finishCurrentRound();
      return;
    }

    final current = _turnOrderQueue[_activeTurnIndex];
    if (current.isHuman) {
      if (_playerClutteredThisRound) {
        _log(
          'Main encombrée (p. 7) : tu n\'avances pas ce tour, boîte remise en V1.',
        );
        _gear = 1;
        _discardPile.addAll(_playArea);
        _playArea.clear();
        _step = RoundStep.replenishHand;
        notifyListeners();
        return;
      }

      _step = RoundStep.revealAndMove;
      _resolveRevealedCards();
      notifyListeners();
    } else {
      final bot = _bots.firstWhere((b) => b.id == current.racerId);
      _startVisibleBotTurn(bot);
    }
  }

  void _startVisibleBotTurn(ShadowBot bot) {
    final hasAdrenaline = _adrenalineRacerIdsThisRound.contains(bot.id);
    final outcome = bot.resolveTurn(
      hasAdrenaline: hasAdrenaline,
      totalLaps: _totalLaps,
      sharedStressReserve: _stressReserve,
      hasSlipstreamTarget: (p) => _hasSlipstreamTargetFor(bot.id, p),
      findOpenSpot: (botId, desired) =>
          _findOpenSpot(racerId: botId, desiredProgress: desired),
      weatherSetup: _enableWeatherAndPress ? _weatherSetup : null,
    );

    _step = RoundStep.botTurn;
    _activeBotOutcome = outcome;
    _botAnimStepIdx = 0;
    _log(outcome.summary);
    _addRecapEntry(
      RaceRecapEntry(
        roundNumber: _roundNumber,
        racerId: outcome.botId,
        racerName: outcome.botName,
        racerColor: outcome.botColor,
        isHuman: false,
        previousGear: outcome.previousGear,
        finalGear: outcome.finalGear,
        shiftHeatPaid: outcome.shiftHeatPaid,
        cards: outcome.revealedCards,
        speed: outcome.speed,
        spaceNumber:
            _track.spaceForProgress(outcome.finalProgress).spaceNumber,
        engineHeatRemaining: outcome.engineHeatRemaining,
        heatSpent: outcome.totalHeatSpent,
        heatMissing: outcome.cornerHeatMissing,
        cooledHeat: outcome.cooledHeatCount,
        spunOut: outcome.spunOut,
        details: outcome.actionDetails,
      ),
    );

    if (outcome.pathProgresses.isEmpty) {
      bot.progress = outcome.finalProgress;
      bot.lane = outcome.finalLane;
      _isBotAnimating = false;
      notifyListeners();
      return;
    }

    _isBotAnimating = true;
    _applyBotAnimStep(bot, outcome);
    notifyListeners();

    if (_isBotAnimating) {
      _botAnimTimer = Timer.periodic(const Duration(milliseconds: 190), (t) {
        _applyBotAnimStep(bot, outcome);
        if (!_isBotAnimating) {
          t.cancel();
        }
        notifyListeners();
      });
    }
  }

  void _applyBotAnimStep(ShadowBot bot, BotTurnOutcome outcome) {
    if (_botAnimStepIdx < outcome.pathProgresses.length) {
      bot.progress = outcome.pathProgresses[_botAnimStepIdx];
      _botAnimStepIdx++;
      if (_botAnimStepIdx >= outcome.pathProgresses.length) {
        bot.progress = outcome.finalProgress;
        bot.lane = outcome.finalLane;
        _isBotAnimating = false;
      } else {
        bot.lane = _visualLaneFor(bot.id, bot.progress);
      }
    } else {
      bot.progress = outcome.finalProgress;
      bot.lane = outcome.finalLane;
      _isBotAnimating = false;
    }
  }

  void proceedAfterBotTurn() {
    if (_step != RoundStep.botTurn) return;
    _botAnimTimer?.cancel();
    if (_activeBotOutcome != null) {
      final bot = _bots.firstWhere((b) => b.id == _activeBotOutcome!.botId);
      bot.progress = _activeBotOutcome!.finalProgress;
      bot.lane = _activeBotOutcome!.finalLane;
    }
    _isBotAnimating = false;
    _activeBotOutcome = null;
    _activeTurnIndex++;
    _beginTurnForCurrentQueueIndex();
  }

  // ---------------------------------------------------------------------------
  // ÉTAPE 3 : Révéler & Avancer (Joueur)
  // ---------------------------------------------------------------------------

  void _resolveRevealedCards() {
    var speed = 0;
    final revealedSummary = <String>[];
    final initialCards = List<HeatCard>.from(_playArea);

    // 1. Règle p. 4 : toujours commencer par résoudre les symboles (+) (Stress & Améliorations +)
    for (final card in initialCards) {
      final flips = card.isStress ? 1 : card.boostFlipCount;
      for (var i = 0; i < flips; i++) {
        final reason =
            card.isStress ? 'Stress (+)' : '${card.displayName} (+)';
        final result = _flipUntilBasicCard(reason: reason);
        if (result != null) {
          _playArea.add(result);
          _flippedCardsThisRound++;
          speed += result.speedValue ?? 0;
          revealedSummary.add('$reason → ${result.displayName}');
        }
      }
    }

    // 2. Additionner les valeurs fixes (les cartes à choix multiple attendent le choix du joueur)
    for (final card in initialCards) {
      if (!card.hasSpeedChoices && card.speedValue != null) {
        speed += card.speedValue!;
        revealedSummary.add(card.displayName);
      } else if (card.hasSpeedChoices) {
        revealedSummary.add('${card.displayName} (choix en attente)');
      }
    }

    _turnSpeed = speed;
    _moveFloorProgress = _carProgress;
    if (pendingSpeedChoiceCards.isEmpty) {
      _pendingStepsToMove = speed;
      _log(
        'À ton tour (Étape 3) : ${revealedSummary.join(', ')} → Vitesse $_turnSpeed.',
      );
    } else {
      _pendingStepsToMove = 0;
      _log(
        'À ton tour (Étape 3) : ${revealedSummary.join(', ')} — choisis la valeur de tes cartes à choix multiple.',
      );
    }
  }

  /// Choisit la valeur de vitesse pour une carte à choix multiple (ex: Freins 1|2|3|4, R.P.M. 1|2) en Étape 3.
  void selectSpeedChoice(String cardId, int value) {
    if (_step != RoundStep.revealAndMove) return;
    final idx = _playArea.indexWhere((c) => c.id == cardId);
    if (idx == -1) return;
    final card = _playArea[idx];
    if (!card.speedChoices.contains(value)) return;
    if (_chosenSpeedByCardId.containsKey(cardId)) return;

    _pushUndoSnapshot();
    _chosenSpeedByCardId[cardId] = value;
    _turnSpeed += value;
    _playerRoundDetails.add('${card.displayName} → choix $value');
    _log('Étape 3 : ${card.displayName} réglée sur $value.');

    if (pendingSpeedChoiceCards.isEmpty) {
      _moveFloorProgress = _carProgress;
      _pendingStepsToMove = _turnSpeed;
      _log('Étape 3 : Vitesse finale $_turnSpeed — avance de $_turnSpeed cases.');
    }
    notifyListeners();
  }

  HeatCard? _flipUntilBasicCard({required String reason}) {
    final discardedNames = <String>[];
    var guard = 0;
    while (guard < 60) {
      guard++;
      if (_drawPile.isEmpty) {
        if (_discardPile.isEmpty) break;
        _reshuffleDiscardIntoDraw(silent: true);
      }
      final flipped = _drawPile.removeLast();
      if (flipped.isBasic) {
        if (discardedNames.isNotEmpty) {
          _log(
            '$reason : défaussé [${discardedNames.join(', ')}] → '
            '${flipped.displayName} (+${flipped.speedValue}).',
          );
        } else {
          _log('$reason : ${flipped.displayName} (+${flipped.speedValue}).');
        }
        return flipped;
      } else {
        discardedNames.add(flipped.displayName);
        _discardPile.add(flipped);
      }
    }
    return null;
  }

  void stepCarForward() {
    if (_pendingStepsToMove <= 0) return;
    _carProgress++;
    _pendingStepsToMove--;
    _turnSpacesMoved++;
    if (_pendingStepsToMove == 0) {
      _applyPlayerFinalPlacement();
    } else {
      _carLane = _visualLaneFor('player', _carProgress);
    }
    notifyListeners();
  }

  void stepCarBackward() {
    if (_carProgress <= _moveFloorProgress) return;
    _carProgress--;
    _pendingStepsToMove++;
    if (_turnSpacesMoved > 0) _turnSpacesMoved--;
    _carLane = _visualLaneFor('player', _carProgress);
    notifyListeners();
  }

  void autoFinishMovement() {
    if (_pendingStepsToMove <= 0) return;
    _pushUndoSnapshot();
    _carProgress += _pendingStepsToMove;
    _turnSpacesMoved += _pendingStepsToMove;
    _pendingStepsToMove = 0;
    _applyPlayerFinalPlacement();
    notifyListeners();
  }

  void _applyPlayerFinalPlacement() {
    final desired = _carProgress;
    final placed = _findOpenSpot(racerId: 'player', desiredProgress: desired);
    _carProgress = placed.progress;
    _carLane = placed.lane;
    if (placed.progress < desired) {
      _log(
        'Case bloquée par 2 voitures ! Replacé sur la case libre derrière '
        '(case ${currentSpace.spaceNumber}).',
      );
    }
  }

  int _visualLaneFor(String racerId, int progress) {
    final lane0Occupied = (racerId != 'player' &&
            !_playerFinished &&
            _carProgress == progress &&
            _carLane == 0) ||
        _bots.any(
          (b) =>
              b.id != racerId &&
              !b.finished &&
              b.progress == progress &&
              b.lane == 0,
        );
    return lane0Occupied ? 1 : 0;
  }

  void proceedFromRevealAndMove() {
    if (_step != RoundStep.revealAndMove ||
        pendingSpeedChoiceCards.isNotEmpty ||
        _pendingStepsToMove > 0) {
      return;
    }
    _pushUndoSnapshot();
    if (_adrenalineEligible) {
      _step = RoundStep.adrenaline;
    } else {
      _adrenalineEnabled = false;
      _step = RoundStep.react;
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // ÉTAPE 4 : Adrénaline
  // ---------------------------------------------------------------------------

  void chooseAdrenaline({required bool activate}) {
    if (_step != RoundStep.adrenaline) return;
    _pushUndoSnapshot();
    _adrenalineEnabled = activate && _adrenalineEligible;
    if (_adrenalineEnabled) {
      _log('Étape 4 : Adrénaline activée (+1 Vitesse/case et +1 Refroidissement).');
    }
    _step = RoundStep.react;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // ÉTAPE 5 : Réagir (Refroidissement, Boost, Adrénaline +1)
  // ---------------------------------------------------------------------------

  void cooldownOneHeat() {
    if (!canCooldownNow) return;
    _pushUndoSnapshot();
    final card = _hand.firstWhere((c) => c.isHeat);
    _cooldownHeatCard(card);
  }

  void cooldownAllPossibleHeat() {
    if (!canCooldownNow) return;
    _pushUndoSnapshot();
    var count = 0;
    while (remainingCooldowns > 0) {
      final idx = _hand.indexWhere((c) => c.isHeat);
      if (idx == -1) break;
      _engineHeat.add(_hand.removeAt(idx));
      _cooldownsUsed++;
      count++;
    }
    if (count > 0) {
      _playerCooledThisRound += count;
      _playerRoundDetails.add('❄️ Refroidissement : +$count Heat (Main → Moteur)');
      _lastHeatNotice =
          '❄️ $count carte(s) Heat renvoyée(s) : Main → Moteur (${_engineHeat.length} dans le moteur)';
      _lastHeatNoticeIsCooldown = true;
      _log(
        'Étape 5 (Refroidissement) : $count Heat renvoyée(s) de la main vers le moteur.',
      );
      notifyListeners();
    }
  }

  void _cooldownHeatCard(HeatCard card) {
    if (_step != RoundStep.react || remainingCooldowns <= 0) return;
    if (!card.isHeat) return;
    _hand.remove(card);
    _engineHeat.add(card);
    _cooldownsUsed++;
    _playerCooledThisRound++;
    _playerRoundDetails.add('❄️ Refroidissement : +1 Heat (Main → Moteur)');
    _lastHeatNotice =
        '❄️ 1 Heat renvoyée : Main → Moteur (${_engineHeat.length} dans le moteur)';
    _lastHeatNoticeIsCooldown = true;
    _log(
      'Étape 5 (Refroidissement) : 1 Heat renvoyée au moteur (restant : $remainingCooldowns).',
    );
    notifyListeners();
  }

  void activateAdrenalineSpeedBonus() {
    if (_step != RoundStep.react ||
        !_adrenalineEnabled ||
        _adrenalineSpeedUsed) {
      return;
    }
    _pushUndoSnapshot();
    _adrenalineSpeedUsed = true;
    _turnSpeed += 1;
    _moveFloorProgress = _carProgress;
    _pendingStepsToMove += 1;
    _playerRoundDetails.add('⚡ Adrénaline +1 Vitesse');
    _log('Étape 5 (Adrénaline +1) : +1 Vitesse (total $_turnSpeed) et +1 case.');
    notifyListeners();
  }

  void activateBoost() {
    if (_step != RoundStep.react || _boostUsed) return;
    final free = isFreeBoost;
    if (!free && _engineHeat.isEmpty) return;
    _pushUndoSnapshot();
    _boostUsed = true;
    if (!free) {
      _payHeat(1, reason: 'Boost');
    }
    final card = _flipUntilBasicCard(
      reason: free ? 'Boost Contrôle Heat (0 Heat)' : 'Boost (1 Heat)',
    );
    if (card != null) {
      _playArea.add(card);
      _flippedCardsThisRound++;
      final add = card.speedValue ?? 0;
      _turnSpeed += add;
      _moveFloorProgress = _carProgress;
      _pendingStepsToMove += add;
      _log(
        free
            ? 'Étape 5 (Boost Contrôle Heat) : 0 Heat, +$add cases et +$add Vitesse (total $_turnSpeed).'
            : 'Étape 5 (Boost) : +$add cases et +$add Vitesse (total $_turnSpeed).',
      );
    }
    notifyListeners();
  }

  /// Symbole Réduire Stress # (Étape 5) : défausse jusqu'à # Stress de sa main.
  void useReduceStress() {
    if (!canReduceStress) return;
    _pushUndoSnapshot();
    final idx = _hand.indexWhere((c) => c.isStress);
    if (idx == -1) return;
    _discardPile.add(_hand.removeAt(idx));
    _reduceStressUsed++;
    _playerRoundDetails.add('🛡️ Réduire Stress : 1 Stress défaussé');
    _log('Étape 5 (Réduire Stress) : 1 carte Stress défaussée de ta main.');
    notifyListeners();
  }

  /// Symbole Super Cool # (Heavy Rain, Étape 5) : renvoie jusqu'à # Heat de la défausse vers le moteur.
  void useSuperCool() {
    if (!canUseSuperCool) return;
    _pushUndoSnapshot();
    final idx = _discardPile.lastIndexWhere((c) => c.isHeat);
    if (idx == -1) return;
    final heat = _discardPile.removeAt(idx);
    _engineHeat.add(heat);
    _superCoolUsed++;
    _playerCooledThisRound++;
    _playerRoundDetails.add('🟣 Super Cool : +1 Heat (Défausse → Moteur)');
    _lastHeatNotice =
        '🟣 Super Cool : 1 Heat renvoyée Défausse → Moteur (${_engineHeat.length} dans le moteur)';
    _lastHeatNoticeIsCooldown = true;
    _log('Étape 5 (Super Cool) : 1 Heat renvoyée de la défausse vers le moteur.');
    notifyListeners();
  }

  /// Symbole Draft # (Tunnel Vision, Étape 5) : avance jusqu'à # cases libres derrière une voiture.
  void useDraft() {
    if (!canUseDraft) return;
    final target = draftLandingProgress;
    if (target == null) return;
    _pushUndoSnapshot();
    final dist = target - _carProgress;
    _draftUsed = draftAvailable;
    _moveFloorProgress = _carProgress;
    _pendingStepsToMove += dist;
    _playerRoundDetails.add('⬆️ Draft : +$dist case(s) (hors vitesse)');
    _log('Étape 5 (Draft) : +$dist case(s) derrière le peloton (hors vitesse).');
    notifyListeners();
  }

  /// Symbole obligatoire Rebuts # (Étape 5) : défausse les # premières cartes du paquet.
  void applyScrap() {
    if (!hasPendingScrap) return;
    _pushUndoSnapshot();
    final toScrap = pendingScrapCount;
    final scrappedNames = <String>[];
    for (var i = 0; i < toScrap; i++) {
      if (_drawPile.isEmpty) {
        if (_discardPile.isEmpty) break;
        _reshuffleDiscardIntoDraw(silent: true);
      }
      final card = _drawPile.removeLast();
      _discardPile.add(card);
      scrappedNames.add(card.displayName);
    }
    _scrapResolvedCount = totalScrapRequired;
    _playerRoundDetails.add(
      '🗑️ Rebuts : ${scrappedNames.length} carte(s) Pioche → Défausse',
    );
    _log(
      'Étape 5 (Rebuts obligatoire) : ${scrappedNames.length} carte(s) défaussée(s) du paquet (${scrappedNames.join(', ')}).',
    );
    notifyListeners();
  }

  /// Symbole optionnel Sauvetage # (Étape 5) : choisit jusqu'à # cartes dans la défausse et les mélange dans le paquet.
  void useSalvage(List<String> cardIds) {
    if (!canUseSalvage || cardIds.isEmpty) return;
    _pushUndoSnapshot();
    final limit = remainingSalvage;
    final picked = <HeatCard>[];
    for (final id in cardIds) {
      if (picked.length >= limit) break;
      final idx = _discardPile.indexWhere((c) => c.id == id);
      if (idx != -1) {
        picked.add(_discardPile.removeAt(idx));
      }
    }
    if (picked.isEmpty) return;
    _drawPile.addAll(picked);
    _drawPile.shuffle(_random);
    _salvageUsed += picked.length;
    final names = picked.map((c) => c.displayName).join(', ');
    _playerRoundDetails.add(
      '👁️ Sauvetage : ${picked.length} carte(s) Défausse → Pioche',
    );
    _log(
      'Étape 5 (Sauvetage) : ${picked.length} carte(s) remélangée(s) dans le paquet ($names).',
    );
    notifyListeners();
  }

  /// Symbole optionnel Jeu direct (Étape 5) : joue une carte directement depuis la main.
  void playDirectCard(HeatCard card) {
    if (!canDirectPlayCard(card)) return;
    _pushUndoSnapshot();
    final idx = _hand.indexWhere((c) => c.id == card.id);
    if (idx == -1) return;
    final played = _hand.removeAt(idx);
    _playArea.add(played);

    if (played.heatCost > 0) {
      _payHeat(played.heatCost, reason: 'Jeu direct (${played.displayName})');
    }

    var addedSpeed = played.speedValue ?? 0;
    for (var i = 0; i < played.boostFlipCount; i++) {
      final flipped = _flipUntilBasicCard(
        reason: 'Jeu direct ${played.displayName} (+)',
      );
      if (flipped != null) {
        _playArea.add(flipped);
        _flippedCardsThisRound++;
        addedSpeed += flipped.speedValue ?? 0;
      }
    }

    if (addedSpeed > 0) {
      _turnSpeed += addedSpeed;
      _moveFloorProgress = _carProgress;
      _pendingStepsToMove += addedSpeed;
    }

    _playerRoundDetails.add(
      '✋ Jeu direct : ${played.displayName} (+$addedSpeed Vitesse)',
    );
    _log(
      'Étape 5 (Jeu direct) : ${played.displayName} jouée depuis la main (+$addedSpeed Vitesse, total $_turnSpeed).',
    );
    notifyListeners();
  }

  /// Symbole optionnel Accélération (Étape 5) : +1 vitesse pour chaque carte retournée cette manche.
  void activateAcceleration() {
    if (!canUseAcceleration) return;
    _pushUndoSnapshot();
    final add = _flippedCardsThisRound;
    _accelerationUsedCount++;
    _turnSpeed += add;
    _moveFloorProgress = _carProgress;
    _pendingStepsToMove += add;
    _playerRoundDetails.add(
      '⚡ Accélération : +$add Vitesse ($add carte(s) retournée(s))',
    );
    _log(
      'Étape 5 (Accélération) : +$add Vitesse et +$add cases ($add carte(s) retournée(s) cette manche, total $_turnSpeed).',
    );
    notifyListeners();
  }

  /// Symbole optionnel Récupération (fin d'Étape 5) : active ou désactive la remise sur le paquet pour une carte.
  void toggleRefreshForCard(String cardId) {
    if (_step != RoundStep.react) return;
    if (_declinedRefreshCardIds.contains(cardId)) {
      _declinedRefreshCardIds.remove(cardId);
    } else {
      _declinedRefreshCardIds.add(cardId);
    }
    notifyListeners();
  }

  void proceedFromReact() {
    if (_step != RoundStep.react ||
        _pendingStepsToMove > 0 ||
        hasPendingScrap) {
      return;
    }
    _pushUndoSnapshot();
    // Symbole optionnel Récupération (Refresh) : remettre les cartes choisies sur le dessus de la pioche
    final refreshed = _playArea
        .where((c) => c.hasRefresh && isRefreshEnabledFor(c.id))
        .toList();
    if (refreshed.isNotEmpty) {
      final refreshedIds = refreshed.map((c) => c.id).toSet();
      _playArea.removeWhere((c) => refreshedIds.contains(c.id));
      _drawPile.addAll(refreshed);
      _playerRoundDetails.add(
        '🔄 Récupération : ${refreshed.map((c) => c.displayName).join(', ')} → dessus de la pioche',
      );
      _log(
        'Étape 5 (Récupération) : ${refreshed.length} carte(s) replacée(s) sur le dessus du paquet.',
      );
    }
    _step = RoundStep.slipstream;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // ÉTAPE 6 : Aspiration
  // ---------------------------------------------------------------------------

  void activateSlipstream() {
    if (!canUseSlipstream) return;
    _pushUndoSnapshot();
    _slipstreamUsed = true;
    _moveFloorProgress = _carProgress;
    final dist = slipstreamDistance;
    final bonus = bonusSlipstreamFromCards;
    _pendingStepsToMove += dist;
    _playerRoundDetails.add(
      bonus > 0
          ? '⏩ Aspiration (+$dist cases : +2 & +$bonus Bonus)'
          : '⏩ Aspiration (+$dist cases)',
    );
    _log(
      'Étape 6 (Aspiration) : +$dist cases (ne compte pas pour les virages).',
    );
    notifyListeners();
  }

  void proceedFromSlipstream() {
    if (_step != RoundStep.slipstream || _pendingStepsToMove > 0) return;
    _pushUndoSnapshot();
    _step = RoundStep.checkCorner;
    _cornersResolved = false;
    _lastCornerResults = const [];
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // ÉTAPE 7 : Vérifier les virages
  // ---------------------------------------------------------------------------

  void resolveCornersAndProceed() {
    if (_step != RoundStep.checkCorner) return;
    _pushUndoSnapshot();

    if (!_cornersResolved) {
      final crossed = crossedCornersThisTurn;
      final results = <CornerCheckResult>[];

      if (crossed.isEmpty) {
        _log('Étape 7 : Aucun virage franchi ce tour.');
      } else {
        var spunOutThisCheck = false;
        for (final event in crossed) {
          final limit = effectiveCornerSpeedLimit(event.corner);
          final modSummary = cornerModifierSummary(event.corner);
          final baseExcess = max(0, _turnSpeed - limit);
          final overheat =
              baseExcess > 0 ? cornerOverheatExtra(event.corner) : 0;
          final excess = baseExcess + overheat;

          if (excess == 0) {
            results.add(
              CornerCheckResult(
                corner: event.corner,
                effectiveLimit: limit,
                speed: _turnSpeed,
                heatRequired: 0,
                heatPaid: 0,
                spunOut: false,
                stressTaken: 0,
                overheatExtra: 0,
                modifierSummary: modSummary,
              ),
            );
            _log(
              'Étape 7 : ${event.corner.name} (limite $limit${modSummary != null ? ' • $modSummary' : ''}) franchi à $_turnSpeed → OK !',
            );
          } else if (_engineHeat.length >= excess) {
            _payHeat(excess, reason: event.corner.name);
            results.add(
              CornerCheckResult(
                corner: event.corner,
                effectiveLimit: limit,
                speed: _turnSpeed,
                heatRequired: excess,
                heatPaid: excess,
                spunOut: false,
                stressTaken: 0,
                overheatExtra: overheat,
                modifierSummary: modSummary,
              ),
            );
          } else {
            spunOutThisCheck = true;
            final paid = _engineHeat.length;
            final missing = excess - paid;
            _playerHeatMissingThisRound = missing;
            _playerSpunOutThisRound = true;
            if (paid > 0) {
              _payHeat(paid, reason: 'Tête-à-queue (${event.corner.name})');
            }

            final stressCount = _gear <= 2 ? 1 : 2;
            var actualStress = 0;
            for (var i = 0; i < stressCount; i++) {
              if (_stressReserve.isNotEmpty) {
                _hand.add(_stressReserve.removeLast());
                actualStress++;
              }
            }

            final placed = _findOpenSpot(
              racerId: 'player',
              desiredProgress: event.spaceBeforeCornerProgress,
            );
            _carProgress = placed.progress;
            _carLane = placed.lane;
            _gear = 1;
            _playerRoundDetails.add(
              '💥 Tête-à-queue (${event.corner.name}, lim. $limit) : manquait $missing🔥, +$actualStress Stress, levier → V1',
            );

            results.add(
              CornerCheckResult(
                corner: event.corner,
                effectiveLimit: limit,
                speed: _turnSpeed,
                heatRequired: excess,
                heatPaid: paid,
                spunOut: true,
                stressTaken: actualStress,
                overheatExtra: overheat,
                modifierSummary: modSummary,
              ),
            );
            _log(
              'TÊTE-À-QUEUE au ${event.corner.name} ! '
              'Replacé avant le virage (case ${currentSpace.spaceNumber}), '
              '+$actualStress Stress, vitesse 1.',
            );
            break;
          }

          // Presse : gain de carte(s) Sponsor si conditions remplies (sans tête-à-queue)
          if (!spunOutThisCheck &&
              _enableWeatherAndPress &&
              _pressCornerIds.contains(event.corner.id) &&
              _sponsorDeck.isNotEmpty) {
            final earned = slowPressSponsors
                ? _turnSpeed < limit
                : (_slipstreamUsed || _turnSpeed >= limit + 2);
            if (earned) {
              final count = doublePressSponsors ? 2 : 1;
              for (var k = 0; k < count && _sponsorDeck.isNotEmpty; k++) {
                final sponsor = _sponsorDeck.removeAt(0);
                _hand.add(sponsor);
                _lastWonSponsorCard = sponsor;
                _lastWonSponsorReason = slowPressSponsors
                    ? '${event.corner.name} franchi sous la limite ($_turnSpeed < $limit)'
                    : _slipstreamUsed
                        ? '${event.corner.name} franchi grâce à l\'Aspiration'
                        : '${event.corner.name} franchi à $_turnSpeed ≥ ${limit + 2}';
                _playerRoundDetails.add(
                  '📰 Presse (${event.corner.name}) : +1 Sponsor (${sponsor.subtitle ?? sponsor.displayName})',
                );
                _log(
                  '📰 Presse (${event.corner.name}) : tu gagnes la carte Sponsor "${sponsor.displayName}" !',
                );
              }
            }
          }
        }
      }

      _lastCornerResults = results;
      _cornersResolved = true;
      notifyListeners();
      return;
    }

    _selectedCardIds.clear();
    _step = RoundStep.discard;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // ÉTAPE 8 : Défausser
  // ---------------------------------------------------------------------------

  void confirmDiscard() {
    if (_step != RoundStep.discard) return;
    _pushUndoSnapshot();
    if (isInTunnel) {
      _log('Étape 8 (Tunnel) : impossible de défausser des cartes de ta main.');
    } else if (_selectedCardIds.isNotEmpty) {
      final toDiscard = _hand
          .where((c) => _selectedCardIds.contains(c.id) && c.canDiscard)
          .toList();
      _hand.removeWhere((c) => _selectedCardIds.contains(c.id) && c.canDiscard);
      _discardPile.addAll(toDiscard);
      _log('Étape 8 : ${toDiscard.length} carte(s) défaussée(s).');
    }
    _selectedCardIds.clear();
    _step = RoundStep.replenishHand;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // ÉTAPE 9 : Compléter sa main → passe au pilote suivant dans la file !
  // ---------------------------------------------------------------------------

  void replenishAndStartNextRound() {
    if (_step != RoundStep.replenishHand) return;
    _pushUndoSnapshot();

    final playedSnapshot = List<HeatCard>.from(_playArea);
    _addRecapEntry(
      RaceRecapEntry(
        roundNumber: _roundNumber,
        racerId: 'player',
        racerName: playerDisplayName,
        racerColor: HeatColors.trackGreen,
        isHuman: true,
        previousGear: _roundStartGear,
        finalGear: _gear,
        shiftHeatPaid: _playerShiftHeatPaid,
        cards: playedSnapshot,
        speed: _turnSpeed,
        spaceNumber: currentSpace.spaceNumber,
        engineHeatRemaining: _engineHeat.length,
        heatSpent: _playerHeatSpentThisRound,
        heatMissing: _playerHeatMissingThisRound,
        cooledHeat: _playerCooledThisRound,
        spunOut: _playerSpunOutThisRound,
        details: List<String>.from(_playerRoundDetails),
      ),
    );

    if (_playArea.isNotEmpty) {
      for (final card in _playArea) {
        if (card.isSponsor) {
          // Carte Sponsor à usage unique : retirée de la main/défausse et remise dans le paquet Sponsor
          _sponsorDeck.add(card);
        } else {
          _discardPile.add(card);
        }
      }
      _playArea.clear();
    }
    for (var i = 0; i < startingSponsorCount; i++) {
      if (_sponsorDeck.isNotEmpty) {
        _hand.add(_sponsorDeck.removeAt(0));
      }
    }
    _drawUpToSeven();

    _activeTurnIndex++;
    _beginTurnForCurrentQueueIndex();
  }

  void _finishCurrentRound() {
    _assignFinishRanksForRound();

    if (_playerFinished) {
      _step = RoundStep.finished;
      _turnOrderQueue = [];
      _activeTurnIndex = -1;
      _undoStack.clear();
      _roundStartSnapshot = null;
      _log(
        'ARRIVÉE ! Tu termines ${_playerFinishRank}e sur Deutschland en $_roundNumber manches !',
      );
      notifyListeners();
      return;
    }

    _roundNumber++;
    _roundStartProgress = _carProgress;
    _moveFloorProgress = _carProgress;
    _pendingStepsToMove = 0;
    _turnSpacesMoved = 0;
    _turnSpeed = 0;
    _roundStartGear = _gear;
    _selectedTargetGear = _gear;
    _turnOrderQueue = [];
    _activeTurnIndex = -1;
    _playerClutteredThisRound = false;
    _adrenalineEligible = false;
    _adrenalineEnabled = false;
    _adrenalineSpeedUsed = false;
    _boostUsed = false;
    _slipstreamUsed = false;
    _cooldownsUsed = 0;
    _superCoolUsed = 0;
    _draftUsed = 0;
    _reduceStressUsed = 0;
    _flippedCardsThisRound = 0;
    _chosenSpeedByCardId = {};
    _scrapResolvedCount = 0;
    _salvageUsed = 0;
    _accelerationUsedCount = 0;
    _declinedRefreshCardIds = {};
    _startedOnFloodedSpace = _track.isFloodedProgress(_carProgress);
    _cornersResolved = false;
    _lastCornerResults = const [];
    _selectedCardIds.clear();
    _playerShiftHeatPaid = 0;
    _playerHeatSpentThisRound = 0;
    _playerHeatMissingThisRound = 0;
    _playerCooledThisRound = 0;
    _playerSpunOutThisRound = false;
    _playerRoundDetails.clear();
    _step = RoundStep.shiftGears;
    _markRoundStartSnapshot();
    notifyListeners();
  }

  void acknowledgeWonSponsorCard() {
    _lastWonSponsorCard = null;
    _lastWonSponsorReason = null;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    super.notifyListeners();
    if (enableAutoSave) {
      if (_step == RoundStep.finished) {
        RaceSaveService.clearSavedRace();
      } else {
        RaceSaveService.saveRace(toJson());
      }
    }
  }

  void shuffleDrawPile() {
    _drawPile.shuffle(_random);
    _log('Pioche mélangée (${_drawPile.length} cartes).');
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  bool _hasSlipstreamTargetFor(String racerId, int currentProgress) {
    if (racerId != 'player' && !_playerFinished) {
      if (_carProgress == currentProgress ||
          _carProgress == currentProgress + 1) {
        return true;
      }
    }
    for (final bot in _bots) {
      if (bot.id == racerId || bot.finished) continue;
      if (bot.progress == currentProgress ||
          bot.progress == currentProgress + 1) {
        return true;
      }
    }
    return false;
  }

  ({int progress, int lane}) _findOpenSpot({
    required String racerId,
    required int desiredProgress,
  }) {
    var p = desiredProgress;
    while (true) {
      final occupiedLanes = <int>{};
      if (racerId != 'player' && !_playerFinished && _carProgress == p) {
        occupiedLanes.add(_carLane);
      }
      for (final bot in _bots) {
        if (bot.id != racerId && !bot.finished && bot.progress == p) {
          occupiedLanes.add(bot.lane);
        }
      }

      if (occupiedLanes.length < 2) {
        final lane = occupiedLanes.contains(0) ? 1 : 0;
        return (progress: p, lane: lane);
      }
      p--;
    }
  }

  void _assignFinishRanksForRound() {
    final newlyFinished = <({String id, int progress, int lane})>[];
    if (!_playerFinished && _carProgress >= finishProgress) {
      newlyFinished.add((id: 'player', progress: _carProgress, lane: _carLane));
    }
    for (final bot in _bots) {
      if (!bot.finished && bot.progress >= finishProgress) {
        newlyFinished.add((id: bot.id, progress: bot.progress, lane: bot.lane));
      }
    }
    if (newlyFinished.isEmpty) return;

    newlyFinished.sort((a, b) {
      if (a.progress != b.progress) return b.progress.compareTo(a.progress);
      return a.lane.compareTo(b.lane);
    });

    var nextRank = 1;
    if (_playerFinishRank != null) {
      nextRank = max(nextRank, _playerFinishRank! + 1);
    }
    for (final bot in _bots) {
      if (bot.finishRank != null) nextRank = max(nextRank, bot.finishRank! + 1);
    }

    for (final entry in newlyFinished) {
      if (entry.id == 'player') {
        _playerFinished = true;
        _playerFinishRank = nextRank++;
      } else {
        final bot = _bots.firstWhere((b) => b.id == entry.id);
        bot.finished = true;
        bot.finishRank = nextRank++;
      }
    }
  }

  void _payHeat(int count, {required String reason}) {
    var paid = 0;
    for (var i = 0; i < count; i++) {
      if (_engineHeat.isEmpty) break;
      _discardPile.add(_engineHeat.removeLast());
      paid++;
    }
    if (paid > 0) {
      _playerHeatSpentThisRound += paid;
      _playerRoundDetails.add('🔥 $paid Heat ($reason)');
      _lastHeatNotice =
          '🔥 $paid Heat défaussée(s) : Moteur → Défausse ($reason • reste ${_engineHeat.length} dans le moteur)';
      _lastHeatNoticeIsCooldown = false;
      _log(
        'Heat payé ($reason) : $paid carte(s) Moteur → Défausse (reste ${_engineHeat.length}).',
      );
    }
  }

  void _addRecapEntry(RaceRecapEntry entry) {
    _recapEntries.insert(0, entry);
    if (_recapEntries.length > 40) {
      _recapEntries.removeRange(40, _recapEntries.length);
    }
  }

  void _drawUpToSeven() {
    while (_hand.length < 7) {
      if (_drawPile.isEmpty) {
        if (_discardPile.isEmpty) break;
        _reshuffleDiscardIntoDraw(silent: true);
      }
      _hand.add(_drawPile.removeLast());
    }
  }

  void _reshuffleDiscardIntoDraw({bool silent = false}) {
    if (_discardPile.isEmpty) return;
    _drawPile.addAll(_discardPile);
    _discardPile.clear();
    _drawPile.shuffle(_random);
    if (!silent) {
      _log('Pioche vide : défausse remélangée (${_drawPile.length} cartes).');
    }
  }

  void _log(String message) {
    _eventLog.insert(0, '[M$_roundNumber] $message');
    if (_eventLog.length > 60) {
      _eventLog.removeRange(60, _eventLog.length);
    }
  }

  Map<String, dynamic> toJson() => {
        'trackId': _track.id,
        'totalLaps': _totalLaps,
        'includeStartingUpgrades': _includeStartingUpgrades,
        'includeBonusCards': _includeBonusCards,
        'enableWeatherAndPress': _enableWeatherAndPress,
        'playerCount': _playerCount,
        'fixedStartPosition': _fixedStartPosition,
        'playerStartPosition': _playerStartPosition,
        'startingSponsorCount': startingSponsorCount,
        'doublePressSponsors': doublePressSponsors,
        'slowPressSponsors': slowPressSponsors,
        'weatherSetup': _weatherSetup.toJson(),
        'pressCornerIds': _pressCornerIds.toList(),
        'sponsorDeck': _sponsorDeck.map((c) => c.toJson()).toList(),
        'startedOnFloodedSpace': _startedOnFloodedSpace,
        'roundNumber': _roundNumber,
        'carProgress': _carProgress,
        'carLane': _carLane,
        'playerFinished': _playerFinished,
        'playerFinishRank': _playerFinishRank,
        'roundStartProgress': _roundStartProgress,
        'moveFloorProgress': _moveFloorProgress,
        'pendingStepsToMove': _pendingStepsToMove,
        'turnSpacesMoved': _turnSpacesMoved,
        'turnSpeed': _turnSpeed,
        'gear': _gear,
        'roundStartGear': _roundStartGear,
        'selectedTargetGear': _selectedTargetGear,
        'step': _step.name,
        'playerClutteredThisRound': _playerClutteredThisRound,
        'adrenalineEligible': _adrenalineEligible,
        'adrenalineEnabled': _adrenalineEnabled,
        'adrenalineSpeedUsed': _adrenalineSpeedUsed,
        'boostUsed': _boostUsed,
        'slipstreamUsed': _slipstreamUsed,
        'cooldownsUsed': _cooldownsUsed,
        'superCoolUsed': _superCoolUsed,
        'draftUsed': _draftUsed,
        'reduceStressUsed': _reduceStressUsed,
        'flippedCardsThisRound': _flippedCardsThisRound,
        'chosenSpeedByCardId': _chosenSpeedByCardId,
        'scrapResolvedCount': _scrapResolvedCount,
        'salvageUsed': _salvageUsed,
        'accelerationUsedCount': _accelerationUsedCount,
        'declinedRefreshCardIds': _declinedRefreshCardIds.toList(),
        'cornersResolved': _cornersResolved,
        'drawPile': _drawPile.map((c) => c.toJson()).toList(),
        'hand': _hand.map((c) => c.toJson()).toList(),
        'playArea': _playArea.map((c) => c.toJson()).toList(),
        'discardPile': _discardPile.map((c) => c.toJson()).toList(),
        'engineHeat': _engineHeat.map((c) => c.toJson()).toList(),
        'stressReserve': _stressReserve.map((c) => c.toJson()).toList(),
        'eventLog': _eventLog,
        'bots': _bots.map((b) => b.toJson()).toList(),
        'turnOrderQueue': _turnOrderQueue
            .map(
              (e) => {
                'racerId': e.racerId,
                'name': e.name,
                'color': e.color.toARGB32(),
                'isHuman': e.isHuman,
              },
            )
            .toList(),
        'activeTurnIndex': _activeTurnIndex,
      };

  static HeatGameController? fromSavedJson(Map<String, dynamic> j) {
    try {
      final trackId = j['trackId'] as String? ?? 'deutschland';
      final track = TrackCatalog.all.firstWhere(
        (t) => t.id == trackId,
        orElse: () => TrackCatalog.deutschland,
      );
      final ctrl = HeatGameController(
        track: track,
        totalLaps: j['totalLaps'] as int? ?? track.defaultLaps,
        includeStartingUpgrades: j['includeStartingUpgrades'] as bool? ?? false,
        includeBonusCards: j['includeBonusCards'] as bool? ?? false,
        enableWeatherAndPress: j['enableWeatherAndPress'] as bool? ?? true,
        playerCount: j['playerCount'] as int? ?? 3,
        fixedStartPosition: j['fixedStartPosition'] as int?,
        startingSponsorCount: j['startingSponsorCount'] as int? ?? 0,
        doublePressSponsors: j['doublePressSponsors'] as bool? ?? false,
        slowPressSponsors: j['slowPressSponsors'] as bool? ?? false,
      );

      List<HeatCard> parseCards(String key) =>
          (j[key] as List<dynamic>? ?? [])
              .map((e) => HeatCard.fromJson(e as Map<String, dynamic>))
              .toList();

      ctrl._playerStartPosition = j['playerStartPosition'] as int? ?? 1;
      if (j['weatherSetup'] is Map<String, dynamic>) {
        ctrl._weatherSetup = TrackWeatherSetup.fromJson(
          j['weatherSetup'] as Map<String, dynamic>,
        );
      }
      ctrl._pressCornerIds =
          (j['pressCornerIds'] as List<dynamic>? ?? []).cast<int>().toSet();
      ctrl._sponsorDeck = parseCards('sponsorDeck');
      ctrl._startedOnFloodedSpace =
          j['startedOnFloodedSpace'] as bool? ?? false;
      ctrl._roundNumber = j['roundNumber'] as int? ?? 1;
      ctrl._carProgress = j['carProgress'] as int? ?? 0;
      ctrl._carLane = j['carLane'] as int? ?? 0;
      ctrl._playerFinished = j['playerFinished'] as bool? ?? false;
      ctrl._playerFinishRank = j['playerFinishRank'] as int?;
      ctrl._roundStartProgress = j['roundStartProgress'] as int? ?? 0;
      ctrl._moveFloorProgress = j['moveFloorProgress'] as int? ?? 0;
      ctrl._pendingStepsToMove = j['pendingStepsToMove'] as int? ?? 0;
      ctrl._turnSpacesMoved = j['turnSpacesMoved'] as int? ?? 0;
      ctrl._turnSpeed = j['turnSpeed'] as int? ?? 0;
      ctrl._gear = j['gear'] as int? ?? 1;
      ctrl._roundStartGear = j['roundStartGear'] as int? ?? 1;
      ctrl._selectedTargetGear = j['selectedTargetGear'] as int? ?? 1;

      final stepName = j['step'] as String? ?? 'shiftGears';
      ctrl._step = RoundStep.values.firstWhere(
        (s) => s.name == stepName,
        orElse: () => RoundStep.shiftGears,
      );
      if (ctrl._step == RoundStep.botTurn) {
        ctrl._isBotAnimating = false;
      }

      ctrl._playerClutteredThisRound =
          j['playerClutteredThisRound'] as bool? ?? false;
      ctrl._adrenalineEligible = j['adrenalineEligible'] as bool? ?? false;
      ctrl._adrenalineEnabled = j['adrenalineEnabled'] as bool? ?? false;
      ctrl._adrenalineSpeedUsed = j['adrenalineSpeedUsed'] as bool? ?? false;
      ctrl._boostUsed = j['boostUsed'] as bool? ?? false;
      ctrl._slipstreamUsed = j['slipstreamUsed'] as bool? ?? false;
      ctrl._cooldownsUsed = j['cooldownsUsed'] as int? ?? 0;
      ctrl._superCoolUsed = j['superCoolUsed'] as int? ?? 0;
      ctrl._draftUsed = j['draftUsed'] as int? ?? 0;
      ctrl._reduceStressUsed = j['reduceStressUsed'] as int? ?? 0;
      ctrl._flippedCardsThisRound = j['flippedCardsThisRound'] as int? ?? 0;
      final rawChosen = j['chosenSpeedByCardId'] as Map<String, dynamic>? ?? {};
      ctrl._chosenSpeedByCardId = {
        for (final e in rawChosen.entries) e.key: (e.value as num).toInt(),
      };
      ctrl._scrapResolvedCount = j['scrapResolvedCount'] as int? ?? 0;
      ctrl._salvageUsed = j['salvageUsed'] as int? ?? 0;
      ctrl._accelerationUsedCount = j['accelerationUsedCount'] as int? ?? 0;
      ctrl._declinedRefreshCardIds =
          (j['declinedRefreshCardIds'] as List<dynamic>? ?? [])
              .cast<String>()
              .toSet();
      ctrl._cornersResolved = j['cornersResolved'] as bool? ?? false;

      ctrl._drawPile = parseCards('drawPile');
      ctrl._hand = parseCards('hand');
      ctrl._playArea = parseCards('playArea');
      ctrl._discardPile = parseCards('discardPile');
      ctrl._engineHeat = parseCards('engineHeat');
      ctrl._stressReserve = parseCards('stressReserve');

      ctrl._eventLog
        ..clear()
        ..addAll((j['eventLog'] as List<dynamic>? ?? []).cast<String>());

      final botList = j['bots'] as List<dynamic>? ?? [];
      for (final bJson in botList) {
        final m = bJson as Map<String, dynamic>;
        final bId = m['id'] as String?;
        for (final bot in ctrl._bots) {
          if (bot.id == bId) {
            bot.restoreFromJson(m);
            break;
          }
        }
      }

      ctrl._turnOrderQueue = (j['turnOrderQueue'] as List<dynamic>? ?? [])
          .map((raw) {
            final m = raw as Map<String, dynamic>;
            return TurnOrderEntry(
              racerId: m['racerId'] as String? ?? 'player',
              name: m['name'] as String? ?? 'Pilote',
              color: Color(m['color'] as int? ?? 0xFF000000),
              isHuman: m['isHuman'] as bool? ?? false,
            );
          })
          .toList();
      ctrl._activeTurnIndex = j['activeTurnIndex'] as int? ?? -1;
      ctrl._markRoundStartSnapshot();
      return ctrl;
    } catch (_) {
      return null;
    }
  }
}
