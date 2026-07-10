import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../data/player_store.dart';
import '../game/spawn_engine.dart';
import 'camp_screen.dart';
import 'collection_screen.dart';
import 'encounter_screen.dart';
import 'widgets.dart';

/// Fallback pentru lipsă GPS: Piața Unirii, București.
const _fallbackPosition = LatLng(44.4268, 26.1025);

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _mapController = MapController();
  LatLng? _playerPos;
  bool _usingFallback = false;
  bool _centered = false;
  StreamSubscription<Position>? _positionSub;
  Timer? _spawnTimer;
  Timer? _fallbackTimer;

  @override
  void initState() {
    super.initState();
    _startLocation();

    // Regenerarea aparițiilor la fiecare 15s
    _spawnTimer = Timer.periodic(const Duration(seconds: 15), (_) => _refreshSpawns());

    // Mod demo dacă nu avem fix GPS în 8s
    _fallbackTimer = Timer(const Duration(seconds: 8), () {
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
      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen(
        (position) {
          final pos = LatLng(position.latitude, position.longitude);
          if (mounted) {
            setState(() {
              _playerPos = pos;
              _usingFallback = false;
            });
          }
          _onPosition(pos);
        },
        onError: (_) => _useFallback(),
      );
    } catch (_) {
      _useFallback();
    }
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
    }
    _refreshSpawns();
  }

  void _refreshSpawns() {
    final pos = _playerPos;
    if (pos == null) return;
    context.read<SpawnEngine>().refresh(pos.latitude, pos.longitude);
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

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: _fallbackPosition,
              initialZoom: 17,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.kantogo.game',
              ),
              MarkerLayer(
                markers: [
                  if (_playerPos != null)
                    Marker(
                      point: _playerPos!,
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
