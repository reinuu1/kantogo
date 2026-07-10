import 'dart:math';

/// Un punct de interes fix pe hartă — sursa gratuită de bile și boabe.
class Waypoint {
  final String id;
  final double lat;
  final double lon;

  const Waypoint(this.id, this.lat, this.lon);
}

/// Grilă deterministă: lumea e împărțită în celule de ~275 m; fiecare celulă
/// are (sau nu) un waypoint la o poziție pseudo-aleatoare derivată din
/// coordonatele celulei. Rezultatul e stabil: aceleași puncte pentru toți
/// jucătorii, în orice sesiune — fără backend.
class WaypointEngine {
  static const double _latStep = 0.0025; // ~278 m nord-sud
  static const double _lonStep = 0.0035; // ~275 m est-vest la ~45° latitudine
  static const double density = 0.65; // 65% dintre celule au waypoint

  static List<Waypoint> around(double lat, double lon, {int ring = 2}) {
    final cellY = (lat / _latStep).floor();
    final cellX = (lon / _lonStep).floor();
    final result = <Waypoint>[];

    for (var dy = -ring; dy <= ring; dy++) {
      for (var dx = -ring; dx <= ring; dx++) {
        final cx = cellX + dx;
        final cy = cellY + dy;
        final rng = Random(cx * 73856093 ^ cy * 19349663);
        if (rng.nextDouble() < density) {
          result.add(Waypoint(
            'wp_${cx}_$cy',
            (cy + 0.15 + rng.nextDouble() * 0.7) * _latStep,
            (cx + 0.15 + rng.nextDouble() * 0.7) * _lonStep,
          ));
        }
      }
    }
    return result;
  }
}
