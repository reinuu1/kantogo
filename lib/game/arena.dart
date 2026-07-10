import 'dart:math';

import '../data/models.dart';
import '../data/species_repo.dart';

/// O provocare de arenă: un antrenor AI cu o creatură pe măsura ta.
/// Când conectăm Firebase, aici vor intra echipele jucătorilor reali.
class ArenaChallenge {
  final String trainerName;
  final Species species;
  final int level;

  const ArenaChallenge({
    required this.trainerName,
    required this.species,
    required this.level,
  });
}

const _trainerNames = [
  'Rivalul Victor',
  'Antrenoarea Mara',
  'Căpitanul Radu',
  'Maestra Elena',
  'Vânătorul Andrei',
  'Campioana Ioana',
  'Strategul Mihai',
  'Legendara Sofia',
];

/// Generează un adversar scalat la nivelul creaturii tale de luptă,
/// din ce în ce mai greu pe măsură ce urci în rating.
ArenaChallenge generateChallenge({required int playerLevel, required int rating}) {
  final rng = Random();
  final pool = SpeciesRepo.instance.all;
  final species = pool[rng.nextInt(pool.length)];
  // La rating mare, adversarii devin mai agresivi ca nivel
  final ratingBonus = (rating / 250).floor();
  final level =
      (playerLevel + rng.nextInt(6) - 2 + ratingBonus).clamp(3, 50);
  return ArenaChallenge(
    trainerName: _trainerNames[rng.nextInt(_trainerNames.length)],
    species: species,
    level: level,
  );
}
