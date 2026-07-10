import 'dart:math';

import '../data/models.dart';
import '../data/species_repo.dart';

/// Un nivel din campania single-player: adversar fix, dificultate crescătoare,
/// boss la fiecare al 5-lea nivel. Totul determinist — aceeași campanie
/// pentru toți jucătorii.
class CampaignLevel {
  final int id; // 1..totalLevels
  final Species species;
  final int level;
  final bool isBoss;

  const CampaignLevel({
    required this.id,
    required this.species,
    required this.level,
    required this.isBoss,
  });

  String get title => isBoss ? 'BOSS — Nivelul $id' : 'Nivelul $id';

  int get rewardCoins => 20 + id * 5;
  int get rewardXp => isBoss ? 120 : 50;
  int get firstClearBalls => isBoss ? 10 : 3;
  int get firstClearBerries => isBoss ? 8 : 3;
}

class Campaign {
  static const int totalLevels = 30;

  static List<CampaignLevel>? _cache;

  static List<CampaignLevel> get levels {
    if (_cache != null) return _cache!;

    // Speciile ordonate după puterea totală → dificultatea crește natural
    final pool = List<Species>.from(SpeciesRepo.instance.all)
      ..sort((a, b) => _statTotal(a).compareTo(_statTotal(b)));

    final result = <CampaignLevel>[];
    for (var id = 1; id <= totalLevels; id++) {
      final rng = Random(id * 104729);
      final isBoss = id % 5 == 0;
      // Fereastra de dificultate alunecă peste pool pe măsură ce avansezi
      final progress = (id - 1) / (totalLevels - 1);
      var index = (progress * (pool.length - 1)).round();
      if (isBoss) {
        index = min(pool.length - 1, index + 4); // boșii iau specii mai grele
      } else {
        index = (index + rng.nextInt(5) - 2).clamp(0, pool.length - 1);
      }
      final level = (4 + (progress * 42)).round() + (isBoss ? 3 : 0);
      result.add(CampaignLevel(
        id: id,
        species: pool[index],
        level: level.clamp(3, 50),
        isBoss: isBoss,
      ));
    }
    _cache = result;
    return result;
  }

  static int _statTotal(Species s) =>
      s.baseHp + s.baseAtk + s.baseDef + s.baseSpeed;
}
