import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../data/player_store.dart';
import '../data/species_repo.dart';
import '../game/evolution_engine.dart';
import 'battle_fx.dart';
import 'widgets.dart';

/// Ceremonia de evoluție: pulsație, flash alb, apoi noua formă cu explozie
/// de particule — momentul cel mai important din joc, tratat ca atare.
class EvolutionScreen extends StatefulWidget {
  final int creatureId;

  const EvolutionScreen({super.key, required this.creatureId});

  @override
  State<EvolutionScreen> createState() => _EvolutionScreenState();
}

class _EvolutionScreenState extends State<EvolutionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Species? _from;
  Species? _to;
  bool _revealed = false;
  final List<Widget> _bursts = [];
  int _burstSeq = 0;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 3600));

    final store = context.read<PlayerStore>();
    final creature = store.byId(widget.creatureId);
    if (creature == null) return;
    _from = SpeciesRepo.instance.byId(creature.speciesId);
    _to = EvolutionEngine.availableEvolution(creature);
    if (_to == null) return;

    // Evoluția se aplică imediat în date; ecranul doar o sărbătorește.
    store.evolve(widget.creatureId);
    _controller.forward();

    // Momentul revelației: schimbăm forma + particule
    Future.delayed(const Duration(milliseconds: 1980), () {
      if (!mounted) return;
      setState(() => _revealed = true);
      _addBurst();
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) _addBurst();
      });
    });
  }

  void _addBurst() {
    final id = _burstSeq++;
    setState(() {
      _bursts.add(
        ParticleBurst(
          key: ValueKey(id),
          style: const FxStyle(
            [gold, Colors.white, Color(0xFFFFF176)],
            gravity: -40,
          ),
          area: 260,
          onDone: () {},
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final from = _from;
    final to = _to;
    if (from == null || to == null) {
      return Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Înapoi'),
          ),
        ),
      );
    }

    final color = typeColor(to.primaryType);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.1,
            colors: [Color.lerp(deepNavy, color, 0.30)!, deepNavy],
          ),
        ),
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              // Faza 1 (0..0.55): pulsație + alb crescând
              // Faza 2 (0.55..0.8): forma nouă, albul se retrage, scale elastic
              final inPulse = t < 0.55;
              final whiteness = inPulse
                  ? Curves.easeIn.transform((t / 0.55).clamp(0.0, 1.0))
                  : (1 - (t - 0.55) / 0.25).clamp(0.0, 1.0);
              final pulseScale = 1 + 0.10 * sin(t * 24 * pi) * (inPulse ? 1 : 0);
              final revealScale = inPulse
                  ? 1.0
                  : 0.6 +
                      0.4 *
                          Curves.elasticOut
                              .transform(((t - 0.55) / 0.35).clamp(0.0, 1.0));
              final textOpacity =
                  ((t - 0.78) / 0.15).clamp(0.0, 1.0);

              return Column(
                children: [
                  const Spacer(),
                  Text(
                    _revealed ? 'Felicitări!' : 'Ce se întâmplă...?',
                    style: GoogleFonts.nunito(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white.withOpacity(_revealed ? 1 : 0.7)),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 260,
                    height: 260,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                color.withOpacity(0.35 + 0.3 * whiteness),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        Transform.scale(
                          scale: inPulse ? pulseScale : revealScale,
                          child: ColorFiltered(
                            colorFilter: ColorFilter.mode(
                              Colors.white.withOpacity(whiteness),
                              BlendMode.srcATop,
                            ),
                            child: Image.network(
                              _revealed ? to.artworkUrl : from.artworkUrl,
                              width: 190,
                              height: 190,
                            ),
                          ),
                        ),
                        ..._bursts,
                      ],
                    ),
                  ),
                  const Spacer(),
                  Opacity(
                    opacity: textOpacity,
                    child: Column(
                      children: [
                        Text(
                          '${from.name} a evoluat în ${to.name}!',
                          style: GoogleFonts.nunito(
                              fontSize: 17, fontWeight: FontWeight.w700),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          alignment: WrapAlignment.center,
                          children: [for (final tp in to.types) TypeChip(tp)],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: t > 0.8 ? () => Navigator.of(context).pop() : null,
                        child: const Text('Minunat!'),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
