import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'geo.dart';

/// Geocoding gratis via Nominatim (OpenStreetMap) — tanpa API key.
/// Kebijakan Nominatim: wajib mengirim User-Agent yang jelas.
class GeocodingService {
  static const _host = 'nominatim.openstreetmap.org';
  static const _headers = {'User-Agent': 'DN Maps/2.0 (Android)'};

  final http.Client _client;

  GeocodingService({http.Client? client}) : _client = client ?? http.Client();

  /// Cari alamat / nama tempat.
  ///
  /// Bila [near] diisi (biasanya lokasi asli HP saat ini), hasil diberi
  /// bias wilayah di sekitar titik itu lalu diurutkan dari yang TERDEKAT
  /// ke yang jauh — mirip aplikasi peta. [near] tidak membatasi hasil,
  /// jadi tempat yang jauh tetap muncul di bawah sebagai cakupan luas.
  /// [limit] jumlah maksimum hasil yang dikembalikan.
  Future<List<PlaceResult>> search(
    String query, {
    LatLng? near,
    int limit = 8,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    // Bila pengguna mengetik koordinat langsung ("-6.17, 106.82"),
    // kembalikan sebagai satu hasil tanpa memanggil server.
    final asCoord = _parseCoordinates(q);
    if (asCoord != null) {
      return [
        PlaceResult(
          displayName:
              'Koordinat ${asCoord.latitude.toStringAsFixed(6)}, '
              '${asCoord.longitude.toStringAsFixed(6)}',
          point: asCoord,
          distanceMeters: near == null ? null : haversineMeters(near, asCoord),
        ),
      ];
    }
    final params = <String, String>{
      'format': 'jsonv2',
      'q': q,
      'addressdetails': '1',
      'limit': '$limit',
      'accept-language': 'id',
    };
    if (near != null) {
      // Bias ke sekitar lokasi saat ini (±0,75° ≈ 80 km) tetapi
      // bounded=0 supaya hasil di luar area itu tetap ikut.
      const d = 0.75;
      params['viewbox'] =
          '${near.longitude - d},${near.latitude + d},'
          '${near.longitude + d},${near.latitude - d}';
      params['bounded'] = '0';
    }
    final uri = Uri.https(_host, '/search', params);
    final res = await _client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) return [];
    final list = jsonDecode(res.body) as List;
    final results = list.map((e) {
      final m = e as Map<String, dynamic>;
      final point = LatLng(
        double.parse(m['lat'] as String),
        double.parse(m['lon'] as String),
      );
      return PlaceResult(
        displayName: (m['display_name'] as String?) ?? q,
        point: point,
        distanceMeters: near == null ? null : haversineMeters(near, point),
      );
    }).toList();
    if (near != null) {
      // Terdekat dulu, lalu makin jauh.
      results.sort(
        (a, b) => (a.distanceMeters ?? 0).compareTo(b.distanceMeters ?? 0),
      );
    }
    return results;
  }

  /// Alamat untuk satu koordinat (reverse geocoding).
  Future<String?> reverse(LatLng point) async {
    final uri = Uri.https(_host, '/reverse', {
      'format': 'jsonv2',
      'lat': point.latitude.toString(),
      'lon': point.longitude.toString(),
      'accept-language': 'id',
    });
    try {
      final res = await _client
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      final m = jsonDecode(res.body) as Map<String, dynamic>;
      return m['display_name'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Parse "lat, lng" dari teks (dipakai juga oleh layar pencarian).
  static LatLng? _parseCoordinates(String text) {
    final parts = text.split(RegExp(r'[,;\s]+'));
    if (parts.length != 2) return null;
    final lat = double.tryParse(parts[0]);
    final lng = double.tryParse(parts[1]);
    if (lat == null || lng == null) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    return LatLng(lat, lng);
  }

  /// Parse koordinat dari teks apa pun (dipakai layar lain).
  static LatLng? parseCoordinates(String text) => _parseCoordinates(text);
}

class PlaceResult {
  final String displayName;
  final LatLng point;

  /// Jarak (meter) dari lokasi pengguna saat pencarian, bila diketahui.
  final double? distanceMeters;

  const PlaceResult({
    required this.displayName,
    required this.point,
    this.distanceMeters,
  });
}
