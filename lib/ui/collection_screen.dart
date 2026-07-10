import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/player_store.dart';
import '../data/species_repo.dart';
import 'detail_screen.dart';
import 'widgets.dart';

class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PlayerStore>();
    final creatures = store.creatures;

    return Scaffold(
      appBar: AppBar(title: Text('Colecția mea (${creatures.length})')),
      body: creatures.isEmpty
          ? const Center(child: Text('Încă nu ai prins nimic. La vânătoare!'))
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.85,
              ),
              itemCount: creatures.length,
              itemBuilder: (context, index) {
                final creature = creatures[index];
                final species = SpeciesRepo.instance.byId(creature.speciesId);
                return Card(
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => DetailScreen(creatureId: creature.id),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        children: [
                          Expanded(
                            child: Image.network(species.artworkUrl, fit: BoxFit.contain),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            creature.isStarter ? '${species.name} ★' : species.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text('Nv. ${creature.level}', style: const TextStyle(fontSize: 12)),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 4,
                            children: [for (final t in species.types) TypeChip(t)],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
