import '../data/models.dart';

/// Tabelul de eficacitate al tipurilor (subsetul Gen 1).
/// 2.0 super-eficient, 0.5 slab, 0.0 imun, 1.0 neutru.
class TypeChart {
  static const Map<CreatureType, Set<CreatureType>> _strong = {
    CreatureType.fire: {CreatureType.grass, CreatureType.bug, CreatureType.ice},
    CreatureType.water: {CreatureType.fire, CreatureType.ground, CreatureType.rock},
    CreatureType.grass: {CreatureType.water, CreatureType.ground, CreatureType.rock},
    CreatureType.electric: {CreatureType.water, CreatureType.flying},
    CreatureType.bug: {CreatureType.grass, CreatureType.psychic},
    CreatureType.poison: {CreatureType.grass},
    CreatureType.flying: {CreatureType.grass, CreatureType.bug, CreatureType.fighting},
    CreatureType.ground: {CreatureType.fire, CreatureType.electric, CreatureType.poison, CreatureType.rock},
    CreatureType.rock: {CreatureType.fire, CreatureType.bug, CreatureType.flying, CreatureType.ice},
    CreatureType.ghost: {CreatureType.ghost, CreatureType.psychic},
    CreatureType.psychic: {CreatureType.fighting, CreatureType.poison},
    CreatureType.ice: {CreatureType.grass, CreatureType.ground, CreatureType.flying, CreatureType.dragon},
    CreatureType.fighting: {CreatureType.normal, CreatureType.rock, CreatureType.ice},
    CreatureType.dragon: {CreatureType.dragon},
  };

  static const Map<CreatureType, Set<CreatureType>> _weak = {
    CreatureType.normal: {CreatureType.rock},
    CreatureType.fire: {CreatureType.fire, CreatureType.water, CreatureType.rock, CreatureType.dragon},
    CreatureType.water: {CreatureType.water, CreatureType.grass, CreatureType.dragon},
    CreatureType.grass: {CreatureType.fire, CreatureType.grass, CreatureType.poison, CreatureType.flying, CreatureType.bug, CreatureType.dragon},
    CreatureType.electric: {CreatureType.electric, CreatureType.grass, CreatureType.dragon},
    CreatureType.bug: {CreatureType.fire, CreatureType.fighting, CreatureType.poison, CreatureType.flying, CreatureType.ghost},
    CreatureType.poison: {CreatureType.poison, CreatureType.ground, CreatureType.rock, CreatureType.ghost},
    CreatureType.flying: {CreatureType.electric, CreatureType.rock},
    CreatureType.ground: {CreatureType.grass, CreatureType.bug},
    CreatureType.rock: {CreatureType.fighting, CreatureType.ground},
    CreatureType.psychic: {CreatureType.psychic},
    CreatureType.ice: {CreatureType.fire, CreatureType.water, CreatureType.ice},
    CreatureType.fighting: {CreatureType.poison, CreatureType.flying, CreatureType.psychic, CreatureType.bug},
  };

  static const Map<CreatureType, Set<CreatureType>> _immune = {
    CreatureType.normal: {CreatureType.ghost},
    CreatureType.electric: {CreatureType.ground},
    CreatureType.ghost: {CreatureType.normal},
    CreatureType.ground: {CreatureType.flying},
  };

  static double effectiveness(CreatureType attack, List<CreatureType> defenderTypes) {
    var mult = 1.0;
    for (final def in defenderTypes) {
      if (_immune[attack]?.contains(def) ?? false) return 0.0;
      if (_strong[attack]?.contains(def) ?? false) mult *= 2.0;
      if (_weak[attack]?.contains(def) ?? false) mult *= 0.5;
    }
    return mult;
  }
}
