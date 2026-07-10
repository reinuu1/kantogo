import '../data/models.dart';

/// O abilitate de luptă. Puterea intră direct în formula de damage,
/// iar tipul determină eficacitatea și efectul de particule.
class Move {
  final String name;
  final CreatureType type;
  final int power;

  const Move(this.name, this.type, this.power);
}

const tackle = Move('Tackle', CreatureType.normal, 35);

/// Abilitatea de bază a fiecărui tip (disponibilă de la început).
const Map<CreatureType, Move> basicMoves = {
  CreatureType.normal: Move('Quick Attack', CreatureType.normal, 40),
  CreatureType.fire: Move('Ember', CreatureType.fire, 40),
  CreatureType.water: Move('Water Gun', CreatureType.water, 40),
  CreatureType.grass: Move('Vine Whip', CreatureType.grass, 45),
  CreatureType.electric: Move('Thunder Shock', CreatureType.electric, 40),
  CreatureType.bug: Move('Bug Bite', CreatureType.bug, 45),
  CreatureType.poison: Move('Poison Sting', CreatureType.poison, 40),
  CreatureType.flying: Move('Gust', CreatureType.flying, 40),
  CreatureType.ground: Move('Mud-Slap', CreatureType.ground, 40),
  CreatureType.rock: Move('Rock Throw', CreatureType.rock, 50),
  CreatureType.ghost: Move('Lick', CreatureType.ghost, 40),
  CreatureType.psychic: Move('Confusion', CreatureType.psychic, 50),
  CreatureType.ice: Move('Ice Shard', CreatureType.ice, 40),
  CreatureType.fighting: Move('Karate Chop', CreatureType.fighting, 50),
  CreatureType.dragon: Move('Dragon Breath', CreatureType.dragon, 60),
};

/// Abilitatea puternică a tipului (se deblochează la nivelul 15).
const Map<CreatureType, Move> strongMoves = {
  CreatureType.normal: Move('Body Slam', CreatureType.normal, 75),
  CreatureType.fire: Move('Flamethrower', CreatureType.fire, 80),
  CreatureType.water: Move('Hydro Pump', CreatureType.water, 85),
  CreatureType.grass: Move('Razor Leaf', CreatureType.grass, 75),
  CreatureType.electric: Move('Thunderbolt', CreatureType.electric, 80),
  CreatureType.bug: Move('X-Scissor', CreatureType.bug, 75),
  CreatureType.poison: Move('Sludge Bomb', CreatureType.poison, 80),
  CreatureType.flying: Move('Wing Attack', CreatureType.flying, 70),
  CreatureType.ground: Move('Earthquake', CreatureType.ground, 90),
  CreatureType.rock: Move('Rock Slide', CreatureType.rock, 75),
  CreatureType.ghost: Move('Shadow Ball', CreatureType.ghost, 80),
  CreatureType.psychic: Move('Psychic', CreatureType.psychic, 90),
  CreatureType.ice: Move('Ice Beam', CreatureType.ice, 80),
  CreatureType.fighting: Move('Cross Chop', CreatureType.fighting, 85),
  CreatureType.dragon: Move('Dragon Claw', CreatureType.dragon, 85),
};

/// Setul de abilități al unei creaturi: Tackle + abilitatea tipului primar +
/// a tipului secundar (dacă există) + abilitatea puternică de la nivelul 15.
List<Move> movesFor(Species species, int level) {
  final moves = <Move>[tackle, basicMoves[species.primaryType]!];
  if (species.types.length > 1) {
    moves.add(basicMoves[species.types[1]]!);
  }
  if (level >= 15) {
    moves.add(strongMoves[species.primaryType]!);
  }
  // Elimină duplicatele (ex: Normal primar → Quick Attack o singură dată)
  final seen = <String>{};
  return moves.where((m) => seen.add(m.name)).take(4).toList();
}
