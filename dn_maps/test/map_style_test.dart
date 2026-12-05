import 'package:fakegps/map_style.dart';
import 'package:fakegps/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('tileUrlTemplateFor', () {
    test('Biasa memakai ubin CartoDB Positron (Revisi 5)', () {
      expect(
        tileUrlTemplateFor(kMapTypeStandard),
        contains('basemaps.cartocdn.com'),
      );
      expect(
        tileUrlTemplateFor(kMapTypeStandard),
        contains('light_all'),
      );
    });

    test('Satelit memakai citra Esri World Imagery', () {
      expect(
        tileUrlTemplateFor(kMapTypeSatellite),
        contains('server.arcgisonline.com'),
      );
      expect(tileUrlTemplateFor(kMapTypeSatellite), contains('{z}/{y}/{x}'));
    });

    test('Nilai tak dikenal kembali ke Biasa', () {
      expect(tileUrlTemplateFor('aneh'), tileUrlTemplateFor(kMapTypeStandard));
    });
  });

  group('mapTypeLabel', () {
    test('label Indonesia', () {
      expect(mapTypeLabel(kMapTypeStandard), 'Biasa');
      expect(mapTypeLabel(kMapTypeSatellite), 'Satelit');
    });
  });

  group('AppSettings.mapType', () {
    test('bawaan adalah Biasa', () {
      expect(AppSettings.defaults().mapType, kMapTypeStandard);
    });

    test('roundtrip JSON mempertahankan Satelit', () {
      final s = AppSettings.defaults().copyWith(mapType: kMapTypeSatellite);
      final restored = AppSettings.fromJson(s.toJson());
      expect(restored.mapType, kMapTypeSatellite);
    });

    test('JSON lama tanpa mapType tetap terbaca sebagai Biasa', () {
      final restored = AppSettings.fromJson({});
      expect(restored.mapType, kMapTypeStandard);
    });

    test('JSON lama dengan kunci tak dikenal tetap terbaca', () {
      final restored =
          AppSettings.fromJson({'theme': 'midnightNeon'});
      expect(restored.mapType, kMapTypeStandard);
    });
  });
}
