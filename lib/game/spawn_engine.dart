import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/models.dart';
import '../data/species_repo.dart';

/// Generează apariții sălbatice în jurul jucătorului.
/// Ponderare pe raritate + filtru zi/noapte (Zubat, Gastly, Oddish doar noaptea).
class SpawnEngine extends ChangeNotifier {
  static const int targetSpawnCount = 7;
  static const double spawnRadiusMeters = 180;
  static const Duration spawnTtl = Duration(minutes: 5);

  final _random = Random();
  var _spawns = <Spawn>[];
  var _nextId = 1;

  List<Spawn> get spawns => List.unmodifiable(_spawns);

  bool get _isNight {
    final hour = DateTime.now().hour;
    return hour >= 21 || hour < 6;
  }

  void refresh(double playerLat, double playerLon) {
    final now = DateTime.now();
    final alive = _spawns.where((s) => s.expiresAt.isAfter(now)).toList();

    final night = _isNight;
    final pool = SpeciesRepo.instance.all.where((s) {
      switch (s.timeOfDay) {
        case TimeOfDayPref.any:
          return true;
        case TimeOfDayPref.day:
          return !night;
        case TimeOfDayPref.night:
          return night;
      }
    }).toList();
    final totalWeight = pool.fold(0, (sum, s) => sum + s.rarity.spawnWeight);

    while (alive.length < targetSpawnCount) {
      var roll = _random.nextInt(totalWeight);
      final species = pool.firstWhere((s) {
        roll -= s.rarity.spawnWeight;
        return roll < 0;
      });

      final dMeters = 30 + _random.nextDouble() * (spawnRadiusMeters - 30);
      final angle = _random.nextDouble() * 2 * pi;
      final dLat = dMeters * sin(angle) / 111320.0;
      final dLon = dMeters * cos(angle) / (111320.0 * cos(playerLat * pi / 180));

      alive.add(Spawn(
        id: _nextId++,
        species: species,
        level: 3 + _random.nextInt(13),
        lat: playerLat + dLat,
        lon: playerLon + dLon,
        expiresAt: now.add(spawnTtl),
      ));
    }

    _spawns = alive;
    notifyListeners();
  }

  Spawn? byId(int id) {
    for (final s in _spawns) {
      if (s.id == id) return s;
    }
    return null;
  }

  void remove(int id) {
    _spawns = _spawns.where((s) => s.id != id).toList();
    notifyListeners();
  }
}
