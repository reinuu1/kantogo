enum CreatureType {
  normal, fire, water, grass, electric, bug, poison,
  flying, ground, rock, ghost, psychic, ice, fighting, dragon;

  static CreatureType parse(String value) =>
      CreatureType.values.byName(value.toLowerCase());

  String get label => name.toUpperCase();
}

enum Rarity {
  common(60), uncommon(27), rare(10), epic(3);

  final int spawnWeight;
  const Rarity(this.spawnWeight);

  static Rarity parse(String value) => Rarity.values.byName(value.toLowerCase());
}

enum TimeOfDayPref {
  any, day, night;

  static TimeOfDayPref parse(String value) =>
      TimeOfDayPref.values.byName(value.toLowerCase());
}

class EvolutionRule {
  final int targetId;
  final int? minLevel;
  final int? minFriendship;

  const EvolutionRule({required this.targetId, this.minLevel, this.minFriendship});

  factory EvolutionRule.fromJson(Map<String, dynamic> json) => EvolutionRule(
        targetId: json['targetId'] as int,
        minLevel: json['minLevel'] as int?,
        minFriendship: json['minFriendship'] as int?,
      );
}

class Species {
  final int id;
  final String name;
  final List<CreatureType> types;
  final int baseHp;
  final int baseAtk;
  final int baseDef;
  final int baseSpeed;
  final int catchRate;
  final Rarity rarity;
  final TimeOfDayPref timeOfDay;
  final List<EvolutionRule> evolvesTo;

  const Species({
    required this.id,
    required this.name,
    required this.types,
    required this.baseHp,
    required this.baseAtk,
    required this.baseDef,
    required this.baseSpeed,
    required this.catchRate,
    required this.rarity,
    required this.timeOfDay,
    required this.evolvesTo,
  });

  factory Species.fromJson(Map<String, dynamic> json) => Species(
        id: json['id'] as int,
        name: json['name'] as String,
        types: (json['types'] as List).map((t) => CreatureType.parse(t as String)).toList(),
        baseHp: json['baseHp'] as int,
        baseAtk: json['baseAtk'] as int,
        baseDef: json['baseDef'] as int,
        baseSpeed: json['baseSpeed'] as int,
        catchRate: json['catchRate'] as int,
        rarity: Rarity.parse(json['rarity'] as String),
        timeOfDay: TimeOfDayPref.parse(json['timeOfDay'] as String),
        evolvesTo: (json['evolvesTo'] as List)
            .map((e) => EvolutionRule.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  CreatureType get primaryType => types.first;

  /// Sprite pixel-art mic — markerii de pe hartă.
  String get spriteUrl =>
      'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/$id.png';

  /// Artwork oficial — ecranele de luptă și detaliu.
  String get artworkUrl =>
      'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/$id.png';
}

/// O apariție sălbatică pe hartă.
class Spawn {
  final int id;
  final Species species;
  final int level;
  final double lat;
  final double lon;
  final DateTime expiresAt;

  const Spawn({
    required this.id,
    required this.species,
    required this.level,
    required this.lat,
    required this.lon,
    required this.expiresAt,
  });
}

class OwnedCreature {
  final int id;
  final int speciesId;
  final int level;
  final int xp;
  final int friendship;
  final int ivHp;
  final int ivAtk;
  final int ivDef;
  final int ivSpeed;
  final bool isStarter;
  final int caughtAtMillis;

  const OwnedCreature({
    required this.id,
    required this.speciesId,
    required this.level,
    required this.xp,
    required this.friendship,
    required this.ivHp,
    required this.ivAtk,
    required this.ivDef,
    required this.ivSpeed,
    this.isStarter = false,
    required this.caughtAtMillis,
  });

  OwnedCreature copyWith({int? speciesId, int? level, int? xp, int? friendship}) =>
      OwnedCreature(
        id: id,
        speciesId: speciesId ?? this.speciesId,
        level: level ?? this.level,
        xp: xp ?? this.xp,
        friendship: friendship ?? this.friendship,
        ivHp: ivHp,
        ivAtk: ivAtk,
        ivDef: ivDef,
        ivSpeed: ivSpeed,
        isStarter: isStarter,
        caughtAtMillis: caughtAtMillis,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'speciesId': speciesId,
        'level': level,
        'xp': xp,
        'friendship': friendship,
        'ivHp': ivHp,
        'ivAtk': ivAtk,
        'ivDef': ivDef,
        'ivSpeed': ivSpeed,
        'isStarter': isStarter,
        'caughtAtMillis': caughtAtMillis,
      };

  factory OwnedCreature.fromJson(Map<String, dynamic> json) => OwnedCreature(
        id: json['id'] as int,
        speciesId: json['speciesId'] as int,
        level: json['level'] as int,
        xp: json['xp'] as int,
        friendship: json['friendship'] as int,
        ivHp: json['ivHp'] as int,
        ivAtk: json['ivAtk'] as int,
        ivDef: json['ivDef'] as int,
        ivSpeed: json['ivSpeed'] as int,
        isStarter: json['isStarter'] as bool? ?? false,
        caughtAtMillis: json['caughtAtMillis'] as int,
      );
}

class PlayerProfile {
  final String trainerName;
  final int pokeballs;
  final int berries;
  final int coins;
  final int trainerXp;
  final int arenaRating;
  final int arenaWins;
  final int arenaLosses;
  final int? starterSpeciesId;
  final int? activeCreatureId;

  /// Momentul ultimei colectări din Orășel (producția pasivă de boabe).
  final int lastCollectMillis;

  const PlayerProfile({
    this.trainerName = 'Antrenor',
    this.pokeballs = 30,
    this.berries = 10,
    this.coins = 100,
    this.trainerXp = 0,
    this.arenaRating = 0,
    this.arenaWins = 0,
    this.arenaLosses = 0,
    this.starterSpeciesId,
    this.activeCreatureId,
    this.lastCollectMillis = 0,
  });

  PlayerProfile copyWith({
    String? trainerName,
    int? pokeballs,
    int? berries,
    int? coins,
    int? trainerXp,
    int? arenaRating,
    int? arenaWins,
    int? arenaLosses,
    int? starterSpeciesId,
    int? activeCreatureId,
    int? lastCollectMillis,
  }) =>
      PlayerProfile(
        trainerName: trainerName ?? this.trainerName,
        pokeballs: pokeballs ?? this.pokeballs,
        berries: berries ?? this.berries,
        coins: coins ?? this.coins,
        trainerXp: trainerXp ?? this.trainerXp,
        arenaRating: arenaRating ?? this.arenaRating,
        arenaWins: arenaWins ?? this.arenaWins,
        arenaLosses: arenaLosses ?? this.arenaLosses,
        starterSpeciesId: starterSpeciesId ?? this.starterSpeciesId,
        activeCreatureId: activeCreatureId ?? this.activeCreatureId,
        lastCollectMillis: lastCollectMillis ?? this.lastCollectMillis,
      );

  Map<String, dynamic> toJson() => {
        'trainerName': trainerName,
        'pokeballs': pokeballs,
        'berries': berries,
        'coins': coins,
        'trainerXp': trainerXp,
        'arenaRating': arenaRating,
        'arenaWins': arenaWins,
        'arenaLosses': arenaLosses,
        'starterSpeciesId': starterSpeciesId,
        'activeCreatureId': activeCreatureId,
        'lastCollectMillis': lastCollectMillis,
      };

  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
        trainerName: json['trainerName'] as String? ?? 'Antrenor',
        pokeballs: json['pokeballs'] as int? ?? 30,
        berries: json['berries'] as int? ?? 10,
        coins: json['coins'] as int? ?? 100,
        trainerXp: json['trainerXp'] as int? ?? 0,
        arenaRating: json['arenaRating'] as int? ?? 0,
        arenaWins: json['arenaWins'] as int? ?? 0,
        arenaLosses: json['arenaLosses'] as int? ?? 0,
        starterSpeciesId: json['starterSpeciesId'] as int?,
        activeCreatureId: json['activeCreatureId'] as int?,
        lastCollectMillis: json['lastCollectMillis'] as int? ??
            DateTime.now().millisecondsSinceEpoch,
      );
}
