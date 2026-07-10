import '../data/models.dart';
import '../data/species_repo.dart';

class EvolutionEngine {
  /// Prima evoluție ale cărei condiții sunt îndeplinite, dacă există.
  static Species? availableEvolution(OwnedCreature creature) {
    final species = SpeciesRepo.instance.byId(creature.speciesId);
    for (final rule in species.evolvesTo) {
      if (_satisfied(rule, creature)) {
        return SpeciesRepo.instance.byId(rule.targetId);
      }
    }
    return null;
  }

  /// Condiția rămasă, pentru UI (ex: "Nivel 16" / "Prietenie 150").
  static String? nextRequirement(OwnedCreature creature) {
    final species = SpeciesRepo.instance.byId(creature.speciesId);
    if (species.evolvesTo.isEmpty) return null;
    final rule = species.evolvesTo.first;
    final parts = <String>[
      if (rule.minLevel != null) 'Nivel ${rule.minLevel}',
      if (rule.minFriendship != null) 'Prietenie ${rule.minFriendship}',
    ];
    return parts.join(' + ');
  }

  static bool _satisfied(EvolutionRule rule, OwnedCreature c) {
    if (rule.minLevel != null && c.level < rule.minLevel!) return false;
    if (rule.minFriendship != null && c.friendship < rule.minFriendship!) return false;
    return true;
  }
}
