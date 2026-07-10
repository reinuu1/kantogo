import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/player_store.dart';
import '../data/species_repo.dart';
import '../game/battle_engine.dart';
import '../game/spawn_engine.dart';
import 'widgets.dart';

enum BattlePhase { battle, caught, ended }

class EncounterScreen extends StatefulWidget {
  final int spawnId;

  const EncounterScreen({super.key, required this.spawnId});

  @override
  State<EncounterScreen> createState() => _EncounterScreenState();
}

class _EncounterScreenState extends State<EncounterScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _timing;

  Combatant? _wild;
  Combatant? _player;
  int _playerCreatureId = -1;
  String _message = '';
  BattlePhase _phase = BattlePhase.battle;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _timing = AnimationController(vsync: this, duration: const Duration(milliseconds: 850))
      ..repeat(reverse: true);

    final spawn = context.read<SpawnEngine>().byId(widget.spawnId);
    final store = context.read<PlayerStore>();
    final battleCreature = store.battleCreature;

    if (spawn == null || battleCreature == null) {
      _phase = BattlePhase.ended;
      _message = 'Creatura a dispărut...';
      return;
    }

    _wild = BattleEngine.makeCombatant(spawn.species, spawn.level);
    _player = BattleEngine.makeCombatant(
      SpeciesRepo.instance.byId(battleCreature.speciesId),
      battleCreature.level,
      ivHp: battleCreature.ivHp,
      ivAtk: battleCreature.ivAtk,
      ivDef: battleCreature.ivDef,
      ivSpeed: battleCreature.ivSpeed,
    );
    _playerCreatureId = battleCreature.id;
    _message = 'Un ${spawn.species.name} sălbatic (Nv. ${spawn.level}) a apărut!';
  }

  @override
  void dispose() {
    _timing.dispose();
    super.dispose();
  }

  Future<void> _attack() async {
    final w = _wild;
    final p = _player;
    if (w == null || p == null || _busy || _phase != BattlePhase.battle) return;
    setState(() => _busy = true);

    // 0.75..1.5 în funcție de cât de aproape de centru ai oprit bara
    final timingValue = _timing.value;
    final multiplier = 0.75 + (1.0 - (timingValue - 0.5).abs() * 2.0) * 0.75;
    final result = BattleEngine.attack(p, w, multiplier);
    final effText = result.effectiveness >= 2.0
        ? ' Super eficient!'
        : result.effectiveness == 0.0
            ? ' Nu are niciun efect...'
            : result.effectiveness < 1.0
                ? ' Nu prea eficient...'
                : '';
    setState(() => _message = '${p.species.name} atacă: ${result.damage} damage.$effText');

    if (w.isFainted) {
      final store = context.read<PlayerStore>();
      await store.grantBattleXp(_playerCreatureId, w.level);
      if (!mounted) return;
      context.read<SpawnEngine>().remove(widget.spawnId);
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      setState(() {
        _phase = BattlePhase.ended;
        _busy = false;
        _message =
            '${w.species.name} a leșinat și a fugit! Ai primit XP. Data viitoare, prinde-l cu HP scăzut!';
      });
      return;
    }

    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    await _wildTurn();
  }

  Future<void> _throwBall() async {
    final w = _wild;
    if (w == null || _busy || _phase != BattlePhase.battle) return;
    setState(() => _busy = true);

    final store = context.read<PlayerStore>();
    if (!await store.spendBall()) {
      setState(() {
        _busy = false;
        _message = 'Nu mai ai Poké Bile!';
      });
      return;
    }
    setState(() => _message = 'Ai aruncat o Poké Bilă...');
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    if (BattleEngine.rollCatch(w)) {
      await store.addCaught(w.species, w.level);
      await store.grantCatchRewards();
      await store.grantBattleXp(_playerCreatureId, w.level, friendshipBonus: 2);
      if (!mounted) return;
      context.read<SpawnEngine>().remove(widget.spawnId);
      setState(() {
        _phase = BattlePhase.caught;
        _busy = false;
        _message = 'Felicitări! ${w.species.name} e al tău! (+2 bile, +3 boabe)';
      });
    } else {
      setState(() => _message = '${w.species.name} a scăpat din bilă!');
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      await _wildTurn();
    }
  }

  Future<void> _wildTurn() async {
    final w = _wild;
    final p = _player;
    if (w == null || p == null) return;
    final result = BattleEngine.attack(w, p, 0.8 + Random().nextDouble() * 0.4);
    setState(() => _message = '${w.species.name} ripostează: ${result.damage} damage.');

    if (p.isFainted) {
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      setState(() {
        _phase = BattlePhase.ended;
        _busy = false;
        _message = '${p.species.name} a leșinat! Antrenează-l și revino.';
      });
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = _wild;
    final p = _player;
    final store = context.watch<PlayerStore>();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: w == null || p == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_message),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Înapoi la hartă'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    _CombatantCard(
                      combatant: w,
                      big: true,
                      subtitle:
                          'Șansă de capturare: ${(BattleEngine.catchChance(w) * 100).toInt()}%',
                    ),
                    const SizedBox(height: 10),
                    _CombatantCard(combatant: p, big: false),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(_message, textAlign: TextAlign.center),
                    ),
                    if (_phase == BattlePhase.battle) ...[
                      AnimatedBuilder(
                        animation: _timing,
                        builder: (_, __) => _TimingBar(value: _timing.value),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: _busy ? null : _attack,
                              child: const Text('Atacă!'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              onPressed: _busy || store.profile.pokeballs <= 0
                                  ? null
                                  : _throwBall,
                              child: Text('Bilă (${store.profile.pokeballs})'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _busy ? null : () => Navigator.of(context).pop(),
                              child: const Text('Fugi'),
                            ),
                          ),
                        ],
                      ),
                    ] else
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(
                            _phase == BattlePhase.caught ? 'Super!' : 'Înapoi la hartă',
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _CombatantCard extends StatelessWidget {
  final Combatant combatant;
  final bool big;
  final String? subtitle;

  const _CombatantCard({required this.combatant, required this.big, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Image.network(
              combatant.species.artworkUrl,
              width: big ? 90 : 72,
              height: big ? 90 : 72,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${combatant.species.name}  •  Nv. ${combatant.level}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  HpBar(fraction: combatant.hpFraction),
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitle!,
                      style: const TextStyle(fontSize: 12, color: gold),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimingBar extends StatelessWidget {
  final double value;

  const _TimingBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 18,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF37415A),
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              // Zona centrală "perfectă"
              Positioned(
                left: width * 0.4,
                width: width * 0.2,
                top: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: gold.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
              // Cursorul
              Positioned(
                left: (width - 6) * value,
                width: 6,
                top: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
