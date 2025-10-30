import 'package:flutter/material.dart';

class TeamLogoService {
  // Map of team names/abbreviations to logo asset paths
  static const Map<String, String> _teamLogos = {
    // AFC East
    'Buffalo Bills': 'assets/nfl_logos/buffalo_bills.png',
    'BUF': 'assets/nfl_logos/buffalo_bills.png',
    'Miami Dolphins': 'assets/nfl_logos/miami_dolphins.png',
    'MIA': 'assets/nfl_logos/miami_dolphins.png',
    'New England Patriots': 'assets/nfl_logos/new_england_patriots.png',
    'NE': 'assets/nfl_logos/new_england_patriots.png',
    'New York Jets': 'assets/nfl_logos/new_york_jets.png',
    'NYJ': 'assets/nfl_logos/new_york_jets.png',

    // AFC North
    'Baltimore Ravens': 'assets/nfl_logos/baltimore_ravens.png',
    'BAL': 'assets/nfl_logos/baltimore_ravens.png',
    'Cincinnati Bengals': 'assets/nfl_logos/cincinnati_bengals.png',
    'CIN': 'assets/nfl_logos/cincinnati_bengals.png',
    'Cleveland Browns': 'assets/nfl_logos/cleveland_browns.png',
    'CLE': 'assets/nfl_logos/cleveland_browns.png',
    'Pittsburgh Steelers': 'assets/nfl_logos/pittsburgh_steelers.png',
    'PIT': 'assets/nfl_logos/pittsburgh_steelers.png',

    // AFC South
    'Houston Texans': 'assets/nfl_logos/houston_texans.png',
    'HOU': 'assets/nfl_logos/houston_texans.png',
    'Indianapolis Colts': 'assets/nfl_logos/indianapolis_colts.png',
    'IND': 'assets/nfl_logos/indianapolis_colts.png',
    'Jacksonville Jaguars': 'assets/nfl_logos/jacksonville_jaguars.png',
    'JAX': 'assets/nfl_logos/jacksonville_jaguars.png',
    'Tennessee Titans': 'assets/nfl_logos/tennessee_titans.png',
    'TEN': 'assets/nfl_logos/tennessee_titans.png',

    // AFC West
    'Denver Broncos': 'assets/nfl_logos/denver_broncos.png',
    'DEN': 'assets/nfl_logos/denver_broncos.png',
    'Kansas City Chiefs': 'assets/nfl_logos/kansas_city_chiefs.png',
    'KC': 'assets/nfl_logos/kansas_city_chiefs.png',
    'Las Vegas Raiders': 'assets/nfl_logos/las_vegas_raiders.png',
    'LV': 'assets/nfl_logos/las_vegas_raiders.png',
    'Los Angeles Chargers': 'assets/nfl_logos/los_angeles_chargers.png',
    'LAC': 'assets/nfl_logos/los_angeles_chargers.png',

    // NFC East
    'Dallas Cowboys': 'assets/nfl_logos/dallas_cowboys.png',
    'DAL': 'assets/nfl_logos/dallas_cowboys.png',
    'New York Giants': 'assets/nfl_logos/new_york_giants.png',
    'NYG': 'assets/nfl_logos/new_york_giants.png',
    'Philadelphia Eagles': 'assets/nfl_logos/philadelphia_eagles.png',
    'PHI': 'assets/nfl_logos/philadelphia_eagles.png',
    'Washington Commanders': 'assets/nfl_logos/washington_commanders.png',
    'WAS': 'assets/nfl_logos/washington_commanders.png',

    // NFC North
    'Chicago Bears': 'assets/nfl_logos/chicago_bears.png',
    'CHI': 'assets/nfl_logos/chicago_bears.png',
    'Detroit Lions': 'assets/nfl_logos/detroit_lions.png',
    'DET': 'assets/nfl_logos/detroit_lions.png',
    'Green Bay Packers': 'assets/nfl_logos/green_bay_packers.png',
    'GB': 'assets/nfl_logos/green_bay_packers.png',
    'Minnesota Vikings': 'assets/nfl_logos/minnesota_vikings.png',
    'MIN': 'assets/nfl_logos/minnesota_vikings.png',

    // NFC South
    'Atlanta Falcons': 'assets/nfl_logos/atlanta_falcons.png',
    'ATL': 'assets/nfl_logos/atlanta_falcons.png',
    'Carolina Panthers': 'assets/nfl_logos/carolina_panthers.png',
    'CAR': 'assets/nfl_logos/carolina_panthers.png',
    'New Orleans Saints': 'assets/nfl_logos/new_orleans_saints.png',
    'NO': 'assets/nfl_logos/new_orleans_saints.png',
    'Tampa Bay Buccaneers': 'assets/nfl_logos/tampa_bay_buccaneers.png',
    'TB': 'assets/nfl_logos/tampa_bay_buccaneers.png',

    // NFC West
    'Arizona Cardinals': 'assets/nfl_logos/arizona_cardinals.png',
    'ARI': 'assets/nfl_logos/arizona_cardinals.png',
    'Los Angeles Rams': 'assets/nfl_logos/los_angeles_rams.png',
    'LAR': 'assets/nfl_logos/los_angeles_rams.png',
    'San Francisco 49ers': 'assets/nfl_logos/san_francisco_49ers.png',
    'SF': 'assets/nfl_logos/san_francisco_49ers.png',
    'Seattle Seahawks': 'assets/nfl_logos/seattle_seahawks.png',
    'SEA': 'assets/nfl_logos/seattle_seahawks.png',
  };

  // Team colors for placeholder backgrounds
  static const Map<String, Color> _teamColors = {
    'Buffalo Bills': Color(0xFF00338D),
    'BUF': Color(0xFF00338D),
    'Miami Dolphins': Color(0xFF008E97),
    'MIA': Color(0xFF008E97),
    'New England Patriots': Color(0xFF002244),
    'NE': Color(0xFF002244),
    'New York Jets': Color(0xFF125740),
    'NYJ': Color(0xFF125740),
    'Baltimore Ravens': Color(0xFF241773),
    'BAL': Color(0xFF241773),
    'Cincinnati Bengals': Color(0xFFFB4F14),
    'CIN': Color(0xFFFB4F14),
    'Cleveland Browns': Color(0xFF311D00),
    'CLE': Color(0xFF311D00),
    'Pittsburgh Steelers': Color(0xFFFFB612),
    'PIT': Color(0xFFFFB612),
    'Houston Texans': Color(0xFF03202F),
    'HOU': Color(0xFF03202F),
    'Indianapolis Colts': Color(0xFF002C5F),
    'IND': Color(0xFF002C5F),
    'Jacksonville Jaguars': Color(0xFF006778),
    'JAX': Color(0xFF006778),
    'Tennessee Titans': Color(0xFF0C2340),
    'TEN': Color(0xFF0C2340),
    'Denver Broncos': Color(0xFFFB4F14),
    'DEN': Color(0xFFFB4F14),
    'Kansas City Chiefs': Color(0xFFE31837),
    'KC': Color(0xFFE31837),
    'Las Vegas Raiders': Color(0xFF000000),
    'LV': Color(0xFF000000),
    'Los Angeles Chargers': Color(0xFF0080C6),
    'LAC': Color(0xFF0080C6),
    'Dallas Cowboys': Color(0xFF003594),
    'DAL': Color(0xFF003594),
    'New York Giants': Color(0xFF0B2265),
    'NYG': Color(0xFF0B2265),
    'Philadelphia Eagles': Color(0xFF004C54),
    'PHI': Color(0xFF004C54),
    'Washington Commanders': Color(0xFF5A1414),
    'WAS': Color(0xFF5A1414),
    'Chicago Bears': Color(0xFF0B162A),
    'CHI': Color(0xFF0B162A),
    'Detroit Lions': Color(0xFF0076B6),
    'DET': Color(0xFF0076B6),
    'Green Bay Packers': Color(0xFF203731),
    'GB': Color(0xFF203731),
    'Minnesota Vikings': Color(0xFF4F2683),
    'MIN': Color(0xFF4F2683),
    'Atlanta Falcons': Color(0xFFA71930),
    'ATL': Color(0xFFA71930),
    'Carolina Panthers': Color(0xFF0085CA),
    'CAR': Color(0xFF0085CA),
    'New Orleans Saints': Color(0xFFD3BC8D),
    'NO': Color(0xFFD3BC8D),
    'Tampa Bay Buccaneers': Color(0xFFD50A0A),
    'TB': Color(0xFFD50A0A),
    'Arizona Cardinals': Color(0xFF97233F),
    'ARI': Color(0xFF97233F),
    'Los Angeles Rams': Color(0xFF003594),
    'LAR': Color(0xFF003594),
    'San Francisco 49ers': Color(0xFFAA0000),
    'SF': Color(0xFFAA0000),
    'Seattle Seahawks': Color(0xFF002244),
    'SEA': Color(0xFF002244),
  };

  /// Gets the logo asset path for a team
  static String? getTeamLogoPath(String teamName) {
    return _teamLogos[teamName];
  }

  /// Gets the team color for placeholders
  static Color getTeamColor(String teamName) {
    return _teamColors[teamName] ?? Colors.grey[600]!;
  }

  /// Gets the team abbreviation
  static String getTeamAbbreviation(String teamName) {
    // If it's already an abbreviation, return it
    if (teamName.length <= 3) return teamName;
    
    // Find the abbreviation for the full team name
    final abbrev = _teamLogos.keys.firstWhere(
      (key) => key.length <= 3 && _teamLogos[key] == _teamLogos[teamName],
      orElse: () => teamName.substring(0, 3).toUpperCase(),
    );
    
    return abbrev;
  }

  /// Widget for displaying team logo or placeholder
  static Widget getTeamLogo(String teamName, {double size = 32}) {
    final logoPath = getTeamLogoPath(teamName);
    final teamColor = getTeamColor(teamName);
    final abbreviation = getTeamAbbreviation(teamName);

    if (logoPath != null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
        ),
        child: ClipOval(
          child: Image.asset(
            logoPath,
            width: size,
            height: size,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              // Fallback to placeholder if PNG fails to load
              return _buildPlaceholder(abbreviation, teamColor, size);
            },
          ),
        ),
      );
    } else {
      return _buildPlaceholder(abbreviation, teamColor, size);
    }
  }

  static Widget _buildPlaceholder(String abbreviation, Color teamColor, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: teamColor,
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Center(
        child: Text(
          abbreviation,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: size * 0.25,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  /// Returns all team names for reference
  static List<String> getAllTeamNames() {
    return _teamLogos.keys.where((key) => key.length > 3).toList()..sort();
  }

  /// Returns all team abbreviations for reference
  static List<String> getAllTeamAbbreviations() {
    return _teamLogos.keys.where((key) => key.length <= 3).toList()..sort();
  }
}