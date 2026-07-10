import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../data/player_store.dart';
import '../data/species_repo.dart';
import 'detail_screen.dart';
import 'widgets.dart';

/// Tabăra: creaturile tale produc boabe pasiv, grupate în habitate pe tipuri.
/// Două sau mai multe creaturi de același tip = habitat cu sinergie (+50%).
class CampScreen extends StatefulWidget {
  const CampScreen({super.key});

  @override
  State<CampScreen> createState() => _CampScreenState();
}

class _CampScreenState extends State<CampScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Reîmprospătează acumularea afișată la fiecare 10 secunde
    _ticker = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PlayerStore>();
    final creatures = store.creatures;
    final synergy = store.synergyTypes;

    // Grupează pe tipul primar
    final habitats = <CreatureType, List<OwnedCreature>>{};
    for (final c in creatures) {
      final type = SpeciesRepo.instance.byId(c.speciesId).primaryType;
      habitats.putIfAbsent(type, () => []).add(c);
    }
    final sortedTypes = habitats.keys.toList()
      ..sort((a, b) => habitats[b]!.length.compareTo(habitats[a]!.length));

    return Scaffold(
      appBar: AppBar(title: const Text('Tabăra mea')),
      body: creatures.isEmpty
          ? const Center(child: Text('Prinde creaturi ca să-ți populezi tabăra!'))
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _productionCard(store),
                const SizedBox(height: 12),
                for (final type in sortedTypes) ...[
                  _habitatCard(type, habitats[type]!, synergy.contains(type), store),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }

  Widget _productionCard(PlayerStore store) {
    final accrued = store.accruedBerries;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text('${store.productionPerHour}/h',
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold, color: gold)),
                    const Text('producție', style: TextStyle(fontSize: 12)),
                  ],
                ),
                Column(
                  children: [
                    Text('🍓 $accrued',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    const Text('acumulate', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Producția se acumulează maximum ${PlayerStore.maxAccrualHours} ore — revino zilnic!',
              style: const TextStyle(fontSize: 11, color: Colors.white54),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: accrued <= 0
                    ? null
                    : () async {
                        final got =
                            await context.read<PlayerStore>().collectBerries();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Ai colectat $got boabe! 🍓')),
                        );
                      },
                icon: const Icon(Icons.agriculture, size: 18),
                label: const Text('Colectează'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _habitatCard(
    CreatureType type,
    List<OwnedCreature> residents,
    bool hasSynergy,
    PlayerStore store,
  ) {
    final color = typeColor(type);
    final rate = residents.fold(0, (sum, c) => sum + store.productionOf(c));

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withOpacity(0.35), panelNavy],
        ),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TypeChip(type),
              const SizedBox(width: 8),
              Text('Habitat ${type.label.toLowerCase()}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              if (hasSynergy)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: gold,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text('SINERGIE +50%',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: deepNavy)),
                ),
              const SizedBox(width: 8),
              Text('$rate/h', style: const TextStyle(color: gold, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: residents.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final creature = residents[index];
                final species = SpeciesRepo.instance.byId(creature.speciesId);
                return GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => DetailScreen(creatureId: creature.id),
                    ),
                  ),
                  child: Column(
                    children: [
                      Image.network(species.spriteUrl,
                          width: 56, height: 56, filterQuality: FilterQuality.none),
                      Text(
                        creature.isStarter ? '${species.name} ★' : species.name,
                        style: const TextStyle(fontSize: 10),
                      ),
                      Text('Nv. ${creature.level}',
                          style:
                              const TextStyle(fontSize: 9, color: Colors.white54)),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
