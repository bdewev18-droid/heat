import 'dart:math';

import 'package:flutter/material.dart';
import '../models/championship.dart';
import '../models/game_state.dart';
import '../models/heat_card.dart';
import '../models/shadow_bot.dart';
import '../theme/heat_theme.dart';
import '../widgets/heat_card_widget.dart';
import 'game_screen.dart';

class ChampionshipScreen extends StatefulWidget {
  const ChampionshipScreen({super.key});

  @override
  State<ChampionshipScreen> createState() => _ChampionshipScreenState();
}

class _ChampionshipScreenState extends State<ChampionshipScreen> {
  final Random _random = Random();

  // Configuration initiale
  int _selectedPresetIndex = 0; // 0..2 = presets, 3 = random 4
  int _playerCount = 4;
  bool _includeBonusCards = false;

  // État du championnat en cours
  ChampionshipSeason? _activeSeason;
  int _currentRaceIdx = 0;
  List<ChampionshipStandingEntry> _standings = [];
  List<HeatCard> _ownedDraftCards = [];
  List<HeatCard> _carriedSponsors = [];
  List<HeatCard> _draftMarket = [];
  HeatCard? _draftedThisRace;
  bool _swapDoneThisRace = false;

  void _startSeason() {
    final presets = ChampionshipSeason.presets;
    final season = _selectedPresetIndex < presets.length
        ? presets[_selectedPresetIndex]
        : ChampionshipSeason.createRandomFourRace(_random);

    final bots = createOpponentBots(
      botCount: _playerCount - 1,
      random: _random,
      includeStartingUpgrades: false,
    );

    final entries = <ChampionshipStandingEntry>[
      ChampionshipStandingEntry(
        racerId: 'player',
        name: HeatGameController.playerDisplayName,
        isHuman: true,
      ),
      for (final b in bots)
        ChampionshipStandingEntry(
          racerId: b.id,
          name: b.name,
          isHuman: false,
        ),
    ];

    setState(() {
      _activeSeason = season;
      _currentRaceIdx = 0;
      _standings = entries;
      _ownedDraftCards = [];
      _carriedSponsors = [];
      _prepareDraftMarket();
    });
  }

  void _prepareDraftMarket() {
    final pool = createChampionshipDraftPool(_currentRaceIdx + 1, _random);
    final marketSize = _playerCount + 3;
    _draftMarket = pool.take(marketSize).toList();
    _draftedThisRace = null;
    _swapDoneThisRace = false;
  }

  void _pickDraftCard(HeatCard card) {
    if (_draftedThisRace != null) return;
    setState(() {
      _draftMarket.remove(card);
      _draftedThisRace = card;
      _ownedDraftCards.add(card);
    });
  }

  void _swapOwnedWithMarket(int ownedIndex, HeatCard marketCard) {
    if (_swapDoneThisRace || _draftedThisRace == null) return;
    setState(() {
      final old = _ownedDraftCards[ownedIndex];
      _ownedDraftCards[ownedIndex] = marketCard;
      _draftMarket.remove(marketCard);
      _draftMarket.add(old);
      _swapDoneThisRace = true;
    });
  }

  int? get _playerGridPosition {
    if (_currentRaceIdx == 0) return null; // Course 1 : aléatoire
    final idx = _standings.indexWhere((e) => e.isHuman);
    return idx >= 0 ? idx + 1 : null;
  }

  bool get _isPlayerLastInStandings {
    if (_currentRaceIdx == 0 || _standings.isEmpty) return false;
    return _standings.last.isHuman;
  }

  Future<void> _launchCurrentRace() async {
    final season = _activeSeason;
    if (season == null || _currentRaceIdx >= season.races.length) return;
    final race = season.races[_currentRaceIdx];

    final extraDeck = <HeatCard>[
      ..._ownedDraftCards,
      ..._carriedSponsors,
    ];

    final result = await Navigator.of(context).push<ChampionshipRaceResult>(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          track: race.track,
          totalLaps: race.track.defaultLaps,
          includeStartingUpgrades: false,
          includeBonusCards: _includeBonusCards,
          enableWeatherAndPress: true,
          playerCount: _playerCount,
          fixedStartPosition: _playerGridPosition,
          initialExtraDeckCards: extraDeck,
          startingSponsorCount: race.startingSponsorCount,
          doublePressSponsors: race.doublePressSponsors,
          slowPressSponsors: race.slowPressSponsors,
          isChampionshipRace: true,
        ),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      for (var i = 0; i < result.orderedRacerIds.length; i++) {
        final racerId = result.orderedRacerIds[i];
        final rank = i + 1;
        final pts = pointsForChampionshipRank(rank);
        final entry = _standings.firstWhere(
          (e) => e.racerId == racerId,
          orElse: () => _standings.first,
        );
        entry.points += pts;
        entry.lastRank = rank;
      }

      _standings.sort((a, b) {
        if (a.points != b.points) return b.points.compareTo(a.points);
        return a.lastRank.compareTo(b.lastRank);
      });

      _carriedSponsors = result.unusedSponsorCards;
      _currentRaceIdx++;
      if (_currentRaceIdx < season.races.length) {
        _prepareDraftMarket();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MODE CHAMPIONNAT'),
        actions: [
          if (_activeSeason != null)
            TextButton.icon(
              onPressed: () => setState(() => _activeSeason = null),
              icon: const Icon(Icons.restart_alt, color: Colors.white),
              label: const Text(
                'Nouvelle saison',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [HeatColors.paperCream, HeatColors.paperCard],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: _activeSeason == null
                  ? _buildSetupView()
                  : _currentRaceIdx >= _activeSeason!.races.length
                      ? _buildFinalPodiumView()
                      : _buildActiveRaceHub(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSetupView() {
    final presets = ChampionshipSeason.presets;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HeatSectionBanner(title: 'Championnat sur plusieurs circuits'),
        const SizedBox(height: 14),
        Material(
          color: HeatColors.paperCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: HeatColors.navyHeader, width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Choisis ta saison :',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: HeatColors.navyHeader,
                ),
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < presets.length; i++)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    _selectedPresetIndex == i
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: _selectedPresetIndex == i
                        ? HeatColors.heatRed
                        : HeatColors.inkMuted,
                  ),
                  title: Text(
                    presets[i].name,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(presets[i].subtitle),
                  onTap: () => setState(() => _selectedPresetIndex = i),
                ),
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _selectedPresetIndex == presets.length
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: _selectedPresetIndex == presets.length
                      ? HeatColors.heatRed
                      : HeatColors.inkMuted,
                ),
                title: const Text(
                  'Saison Aléatoire (4 circuits)',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: const Text(
                  '4 circuits tirés au sort parmi les 10 circuits officiels',
                ),
                onTap: () =>
                    setState(() => _selectedPresetIndex = presets.length),
              ),
              const Divider(height: 24),
              Text(
                'Nombre de pilotes : $_playerCount (Green Hornet + ${_playerCount - 1} bots)',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: HeatColors.navyHeader,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(7, (idx) {
                  final count = idx + 2;
                  final selected = _playerCount == count;
                  return ChoiceChip(
                    label: Text('$count'),
                    selected: selected,
                    selectedColor: HeatColors.heatRed,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : HeatColors.inkDark,
                      fontWeight: FontWeight.w900,
                    ),
                    onSelected: (_) => setState(() => _playerCount = count),
                  );
                }),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: HeatColors.trackGreen,
                title: const Text(
                  'Inclure la Carte Bonus Blanche (vitesse 1, +3 Asp.)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                value: _includeBonusCards,
                onChanged: (v) => setState(() => _includeBonusCards = v),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _startSeason,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HeatColors.heatRed,
                  ),
                  icon: const Icon(Icons.emoji_events),
                  label: const Text(
                    'DÉMARRER LE CHAMPIONNAT',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveRaceHub() {
    final season = _activeSeason!;
    final race = season.races[_currentRaceIdx];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeatSectionBanner(
          title:
              '${season.name} — Course ${_currentRaceIdx + 1}/${season.races.length}',
        ),
        const SizedBox(height: 12),

        // Carte Événement & Circuit
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: HeatColors.paperCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: HeatColors.navyHeader, width: 2),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  race.track.assetPath,
                  width: 120,
                  height: 82,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${race.seasonLabel} • ${race.track.name.toUpperCase()}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        color: HeatColors.heatRed,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      race.eventTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: HeatColors.navyHeader,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      race.eventDescription,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: HeatColors.inkDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Grille : ${_playerGridPosition == null ? "Aléatoire (Course 1)" : "P$_playerGridPosition selon classement"}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: HeatColors.trackGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Draft d'avant-course (Atelier / Sponsor avec doublons possibles)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: HeatColors.paperCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: HeatColors.paperBorder, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _draftedThisRace == null
                    ? '1. Draft d\'avant-course : choisis 1 carte à ajouter à ton paquet (doublons autorisés)'
                    : '✓ Carte choisie pour cette course : ${_draftedThisRace!.displayName}',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                  color: _draftedThisRace == null
                      ? HeatColors.navyHeader
                      : HeatColors.trackGreen,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final card in _draftMarket)
                    InkWell(
                      onTap: () => showCardRuleInfoDialog(
                        context,
                        card,
                        actionLabel: _draftedThisRace == null
                            ? 'Choisir cette carte (Draft)'
                            : null,
                        actionColor: HeatColors.trackGreen,
                        onAction: _draftedThisRace == null
                            ? () => _pickDraftCard(card)
                            : null,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HeatCardWidget(card: card, width: 78, height: 120),
                          const SizedBox(height: 3),
                          SizedBox(
                            width: 82,
                            child: Text(
                              card.displayName,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              if (_ownedDraftCards.isNotEmpty) ...[
                const Divider(height: 20),
                Text(
                  'Tes cartes acquises (${_ownedDraftCards.length})'
                  '${_isPlayerLastInStandings && _draftedThisRace != null && !_swapDoneThisRace && _draftMarket.isNotEmpty ? " — Bonus dernier : clique sur une de tes cartes pour l'échanger" : ""}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: HeatColors.navyHeader,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < _ownedDraftCards.length; i++)
                      ActionChip(
                        label: Text(
                          _ownedDraftCards[i].displayName,
                          style: const TextStyle(fontSize: 11),
                        ),
                        onPressed: (_isPlayerLastInStandings &&
                                _draftedThisRace != null &&
                                !_swapDoneThisRace &&
                                _draftMarket.isNotEmpty)
                            ? () => _swapOwnedWithMarket(i, _draftMarket.first)
                            : () => showCardRuleInfoDialog(
                                  context,
                                  _ownedDraftCards[i],
                                ),
                      ),
                  ],
                ),
              ],
              if (_carriedSponsors.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Sponsors conservés de la course précédente (${_carriedSponsors.length}) : '
                  '${_carriedSponsors.map((c) => c.subtitle ?? c.displayName).join(', ')}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: HeatColors.cooldownBlue,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Classement général
        _buildStandingsCard(),
        const SizedBox(height: 16),

        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            onPressed: _draftedThisRace != null ? _launchCurrentRace : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: HeatColors.heatRed,
            ),
            icon: const Icon(Icons.sports_score),
            label: Text(
              _draftedThisRace == null
                  ? 'CHOISIS D\'ABORD UNE CARTE EN DRAFT'
                  : 'LANCER LA COURSE ${_currentRaceIdx + 1} (${race.track.name})',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStandingsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HeatColors.paperCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: HeatColors.paperBorder, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Classement Général (Hall of Fame : 9 • 6 • 4 • 3 • 2 • 1)',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
              color: HeatColors.navyHeader,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _standings.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${i + 1}.',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      _standings[i].name,
                      style: TextStyle(
                        fontWeight: _standings[i].isHuman
                            ? FontWeight.w900
                            : FontWeight.w600,
                        color: _standings[i].isHuman
                            ? HeatColors.trackGreen
                            : HeatColors.inkDark,
                      ),
                    ),
                  ),
                  Text(
                    '${_standings[i].points} pts',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: HeatColors.navyHeader,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFinalPodiumView() {
    final winner = _standings.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const HeatSectionBanner(title: 'Fin du Championnat !'),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: HeatColors.paperCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: HeatColors.heatGold, width: 2),
          ),
          child: Column(
            children: [
              const Icon(Icons.emoji_events, size: 48, color: HeatColors.heatGold),
              const SizedBox(height: 8),
              Text(
                'Champion : ${winner.name} (${winner.points} pts)',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: HeatColors.navyHeader,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildStandingsCard(),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () => setState(() => _activeSeason = null),
          icon: const Icon(Icons.refresh),
          label: const Text('NOUVEAU CHAMPIONNAT'),
        ),
      ],
    );
  }
}
