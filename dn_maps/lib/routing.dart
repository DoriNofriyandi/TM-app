import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'geo.dart';

/// Rute mengikuti jalan via OSRM demo server (gratis, tanpa API key).
/// Bila OSRM gagal (tanpa internet / server sibuk), fallback ke garis lurus.
class RoutingService {
  static const _host = 'router.project-osrm.org';

  final http.Client _client;

  RoutingService({http.Client? client}) : _client = client ?? http.Client();

  /// Profil OSRM untuk tiap mode gerak.
  static String profileForMode(String mode) => switch (mode) {
        'bike' => 'bike',
        'drive' => 'driving',
        _ => 'foot',
      };

  /// Rute dari [from] ke [to] mengikuti jalan. Mengembalikan daftar titik
  /// (sudah termasuk titik awal & akhir). Fallback: garis lurus.
  Future<List<LatLng>> route(LatLng from, LatLng to, String mode) async {
    try {
      final profile = profileForMode(mode);
      final coords =
          '${from.longitude},${from.latitude};${to.longitude},${to.latitude}';
      final uri = Uri.http(_host, '/route/v1/$profile/$coords', {
        'overview': 'full',
        'geometries': 'geojson',
      });
      final res = await _client
          .get(uri, headers: {'User-Agent': 'DN Maps/2.0 (Android)'})
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return _straight(from, to);
      final m = jsonDecode(res.body) as Map<String, dynamic>;
      final routes = m['routes'] as List?;
      if (routes == null || routes.isEmpty) return _straight(from, to);
      final geometry =
          (routes.first as Map<String, dynamic>)['geometry']
              as Map<String, dynamic>;
      final coordsList = geometry['coordinates'] as List;
      final points = coordsList.map((c) {
        final pair = c as List;
        return LatLng(
          (pair[1] as num).toDouble(),
          (pair[0] as num).toDouble(),
        );
      }).toList();
      if (points.length < 2) return _straight(from, to);
      return points;
    } catch (_) {
      return _straight(from, to);
    }
  }

  /// Rute multi-titik: gabungan rute tiap segmen berurutan.
  Future<List<LatLng>> multiRoute(
    List<LatLng> waypoints,
    String mode,
  ) async {
    if (waypoints.length < 2) return waypoints;
    final out = <LatLng>[];
    for (var i = 0; i < waypoints.length - 1; i++) {
      final seg = await route(waypoints[i], waypoints[i + 1], mode);
      if (out.isNotEmpty) seg.removeAt(0); // hindari titik ganda
      out.addAll(seg);
    }
    return out;
  }

  List<LatLng> _straight(LatLng from, LatLng to) =>
      interpolateRoute([from, to], 10);
}
