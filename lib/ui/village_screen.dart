import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../data/player_store.dart';
import '../data/species_repo.dart';
import '../game/evolution_engine.dart';
import '../game/leveling.dart';
import 'detail_screen.dart';
import 'evolution_screen.dart';
import 'widgets.dart';

/// Orășelul (stil Dragon City): habitatele tale, cu creaturile plimbându-se
/// liber prin ele. Atinge o creatură pentru meniul ei rapid.
class VillageScreen extends StatefulWidget {
  const VillageScreen({super.key});

  @override
  State<VillageScreen> createState() => _VillageScreenState();
}

class _VillageScreenState extends State<VillageScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;

  @override
  void initState() {
    super.initState();
    // Ceasul global al orășelului — mișcarea continuă a locuitorilor
    _clock = AnimationController(vsync: this, duration: const Duration(seconds: 120))
      ..repeat();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PlayerStore>();
    final creatures = store.creatures;
    final synergy = store.synergyTypes;

    final habitats = <CreatureType, List<OwnedCreature>>{};
    for (final c in creatures) {
      final type = SpeciesRepo.instance.byId(c.speciesId).primaryType;
      habitats.putIfAbsent(type, () => []).add(c);
    }
    final sortedTypes = habitats.keys.toList()
      ..sort((a, b) => habitats[b]!.length.compareTo(habitats[a]!.length));

    return Scaffold(
      appBar: AppBar(title: const Text('Orășelul meu')),
      body: creatures.isEmpty
          ? const Center(child: Text('Prinde creaturi ca să-ți populezi orășelul!'))
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _productionCard(store),
                const SizedBox(height: 12),
                for (final type in sortedTypes) ...[
                  _HabitatIsland(
                    type: type,
                    residents: habitats[type]!,
                    hasSynergy: synergy.contains(type),
                    clock: _clock,
                    onCreatureTap: (c) => _openCreatureMenu(context, c.id),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 8),
              ],
            ),
    );
  }

  Widget _productionCard(PlayerStore store) {
    final accrued = store.accruedBerries;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${store.productionPerHour} 🍓/oră',
                      style: GoogleFonts.nunito(
                          fontSize: 18, fontWeight: FontWeight.w800, color: gold)),
                  Text('Acumulate: $accrued (max ${PlayerStore.maxAccrualHours}h)',
                      style: const TextStyle(fontSize: 12, color: Colors.white60)),
                ],
              ),
            ),
            FilledButton(
              onPressed: accrued <= 0
                  ? null
                  : () async {
                      final got = await context.read<PlayerStore>().collectBerries();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Ai colectat $got boabe! 🍓')),
                      );
                    },
              child: const Text('Colectează'),
            ),
          ],
        ),
      ),
    );
  }

  void _openCreatureMenu(BuildContext context, int creatureId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _CreatureMenu(creatureId: creatureId),
    );
  }
}

/// O insulă-habitat: teren colorat pe tip, cu locuitorii plimbându-se prin ea.
class _HabitatIsland extends StatelessWidget {
  final CreatureType type;
  final List<OwnedCreature> residents;
  final bool hasSynergy;
  final AnimationController clock;
  final void Function(OwnedCreature) onCreatureTap;

  const _HabitatIsland({
    required this.type,
    required this.residents,
    required this.hasSynergy,
    required this.clock,
    required this.onCreatureTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = typeColor(type);
    final store = context.watch<PlayerStore>();
    final rate = residents.fold(0, (sum, c) => sum + store.productionOf(c));

    return Container(
      height: 190,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withOpacity(0.38),
            Color.lerp(panelNavy, color, 0.12)!,
          ],
        ),
        border: Border.all(color: color.withOpacity(0.5), width: 1.5),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            return AnimatedBuilder(
              animation: clock,
              builder: (context, _) {
                final t = clock.value * 120; // secunde scurse
                return Stack(
                  children: [
                    // "Solul" habitatului
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 55,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, color.withOpacity(0.3)],
                          ),
                        ),
                      ),
                    ),
                    // Locuitorii care se plimbă
                    for (final creature in residents)
                      _wanderingResident(creature, t, w),
                    // Eticheta habitatului
                    Positioned(
                      top: 10,
                      left: 12,
                      right: 12,
                      child: Row(
                        children: [
                          TypeChip(type),
                          const SizedBox(width: 8),
                          Text(
                            '${residents.length} locuitor${residents.length == 1 ? '' : 'i'}',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.white70),
                          ),
                          const Spacer(),
                          if (hasSynergy)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: gold,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text('+50%',
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: deepNavy)),
                            ),
                          const SizedBox(width: 6),
                          Text('$rate 🍓/h',
                              style: const TextStyle(
                                  color: gold,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  /// Poziția unui locuitor la momentul [t]: plimbare lină unică per creatură,
  /// derivată din id — fiecare are ritmul și traseul lui.
  Widget _wanderingResident(OwnedCreature creature, double t, double areaWidth) {
    final species = SpeciesRepo.instance.byId(creature.speciesId);
    final rng = Random(creature.id * 7919);
    final speed = 0.10 + rng.nextDouble() * 0.14; // viteze diferite
    final phase = rng.nextDouble() * 2 * pi;
    final phase2 = rng.nextDouble() * 2 * pi;
    final size = 52.0 + rng.nextDouble() * 10;

    final wave = t * speed * 2 * pi;
    final x = areaWidth / 2 +
        sin(wave + phase) * (areaWidth / 2 - size / 2 - 10) * 0.9;
    final y = 96.0 + sin(wave * 0.6 + phase2) * 22 + sin(wave * 3 + phase) * 2.5;
    // Merge spre stânga sau dreapta? Derivata lui sin = cos
    final facingLeft = cos(wave + phase) < 0;

    Widget sprite = Image.network(
      species.spriteUrl,
      width: size,
      height: size,
      filterQuality: FilterQuality.none,
      errorBuilder: (_, __, ___) => Icon(Icons.catching_pokemon,
          size: size * 0.7, color: typeColor(species.primaryType)),
    );
    if (facingLeft) sprite = Transform.flip(flipX: true, child: sprite);

    return Positioned(
      left: x - size / 2,
      top: y,
      child: GestureDetector(
        onTap: () => onCreatureTap(creature),
        child: Column(
          children: [
            sprite,
            // Umbra
            Container(
              width: size * 0.5,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.black38,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Meniul rapid al unei creaturi din orășel (bottom sheet).
class _CreatureMenu extends StatelessWidget {
  final int creatureId;

  const _CreatureMenu({required this.creatureId});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PlayerStore>();
    final creature = store.byId(creatureId);
    if (creature == null) return const SizedBox.shrink();

    final species = SpeciesRepo.instance.byId(creature.speciesId);
    final color = typeColor(species.primaryType);
    final isActive = store.profile.activeCreatureId == creature.id;
    final evolution = EvolutionEngine.availableEvolution(creature);

    final currentBase = Leveling.xpForLevel(creature.level);
    final nextBase = Leveling.xpForLevel(creature.level + 1);
    final progress = creature.level >= maxLevel
        ? 1.0
        : ((creature.xp - currentBase) / (nextBase - currentBase)).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        color: panelNavy,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [color.withOpacity(0.5), Colors.transparent],
                      ),
                    ),
                  ),
                  Image.network(species.artworkUrl, width: 72, height: 72),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            creature.isStarter ? '${species.name} ★' : species.name,
                            style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w800, fontSize: 18),
                          ),
                        ),
                        if (isActive)
                          const Padding(
                            padding: EdgeInsets.only(left: 6),
                            child: Text('⚔',
                                style: TextStyle(fontSize: 14, color: gold)),
                          ),
                      ],
                    ),
                    Text('Nivel ${creature.level}  •  ❤ ${creature.friendship}',
                        style:
                            const TextStyle(fontSize: 12, color: Colors.white60)),
                    const SizedBox(height: 6),
                    HpBar(fraction: progress),
                    Text('XP spre nivelul următor',
                        style:
                            const TextStyle(fontSize: 10, color: Colors.white38)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: store.profile.berries > 0
                      ? () => context.read<PlayerStore>().feed(creature.id)
                      : null,
                  child: Text('🍓 ${store.profile.berries}'),
                ),
              ),
              const SizedBox(width: 8),
              if (evolution != null) ...[
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: gold, foregroundColor: deepNavy),
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => EvolutionScreen(creatureId: creature.id),
                        ),
                      );
                    },
                    child: const Text('✨ Evoluează'),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DetailScreen(creatureId: creature.id),
                      ),
                    );
                  },
                  child: const Text('Detalii'),
                ),
              ),
            ],
          ),
          if (!isActive) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  context.read<PlayerStore>().setActive(creature.id);
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.sports_mma, size: 16),
                label: const Text('Fă-l partener de luptă'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
