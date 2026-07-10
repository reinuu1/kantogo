import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.8,
              ),
              itemCount: creatures.length,
              itemBuilder: (context, index) {
                final creature = creatures[index];
                final species = SpeciesRepo.instance.byId(creature.speciesId);
                final color = typeColor(species.primaryType);
                final isActive = store.profile.activeCreatureId == creature.id;

                return GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => DetailScreen(creatureId: creature.id),
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [color.withOpacity(0.28), panelNavy],
                      ),
                      border: Border.all(
                        color: isActive ? gold : color.withOpacity(0.4),
                        width: isActive ? 2.5 : 1.5,
                      ),
                      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8)],
                    ),
                    padding: const EdgeInsets.all(10),
                    child: Stack(
                      children: [
                        Column(
                          children: [
                            Expanded(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          color.withOpacity(0.45),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                  Image.network(species.artworkUrl, fit: BoxFit.contain),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              creature.isStarter ? '${species.name} ★' : species.name,
                              style: GoogleFonts.nunito(
                                  fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 4,
                              children: [for (final t in species.types) TypeChip(t)],
                            ),
                          ],
                        ),
                        // Nivelul — colț stânga-sus
                        Positioned(
                          top: 0,
                          left: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: deepNavy.withOpacity(0.85),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Nv. ${creature.level}',
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: gold,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        if (isActive)
                          Positioned(
                            top: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: gold,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                '⚔ ACTIV',
                                style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: deepNavy),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
