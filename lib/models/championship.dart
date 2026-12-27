import 'dart:math';

import 'heat_card.dart';
import 'track_data.dart';

/// Barème officiel Hall of Fame (p. 9) : 9, 6, 4, 3, 2, 1.
const List<int> championshipPointsTable = [9, 6, 4, 3, 2, 1, 0, 0];

int pointsForChampionshipRank(int rank) {
  if (rank < 1 || rank > championshipPointsTable.length) return 0;
  return championshipPointsTable[rank - 1];
}

/// Carte Événement d'une manche de Championnat.
class ChampionshipRaceConfig {
  const ChampionshipRaceConfig({
    required this.raceIndex,
    required this.seasonLabel,
    required this.eventTitle,
    required this.eventDescription,
    required this.track,
    this.startingSponsorCount = 1,
    this.doublePressSponsors = false,
    this.slowPressSponsors = false,
  });

  final int raceIndex;
  final String seasonLabel;
  final String eventTitle;
  final String eventDescription;
  final TrackConfig track;
  final int startingSponsorCount;
  final bool doublePressSponsors;
  final bool slowPressSponsors;
}

class ChampionshipSeason {
  const ChampionshipSeason({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.races,
  });

  final String id;
  final String name;
  final String subtitle;
  final List<ChampionshipRaceConfig> races;

  static List<ChampionshipSeason> get presets => [
        ChampionshipSeason(
          id: '1961',
          name: 'Saison 1961',
          subtitle: '3 courses • Grande-Bretagne, USA, Italie',
          races: [
            ChampionshipRaceConfig(
              raceIndex: 1,
              seasonLabel: '1961 • COURSE 1',
              eventTitle: 'Nouvelle Tribune',
              eventDescription:
                  '1 carte Sponsor au départ. Presse active sur les virages clés.',
              track: TrackCatalog.greatBritain,
              startingSponsorCount: 1,
            ),
            ChampionshipRaceConfig(
              raceIndex: 2,
              seasonLabel: '1961 • COURSE 2',
              eventTitle: 'Soleil du Désert',
              eventDescription:
                  '2 cartes Sponsor au départ pour préparer les longs secteurs.',
              track: TrackCatalog.usa,
              startingSponsorCount: 2,
            ),
            ChampionshipRaceConfig(
              raceIndex: 3,
              seasonLabel: '1961 • COURSE 3',
              eventTitle: 'Finale à Monza',
              eventDescription:
                  '1 carte Sponsor au départ. Les points finaux départagent les ex-aequo.',
              track: TrackCatalog.italia,
              startingSponsorCount: 1,
            ),
          ],
        ),
        ChampionshipSeason(
          id: '1964',
          name: 'Saison 1964 (Heavy Rain)',
          subtitle: '4 courses • Japon, France, Italie, Mexique',
          races: [
            ChampionshipRaceConfig(
              raceIndex: 1,
              seasonLabel: '1964 • COURSE 1',
              eventTitle: 'Going Global',
              eventDescription:
                  'Dans les virages Presse, tu gagnes 2 cartes Sponsor au lieu d\'une !',
              track: TrackCatalog.japan,
              startingSponsorCount: 1,
              doublePressSponsors: true,
            ),
            ChampionshipRaceConfig(
              raceIndex: 2,
              seasonLabel: '1964 • COURSE 2',
              eventTitle: 'Chicanes Rapides',
              eventDescription: '2 cartes Sponsor au départ.',
              track: TrackCatalog.france,
              startingSponsorCount: 2,
            ),
            ChampionshipRaceConfig(
              raceIndex: 3,
              seasonLabel: '1964 • COURSE 3',
              eventTitle: 'Rythme Soutenu',
              eventDescription: '1 carte Sponsor au départ.',
              track: TrackCatalog.italia,
              startingSponsorCount: 1,
            ),
            ChampionshipRaceConfig(
              raceIndex: 4,
              seasonLabel: '1964 • COURSE 4',
              eventTitle: 'Grand Prix du Mexique',
              eventDescription: '2 cartes Sponsor au départ pour la finale.',
              track: TrackCatalog.mexico,
              startingSponsorCount: 2,
            ),
          ],
        ),
        ChampionshipSeason(
          id: '1965',
          name: 'Saison 1965 (Tunnel Vision)',
          subtitle: '4 courses • Espagne, USA, Pays-Bas, Allemagne',
          races: [
            ChampionshipRaceConfig(
              raceIndex: 1,
              seasonLabel: '1965 • COURSE 1',
              eventTitle: 'Dans le Noir',
              eventDescription: 'Tunnels d\'Espagne : 1 carte Sponsor au départ.',
              track: TrackCatalog.espana,
              startingSponsorCount: 1,
            ),
            ChampionshipRaceConfig(
              raceIndex: 2,
              seasonLabel: '1965 • COURSE 2',
              eventTitle: 'Smile and Wave',
              eventDescription:
                  'Dans les virages Presse, tu gagnes un Sponsor si tu roules SOUS la limite.',
              track: TrackCatalog.usa,
              startingSponsorCount: 1,
              slowPressSponsors: true,
            ),
            ChampionshipRaceConfig(
              raceIndex: 3,
              seasonLabel: '1965 • COURSE 3',
              eventTitle: 'Chicanes des Pays-Bas',
              eventDescription: '2 cartes Sponsor au départ.',
              track: TrackCatalog.nederland,
              startingSponsorCount: 2,
            ),
            ChampionshipRaceConfig(
              raceIndex: 4,
              seasonLabel: '1965 • COURSE 4',
              eventTitle: 'Finale en Allemagne',
              eventDescription: '2 cartes Sponsor au départ pour le titre !',
              track: TrackCatalog.deutschland,
              startingSponsorCount: 2,
            ),
          ],
        ),
      ];

  static ChampionshipSeason createRandomFourRace(Random random) {
    final pool = List<TrackConfig>.from(TrackCatalog.all)..shuffle(random);
    final selected = pool.take(4).toList();
    return ChampionshipSeason(
      id: 'custom_4',
      name: 'Saison Aléatoire (4 courses)',
      subtitle: selected.map((t) => t.name).join(' • '),
      races: [
        for (var i = 0; i < selected.length; i++)
          ChampionshipRaceConfig(
            raceIndex: i + 1,
            seasonLabel: 'SAISON LIBRE • COURSE ${i + 1}',
            eventTitle: 'Étape ${selected[i].name}',
            eventDescription:
                '${i == 0 ? 1 : 2} carte(s) Sponsor au départ + Draft d\'atelier.',
            track: selected[i],
            startingSponsorCount: i == 0 ? 1 : 2,
          ),
      ],
    );
  }
}

/// Pool de cartes Atelier / Garage disponibles en draft (46 améliorations authentiques
/// avec doublons possibles pour permettre de cumuler plusieurs exemplaires).
List<HeatCard> createChampionshipDraftPool(int raceIndex, Random random) {
  final garageCards = createGarageUpgradeDeck();
  final pool = <HeatCard>[];
  var counter = 0;
  // On duplique les cartes disponibles pour permettre de cumuler plusieurs exemplaires
  for (final copy in [1, 2]) {
    for (final c in garageCards) {
      counter++;
      pool.add(
        HeatCard(
          id: 'draft_r${raceIndex}_c${copy}_$counter',
          type: c.type,
          speedValue: c.speedValue,
          heatCost: c.heatCost,
          slipstreamBonus: c.slipstreamBonus,
          cooldownValue: c.cooldownValue,
          boostCount: c.boostCount,
          superCoolValue: c.superCoolValue,
          draftValue: c.draftValue,
          reduceStressValue: c.reduceStressValue,
          scrapCount: c.scrapCount,
          speedLimitAdjust: c.speedLimitAdjust,
          hasRefresh: c.hasRefresh,
          subtitle: c.subtitle,
          imageAsset: c.imageAsset,
        ),
      );
    }
  }
  pool.shuffle(random);
  return pool;
}

class ChampionshipStandingEntry {
  ChampionshipStandingEntry({
    required this.racerId,
    required this.name,
    required this.isHuman,
    this.points = 0,
    this.lastRank = 99,
  });

  final String racerId;
  final String name;
  final bool isHuman;
  int points;
  int lastRank;
}
