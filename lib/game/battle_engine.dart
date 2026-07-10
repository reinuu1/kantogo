import 'dart:math';

import '../data/models.dart';
import 'leveling.dart';
import 'moves.dart';
import 'type_chart.dart';

class Combatant {
  final Species species;
  final int level;
  final int maxHp;
  int hp;
  final int atk;
  final int def;
  final int speed;

  Combatant({
    required this.species,
    required this.level,
    required this.maxHp,
    required this.hp,
    required this.atk,
    required this.def,
    required this.speed,
  });

  bool get isFainted => hp <= 0;
  double get hpFraction => maxHp == 0 ? 0 : hp / maxHp;
}

class AttackResult {
  final int damage;
  final double effectiveness;

  const AttackResult({required this.damage, required this.effectiveness});
}

/// Logica pură de luptă: formula de damage clasică a seriei +
/// capturare risk/reward (slăbește adversarul fără să-l faci KO).
class BattleEngine {
  static const int movePower = 40;
  static final _random = Random();

  static Combatant makeCombatant(
    Species species,
    int level, {
    int ivHp = 8,
    int ivAtk = 8,
    int ivDef = 8,
    int ivSpeed = 8,
  }) {
    final maxHp = Leveling.hpFor(species, level, ivHp);
    return Combatant(
      species: species,
      level: level,
      maxHp: maxHp,
      hp: maxHp,
      atk: Leveling.atkFor(species, level, ivAtk),
      def: Leveling.defFor(species, level, ivDef),
      speed: Leveling.speedFor(species, level, ivSpeed),
    );
  }

  /// [timingMultiplier] 0.75..1.5 — skill-ul jucătorului la bara de timing.
  static AttackResult attack(
      Combatant attacker, Combatant defender, Move move, double timingMultiplier) {
    final eff = TypeChart.effectiveness(move.type, defender.species.types);
    final base =
        ((2 * attacker.level / 5 + 2) * move.power * attacker.atk / max(1, defender.def) / 50)
                .floorToDouble() +
            2;
    final damage = (base * eff * timingMultiplier * (0.85 + _random.nextDouble() * 0.15)).toInt();
    defender.hp = max(0, defender.hp - damage);
    return AttackResult(damage: damage, effectiveness: eff);
  }

  /// La HP plin: catchRate/255 × 0.3; aproape de KO: ×1.0.
  static double catchChance(Combatant wild, {double ballBonus = 1.0}) {
    final rateFactor = wild.species.catchRate / 255.0;
    final hpFactor = 1.0 - 0.7 * wild.hpFraction;
    return (rateFactor * hpFactor * ballBonus).clamp(0.02, 0.95);
  }

  static bool rollCatch(Combatant wild, {double ballBonus = 1.0}) =>
      _random.nextDouble() < catchChance(wild, ballBonus: ballBonus);
}
