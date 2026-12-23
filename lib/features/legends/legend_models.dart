class PlayerProfile {
  final String id;
  final String name;
  final String club;
  final String nationality;
  final String position;
  final int number;
  final String imageUrl;
  final int pace;
  final int shooting;
  final int passing;
  final int dribbling;

  const PlayerProfile({
    required this.id,
    required this.name,
    required this.club,
    required this.nationality,
    required this.position,
    required this.number,
    required this.imageUrl,
    this.pace = 80,
    this.shooting = 80,
    this.passing = 80,
    this.dribbling = 80,
  });
}

class ClubProfile {
  final String id;
  final String name;
  final String league;
  final String country;
  final String crestUrl;

  const ClubProfile({
    required this.id,
    required this.name,
    required this.league,
    required this.country,
    required this.crestUrl,
  });
}
