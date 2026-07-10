import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../data/player_store.dart';
import '../data/species_repo.dart';
import '../game/arena.dart';
import '../game/battle_engine.dart';
import '../game/campaign.dart';
import '../game/moves.dart';
import '../game/spawn_engine.dart';
import 'battle_fx.dart';
import 'widgets.dart';

enum BattlePhase { battle, caught, ended }

/// Un efect activ pe scenă (particule sau număr de damage).
class _Fx {
  final int id;
  final Offset position;
  final Widget widget;

  _Fx(this.id, this.position, this.widget);
}

class EncounterScreen extends StatefulWidget {
  /// Luptă sălbatică: id-ul apariției de pe hartă.
  final int? spawnId;

  /// Luptă de arenă: adversarul AI (fără capturare, cu rating).
  final ArenaChallenge? arena;

  /// Luptă de campanie: nivelul cu stele și recompense.
  final CampaignLevel? campaignLevel;

  const EncounterScreen({super.key, this.spawnId, this.arena, this.campaignLevel})
      : assert(spawnId != null || arena != null || campaignLevel != null);

  @override
  State<EncounterScreen> createState() => _EncounterScreenState();
}

class _EncounterScreenState extends State<EncounterScreen>
    with TickerProviderStateMixin {
  late final AnimationController _timing;
  late final AnimationController _entry;
  late final AnimationController _playerLunge;
  late final AnimationController _wildLunge;
  late final AnimationController _playerHit;
  late final AnimationController _wildHit;
  late final AnimationController _playerFall;
  late final AnimationController _wildFall;
  late final AnimationController _ball;

  Combatant? _wild;
  Combatant? _player;
  int _playerCreatureId = -1;
  List<Move> _playerMoves = [];
  List<Move> _wildMoves = [];
  String _message = '';
  BattlePhase _phase = BattlePhase.battle;
  bool _busy = false;

  bool _wildVisible = true;
  bool _ballVisible = false;

  final List<_Fx> _fx = [];
  int _fxSeq = 0;
  final _random = Random();

  Size _sceneSize = const Size(360, 400);

  Offset get _wildAnchor => Offset(_sceneSize.width * 0.70, _sceneSize.height * 0.36);
  Offset get _playerAnchor => Offset(_sceneSize.width * 0.28, _sceneSize.height * 0.74);

  @override
  void initState() {
    super.initState();
    _timing = AnimationController(vsync: this, duration: const Duration(milliseconds: 850))
      ..repeat(reverse: true);
    _entry = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _playerLunge =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 340));
    _wildLunge =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 340));
    _playerHit =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
    _wildHit =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
    _playerFall =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _wildFall =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _ball = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

    final battleCreature = context.read<PlayerStore>().battleCreature;
    final arena = widget.arena;
    final campaign = widget.campaignLevel;

    Species? wildSpecies;
    int wildLevel = 0;
    if (arena != null) {
      wildSpecies = arena.species;
      wildLevel = arena.level;
    } else if (campaign != null) {
      wildSpecies = campaign.species;
      wildLevel = campaign.level;
    } else {
      final spawn = context.read<SpawnEngine>().byId(widget.spawnId!);
      if (spawn != null) {
        wildSpecies = spawn.species;
        wildLevel = spawn.level;
      }
    }

    if (wildSpecies == null || battleCreature == null) {
      _phase = BattlePhase.ended;
      _message = 'Creatura a dispărut...';
      return;
    }

    final playerSpecies = SpeciesRepo.instance.byId(battleCreature.speciesId);
    _wild = BattleEngine.makeCombatant(wildSpecies, wildLevel);
    _player = BattleEngine.makeCombatant(
      playerSpecies,
      battleCreature.level,
      ivHp: battleCreature.ivHp,
      ivAtk: battleCreature.ivAtk,
      ivDef: battleCreature.ivDef,
      ivSpeed: battleCreature.ivSpeed,
    );
    _playerCreatureId = battleCreature.id;
    _playerMoves = movesFor(playerSpecies, battleCreature.level);
    _wildMoves = movesFor(wildSpecies, wildLevel);
    _message = arena != null
        ? '${arena.trainerName} trimite ${wildSpecies.name} (Nv. $wildLevel)!'
        : campaign != null
            ? '${campaign.isBoss ? '👑 BOSS! ' : ''}${campaign.title}: '
                '${wildSpecies.name} (Nv. $wildLevel) îți stă în cale!'
            : 'Un ${wildSpecies.name} sălbatic (Nv. $wildLevel) a apărut!';
    _entry.forward();
  }

  @override
  void dispose() {
    _timing.dispose();
    _entry.dispose();
    _playerLunge.dispose();
    _wildLunge.dispose();
    _playerHit.dispose();
    _wildHit.dispose();
    _playerFall.dispose();
    _wildFall.dispose();
    _ball.dispose();
    super.dispose();
  }

  // ---------- FX ----------

  void _spawnFx(Offset position, Widget Function(VoidCallback onDone) builder) {
    final id = _fxSeq++;
    late final _Fx entry;
    entry = _Fx(id, position, builder(() {
      if (mounted) setState(() => _fx.removeWhere((f) => f.id == id));
    }));
    setState(() => _fx.add(entry));
  }

  void _burstAt(Offset position, CreatureType type) {
    _spawnFx(position, (onDone) => ParticleBurst(style: fxStyleFor(type), onDone: onDone));
  }

  void _damageAt(Offset position, int damage, double effectiveness) {
    final color = effectiveness >= 2.0
        ? const Color(0xFFFF5252)
        : effectiveness == 0.0 || effectiveness < 1.0
            ? const Color(0xFFB0BEC5)
            : Colors.white;
    _spawnFx(position,
        (onDone) => FloatingDamage(text: '-$damage', color: color, onDone: onDone));
  }

  String _effText(double eff) => eff >= 2.0
      ? ' Super eficient!'
      : eff == 0.0
          ? ' Nu are niciun efect...'
          : eff < 1.0
              ? ' Nu prea eficient...'
              : '';

  // ---------- Acțiuni ----------

  Future<void> _useMove(Move move) async {
    final w = _wild;
    final p = _player;
    if (w == null || p == null || _busy || _phase != BattlePhase.battle) return;
    setState(() => _busy = true);

    final timingValue = _timing.value;
    final multiplier = 0.75 + (1.0 - (timingValue - 0.5).abs() * 2.0) * 0.75;

    await _playerLunge.forward(from: 0);
    _playerLunge.reverse();

    final result = BattleEngine.attack(p, w, move, multiplier);
    _burstAt(_wildAnchor, move.type);
    _damageAt(_wildAnchor.translate(0, -30), result.damage, result.effectiveness);
    _wildHit.forward(from: 0);
    setState(() => _message =
        '${p.species.name} folosește ${move.name}: ${result.damage} damage.${_effText(result.effectiveness)}');

    if (w.isFainted) {
      final store = context.read<PlayerStore>();
      await store.grantBattleXp(_playerCreatureId, w.level);
      if (!mounted) return;
      String endMessage;
      if (widget.arena != null) {
        await store.applyArenaResult(true);
        endMessage =
            'VICTORIE! Ai învins pe ${widget.arena!.trainerName}! (+25 rating, +25 🪙, +60 XP)';
      } else if (widget.campaignLevel != null) {
        // Stele după cât HP ți-a rămas — recompensa pentru skill
        final stars = p.hpFraction >= 0.65
            ? 3
            : p.hpFraction >= 0.3
                ? 2
                : 1;
        final level = widget.campaignLevel!;
        final firstClear = await store.completeCampaignLevel(level, stars);
        final starsText = '★' * stars + '☆' * (3 - stars);
        endMessage = firstClear
            ? 'VICTORIE! $starsText  +${level.rewardCoins} 🪙, '
                '+${level.firstClearBalls} ⚪, +${level.firstClearBerries} 🍓, +${level.rewardXp} XP!'
            : 'VICTORIE! $starsText  +${level.rewardCoins ~/ 2} 🪙, +${level.rewardXp} XP';
      } else {
        context.read<SpawnEngine>().remove(widget.spawnId!);
        endMessage =
            '${w.species.name} a leșinat și a fugit! Ai primit XP. Data viitoare, prinde-l cu HP scăzut!';
      }
      if (!mounted) return;
      await _wildFall.forward(from: 0);
      if (!mounted) return;
      setState(() {
        _phase = BattlePhase.ended;
        _busy = false;
        _message = endMessage;
      });
      return;
    }

    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    await _wildTurn();
  }

  Future<void> _wildTurn() async {
    final w = _wild;
    final p = _player;
    if (w == null || p == null || _phase != BattlePhase.battle) return;

    final move = _wildMoves[_random.nextInt(_wildMoves.length)];
    await _wildLunge.forward(from: 0);
    _wildLunge.reverse();

    final result = BattleEngine.attack(w, p, move, 0.8 + _random.nextDouble() * 0.4);
    _burstAt(_playerAnchor, move.type);
    _damageAt(_playerAnchor.translate(0, -30), result.damage, result.effectiveness);
    _playerHit.forward(from: 0);
    setState(() => _message =
        '${w.species.name} folosește ${move.name}: ${result.damage} damage.${_effText(result.effectiveness)}');

    if (p.isFainted) {
      if (widget.arena != null) {
        await context.read<PlayerStore>().applyArenaResult(false);
      }
      await _playerFall.forward(from: 0);
      if (!mounted) return;
      setState(() {
        _phase = BattlePhase.ended;
        _busy = false;
        _message = widget.arena != null
            ? '${widget.arena!.trainerName} a câștigat... (−10 rating). Antrenează-te și revino!'
            : widget.campaignLevel != null
                ? 'Ai pierdut... Antrenează-ți echipa și încearcă din nou!'
                : '${p.species.name} a leșinat! Antrenează-l și revino.';
      });
    } else {
      setState(() => _busy = false);
    }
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

    setState(() {
      _ballVisible = true;
      _message = 'Ai aruncat o Poké Bilă...';
    });
    _ball.value = 0;
    await _ball.animateTo(0.33, curve: Curves.easeIn);
    if (!mounted) return;

    // Creatura e "absorbită" în bilă
    _burstAt(_wildAnchor, CreatureType.normal);
    setState(() => _wildVisible = false);

    await _ball.animateTo(1.0);
    if (!mounted) return;

    if (BattleEngine.rollCatch(w)) {
      await store.addCaught(w.species, w.level);
      await store.grantCatchRewards();
      await store.grantBattleXp(_playerCreatureId, w.level, friendshipBonus: 2);
      if (!mounted) return;
      context.read<SpawnEngine>().remove(widget.spawnId!);
      _burstAt(_wildAnchor.translate(0, 26), CreatureType.electric);
      setState(() {
        _phase = BattlePhase.caught;
        _busy = false;
        _message = 'Felicitări! ${w.species.name} e al tău! (+2 bile, +3 boabe)';
      });
    } else {
      _burstAt(_wildAnchor.translate(0, 26), CreatureType.normal);
      setState(() {
        _ballVisible = false;
        _wildVisible = true;
        _message = '${w.species.name} a scăpat din bilă!';
      });
      _ball.value = 0;
      await Future.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
      await _wildTurn();
    }
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final w = _wild;
    final p = _player;
    final store = context.watch<PlayerStore>();

    if (w == null || p == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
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
          ),
        ),
      );
    }

    final arenaColor = typeColor(w.species.primaryType);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  _sceneSize = Size(constraints.maxWidth, constraints.maxHeight);
                  return AnimatedBuilder(
                    animation: Listenable.merge([
                      _timing,
                      _entry,
                      _playerLunge,
                      _wildLunge,
                      _playerHit,
                      _wildHit,
                      _playerFall,
                      _wildFall,
                      _ball,
                    ]),
                    builder: (context, _) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Fundalul arenei, colorat după tipul adversarului
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color.lerp(deepNavy, arenaColor, 0.25)!,
                                  deepNavy,
                                ],
                              ),
                            ),
                          ),
                        ),
                        _platform(_wildAnchor, 150, typeColor(w.species.primaryType)),
                        _platform(_playerAnchor, 180, typeColor(p.species.primaryType)),
                        if (_wildVisible) _creature(w, wild: true),
                        _creature(p, wild: false),
                        if (_ballVisible) _ballWidget(),
                        for (final fx in _fx)
                          Positioned(
                            left: fx.position.dx - 80,
                            top: fx.position.dy - 80,
                            child: SizedBox(width: 160, height: 160, child: fx.widget),
                          ),
                        _infoCard(
                          top: true,
                          name: w.species.name,
                          level: w.level,
                          hpFraction: w.hpFraction,
                          extra: widget.arena != null
                              ? '⚔ ${widget.arena!.trainerName}'
                              : widget.campaignLevel != null
                                  ? '🗺 ${widget.campaignLevel!.title}'
                                  : 'Capturare: ${(BattleEngine.catchChance(w) * 100).toInt()}%',
                        ),
                        _infoCard(
                          top: false,
                          name: p.species.name,
                          level: p.level,
                          hpFraction: p.hpFraction,
                          extra: 'HP ${p.hp}/${p.maxHp}',
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            _panel(store),
          ],
        ),
      ),
    );
  }

  Widget _platform(Offset anchor, double width, Color color) {
    return Positioned(
      left: anchor.dx - width / 2,
      top: anchor.dy + 28,
      child: Container(
        width: width,
        height: width * 0.28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.all(Radius.elliptical(width, width * 0.28)),
          gradient: RadialGradient(
            colors: [
              Color.lerp(panelNavy, color, 0.35)!.withOpacity(0.9),
              color.withOpacity(0.08),
            ],
          ),
        ),
      ),
    );
  }

  Widget _creature(Combatant c, {required bool wild}) {
    final lunge = wild ? _wildLunge : _playerLunge;
    final hit = wild ? _wildHit : _playerHit;
    final fall = wild ? _wildFall : _playerFall;
    final anchor = wild ? _wildAnchor : _playerAnchor;
    final size = wild ? 130.0 : 150.0;

    final lungeDir = wild ? const Offset(-52, 38) : const Offset(52, -38);
    final lungeOffset = lungeDir * sin(pi * lunge.value);
    final shakeDx = sin(hit.value * 30) * 9 * (1 - hit.value);
    // Respirație subtilă în repaus — creaturile se simt vii
    final bobDy = sin(_timing.value * 2 * pi + (wild ? 0 : pi)) * 3.0;
    final flash = hit.isAnimating ? sin(pi * min(1.0, hit.value * 1.6)) * 0.65 : 0.0;
    final entryScale = Curves.elasticOut.transform(_entry.value.clamp(0.0, 1.0));
    final fallT = fall.value;

    Widget image = Image.network(
      c.species.artworkUrl,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) =>
          Icon(Icons.catching_pokemon, size: size * 0.7, color: typeColor(c.species.primaryType)),
    );
    if (!wild) {
      image = Transform.flip(flipX: true, child: image);
    }

    return Positioned(
      left: anchor.dx - size / 2,
      top: anchor.dy - size / 2,
      child: Transform.translate(
        offset: lungeOffset + Offset(shakeDx, 70 * fallT + bobDy),
        child: Transform.scale(
          scale: entryScale,
          child: Opacity(
            opacity: (1 - fallT).clamp(0.0, 1.0),
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                Colors.white.withOpacity(flash),
                BlendMode.srcATop,
              ),
              child: image,
            ),
          ),
        ),
      ),
    );
  }

  Widget _ballWidget() {
    final v = _ball.value;
    Offset pos;
    double rotation;
    if (v <= 0.33) {
      final t = (v / 0.33).clamp(0.0, 1.0);
      pos = Offset.lerp(_playerAnchor, _wildAnchor, t)! + Offset(0, -110 * sin(pi * t));
      rotation = t * 4 * pi;
    } else {
      final t = ((v - 0.33) / 0.67).clamp(0.0, 1.0);
      pos = _wildAnchor + const Offset(0, 26);
      rotation = sin(t * pi * 5) * 0.45 * (1 - 0.4 * t);
    }
    return Positioned(
      left: pos.dx - 17,
      top: pos.dy - 17,
      child: Transform.rotate(angle: rotation, child: const PokeballWidget(size: 34)),
    );
  }

  Widget _infoCard({
    required bool top,
    required String name,
    required int level,
    required double hpFraction,
    required String extra,
  }) {
    final card = Container(
      width: 185,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: panelNavy.withOpacity(0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$name  •  Nv. $level',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 5),
          HpBar(fraction: hpFraction),
          const SizedBox(height: 3),
          Text(extra, style: const TextStyle(fontSize: 11, color: gold)),
        ],
      ),
    );
    return top
        ? Positioned(top: 10, left: 10, child: card)
        : Positioned(bottom: 10, right: 10, child: card);
  }

  Widget _panel(PlayerStore store) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: const BoxDecoration(
        color: panelNavy,
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: deepNavy,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.centerLeft,
            child: Text(_message, style: const TextStyle(fontSize: 13)),
          ),
          const SizedBox(height: 10),
          if (_phase == BattlePhase.battle) ...[
            AnimatedBuilder(
              animation: _timing,
              builder: (_, __) => _TimingBar(value: _timing.value),
            ),
            const SizedBox(height: 10),
            _movesGrid(),
            const SizedBox(height: 8),
            Row(
              children: [
                if (widget.arena == null && widget.campaignLevel == null) ...[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed:
                          _busy || store.profile.pokeballs <= 0 ? null : _throwBall,
                      icon: const Icon(Icons.catching_pokemon, size: 18),
                      label: Text('Bilă (${store.profile.pokeballs})'),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () async {
                            if (widget.arena != null &&
                                _phase == BattlePhase.battle) {
                              // Fuga din arenă = forfeit
                              await context
                                  .read<PlayerStore>()
                                  .applyArenaResult(false);
                            }
                            if (context.mounted) Navigator.of(context).pop();
                          },
                    child: Text(widget.arena != null ? 'Abandonează' : 'Fugi'),
                  ),
                ),
              ],
            ),
          ] else
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(_phase == BattlePhase.caught ? 'Super!' : 'Înapoi la hartă'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _movesGrid() {
    final rows = <Widget>[];
    for (var i = 0; i < _playerMoves.length; i += 2) {
      final pair = _playerMoves.skip(i).take(2).toList();
      rows.add(Row(
        children: [
          for (final move in pair) ...[
            Expanded(child: _moveButton(move)),
            if (move != pair.last) const SizedBox(width: 8),
          ],
          if (pair.length == 1) const Expanded(child: SizedBox()),
        ],
      ));
      if (i + 2 < _playerMoves.length) rows.add(const SizedBox(height: 8));
    }
    return Column(children: rows);
  }

  Widget _moveButton(Move move) {
    final color = typeColor(move.type);
    return ElevatedButton(
      onPressed: _busy ? null : () => _useMove(move),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        disabledBackgroundColor: color.withOpacity(0.35),
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              move.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
          const SizedBox(width: 6),
          Text('${move.power}',
              style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.85))),
        ],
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
      height: 16,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: deepNavy,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              Positioned(
                left: width * 0.4,
                width: width * 0.2,
                top: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: gold.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              Positioned(
                left: (width - 5) * value,
                width: 5,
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
