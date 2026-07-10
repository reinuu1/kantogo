import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/evolution_engine.dart';
import '../game/leveling.dart';
import 'models.dart';

/// Starea jucătorului: profil + colecție. Persistată local
/// (SharedPreferences → localStorage pe web, XML pe Android, plist pe iOS).
class PlayerStore extends ChangeNotifier {
  PlayerProfile _profile = const PlayerProfile();
  List<OwnedCreature> _creatures = [];
  int _nextCreatureId = 1;
  bool _loaded = false;
  final _random = Random();

  PlayerProfile get profile => _profile;
  List<OwnedCreature> get creatures {
    final sorted = List<OwnedCreature>.from(_creatures)
      ..sort((a, b) => b.level.compareTo(a.level));
    return sorted;
  }

  bool get loaded => _loaded;
  bool get hasStarter => _profile.starterSpeciesId != null;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final profileRaw = prefs.getString('profile');
    if (profileRaw != null) {
      _profile = PlayerProfile.fromJson(jsonDecode(profileRaw) as Map<String, dynamic>);
    }
    final creaturesRaw = prefs.getString('creatures');
    if (creaturesRaw != null) {
      _creatures = (jsonDecode(creaturesRaw) as List)
          .map((e) => OwnedCreature.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    _nextCreatureId = prefs.getInt('nextCreatureId') ?? 1;
    _loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile', jsonEncode(_profile.toJson()));
    await prefs.setString('creatures', jsonEncode(_creatures.map((c) => c.toJson()).toList()));
    await prefs.setInt('nextCreatureId', _nextCreatureId);
  }

  OwnedCreature? byId(int id) {
    for (final c in _creatures) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Creatura care intră în luptă: cea activă, altfel cea mai puternică.
  OwnedCreature? get battleCreature {
    if (_profile.activeCreatureId != null) {
      final active = byId(_profile.activeCreatureId!);
      if (active != null) return active;
    }
    if (_creatures.isEmpty) return null;
    return creatures.first;
  }

  Future<void> chooseStarter(Species species) async {
    final starter = OwnedCreature(
      id: _nextCreatureId++,
      speciesId: species.id,
      level: 5,
      xp: 0,
      friendship: 70,
      ivHp: 8 + _random.nextInt(8),
      ivAtk: 8 + _random.nextInt(8),
      ivDef: 8 + _random.nextInt(8),
      ivSpeed: 8 + _random.nextInt(8),
      isStarter: true,
      caughtAtMillis: DateTime.now().millisecondsSinceEpoch,
    );
    _creatures.add(starter);
    _profile = _profile.copyWith(starterSpeciesId: species.id, activeCreatureId: starter.id);
    await _save();
    notifyListeners();
  }

  Future<OwnedCreature> addCaught(Species species, int level) async {
    final caught = OwnedCreature(
      id: _nextCreatureId++,
      speciesId: species.id,
      level: level,
      xp: 0,
      friendship: 50,
      ivHp: _random.nextInt(16),
      ivAtk: _random.nextInt(16),
      ivDef: _random.nextInt(16),
      ivSpeed: _random.nextInt(16),
      caughtAtMillis: DateTime.now().millisecondsSinceEpoch,
    );
    _creatures.add(caught);
    await _save();
    notifyListeners();
    return caught;
  }

  Future<void> setActive(int creatureId) async {
    _profile = _profile.copyWith(activeCreatureId: creatureId);
    await _save();
    notifyListeners();
  }

  Future<bool> spendBall() async {
    if (_profile.pokeballs <= 0) return false;
    _profile = _profile.copyWith(pokeballs: _profile.pokeballs - 1);
    await _save();
    notifyListeners();
    return true;
  }

  Future<void> grantCatchRewards() async {
    _profile = _profile.copyWith(
      pokeballs: _profile.pokeballs + 2,
      berries: _profile.berries + 3,
    );
    await _save();
    notifyListeners();
  }

  /// Hrănire: consumă o boabă → XP + prietenie.
  Future<bool> feed(int creatureId) async {
    if (_profile.berries <= 0) return false;
    final creature = byId(creatureId);
    if (creature == null) return false;
    _profile = _profile.copyWith(berries: _profile.berries - 1);
    var fed = Leveling.applyXp(creature, Leveling.berryXp(creature.level));
    fed = fed.copyWith(friendship: (fed.friendship + 5).clamp(0, 255));
    _replace(fed);
    await _save();
    notifyListeners();
    return true;
  }

  Future<Species?> evolve(int creatureId) async {
    final creature = byId(creatureId);
    if (creature == null) return null;
    final target = EvolutionEngine.availableEvolution(creature);
    if (target == null) return null;
    _replace(creature.copyWith(speciesId: target.id));
    await _save();
    notifyListeners();
    return target;
  }

  Future<void> grantBattleXp(int creatureId, int wildLevel, {int friendshipBonus = 1}) async {
    final creature = byId(creatureId);
    if (creature == null) return;
    var updated = Leveling.applyXp(creature, Leveling.battleXp(wildLevel));
    updated = updated.copyWith(friendship: (updated.friendship + friendshipBonus).clamp(0, 255));
    _replace(updated);
    await _save();
    notifyListeners();
  }

  void _replace(OwnedCreature updated) {
    _creatures = [
      for (final c in _creatures)
        if (c.id == updated.id) updated else c,
    ];
  }
}
