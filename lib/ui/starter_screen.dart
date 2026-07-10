import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../data/player_store.dart';
import '../data/species_repo.dart';
import 'battle_fx.dart';
import 'widgets.dart';

class StarterScreen extends StatefulWidget {
  const StarterScreen({super.key});

  @override
  State<StarterScreen> createState() => _StarterScreenState();
}

class _StarterScreenState extends State<StarterScreen> {
  Species? _selected;

  @override
  Widget build(BuildContext context) {
    final starters = SpeciesRepo.instance.starters;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A3550), deepNavy],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const PokeballWidget(size: 30),
                    const SizedBox(width: 10),
                    Text(
                      'KantoGO',
                      style: GoogleFonts.nunito(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Bun venit, antrenorule!',
                  style: GoogleFonts.nunito(fontSize: 21, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Alege-ți partenerul de început — va merge cu tine peste tot',
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.82,
                    children: [
                      for (final species in starters)
                        _StarterCard(
                          species: species,
                          selected: _selected?.id == species.id,
                          onTap: () => setState(() => _selected = species),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _selected == null
                        ? null
                        : () => context.read<PlayerStore>().chooseStarter(_selected!),
                    child: Text(
                      _selected == null ? 'Alege un partener' : 'Aleg pe ${_selected!.name}!',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StarterCard extends StatelessWidget {
  final Species species;
  final bool selected;
  final VoidCallback onTap;

  const _StarterCard({required this.species, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = typeColor(species.primaryType);

    return AnimatedScale(
      scale: selected ? 1.04 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withOpacity(selected ? 0.42 : 0.22), panelNavy],
            ),
            border: Border.all(
              color: selected ? gold : color.withOpacity(0.4),
              width: selected ? 3 : 1.5,
            ),
            boxShadow: selected
                ? [BoxShadow(color: color.withOpacity(0.45), blurRadius: 18)]
                : const [BoxShadow(color: Colors.black38, blurRadius: 8)],
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Glow în spatele creaturii
                    Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [color.withOpacity(0.5), Colors.transparent],
                        ),
                      ),
                    ),
                    Image.network(species.artworkUrl, fit: BoxFit.contain),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                species.name,
                style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 4,
                children: [for (final t in species.types) TypeChip(t)],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
