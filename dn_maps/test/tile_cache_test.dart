import 'dart:io';

import 'package:fakegps/map_style.dart';
import 'package:fakegps/tile_cache.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('cacheKeyForTemplate (Revisi 15)', () {
    test('Esri → esri', () {
      expect(cacheKeyForTemplate(kEsriSatelliteTemplate), 'esri');
    });

    test('OSM → osm', () {
      expect(cacheKeyForTemplate(kOsmStandardTemplate), 'osm');
    });

    test('template tak dikenal → osm', () {
      expect(cacheKeyForTemplate('https://contoh.test/{z}/{x}/{y}.png'),
          'osm');
    });
  });

  group('CachedTileProvider (Revisi 15)', () {
    test('cacheKey mengikuti template yang diteruskan', () {
      final dir = Directory.systemTemp.createTempSync();
      addTearDown(() => dir.deleteSync(recursive: true));
      final esri = CachedTileProvider(
        cacheDir: dir,
        urlTemplate: kEsriSatelliteTemplate,
      );
      expect(esri.cacheKey, 'esri');
      final osm = CachedTileProvider(cacheDir: dir);
      expect(osm.cacheKey, 'osm');
      expect(osm.urlTemplate, kOsmStandardTemplate);
    });
  });
}
