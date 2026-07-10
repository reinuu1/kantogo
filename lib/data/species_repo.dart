import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'models.dart';

/// Sursa unică de adevăr pentru specii — complet data-driven:
/// alt univers de creaturi = alt species.json, zero cod schimbat.
class SpeciesRepo {
  SpeciesRepo._(this.all) : _byId = {for (final s in all) s.id: s};

  final List<Species> all;
  final Map<int, Species> _byId;

  static SpeciesRepo? _instance;

  static Future<SpeciesRepo> load() async {
    if (_instance != null) return _instance!;
    final raw = await rootBundle.loadString('assets/species.json');
    final list = (jsonDecode(raw)['species'] as List)
        .map((e) => Species.fromJson(e as Map<String, dynamic>))
        .toList();
    _instance = SpeciesRepo._(list);
    return _instance!;
  }

  static SpeciesRepo get instance => _instance!;

  Species byId(int id) => _byId[id]!;

  List<Species> get starters => [1, 4, 7, 25].map(byId).toList();
}
