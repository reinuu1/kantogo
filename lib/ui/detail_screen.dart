import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
      return Scaffold(
          appBar: AppBar(), body: const Center(child: Text('Creatura nu există.')));
    }

    final species = SpeciesRepo.instance.byId(creature.speciesId);
    final color = typeColor(species.primaryType);
    final evolution = EvolutionEngine.availableEvolution(creature);
    final requirement = EvolutionEngine.nextRequirement(creature);
    final isActive = store.profile.activeCreatureId == creature.id;

    final currentBase = Leveling.xpForLevel(creature.level);
    final nextBase = Leveling.xpForLevel(creature.level + 1);
    final progress = creature.level >= maxLevel
        ? 1.0
        : ((creature.xp - currentBase) / (nextBase - currentBase)).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(creature.isStarter ? '${species.name} ★' : species.name),
        backgroundColor: Colors.transparent,
      ),
      extendBodyBehindAppBar: false,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header cu gradient pe tipul creaturii
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [color.withOpacity(0.35), Colors.transparent],
                ),
              ),
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 170,
                        height: 170,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [color.withOpacity(0.5), Colors.transparent],
                          ),
                        ),
                      ),
                      Image.network(species.artworkUrl, height: 175),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    children: [for (final t in species.types) TypeChip(t)],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Nivel ${creature.level}',
                                  style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w800, fontSize: 17)),
                              if (creature.level < maxLevel)
                                Text('XP ${creature.xp} / $nextBase',
                                    style: const TextStyle(
                                        fontSize: 11, color: Colors.white54)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          HpBar(fraction: progress),
                          const SizedBox(height: 14),
                          _statBar('HP', Leveling.hpFor(species, creature.level, creature.ivHp),
                              const Color(0xFF4CAF50)),
                          _statBar(
                              'ATK',
                              Leveling.atkFor(species, creature.level, creature.ivAtk),
                              const Color(0xFFFF7043)),
                          _statBar(
                              'DEF',
                              Leveling.defFor(species, creature.level, creature.ivDef),
                              const Color(0xFF42A5F5)),
                          _statBar(
                              'VIT',
                              Leveling.speedFor(species, creature.level, creature.ivSpeed),
                              const Color(0xFFFFCA28)),
                          _statBar('❤', creature.friendship, const Color(0xFFF06292),
                              max: 255),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: store.profile.berries > 0
                          ? () => context.read<PlayerStore>().feed(creature.id)
                          : null,
                      icon: const Text('🍓', style: TextStyle(fontSize: 16)),
                      label: Text('Hrănește (${store.profile.berries} boabe)'),
                    ),
                  ),
                  if (evolution != null) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: gold,
                          foregroundColor: deepNavy,
                        ),
                        onPressed: () async {
                          final evolved =
                              await context.read<PlayerStore>().evolve(creature.id);
                          if (evolved != null && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(
                                      '✨ ${species.name} a evoluat în ${evolved.name}!')),
                            );
                          }
                        },
                        icon: const Icon(Icons.auto_awesome, size: 18),
                        label: Text('Evoluează în ${evolution.name}!'),
                      ),
                    ),
                  ] else if (requirement != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        'Următoarea evoluție: $requirement',
                        style: const TextStyle(fontSize: 12, color: Colors.white54),
                      ),
                    ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: isActive
                          ? null
                          : () => context.read<PlayerStore>().setActive(creature.id),
                      icon: const Icon(Icons.sports_mma, size: 18),
                      label: Text(isActive
                          ? 'Partener activ în luptă ✓'
                          : 'Setează ca partener de luptă'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statBar(String label, int value, Color color, {int max = 180}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: Text(label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: (value / max).clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (context, fraction, _) => ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 8,
                  backgroundColor: const Color(0xFF37415A),
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text('$value',
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ),
        ],
      ),
    );
  }
}
