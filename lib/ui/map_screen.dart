import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../data/player_store.dart';
import '../game/spawn_engine.dart';
import '../game/waypoint_engine.dart';
import 'camp_screen.dart';
import 'collection_screen.dart';
import 'encounter_screen.dart';
import 'widgets.dart';

/// Fallback pentru lipsă GPS: Piața Unirii, București.
const _fallbackPosition = LatLng(44.4268, 26.1025);

/// Distanța maximă (metri) de la care poți activa un waypoint.
const _waypointReach = 80.0;

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _mapController = MapController();
  static const _distance = Distance();

  LatLng? _playerPos;
  double _accuracy = 0;
  bool _usingFallback = false;
  bool _follow = true;
  bool _centered = false;
  StreamSubscription<Position>? _positionSub;
  Timer? _spawnTimer;
  Timer? _fallbackTimer;

  @override
  void initState() {
    super.initState();
    _startLocation();

    _spawnTimer = Timer.periodic(const Duration(seconds: 15), (_) => _refreshSpawns());

    _fallbackTimer = Timer(const Duration(seconds: 10), () {
      if (_playerPos == null && mounted) {
        setState(() {
          _playerPos = _fallbackPosition;
          _usingFallback = true;
        });
        _onPosition(_fallbackPosition);
      }
    });
  }

  Future<void> _startLocation() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _useFallback();
        return;
      }

      // Fix rapid inițial, apoi stream continuu de precizie mare
      Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).then(_acceptPosition).catchError((_) {});

      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 3,
        ),
      ).listen(_acceptPosition, onError: (_) => _useFallback());
    } catch (_) {
      _useFallback();
    }
  }

  void _acceptPosition(Position position) {
    final pos = LatLng(position.latitude, position.longitude);
    if (!mounted) return;
    setState(() {
      _playerPos = pos;
      _accuracy = position.accuracy;
      _usingFallback = false;
    });
    _onPosition(pos);
  }

  void _useFallback() {
    if (!mounted || _playerPos != null) return;
    setState(() {
      _playerPos = _fallbackPosition;
      _usingFallback = true;
    });
    _onPosition(_fallbackPosition);
  }

  void _onPosition(LatLng pos) {
    if (!_centered) {
      _centered = true;
      _mapController.move(pos, 17);
    } else if (_follow) {
      _mapController.move(pos, _mapController.camera.zoom);
    }
    _refreshSpawns();
  }

  void _refreshSpawns() {
    final pos = _playerPos;
    if (pos == null) return;
    context.read<SpawnEngine>().refresh(pos.latitude, pos.longitude);
  }

  void _recenter() {
    setState(() => _follow = true);
    final pos = _playerPos;
    if (pos != null) {
      _mapController.move(pos, max(_mapController.camera.zoom, 16.5));
    }
    // Cere și un fix proaspăt de la GPS
    Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.best),
    ).then(_acceptPosition).catchError((_) {});
  }

  Future<void> _tapWaypoint(Waypoint wp) async {
    final pos = _playerPos;
    if (pos == null) return;
    final store = context.read<PlayerStore>();
    final messenger = ScaffoldMessenger.of(context);

    final meters =
        _distance.as(LengthUnit.Meter, pos, LatLng(wp.lat, wp.lon));
    if (meters > _waypointReach) {
      messenger.showSnackBar(SnackBar(
        content: Text('Prea departe — apropie-te la ${_waypointReach.toInt()} m '
            '(ești la ${meters.toInt()} m).'),
        duration: const Duration(seconds: 2),
      ));
      return;
    }
    if (!store.waypointReady(wp.id)) {
      messenger.showSnackBar(const SnackBar(
        content: Text('Waypoint în reîncărcare — revino în câteva minute.'),
        duration: Duration(seconds: 2),
      ));
      return;
    }
    await store.spinWaypoint(wp.id);
    if (!mounted) return;
    setState(() {});
    messenger.showSnackBar(const SnackBar(
      content: Text('Waypoint activat: +4 bile ⚪, +2 boabe 🍓'),
      duration: Duration(seconds: 2),
    ));
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _spawnTimer?.cancel();
    _fallbackTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spawnEngine = context.watch<SpawnEngine>();
    final store = context.watch<PlayerStore>();
    final pos = _playerPos;
    final waypoints =
        pos == null ? <Waypoint>[] : WaypointEngine.around(pos.latitude, pos.longitude);

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _fallbackPosition,
              initialZoom: 17,
              onPositionChanged: (camera, hasGesture) {
                // Utilizatorul a mutat harta manual → oprim urmărirea
                if (hasGesture && _follow) {
                  setState(() => _follow = false);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.kantogo.game',
              ),
              if (pos != null && _accuracy > 5 && !_usingFallback)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: pos,
                      radius: _accuracy,
                      useRadiusInMeter: true,
                      color: const Color(0x224D9FEC),
                      borderColor: const Color(0x554D9FEC),
                      borderStrokeWidth: 1,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  // Waypoints (sub creaturi)
                  for (final wp in waypoints)
                    Marker(
                      point: LatLng(wp.lat, wp.lon),
                      width: 34,
                      height: 34,
                      child: GestureDetector(
                        onTap: () => _tapWaypoint(wp),
                        child: _WaypointMarker(ready: store.waypointReady(wp.id)),
                      ),
                    ),
                  if (pos != null)
                    Marker(
                      point: pos,
                      width: 26,
                      height: 26,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF4D9FEC),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Colors.black45, blurRadius: 6),
                          ],
                        ),
                      ),
                    ),
                  for (final spawn in spawnEngine.spawns)
                    Marker(
                      point: LatLng(spawn.lat, spawn.lon),
                      width: 56,
                      height: 56,
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EncounterScreen(spawnId: spawn.id),
                            ),
                          );
                        },
                        child: Image.network(
                          spawn.species.spriteUrl,
                          filterQuality: FilterQuality.none,
                          errorBuilder: (_, __, ___) => Container(
                            decoration: BoxDecoration(
                              color: typeColor(spawn.species.primaryType),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // HUD: inventar
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: panelNavy.withOpacity(0.92),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '⚪ ${store.profile.pokeballs} bile    🍓 ${store.profile.berries} boabe',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),

          // Butonul de recentrare GPS
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 60, right: 12),
                child: FloatingActionButton.small(
                  heroTag: 'locate',
                  backgroundColor:
                      _follow ? const Color(0xFF4D9FEC) : panelNavy,
                  onPressed: _recenter,
                  child: Icon(
                    _follow ? Icons.my_location : Icons.location_searching,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),

          if (_usingFallback)
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  margin: const EdgeInsets.all(12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: panelNavy.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Mod demo: locație simulată (fără GPS)',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'camp',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CampScreen()),
              );
            },
            child: const Icon(Icons.cottage),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'collection',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CollectionScreen()),
              );
            },
            child: const Icon(Icons.pets),
          ),
        ],
      ),
    );
  }
}

/// Marker de waypoint: romb albastru (activ) sau gri (în cooldown).
class _WaypointMarker extends StatelessWidget {
  final bool ready;

  const _WaypointMarker({required this.ready});

  @override
  Widget build(BuildContext context) {
    final color = ready ? const Color(0xFF29B6F6) : const Color(0xFF607D8B);
    return Center(
      child: Transform.rotate(
        angle: pi / 4,
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 4)],
          ),
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
