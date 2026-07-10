import '../data/models.dart';

const int maxLevel = 50;

/// Curbe de XP și calculul staturilor — identic cu prototipul Android.
class Leveling {
  /// XP total necesar pentru nivelul dat (curbă cubică).
  static int xpForLevel(int level) => level * level * level;

  static int levelForXp(int xp) {
    var level = 1;
    while (level < maxLevel && xpForLevel(level + 1) <= xp) {
      level++;
    }
    return level;
  }

  static int battleXp(int wildLevel) => wildLevel * 15;

  static int berryXp(int level) => 25 + level * 5;

  static int hpFor(Species s, int level, int ivHp) =>
      (2 * s.baseHp + ivHp) * level ~/ 100 + level + 10;

  static int atkFor(Species s, int level, int ivAtk) =>
      (2 * s.baseAtk + ivAtk) * level ~/ 100 + 5;

  static int defFor(Species s, int level, int ivDef) =>
      (2 * s.baseDef + ivDef) * level ~/ 100 + 5;

  static int speedFor(Species s, int level, int ivSpeed) =>
      (2 * s.baseSpeed + ivSpeed) * level ~/ 100 + 5;

  /// Aplică XP; starterul primește bonus de +10%.
  static OwnedCreature applyXp(OwnedCreature c, int gained) {
    final bonus = c.isStarter ? (gained * 0.1).toInt() : 0;
    final newXp = c.xp + gained + bonus;
    final newLevel = levelForXp(newXp);
    return c.copyWith(xp: newXp, level: newLevel > c.level ? newLevel : c.level);
  }
}
