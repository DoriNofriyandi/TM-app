// Parse & bangun file GPX (murni, tanpa dependensi Flutter).
import 'package:latlong2/latlong.dart';
import 'package:xml/xml.dart';

import 'geo.dart';

/// Satu titik track GPX.
class GpxPoint {
  const GpxPoint({
    required this.lat,
    required this.lng,
    this.ele,
    this.time,
  });

  final double lat;
  final double lng;
  final double? ele;
  final DateTime? time;

  LatLng get latLng => LatLng(lat, lng);
}

/// Satu track GPX (satu `<trk>`).
class GpxTrack {
  const GpxTrack({required this.name, required this.points});

  final String name;
  final List<GpxPoint> points;
}

/// Cari elemen turunan dengan nama lokal [localName] (abaikan namespace).
Iterable<XmlElement> _byLocalName(XmlNode node, String localName) =>
    node.descendants.whereType<XmlElement>().where(
      (e) => e.localName == localName,
    );

/// Ambil teks anak pertama bernama [localName] dari [element], atau null.
String? _childText(XmlElement element, String localName) {
  for (final child in element.childElements) {
    if (child.localName == localName) return child.innerText.trim();
  }
  return null;
}

/// Parse teks GPX menjadi [GpxTrack].
///
/// Membaca `<trkpt lat lon>` (+`<ele>`, `<time>`); bila tidak ada trkpt, coba
/// `<rtept>` sebagai fallback. Lempar [FormatException] bila XML tidak
/// valid atau tidak ada titik sama sekali.
GpxTrack parseGpx(String xmlText) {
  late final XmlDocument doc;
  try {
    doc = XmlDocument.parse(xmlText);
  } on XmlParserException catch (e) {
    throw FormatException('XML GPX tidak valid: ${e.message}');
  }

  var pointElements = _byLocalName(doc, 'trkpt');
  if (pointElements.isEmpty) {
    pointElements = _byLocalName(doc, 'rtept');
  }

  final points = <GpxPoint>[];
  for (final el in pointElements) {
    final lat = double.tryParse(el.getAttribute('lat') ?? '');
    final lng = double.tryParse(el.getAttribute('lon') ?? '');
    if (lat == null || lng == null) continue;
    final eleText = _childText(el, 'ele');
    final timeText = _childText(el, 'time');
    points.add(
      GpxPoint(
        lat: lat,
        lng: lng,
        ele: eleText == null ? null : double.tryParse(eleText),
        time: timeText == null ? null : DateTime.tryParse(timeText),
      ),
    );
  }
  if (points.isEmpty) {
    throw const FormatException('GPX tidak berisi titik (trkpt/rtept).');
  }

  // Nama track: <name> pertama di dalam <trk>, kalau ada.
  var name = '';
  final trkElements = _byLocalName(doc, 'trk');
  final trk = trkElements.isEmpty ? null : trkElements.first;
  if (trk != null) {
    name = _childText(trk, 'name') ?? '';
  }
  return GpxTrack(name: name, points: points);
}

/// Bangun teks GPX 1.1 yang valid dari [track].
String buildGpx(GpxTrack track) {
  final builder = XmlBuilder();
  builder.processing('xml', 'version="1.0" encoding="UTF-8"');
  builder.element('gpx', nest: () {
    builder.attribute('version', '1.1');
    builder.attribute('creator', 'DN Maps');
    builder.attribute('xmlns', 'http://www.topografix.com/GPX/1/1');
    builder.element('trk', nest: () {
      builder.element('name', nest: track.name);
      builder.element('trkseg', nest: () {
        for (final p in track.points) {
          builder.element('trkpt', nest: () {
            builder.attribute('lat', p.lat.toString());
            builder.attribute('lon', p.lng.toString());
            if (p.ele != null) {
              builder.element('ele', nest: p.ele.toString());
            }
            if (p.time != null) {
              builder.element(
                'time',
                nest: p.time!.toUtc().toIso8601String(),
              );
            }
          });
        }
      });
    });
  });
  return builder.buildDocument().toXmlString(pretty: true);
}

/// Total panjang track dalam meter (jumlah haversine antar titik).
double gpxLengthMeters(GpxTrack t) {
  var total = 0.0;
  for (var i = 0; i + 1 < t.points.length; i++) {
    total += haversineMeters(
      t.points[i].latLng,
      t.points[i + 1].latLng,
    );
  }
  return total;
}
