import 'dart:math';

import 'package:fakegps/geo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('haversineMeters', () {
    test('titik yang sama jaraknya 0', () {
      const p = LatLng(-6.1754, 106.8272);
      expect(haversineMeters(p, p), 0);
    });

    test('Monas ke Bandung antara 110-122 km', () {
      const monas = LatLng(-6.1754, 106.8272);
      const bandung = LatLng(-6.9175, 107.6191);
      final meters = haversineMeters(monas, bandung);
      expect(meters, greaterThan(110000));
      expect(meters, lessThan(122000));
    });
  });

  test('destinationPoint lalu haversine kembali ~ jarak awal', () {
    const start = LatLng(-6.1754, 106.8272);
    final dest = destinationPoint(start, 45, 10000);
    final back = haversineMeters(start, dest);
    expect(back, closeTo(10000, 100)); // toleransi 1%
    // Arahnya juga harus ~45 derajat.
    expect(bearingDegrees(start, dest), closeTo(45, 0.5));
  });

  test('bearing ke timur ~90 derajat', () {
    const a = LatLng(0, 0);
    const b = LatLng(0, 1);
    expect(bearingDegrees(a, b), closeTo(90, 0.5));
  });

  group('interpolateRoute', () {
    test('jarak antar titik <= step*1.05 dan titik akhir sama', () {
      const monas = LatLng(-6.1754, 106.8272);
      const bandung = LatLng(-6.9175, 107.6191);
      const step = 10000.0;
      final points = interpolateRoute([monas, bandung], step);
      expect(points.first, monas);
      expect(points.last, bandung);
      expect(points.length, greaterThan(2));
      for (var i = 0; i + 1 < points.length; i++) {
        expect(
          haversineMeters(points[i], points[i + 1]),
          lessThanOrEqualTo(step * 1.05),
        );
      }
    });

    test('kurang dari 2 waypoint dikembalikan apa adanya', () {
      const p = LatLng(-6.1754, 106.8272);
      expect(interpolateRoute([p], 100), [p]);
      expect(interpolateRoute([], 100), isEmpty);
    });

    test('multi-waypoint: urutan tap dipertahankan, lewati titik tengah', () {
      // Revisi 2: Banyak Rute memakai garis lurus antar titik berurutan.
      const a = LatLng(-6.1754, 106.8272);
      const b = LatLng(-6.1800, 106.8300);
      const c = LatLng(-6.1900, 106.8400);
      final points = interpolateRoute([a, b, c], 100);
      expect(points.first, a);
      expect(points.last, c);
      // Titik tengah b dilewati (dalam 1 m — bukan dihindari).
      var iB = 0;
      var bestDist = double.infinity;
      for (var i = 0; i < points.length; i++) {
        final d = haversineMeters(points[i], b);
        if (d < bestDist) {
          bestDist = d;
          iB = i;
        }
      }
      expect(bestDist, lessThan(1.0));
      // Urutan: titik terdekat b ada di tengah rute, bukan di ujung.
      expect(iB, greaterThan(0));
      expect(iB, lessThan(points.length - 1));
      // Semua titik hasil berada di garis lurus a-b atau b-c:
      // jarak tegak lurus (cross-track) mendekati nol.
      for (final p in points) {
        final dAB = haversineMeters(a, b);
        final dAP = haversineMeters(a, p);
        final dPB = haversineMeters(p, b);
        final dBC = haversineMeters(b, c);
        final dBP = haversineMeters(b, p);
        final dPC = haversineMeters(p, c);
        final onAB = (dAP + dPB - dAB).abs() < 1.0;
        final onBC = (dBP + dPC - dBC).abs() < 1.0;
        expect(onAB || onBC, isTrue);
      }
    });
  });

  group('truncateCoordinate', () {
    test('potong, bukan bulat', () {
      expect(truncateCoordinate(-6.2966983, 5), closeTo(-6.29669, 1e-9));
      expect(truncateCoordinate(106.82729, 5), closeTo(106.82729, 1e-9));
      // 106.82729 -> 5 desimal tetap; 106.827299 -> 106.82729 (bukan 106.8273).
      expect(truncateCoordinate(106.827299, 5), closeTo(106.82729, 1e-9));
      expect(truncateCoordinate(1.9999, 2), closeTo(1.99, 1e-9));
    });
  });

  group('formatDistance', () {
    test('di bawah 1 km tampil meter', () {
      expect(formatDistance(850, 'km'), '850 m');
      expect(formatDistance(999, 'km'), '999 m');
    });

    test('1 km ke atas tampil km koma Indonesia 1 desimal', () {
      expect(formatDistance(12300, 'km'), '12,3 km');
      expect(formatDistance(1000, 'km'), '1,0 km');
    });

    test('mil tampil dalam mi', () {
      expect(formatDistance(12200, 'mil'), '7,6 mi');
      expect(formatDistance(1609.344, 'mil'), '1,0 mi');
    });
  });

  group('plusCodeEncode', () {
    test('vektor 1 (spesifikasi proyek)', () {
      expect(plusCodeEncode(20.3701125, 2.782234375), '7FG49Q00+RR');
    });

    test('vektor 2', () {
      expect(plusCodeEncode(47.0000625, 8.0000625), '8FVC2222+22');
    });

    test('panjang 6 dipad 0', () {
      expect(plusCodeEncode(20.375, 2.775, 6), '7FG49Q00+');
    });
  });

  test('jitteredSpeed dalam +-20%', () {
    final random = Random(42);
    for (var i = 0; i < 50; i++) {
      final v = jitteredSpeed(10, random);
      expect(v, greaterThanOrEqualTo(8));
      expect(v, lessThanOrEqualTo(12));
    }
  });

  test('randomOffset tetap dalam radius', () {
    const p = LatLng(-6.1754, 106.8272);
    final random = Random(7);
    for (var i = 0; i < 50; i++) {
      final q = randomOffset(p, 100, random);
      expect(haversineMeters(p, q), lessThanOrEqualTo(100.000001));
    }
  });

  test('shouldPause kira-kira 12% (tidak selalu true/false)', () {
    final random = Random(123);
    var paused = 0;
    for (var i = 0; i < 1000; i++) {
      if (shouldPause(random)) paused++;
    }
    // Peluang 12% -> dari 1000 lemparan mestinya di kisaran 60-180.
    expect(paused, greaterThan(50));
    expect(paused, lessThan(200));
  });

  group('fnvHash', () {
    test('deterministik', () {
      expect(fnvHash('1234'), fnvHash('1234'));
      expect(fnvHash(''), '811c9dc5'); // offset basis FNV-1a 32-bit
    });

    test('berbeda untuk input berbeda', () {
      expect(fnvHash('1234'), isNot(fnvHash('1235')));
      expect(fnvHash('1234'), isNot(fnvHash('4321')));
    });

    test('hasil heksadesimal 8 karakter', () {
      expect(fnvHash('pin-saya').length, 8);
      expect(RegExp(r'^[0-9a-f]{8}$').hasMatch(fnvHash('pin-saya')), isTrue);
    });
  });
}
