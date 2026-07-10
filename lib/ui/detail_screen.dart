import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/player_store.dart';
import '../data/species_repo.dart';
import '../game/evolution_engine.dart';
import '../game/leveling.dart';
import 'widgets.dart';

class DetailScreen extends StatelessWidget {
  final int creatureId;

  const DetailScreen({super.key, required this.creatureId});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PlayerStore>();
    final creature = store.byId(creatureId);
    if (creature == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Creatura nu există.')));
    }

    final species = SpeciesRepo.instance.byId(creature.speciesId);
    final evolution = EvolutionEngine.availableEvolution(creature);
    final requirement = EvolutionEngine.nextRequirement(creature);
    final isActive = store.profile.activeCreatureId == creature.id;

    final currentBase = Leveling.xpForLevel(creature.level);
    final nextBase = Leveling.xpForLevel(creature.level + 1);
    final progress = creature.level >= maxLevel
        ? 1.0
        : ((creature.xp - currentBase) / (nextBase - currentBase)).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(title: Text(creature.isStarter ? '${species.name} ★' : species.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Image.network(species.artworkUrl, height: 180),
            Wrap(
              spacing: 6,
              children: [for (final t in species.types) TypeChip(t)],
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Nivel ${creature.level}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    HpBar(fraction: progress),
                    const SizedBox(height: 4),
                    if (creature.level < maxLevel)
                      Text('XP: ${creature.xp} / $nextBase',
                          style: const TextStyle(fontSize: 12)),
                    const SizedBox(height: 6),
                    Text('Prietenie: ${creature.friendship}'),
                    const SizedBox(height: 6),
                    Text(
                      'HP ${Leveling.hpFor(species, creature.level, creature.ivHp)}  •  '
                      'ATK ${Leveling.atkFor(species, creature.level, creature.ivAtk)}  •  '
                      'DEF ${Leveling.defFor(species, creature.level, creature.ivDef)}  •  '
                      'VIT ${Leveling.speedFor(species, creature.level, creature.ivSpeed)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: store.profile.berries > 0
                    ? () => context.read<PlayerStore>().feed(creature.id)
                    : null,
                child: Text('Hrănește cu o boabă (${store.profile.berries} rămase)'),
              ),
            ),
            if (evolution != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(
                  onPressed: () async {
                    final evolved = await context.read<PlayerStore>().evolve(creature.id);
                    if (evolved != null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${species.name} a evoluat în ${evolved.name}!')),
                      );
                    }
                  },
                  child: Text('Evoluează în ${evolution.name}!'),
                ),
              ),
            ] else if (requirement != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Următoarea evoluție: $requirement',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: isActive ? null : () => context.read<PlayerStore>().setActive(creature.id),
                child: Text(isActive ? 'Partener activ în luptă ✓' : 'Setează ca partener de luptă'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
