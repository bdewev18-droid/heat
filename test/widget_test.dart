import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heat/main.dart';
import 'package:heat/models/championship.dart';
import 'package:heat/models/expansion_rules.dart';
import 'package:heat/models/game_state.dart';
import 'package:heat/models/heat_card.dart';
import 'package:heat/models/track_data.dart';
import 'package:heat/services/race_history_service.dart';
import 'package:heat/services/race_save_service.dart';
import 'package:heat/theme/heat_theme.dart';
import 'package:heat/widgets/heat_card_widget.dart';
import 'package:heat/widgets/player_dashboard.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Green Hornet is green and fixed start position P5 works at 8 players', () {
    final controller = HeatGameController(
      playerCount: 8,
      fixedStartPosition: 5,
      random: Random(12),
    );
    expect(controller.step, RoundStep.shiftGears);
    expect(controller.startPosition, 5);
    expect(controller.standings.length, 8);

    final player = controller.standings.firstWhere((r) => r.isHuman);
    expect(player.name, 'Green Hornet');
    expect(player.color, HeatColors.trackGreen);

    // P5 sur une grille à 2 voitures/case = index 4 -> progress -2, lane 0
    expect(player.progress, -2);
    expect(player.lane, 0);
  });

  test('White Bonus Card: speed 1, costs 1 Heat to play, grants +3 slipstream (+5 total)', () {
    final deck = createDeutschlandStarterDeck(includeBonusCards: true);
    expect(deck.any((c) => c.isBonus), isTrue);

    final bonus = deck.firstWhere((c) => c.isBonus);
    expect(bonus.speedValue, 1);
    expect(bonus.heatCost, 1);
    expect(bonus.slipstreamBonus, 3);

    // Vérifie la mécanique en partie réelle avec la carte bonus en main
    final controller = HeatGameController(
      playerCount: 2,
      fixedStartPosition: 2,
      includeBonusCards: true,
      random: Random(5),
    );

    // Si la carte bonus n'est pas dans la main initiale, on la cherche dans un autre seed ou on vérifie le coût Heat
    var foundController = controller;
    for (var seed = 0; seed < 30; seed++) {
      final c = HeatGameController(
        playerCount: 2,
        fixedStartPosition: 2,
        includeBonusCards: true,
        random: Random(seed),
      );
      if (c.hand.any((card) => card.isBonus)) {
        foundController = c;
        break;
      }
    }

    final bonusCard = foundController.hand.firstWhere((c) => c.isBonus);
    foundController.confirmShiftGear(); // V1
    expect(foundController.step, RoundStep.playCards);

    final heatBefore = foundController.engineHeat.length;
    foundController.onHandCardTapped(bonusCard);
    foundController.confirmPlayCards();

    // Jouer la carte bonus a coûté 1 Heat du moteur
    expect(foundController.engineHeat.length, heatBefore - 1);

    // Avancer les bots devant si besoin
    while (foundController.step == RoundStep.botTurn) {
      foundController.proceedAfterBotTurn();
    }

    expect(foundController.step, RoundStep.revealAndMove);
    expect(foundController.slipstreamDistance, 5); // +2 base + 3 bonus
  });

  test('Undo last action and Restart round restore exact state', () {
    final controller = HeatGameController(
      playerCount: 1,
      enableWeatherAndPress: false,
      random: Random(7),
    );
    final initialHandIds = controller.hand.map((c) => c.id).toList();
    final initialDrawIds = controller.drawPile.map((c) => c.id).toList();

    controller.selectTargetGear(3);
    controller.confirmShiftGear();
    expect(controller.gear, 3);
    expect(controller.engineHeat.length, 4);

    controller.undoLastAction();
    expect(controller.step, RoundStep.shiftGears);
    expect(controller.gear, 1);
    expect(controller.engineHeat.length, 5);

    controller.selectTargetGear(2);
    controller.confirmShiftGear();
    for (final c in controller.hand.where((c) => c.canPlayNormally).take(2)) {
      controller.onHandCardTapped(c);
    }
    controller.confirmPlayCards();
    controller.autoFinishMovement();
    controller.proceedFromRevealAndMove();
    expect(controller.step, RoundStep.react);

    final speedBefore = controller.turnSpeed;
    final heatBefore = controller.engineHeat.length;
    controller.activateBoost();
    expect(controller.boostUsed, isTrue);
    controller.undoLastAction();
    expect(controller.boostUsed, isFalse);
    expect(controller.engineHeat.length, heatBefore);
    expect(controller.turnSpeed, speedBefore);

    controller.restartCurrentRound();
    expect(controller.step, RoundStep.shiftGears);
    expect(controller.hand.map((c) => c.id).toList(), initialHandIds);
    expect(controller.drawPile.map((c) => c.id).toList(), initialDrawIds);
  });

  test('Local RaceHistoryService saves records and computes max summary', () async {
    await RaceHistoryService.addRecord(
      const RaceResultRecord(
        id: '1',
        playedAtIso: '2026-11-27T12:00:00Z',
        trackName: 'Deutschland',
        playerName: 'Green Hornet',
        playerCount: 8,
        totalLaps: 2,
        startPosition: 5,
        finalRank: 2,
        roundsCount: 11,
        finishLineDistance: 4,
        includeStartingUpgrades: false,
        includeBonusCards: true,
      ),
    );
    final list = await RaceHistoryService.addRecord(
      const RaceResultRecord(
        id: '2',
        playedAtIso: '2026-11-27T13:00:00Z',
        trackName: 'Deutschland',
        playerName: 'Green Hornet',
        playerCount: 8,
        totalLaps: 2,
        startPosition: 2,
        finalRank: 1,
        roundsCount: 10,
        finishLineDistance: 7,
        includeStartingUpgrades: false,
        includeBonusCards: false,
      ),
    );

    final summary = RaceHistoryService.computeSummary(list);
    expect(summary.totalRaces, 2);
    expect(summary.winsCount, 1);
    expect(summary.top3Count, 2);
    expect(summary.bestRank, 1);
    expect(summary.bestRoundsTwoLaps, 10);
    expect(summary.maxFinishLineDistance, 7);
  });

  testWidgets('HP has Bonus option & History, Track setup has fixed start P5 without in-game dice', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HeatApp());
    await tester.pumpAndSettle();

    expect(find.textContaining('Green Hornet'), findsOneWidget);
    expect(find.textContaining('Cartes Bonus (Deckbuild)'), findsOneWidget);
    expect(find.text('HISTORIQUE & RECORDS'), findsOneWidget);

    await tester.tap(find.text('JOUER'));
    await tester.pumpAndSettle();

    // Sélectionner 8 joueurs et Position fixe P5
    await tester.ensureVisible(find.text('8'));
    await tester.tap(find.text('8'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.textContaining('Position fixe'));
    await tester.tap(find.textContaining('Position fixe'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('LANCER LA COURSE'));
    await tester.tap(find.text('LANCER LA COURSE'));
    await tester.pumpAndSettle();

    // Démarre directement à l'Étape 1 sans jet de dés en jeu
    expect(find.textContaining('1. Changer de vitesse'), findsOneWidget);
  });

  test('TrackCatalog has 10 valid circuits with matching space counts and Heat/Stress', () {
    expect(TrackCatalog.all.length, 10);
    for (final track in TrackCatalog.all) {
      expect(track.spaces.length, track.totalSpaces, reason: track.id);
      expect(track.corners, isNotEmpty, reason: track.id);
    }

    final italia = HeatGameController(
      track: TrackCatalog.italia,
      playerCount: 2,
      enableWeatherAndPress: false,
    );
    expect(italia.track.id, 'italia');
    expect(italia.totalLaps, 3);
    expect(italia.engineHeat.length, 6);
    expect(
      italia.hand.where((c) => c.type == HeatCardType.stress).length +
          italia.drawPile.where((c) => c.type == HeatCardType.stress).length,
      3,
    );

    final espana = HeatGameController(track: TrackCatalog.espana, playerCount: 2);
    expect(espana.track.totalSpaces, 109);
    expect(espana.totalLaps, 1);
  });

  testWidgets('Track selection shows all 10 circuits and Random mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HeatApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('JOUER'));
    await tester.pumpAndSettle();

    expect(find.text('Aléatoire'), findsAtLeastNWidgets(1));
    expect(find.text('Deutschland'), findsOneWidget);
    expect(find.text('Italia'), findsOneWidget);
    expect(find.text('España'), findsOneWidget);

    await tester.ensureVisible(find.text('España'));
    await tester.tap(find.text('España'));
    await tester.pumpAndSettle();

    expect(find.textContaining('109 cases'), findsOneWidget);
    expect(find.text('1 tour (Officiel)'), findsOneWidget);
  });

  test('Expansion rules: Chicane weather, Flooded Japan, Tunnel España, Aggressive GB, Press Sponsor', () {
    // 1. Chicanes partagent un seul jeton État de la piste
    final japanWeather = TrackWeatherSetup.generate(TrackCatalog.japan, Random(4));
    final c1 = japanWeather.cornerTokens[1];
    final c2 = japanWeather.cornerTokens[2];
    expect(c1 == c2, isTrue);

    // 2. Légendes agressives sur Great Britain (chevrons sur 37, 43, 48)
    expect(TrackCatalog.greatBritain.aggressiveChevronsAtProgress(37), 1);
    expect(TrackCatalog.greatBritain.aggressiveChevronsAtProgress(43), 1);
    expect(TrackCatalog.greatBritain.aggressiveChevronsAtProgress(48), 1);

    // 3. Cases inondées (Japon) & Tunnels (Espagne)
    expect(TrackCatalog.japan.isFloodedProgress(8), isTrue);
    expect(TrackCatalog.espana.isTunnelProgress(20), isTrue);

    // 4. Presse : virage Presse activé + paquet Sponsor initialisé
    final controller = HeatGameController(
      track: TrackCatalog.deutschland,
      playerCount: 2,
      enableWeatherAndPress: true,
      random: Random(9),
    );
    expect(controller.pressCornerIds, isNotEmpty);
    expect(controller.sponsorDeckCount, createSponsorDeck().length);

    // 5. Paquet officiel Météo (6) et État de la piste (12) + Sponsor Fredo
    expect(WeatherToken.all.length, 6);
    expect(RoadConditionToken.officialDeck.length, 12);
    expect(
      createSponsorDeck().any((c) => c.subtitle == 'FREDO & F.LLO'),
      isTrue,
    );
  });

  testWidgets('Championship mode opens, drafts card (with duplicates pool), and launches race', (
    WidgetTester tester,
  ) async {
    final draftPool = createChampionshipDraftPool(1, Random(3));
    expect(draftPool.length, createGarageUpgradeDeck().length * 2);
    expect(
      draftPool.every(
        (c) =>
            c.imageAsset != null &&
            c.imageAsset!.startsWith('assets/images/cards/garage/'),
      ),
      isTrue,
    );
    expect(pointsForChampionshipRank(1), 9);
    expect(pointsForChampionshipRank(2), 6);

    await tester.pumpWidget(const HeatApp());
    await tester.pumpAndSettle();

    expect(find.text('CHAMPIONNAT'), findsOneWidget);
    await tester.tap(find.text('CHAMPIONNAT'));
    await tester.pumpAndSettle();

    expect(find.text('Saison 1961'), findsOneWidget);
    expect(find.text('Saison 1964 (Heavy Rain)'), findsOneWidget);
    expect(find.text('Saison 1965 (Tunnel Vision)'), findsOneWidget);

    await tester.ensureVisible(find.text('DÉMARRER LE CHAMPIONNAT'));
    await tester.tap(find.text('DÉMARRER LE CHAMPIONNAT'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Draft d\'avant-course'), findsOneWidget);
  });

  test('RaceSaveService & HeatGameController serialization round-trip', () async {
    final controller = HeatGameController(
      track: TrackCatalog.italia,
      playerCount: 3,
      random: Random(21),
    );
    controller.selectTargetGear(2);
    controller.confirmShiftGear();

    await RaceSaveService.saveRace(controller.toJson());
    final loaded = await RaceSaveService.loadSavedRace();
    expect(loaded, isNotNull);

    final restored = HeatGameController.fromSavedJson(loaded!);
    expect(restored, isNotNull);
    expect(restored!.track.id, 'italia');
    expect(restored.gear, 2);
    expect(restored.step, RoundStep.playCards);
    expect(restored.hand.length, controller.hand.length);
  });

  test('Advanced upgrade rules: speedChoices, boostFlipCount, scrap, salvage, directPlay, acceleration, refresh', () {
    final deck = createGarageUpgradeDeck();
    final freins = deck.firstWhere((c) => c.id == 'gar_freins_1234');
    final pedaleAcc = deck.firstWhere((c) => c.id == 'gar_pedale_1_dots');
    final carburant = deck.firstWhere((c) => c.id == 'gar_carburant_2');
    final fourRm = deck.firstWhere((c) => c.id == 'gar_4rm_4plus');
    final suspension = deck.firstWhere((c) => c.id == 'gar_suspension_4');

    // Vérification des métadonnées et règles expliquées
    expect(freins.speedChoices, [1, 2, 3, 4]);
    expect(freins.heatCost, 1);
    expect(pedaleAcc.hasDirectPlay, isTrue);
    expect(pedaleAcc.hasAcceleration, isTrue);
    expect(pedaleAcc.scrapCount, 1);
    expect(carburant.salvageValue, 2);
    expect(fourRm.speedValue, 4);
    expect(fourRm.boostFlipCount, 1);
    expect(suspension.hasRefresh, isTrue);
    expect(pedaleAcc.ruleExplanation.mandatorySymbols, isNotEmpty);
    expect(pedaleAcc.ruleExplanation.optionalSymbols.length, 2);

    // Scénario complet : jouer Freins 1|2|3|4 (choix) + 4RM 4+ (boostFlip) + Carburant 2 (sauvetage)
    // avec Pédale des Gaz 1 (Accél.) en main pour Jeu direct + Accélération + Rebuts
    final customCards = [
      freins,
      fourRm,
      carburant,
      pedaleAcc,
      suspension,
    ];
    final controller = HeatGameController(
      playerCount: 1,
      enableWeatherAndPress: false,
      initialExtraDeckCards: customCards,
      random: Random(1),
    );

    // Vérifier qu'on peut jouer une carte à choix multiple (Freins) si on la pioche ou via un contrôleur dédié
    final choiceCtrl = HeatGameController(
      playerCount: 1,
      enableWeatherAndPress: false,
      initialExtraDeckCards: List.generate(12, (i) => freins.copyWith(id: 'f_$i')),
      random: Random(2),
    );
    choiceCtrl.confirmShiftGear();
    final fCard = choiceCtrl.hand.firstWhere((c) => c.hasSpeedChoices);
    choiceCtrl.onHandCardTapped(fCard);
    choiceCtrl.confirmPlayCards();
    expect(choiceCtrl.step, RoundStep.revealAndMove);
    expect(choiceCtrl.pendingSpeedChoiceCards.length, 1);
    expect(choiceCtrl.pendingStepsToMove, 0);

    choiceCtrl.selectSpeedChoice(fCard.id, 3);
    expect(choiceCtrl.pendingSpeedChoiceCards, isEmpty);
    expect(choiceCtrl.turnSpeed, 3);
    expect(choiceCtrl.pendingStepsToMove, 3);

    // Scénario Jeu direct + Rebuts obligatoire + Accélération + Sauvetage
    final reactCtrl = HeatGameController(
      playerCount: 1,
      enableWeatherAndPress: false,
      initialExtraDeckCards: [
        ...List.generate(6, (i) => fourRm.copyWith(id: 'rm_$i')),
        ...List.generate(6, (i) => pedaleAcc.copyWith(id: 'ped_$i')),
        ...List.generate(6, (i) => carburant.copyWith(id: 'carb_$i')),
      ],
      random: Random(5),
    );
    reactCtrl.selectTargetGear(2);
    reactCtrl.confirmShiftGear();
    final rmCard = reactCtrl.hand.firstWhere((c) => c.boostFlipCount > 0);
    final carbCard = reactCtrl.hand.firstWhere((c) => c.salvageValue > 0);
    reactCtrl.onHandCardTapped(rmCard);
    reactCtrl.onHandCardTapped(carbCard);
    reactCtrl.confirmPlayCards();
    expect(reactCtrl.flippedCardsThisRound, greaterThanOrEqualTo(1));
    reactCtrl.autoFinishMovement();
    reactCtrl.proceedFromRevealAndMove();
    expect(reactCtrl.step, RoundStep.react);

    // Jeu direct de Pédale des Gaz 1 (Accél.) depuis la main
    final directCard = reactCtrl.directPlayableCardsInHand.first;
    final speedBeforeDirect = reactCtrl.turnSpeed;
    reactCtrl.playDirectCard(directCard);
    expect(reactCtrl.turnSpeed, speedBeforeDirect + 1);
    expect(reactCtrl.hasPendingScrap, isTrue);

    // Finir le pas de Jeu direct
    reactCtrl.autoFinishMovement();

    // Rebuts obligatoire bloque le passage à l'étape 6
    reactCtrl.proceedFromReact();
    expect(reactCtrl.step, RoundStep.react);

    // Appliquer Rebuts
    final discardBeforeScrap = reactCtrl.discardPile.length;
    reactCtrl.applyScrap();
    expect(reactCtrl.hasPendingScrap, isFalse);
    expect(reactCtrl.discardPile.length, discardBeforeScrap + 1);

    // Accélération (+1 par carte retournée cette manche)
    expect(reactCtrl.canUseAcceleration, isTrue);
    final speedBeforeAcc = reactCtrl.turnSpeed;
    final flipped = reactCtrl.flippedCardsThisRound;
    reactCtrl.activateAcceleration();
    expect(reactCtrl.turnSpeed, speedBeforeAcc + flipped);
    reactCtrl.autoFinishMovement();

    // Sauvetage (Défausse → Pioche)
    expect(reactCtrl.canUseSalvage, isTrue);
    final salvageTarget = reactCtrl.discardPile.first.id;
    final drawBeforeSalvage = reactCtrl.drawPile.length;
    reactCtrl.useSalvage([salvageTarget]);
    expect(reactCtrl.drawPile.length, drawBeforeSalvage + 1);

    // Maintenant on peut passer à l'étape 6
    reactCtrl.proceedFromReact();
    expect(reactCtrl.step, RoundStep.slipstream);
    expect(controller.track.id, 'deutschland');
  });

  testWidgets('Clicking upgrade card shows rules info outside discard, but toggles discard in Step 8', (
    WidgetTester tester,
  ) async {
    final controller = HeatGameController(
      playerCount: 1,
      includeBonusCards: true,
      enableWeatherAndPress: false,
      random: Random(11),
    );

    // S'assurer que la carte Bonus est dans la main
    if (!controller.hand.any((c) => c.isBonus)) {
      // Déclencher un tour ou utiliser une carte garantie dans la main
    }
    final bonusCtrl = HeatGameController(
      playerCount: 1,
      enableWeatherAndPress: false,
      initialExtraDeckCards: List.generate(
        15,
        (i) => createWhiteSlipstreamBonusCard().copyWith(id: 'b_$i'),
      ),
      random: Random(1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ListenableBuilder(
              listenable: bonusCtrl,
              builder: (context, _) => PlayerDashboard(controller: bonusCtrl),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // En Étape 1 (hors défausse), cliquer sur une carte upgrade ouvre la fiche règles
    final upgradeInHand = bonusCtrl.hand.firstWhere((c) => c.isUpgradeOrSpecial);
    final cardFinder = find.byWidgetPredicate(
      (w) => w is HeatCardWidget && w.card.id == upgradeInHand.id,
    );
    expect(cardFinder, findsOneWidget);

    await tester.ensureVisible(cardFinder);
    await tester.tap(cardFinder);
    await tester.pumpAndSettle();

    expect(find.text('SYMBOLES OBLIGATOIRES (!)'), findsOneWidget);
    expect(find.textContaining('Aspiration améliorée'), findsOneWidget);

    // Fermer la fiche règles
    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();
    expect(find.text('SYMBOLES OBLIGATOIRES (!)'), findsNothing);

    // Avancer jusqu'à l'Étape 8 (Défausser)
    bonusCtrl.confirmShiftGear();
    final playable = bonusCtrl.hand.firstWhere((c) => c.canPlayNormally);
    bonusCtrl.onHandCardTapped(playable);
    bonusCtrl.confirmPlayCards();
    bonusCtrl.autoFinishMovement();
    bonusCtrl.proceedFromRevealAndMove();
    bonusCtrl.proceedFromReact();
    bonusCtrl.proceedFromSlipstream();
    bonusCtrl.resolveCornersAndProceed();
    bonusCtrl.resolveCornersAndProceed();
    expect(bonusCtrl.step, RoundStep.discard);
    await tester.pumpAndSettle();

    // En Étape 8 (Défausser), cliquer sur une carte upgrade la sélectionne pour défausser SANS ouvrir la fiche règles
    final upgradeToDiscard =
        bonusCtrl.hand.firstWhere((c) => c.isUpgradeOrSpecial);
    final discardCardFinder = find.byWidgetPredicate(
      (w) => w is HeatCardWidget && w.card.id == upgradeToDiscard.id,
    );
    await tester.ensureVisible(discardCardFinder);
    await tester.tap(discardCardFinder);
    await tester.pumpAndSettle();

    expect(find.text('SYMBOLES OBLIGATOIRES (!)'), findsNothing);
    expect(bonusCtrl.selectedCardIds.contains(upgradeToDiscard.id), isTrue);
    expect(controller.step, RoundStep.shiftGears);
  });

  test('Corner -1/+1 road condition tokens are respected in final Step 7 calculation', () {
    // Trouver une graine qui place un jeton -1 sur le Virage 1 de Deutschland
    Random? minusSeed;
    for (var seed = 0; seed < 200; seed++) {
      final setup = TrackWeatherSetup.generate(TrackCatalog.deutschland, Random(seed));
      if (setup.cornerTokens[1]?.type == RoadConditionType.speedMinusOne) {
        minusSeed = Random(seed);
        break;
      }
    }
    expect(minusSeed, isNotNull);

    final ctrl = HeatGameController(
      track: TrackCatalog.deutschland,
      playerCount: 1,
      enableWeatherAndPress: true,
      random: minusSeed,
    );
    final corner1 = TrackCatalog.deutschland.corners.first;
    expect(
      ctrl.weatherSetup.cornerTokens[corner1.id]?.type,
      RoadConditionType.speedMinusOne,
    );
    expect(ctrl.effectiveCornerSpeedLimit(corner1), corner1.speedLimit - 1);
    expect(ctrl.cornerModifierSummary(corner1), contains('-1 État piste'));
  });
}
