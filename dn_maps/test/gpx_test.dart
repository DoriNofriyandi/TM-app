import 'package:fakegps/gpx.dart';
import 'package:flutter_test/flutter_test.dart';

const String _sampleGpx = '''
<?xml version="1.0" encoding="UTF-8"?>
<gpx version="1.1" creator="DN Maps" xmlns="http://www.topografix.com/GPX/1/1">
  <trk>
    <name>Rute Monas</name>
    <trkseg>
      <trkpt lat="-6.1754" lon="106.8272">
        <ele>10.5</ele>
        <time>2026-12-05T03:00:00Z</time>
      </trkpt>
      <trkpt lat="-6.1800" lon="106.8300">
        <ele>12.0</ele>
        <time>2026-12-05T03:01:00Z</time>
      </trkpt>
      <trkpt lat="-6.1850" lon="106.8350">
        <ele>15.0</ele>
        <time>2026-12-05T03:02:00Z</time>
      </trkpt>
    </trkseg>
  </trk>
</gpx>
''';

void main() {
  group('parseGpx', () {
    test('contoh GPX 3 titik terbaca dengan benar', () {
      final track = parseGpx(_sampleGpx);
      expect(track.name, 'Rute Monas');
      expect(track.points.length, 3);

      expect(track.points[0].lat, closeTo(-6.1754, 1e-9));
      expect(track.points[0].lng, closeTo(106.8272, 1e-9));
      expect(track.points[0].ele, closeTo(10.5, 1e-9));
      expect(
        track.points[0].time,
        DateTime.parse('2026-12-05T03:00:00Z'),
      );

      expect(track.points[2].lat, closeTo(-6.1850, 1e-9));
      expect(track.points[2].lng, closeTo(106.8350, 1e-9));
      expect(track.points[2].ele, closeTo(15.0, 1e-9));
    });

    test('rtept dipakai sebagai fallback bila tidak ada trkpt', () {
      const rte = '''
<gpx version="1.1"><rte>
<name>Rute Saya</name>
<rtept lat="1.0" lon="2.0"/><rtept lat="3.0" lon="4.0"/>
</rte></gpx>
''';
      final track = parseGpx(rte);
      expect(track.points.length, 2);
      expect(track.points[1].lat, 3.0);
    });

    test('XML tidak valid -> FormatException', () {
      expect(() => parseGpx('<gpx><trkpt lat="1"'), throwsFormatException);
      expect(() => parseGpx('bukan xml sama sekali'), throwsFormatException);
    });

    test('GPX tanpa titik -> FormatException', () {
      expect(
        () => parseGpx('<gpx version="1.1"><trk><name>Kosong</name></trk></gpx>'),
        throwsFormatException,
      );
    });
  });

  group('buildGpx', () {
    test('roundtrip: build lalu parse lagi, jumlah titik sama', () {
      final original = parseGpx(_sampleGpx);
      final rebuilt = parseGpx(buildGpx(original));
      expect(rebuilt.points.length, original.points.length);
      expect(rebuilt.name, original.name);
      for (var i = 0; i < original.points.length; i++) {
        expect(rebuilt.points[i].lat, closeTo(original.points[i].lat, 1e-9));
        expect(rebuilt.points[i].lng, closeTo(original.points[i].lng, 1e-9));
        expect(rebuilt.points[i].ele, closeTo(original.points[i].ele!, 1e-9));
        expect(rebuilt.points[i].time, original.points[i].time);
      }
    });

    test('hasil build berisi struktur GPX 1.1', () {
      const track = GpxTrack(name: 'Tes', points: [
        GpxPoint(lat: -6.1754, lng: 106.8272, ele: 10),
        GpxPoint(lat: -6.18, lng: 106.83),
      ]);
      final xml = buildGpx(track);
      expect(xml, contains('<gpx'));
      expect(xml, contains('version="1.1"'));
      expect(xml, contains('<trkpt lat="-6.1754" lon="106.8272">'));
      expect(xml, contains('<ele>10.0</ele>'));
    });
  });

  test('gpxLengthMeters menjumlah haversine antar titik', () {
    final track = parseGpx(_sampleGpx);
    final length = gpxLengthMeters(track);
    // Tiga titik berdekatan di Jakarta: total mestinya 1-2 km.
    expect(length, greaterThan(1000));
    expect(length, lessThan(2000));
    expect(gpxLengthMeters(const GpxTrack(name: 'Satu', points: [
      GpxPoint(lat: 0, lng: 0),
    ])), 0);
  });
}
