import '../../../models/nfl_pool/game_model.dart';
import '../../../models/nfl_pool/season_model.dart';
import '../../../models/nfl_pool/week_model.dart';

class NFLPoolSampleData {
  static Season getSampleSeason() {
    return Season(
      id: 'season_2025',
      year: 2025,
      name: '2025 NFL Season',
      startDate: DateTime(2024, 9, 5),
      endDate: DateTime(2025, 2, 9),
      isActive: true,
    );
  }

  static Week getSampleWeek(String seasonId) {
    return Week(
      id: 'week_1_2025',
      seasonId: seasonId,
      weekNumber: 1,
      weekType: WeekType.regular,
      displayName: 'Week 1',
      startDate: DateTime(2025, 9, 5),
      endDate: DateTime(2025, 9, 11),
      pickDeadline: DateTime.now().add(const Duration(days: 1)),
      isActive: true,
      pointValue: 1,
    );
  }

  static List<Game> getSampleGames(String weekId, String seasonId) {
    final baseTime = DateTime.now().add(const Duration(hours: 2));

    return [
      Game(
        id: 'game_1',
        weekId: weekId,
        seasonId: seasonId,
        homeTeam: 'Kansas City Chiefs',
        awayTeam: 'Buffalo Bills',
        homeTeamAbbr: 'KC',
        awayTeamAbbr: 'BUF',
        gameTime: baseTime,
        status: GameStatus.scheduled,
        isThursdayNightGame: true,
      ),
      Game(
        id: 'game_2',
        weekId: weekId,
        seasonId: seasonId,
        homeTeam: 'Dallas Cowboys',
        awayTeam: 'Philadelphia Eagles',
        homeTeamAbbr: 'DAL',
        awayTeamAbbr: 'PHI',
        gameTime: baseTime.add(const Duration(hours: 3)),
        status: GameStatus.scheduled,
      ),
      Game(
        id: 'game_3',
        weekId: weekId,
        seasonId: seasonId,
        homeTeam: 'Green Bay Packers',
        awayTeam: 'Chicago Bears',
        homeTeamAbbr: 'GB',
        awayTeamAbbr: 'CHI',
        gameTime: baseTime.add(const Duration(hours: 6)),
        status: GameStatus.scheduled,
      ),
      Game(
        id: 'game_4',
        weekId: weekId,
        seasonId: seasonId,
        homeTeam: 'New England Patriots',
        awayTeam: 'New York Jets',
        homeTeamAbbr: 'NE',
        awayTeamAbbr: 'NYJ',
        gameTime: baseTime.add(const Duration(hours: 24)),
        status: GameStatus.scheduled,
        isMondayNightGame: true,
      ),
      Game(
        id: 'game_5',
        weekId: weekId,
        seasonId: seasonId,
        homeTeam: 'Los Angeles Rams',
        awayTeam: 'San Francisco 49ers',
        homeTeamAbbr: 'LAR',
        awayTeamAbbr: 'SF',
        gameTime: baseTime.add(const Duration(hours: 27)),
        status: GameStatus.completed,
        homeScore: 24,
        awayScore: 17,
        winningTeam: 'Los Angeles Rams',
      ),
    ];
  }

  static List<String> getAllNFLTeams() {
    return [
      'Arizona Cardinals',
      'Atlanta Falcons',
      'Baltimore Ravens',
      'Buffalo Bills',
      'Carolina Panthers',
      'Chicago Bears',
      'Cincinnati Bengals',
      'Cleveland Browns',
      'Dallas Cowboys',
      'Denver Broncos',
      'Detroit Lions',
      'Green Bay Packers',
      'Houston Texans',
      'Indianapolis Colts',
      'Jacksonville Jaguars',
      'Kansas City Chiefs',
      'Las Vegas Raiders',
      'Los Angeles Chargers',
      'Los Angeles Rams',
      'Miami Dolphins',
      'Minnesota Vikings',
      'New England Patriots',
      'New Orleans Saints',
      'New York Giants',
      'New York Jets',
      'Philadelphia Eagles',
      'Pittsburgh Steelers',
      'San Francisco 49ers',
      'Seattle Seahawks',
      'Tampa Bay Buccaneers',
      'Tennessee Titans',
      'Washington Commanders'
    ];
  }

  static Map<String, String> getTeamAbbreviations() {
    return {
      'Arizona Cardinals': 'ARI',
      'Atlanta Falcons': 'ATL',
      'Baltimore Ravens': 'BAL',
      'Buffalo Bills': 'BUF',
      'Carolina Panthers': 'CAR',
      'Chicago Bears': 'CHI',
      'Cincinnati Bengals': 'CIN',
      'Cleveland Browns': 'CLE',
      'Dallas Cowboys': 'DAL',
      'Denver Broncos': 'DEN',
      'Detroit Lions': 'DET',
      'Green Bay Packers': 'GB',
      'Houston Texans': 'HOU',
      'Indianapolis Colts': 'IND',
      'Jacksonville Jaguars': 'JAX',
      'Kansas City Chiefs': 'KC',
      'Las Vegas Raiders': 'LV',
      'Los Angeles Chargers': 'LAC',
      'Los Angeles Rams': 'LAR',
      'Miami Dolphins': 'MIA',
      'Minnesota Vikings': 'MIN',
      'New England Patriots': 'NE',
      'New Orleans Saints': 'NO',
      'New York Giants': 'NYG',
      'New York Jets': 'NYJ',
      'Philadelphia Eagles': 'PHI',
      'Pittsburgh Steelers': 'PIT',
      'San Francisco 49ers': 'SF',
      'Seattle Seahawks': 'SEA',
      'Tampa Bay Buccaneers': 'TB',
      'Tennessee Titans': 'TEN',
      'Washington Commanders': 'WAS',
    };
  }
}
