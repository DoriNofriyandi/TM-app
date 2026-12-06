import 'dart:convert';

import 'package:fakegps/geocoding.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

Map<String, dynamic> _place(String name, double lat, double lon) => {
  'display_name': name,
  'lat': '$lat',
  'lon': '$lon',
};

void main() {
  test('hasil diurutkan dari yang terdekat bila near diisi', () async {
    late Uri requested;
    final client = MockClient((req) async {
      requested = req.url;
      return http.Response(
        jsonEncode([
          // Sengaja hasil jauh lebih dulu, seperti balasan server.
          _place('Bandung', -6.9175, 107.6191),
          _place('Monas, Jakarta', -6.1754, 106.8272),
        ]),
        200,
      );
    });
    final service = GeocodingService(client: client);
    const near = LatLng(-6.2, 106.8);
    final results = await service.search('monas', near: near, limit: 10);

    expect(results, hasLength(2));
    expect(results.first.displayName, 'Monas, Jakarta');
    expect(results.last.displayName, 'Bandung');
    expect(
      results.first.distanceMeters! < results.last.distanceMeters!,
      isTrue,
    );
    // Bias wilayah ikut dikirim, tanpa membatasi hasil jauh.
    expect(requested.queryParameters['viewbox'], isNotNull);
    expect(requested.queryParameters['bounded'], '0');
    expect(requested.queryParameters['limit'], '10');
  });

  test('tanpa near urutan server dipertahankan dan jarak kosong', () async {
    final client = MockClient((req) async {
      return http.Response(
        jsonEncode([_place('A', -6.9, 107.6), _place('B', -6.1, 106.8)]),
        200,
      );
    });
    final service = GeocodingService(client: client);
    final results = await service.search('tempat');

    expect(results.map((r) => r.displayName), ['A', 'B']);
    expect(results.every((r) => r.distanceMeters == null), isTrue);
  });

  test(
    'input koordinat langsung menghitung jarak tanpa memanggil server',
    () async {
      var called = false;
      final client = MockClient((req) async {
        called = true;
        return http.Response('[]', 200);
      });
      final service = GeocodingService(client: client);
      const near = LatLng(-6.2, 106.8);
      final results = await service.search('-6.1754, 106.8272', near: near);

      expect(called, isFalse);
      expect(results, hasLength(1));
      expect(results.single.distanceMeters, isNotNull);
      expect(results.single.distanceMeters! > 0, isTrue);
    },
  );
}
