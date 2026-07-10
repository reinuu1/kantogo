import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/campaign.dart';
import '../game/evolution_engine.dart';
import '../game/leveling.dart';
import '../game/missions.dart';
import 'cloud.dart';
import 'models.dart';
import 'species_repo.dart';

/// Starea jucătorului: profil + colecție. Persistată local
/// (SharedPreferences → localStorage pe web, XML pe Android, plist pe iOS).
class PlayerStore extends ChangeNotifier {
  PlayerProfile _profile = const PlayerProfile();
  List<OwnedCreature> _creatures = [];
  Map<String, int> _waypointVisits = {};
  Map<String, int> _counters = {}; // statistici pe viață (misiuni/realizări)
  Map<String, int> _dailyCounters = {};
  String _dailyDate = '';
  Set<String> _claimedAchievements = {};
  Set<String> _claimedDaily = {};
  Map<String, int> _campaignStars = {}; // '1' -> stele (1..3)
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
    Map<String, int> readIntMap(String key) {
      final raw = prefs.getString(key);
      if (raw == null) return {};
      return (jsonDecode(raw) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, v as int));
    }

    _waypointVisits = readIntMap('waypointVisits');
    _counters = readIntMap('counters');
    _dailyCounters = readIntMap('dailyCounters');
    _campaignStars = readIntMap('campaignStars');
    _dailyDate = prefs.getString('dailyDate') ?? '';
    _claimedAchievements =
        (prefs.getStringList('claimedAchievements') ?? []).toSet();
    _claimedDaily = (prefs.getStringList('claimedDaily') ?? []).toSet();
    _ensureDailyFresh();
    _loaded = true;
    Cloud.instance.bindSnapshotProvider(toCloudJson);
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile', jsonEncode(_profile.toJson()));
    await prefs.setString('creatures', jsonEncode(_creatures.map((c) => c.toJson()).toList()));
    await prefs.setInt('nextCreatureId', _nextCreatureId);
    await prefs.setString('waypointVisits', jsonEncode(_waypointVisits));
    await prefs.setString('counters', jsonEncode(_counters));
    await prefs.setString('dailyCounters', jsonEncode(_dailyCounters));
    await prefs.setString('campaignStars', jsonEncode(_campaignStars));
    await prefs.setString('dailyDate', _dailyDate);
    await prefs.setStringList('claimedAchievements', _claimedAchievements.toList());
    await prefs.setStringList('claimedDaily', _claimedDaily.toList());
    Cloud.instance.schedulePush();
  }

  // ---------- Sincronizare cloud ----------

  /// Snapshot-ul complet al progresului, pentru Firestore.
  Map<String, dynamic> toCloudJson() {
    final battle = battleCreature;
    return {
      'profile': _profile.toJson(),
      'creatures': _creatures.map((c) => c.toJson()).toList(),
      'nextCreatureId': _nextCreatureId,
      'counters': _counters,
      'campaignStars': _campaignStars,
      'claimedAchievements': _claimedAchievements.toList(),
      // Cartea de vizită publică (leaderboard + echipa de PVP)
      'leaderboard': {
        'name': _profile.trainerName,
        'rating': _profile.arenaRating,
        'wins': _profile.arenaWins,
        'trainerLevel': trainerLevel,
        'creatureSpeciesId': battle?.speciesId,
        'creatureLevel': battle?.level ?? 5,
      },
    };
  }

  /// Aplică progresul din cloud peste cel local.
  Future<void> applyCloudJson(Map<String, dynamic> data) async {
    final profileRaw = data['profile'];
    if (profileRaw is Map<String, dynamic>) {
      _profile = PlayerProfile.fromJson(profileRaw);
    } else if (profileRaw is Map) {
      _profile = PlayerProfile.fromJson(Map<String, dynamic>.from(profileRaw));
    }
    final creaturesRaw = data['creatures'];
    if (creaturesRaw is List) {
      _creatures = [
        for (final c in creaturesRaw)
          OwnedCreature.fromJson(Map<String, dynamic>.from(c as Map))
      ];
    }
    _nextCreatureId = data['nextCreatureId'] as int? ?? _nextCreatureId;
    if (data['counters'] is Map) {
      _counters = Map<String, dynamic>.from(data['counters'] as Map)
          .map((k, v) => MapEntry(k, (v as num).toInt()));
    }
    if (data['campaignStars'] is Map) {
      _campaignStars = Map<String, dynamic>.from(data['campaignStars'] as Map)
          .map((k, v) => MapEntry(k, (v as num).toInt()));
    }
    if (data['claimedAchievements'] is List) {
      _claimedAchievements =
          (data['claimedAchievements'] as List).cast<String>().toSet();
    }
    await _save();
    notifyListeners();
  }

  /// La login: câștigă progresul mai avansat (după XP de antrenor),
  /// apoi totul se sincronizează în ambele direcții.
  Future<String> reconcileWithCloud() async {
    final cloudData = await Cloud.instance.pull();
    final cloudXp = (cloudData?['profile'] as Map?)?['trainerXp'] as int? ?? -1;
    if (cloudData != null && cloudXp > _profile.trainerXp) {
      await applyCloudJson(cloudData);
      return 'Progres restaurat din cloud (XP $cloudXp).';
    }
    await Cloud.instance.pushNow();
    return 'Progresul local a fost salvat în cloud.';
  }

  Future<void> setTrainerName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 20) return;
    _profile = _profile.copyWith(trainerName: trimmed);
    await _save();
    notifyListeners();
  }

  // ---------- Statistici pentru misiuni ----------

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  void _ensureDailyFresh() {
    final today = _todayKey();
    if (_dailyDate != today) {
      _dailyDate = today;
      _dailyCounters = {};
      _claimedDaily = {};
    }
  }

  void _bump(String key) {
    _ensureDailyFresh();
    _counters[key] = (_counters[key] ?? 0) + 1;
    _dailyCounters[key] = (_dailyCounters[key] ?? 0) + 1;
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
    _profile = _profile.copyWith(
      starterSpeciesId: species.id,
      activeCreatureId: starter.id,
      lastCollectMillis: DateTime.now().millisecondsSinceEpoch,
    );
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
    _bump('catches');
    _profile = _profile.copyWith(
      pokeballs: _profile.pokeballs + 2,
      berries: _profile.berries + 3,
      coins: _profile.coins + 10,
      trainerXp: _profile.trainerXp + 40,
    );
    await _save();
    notifyListeners();
  }

  /// Hrănire: consumă o boabă → XP + prietenie.
  Future<bool> feed(int creatureId) async {
    if (_profile.berries <= 0) return false;
    final creature = byId(creatureId);
    if (creature == null) return false;
    _bump('feeds');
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
    _bump('evolutions');
    _profile = _profile.copyWith(trainerXp: _profile.trainerXp + 30);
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

  // ---------- Tabăra: producție pasivă de boabe ----------

  /// Producția se acumulează maximum 8 ore — motivul să revii zilnic.
  static const int maxAccrualHours = 8;

  /// Tipurile primare cu cel puțin 2 creaturi — habitat cu sinergie (+50%).
  Set<CreatureType> get synergyTypes {
    final counts = <CreatureType, int>{};
    for (final c in _creatures) {
      final type = SpeciesRepo.instance.byId(c.speciesId).primaryType;
      counts[type] = (counts[type] ?? 0) + 1;
    }
    return counts.entries.where((e) => e.value >= 2).map((e) => e.key).toSet();
  }

  /// Boabe/oră produse de o creatură: crește cu nivelul, +50% în habitat cu sinergie.
  int productionOf(OwnedCreature creature) {
    final base = 2 + creature.level ~/ 5;
    final type = SpeciesRepo.instance.byId(creature.speciesId).primaryType;
    return synergyTypes.contains(type) ? (base * 1.5).round() : base;
  }

  int get productionPerHour =>
      _creatures.fold(0, (sum, c) => sum + productionOf(c));

  /// Boabele acumulate de la ultima colectare (plafonate la 8 ore).
  int get accruedBerries {
    final rate = productionPerHour;
    if (rate == 0) return 0;
    final elapsedMs =
        DateTime.now().millisecondsSinceEpoch - _profile.lastCollectMillis;
    final hours =
        (elapsedMs / 3600000.0).clamp(0.0, maxAccrualHours.toDouble());
    return (rate * hours).floor();
  }

  Future<int> collectBerries() async {
    final amount = accruedBerries;
    if (amount <= 0) return 0;
    _profile = _profile.copyWith(
      berries: _profile.berries + amount,
      lastCollectMillis: DateTime.now().millisecondsSinceEpoch,
    );
    await _save();
    notifyListeners();
    return amount;
  }

  // ---------- Waypoints ----------

  static const Duration waypointCooldown = Duration(minutes: 5);

  bool waypointReady(String id) {
    final last = _waypointVisits[id];
    if (last == null) return true;
    return DateTime.now().millisecondsSinceEpoch - last >=
        waypointCooldown.inMilliseconds;
  }

  /// Vizitează un waypoint: +4 bile, +2 boabe, apoi cooldown de 5 minute.
  Future<bool> spinWaypoint(String id) async {
    if (!waypointReady(id)) return false;
    _waypointVisits[id] = DateTime.now().millisecondsSinceEpoch;
    _bump('waypoints');
    _profile = _profile.copyWith(
      pokeballs: _profile.pokeballs + 4,
      berries: _profile.berries + 2,
      coins: _profile.coins + 5,
      trainerXp: _profile.trainerXp + 15,
    );
    await _save();
    notifyListeners();
    return true;
  }

  // ---------- Progresie de antrenor ----------

  /// XP total necesar pentru nivelul de antrenor dat: 80·(n−1)².
  static int xpForTrainerLevel(int level) => 80 * (level - 1) * (level - 1);

  int get trainerLevel {
    var level = 1;
    while (xpForTrainerLevel(level + 1) <= _profile.trainerXp) {
      level++;
    }
    return level;
  }

  /// Progresul 0..1 către următorul nivel de antrenor.
  double get trainerProgress {
    final current = xpForTrainerLevel(trainerLevel);
    final next = xpForTrainerLevel(trainerLevel + 1);
    return ((_profile.trainerXp - current) / (next - current)).clamp(0.0, 1.0);
  }

  // ---------- Arena ----------

  static const List<(String, int)> rankTiers = [
    ('Bronz', 0),
    ('Argint', 100),
    ('Aur', 250),
    ('Platină', 500),
    ('Master', 900),
  ];

  String get rankName {
    var name = rankTiers.first.$1;
    for (final (tier, threshold) in rankTiers) {
      if (_profile.arenaRating >= threshold) name = tier;
    }
    return name;
  }

  /// Rating-ul până la următorul tier, sau null dacă ești Master.
  int? get nextRankAt {
    for (final (_, threshold) in rankTiers) {
      if (_profile.arenaRating < threshold) return threshold;
    }
    return null;
  }

  /// Victorie: +25 rating, +25 monede, +60 XP. Înfrângere: −10 rating, +10 XP.
  Future<void> applyArenaResult(bool won) async {
    if (won) {
      _bump('arenaWins');
      _profile = _profile.copyWith(
        arenaRating: _profile.arenaRating + 25,
        arenaWins: _profile.arenaWins + 1,
        coins: _profile.coins + 25,
        trainerXp: _profile.trainerXp + 60,
      );
    } else {
      _profile = _profile.copyWith(
        arenaRating: (_profile.arenaRating - 10).clamp(0, 1 << 30),
        arenaLosses: _profile.arenaLosses + 1,
        trainerXp: _profile.trainerXp + 10,
      );
    }
    await _save();
    notifyListeners();
  }

  // ---------- Shop ----------

  Future<bool> buy({required int price, int balls = 0, int berries = 0}) async {
    if (_profile.coins < price) return false;
    _profile = _profile.copyWith(
      coins: _profile.coins - price,
      pokeballs: _profile.pokeballs + balls,
      berries: _profile.berries + berries,
    );
    await _save();
    notifyListeners();
    return true;
  }

  // ---------- Campania single-player ----------

  int campaignStars(int levelId) => _campaignStars['$levelId'] ?? 0;

  int get campaignCleared => _campaignStars.length;

  int get campaignTotalStars =>
      _campaignStars.values.fold(0, (sum, s) => sum + s);

  /// Un nivel e deblocat dacă e primul sau dacă cel dinainte e trecut.
  bool campaignUnlocked(int levelId) =>
      levelId == 1 || campaignStars(levelId - 1) > 0;

  /// Aplică victoria: stele (doar în sus), monede (înjumătățite la replay),
  /// bonus de bile/boabe la prima trecere.
  Future<bool> completeCampaignLevel(CampaignLevel level, int stars) async {
    final firstClear = campaignStars(level.id) == 0;
    _campaignStars['${level.id}'] =
        stars > campaignStars(level.id) ? stars : campaignStars(level.id);
    _profile = _profile.copyWith(
      coins:
          _profile.coins + (firstClear ? level.rewardCoins : level.rewardCoins ~/ 2),
      trainerXp: _profile.trainerXp + level.rewardXp,
      pokeballs:
          _profile.pokeballs + (firstClear ? level.firstClearBalls : 0),
      berries: _profile.berries + (firstClear ? level.firstClearBerries : 0),
    );
    await _save();
    notifyListeners();
    return firstClear;
  }

  // ---------- Misiuni ----------

  /// Valoarea curentă a unui contor de misiune (pe viață / derivat).
  int missionValue(String counterKey) {
    switch (counterKey) {
      case 'trainerLevel':
        return trainerLevel;
      case 'campaignCleared':
        return campaignCleared;
      default:
        return _counters[counterKey] ?? 0;
    }
  }

  int dailyValue(String counterKey) {
    _ensureDailyFresh();
    return _dailyCounters[counterKey] ?? 0;
  }

  bool isClaimed(MissionDef def, {required bool daily}) {
    _ensureDailyFresh();
    return daily
        ? _claimedDaily.contains(def.id)
        : _claimedAchievements.contains(def.id);
  }

  bool canClaim(MissionDef def, {required bool daily}) {
    final value = daily ? dailyValue(def.counterKey) : missionValue(def.counterKey);
    return value >= def.target && !isClaimed(def, daily: daily);
  }

  Future<bool> claimMission(MissionDef def, {required bool daily}) async {
    if (!canClaim(def, daily: daily)) return false;
    if (daily) {
      _claimedDaily.add(def.id);
    } else {
      _claimedAchievements.add(def.id);
    }
    _profile = _profile.copyWith(coins: _profile.coins + def.rewardCoins);
    await _save();
    notifyListeners();
    return true;
  }

  /// Câte misiuni au recompense nerevendicate (badge pe meniu).
  int get claimableCount {
    var count = 0;
    for (final def in dailyMissions) {
      if (canClaim(def, daily: true)) count++;
    }
    for (final def in achievements) {
      if (canClaim(def, daily: false)) count++;
    }
    return count;
  }
}
