import 'package:flutter_test/flutter_test.dart';

import 'package:kantogo/data/models.dart';
import 'package:kantogo/game/battle_engine.dart';
import 'package:kantogo/game/moves.dart';
import 'package:kantogo/game/type_chart.dart';

void main() {
  const charmander = Species(
    id: 4,
    name: 'Charmander',
    types: [CreatureType.fire],
    baseHp: 39,
    baseAtk: 56,
    baseDef: 47,
    baseSpeed: 65,
    catchRate: 45,
    rarity: Rarity.rare,
    timeOfDay: TimeOfDayPref.any,
    evolvesTo: [],
  );

  const bulbasaur = Species(
    id: 1,
    name: 'Bulbasaur',
    types: [CreatureType.grass, CreatureType.poison],
    baseHp: 45,
    baseAtk: 57,
    baseDef: 57,
    baseSpeed: 45,
    catchRate: 45,
    rarity: Rarity.rare,
    timeOfDay: TimeOfDayPref.any,
    evolvesTo: [],
  );

  test('focul e super-eficient contra iarbă', () {
    expect(TypeChart.effectiveness(CreatureType.fire, bulbasaur.types), 2.0);
  });

  test('atacul scade HP-ul apărătorului', () {
    final attacker = BattleEngine.makeCombatant(charmander, 10);
    final defender = BattleEngine.makeCombatant(bulbasaur, 10);
    final result =
        BattleEngine.attack(attacker, defender, basicMoves[CreatureType.fire]!, 1.0);
    expect(result.damage, greaterThan(0));
    expect(defender.hp, lessThan(defender.maxHp));
  });

  test('șansa de capturare crește când HP-ul scade', () {
    final wild = BattleEngine.makeCombatant(bulbasaur, 10);
    final fullHpChance = BattleEngine.catchChance(wild);
    wild.hp = 1;
    expect(BattleEngine.catchChance(wild), greaterThan(fullHpChance));
  });

  test('setul de abilități conține Tackle și abilitatea tipului', () {
    final moves = movesFor(charmander, 20);
    expect(moves.any((m) => m.name == 'Tackle'), isTrue);
    expect(moves.any((m) => m.name == 'Ember'), isTrue);
    expect(moves.any((m) => m.name == 'Flamethrower'), isTrue);
    expect(moves.length, lessThanOrEqualTo(4));
  });
}
