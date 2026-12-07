// Test masker "Hapus Tulisan": pemetaan layar->foto dan rasterisasi.
import 'dart:ui' as ui;

import 'package:dn_galery/erase_mask.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('displayedRect (BoxFit.contain)', () {
    test('foto landscape di container portrait: di tengah, ada bar hitam', () {
      // Foto 4000x3000 di layar 1080x1920 -> tampil 1080x810.
      final rect = displayedRect(
        const ui.Size(1080, 1920),
        const ui.Size(4000, 3000),
      );
      expect(rect.width, closeTo(1080, 0.01));
      expect(rect.height, closeTo(810, 0.01));
      expect(rect.left, closeTo(0, 0.01));
      expect(rect.top, closeTo(555, 0.01));
    });

    test('foto portrait di container landscape: di tengah horizontal', () {
      final rect = displayedRect(
        const ui.Size(1920, 1080),
        const ui.Size(3000, 4000),
      );
      expect(rect.width, closeTo(810, 0.01));
      expect(rect.height, closeTo(1080, 0.01));
      expect(rect.left, closeTo(555, 0.01));
      expect(rect.top, closeTo(0, 0.01));
    });

    test('ukuran sama: rect = container', () {
      final rect = displayedRect(
        const ui.Size(500, 500),
        const ui.Size(1000, 1000),
      );
      expect(rect, const ui.Rect.fromLTWH(0, 0, 500, 500));
    });
  });

  group('screenToRelative / relativeToScreen', () {
    test('titik tengah layar -> tengah foto', () {
      const displayed = ui.Rect.fromLTWH(0, 555, 1080, 810);
      final rel = screenToRelative(const ui.Offset(540, 960), displayed);
      expect(rel.dx, closeTo(0.5, 0.001));
      expect(rel.dy, closeTo(0.5, 0.001));
      // Bolak-balik.
      final back = relativeToScreen(rel, displayed);
      expect(back.dx, closeTo(540, 0.01));
      expect(back.dy, closeTo(960, 0.01));
    });

    test('titik di luar foto dijepit ke tepi', () {
      const displayed = ui.Rect.fromLTWH(0, 555, 1080, 810);
      final rel = screenToRelative(const ui.Offset(-50, 3000), displayed);
      expect(rel.dx, 0.0);
      expect(rel.dy, 1.0);
    });
  });

  group('EraseMask.rasterize', () {
    test('masker kosong -> semua nol', () {
      final mask = const EraseMask.empty().rasterize(100, 80);
      expect(mask.every((v) => v == 0), isTrue);
      expect(mask.length, 100 * 80);
    });

    test('coretan horizontal menutupi barisnya', () {
      // Coretan dari (0.1, 0.5) ke (0.9, 0.5), radius 0.02 lebar.
      const mask = EraseMask([
        EraseStroke([0.1, 0.5, 0.9, 0.5], 0.02),
      ]);
      final raster = mask.rasterize(200, 100);
      // Tengah baris (tengah foto) harus termasker.
      expect(raster[50 * 200 + 100], 1);
      // Jauh di atas baris tidak termasker (radius 4px + margin 3px).
      expect(raster[10 * 200 + 100], 0);
      // Ujung kiri coretan termasker.
      expect(raster[50 * 200 + 22], 1);
    });

    test('coretan di luar foto tidak melempar', () {
      const mask = EraseMask([
        EraseStroke([-0.5, -0.5, 1.5, 1.5], 0.01),
      ]);
      expect(() => mask.rasterize(50, 40), returnsNormally);
    });

    test('margin 3px menutupi tepi di sekitar coretan', () {
      // Satu titik (radius minimum 1px) di tengah.
      const mask = EraseMask([
        EraseStroke([0.5, 0.5, 0.5001, 0.5001], 0.001),
      ]);
      final raster = mask.rasterize(100, 100);
      // 1px diagonal dari pusat ikut termasker karena margin 3px.
      expect(raster[51 * 100 + 51], 1);
      // 10px jauhnya tidak.
      expect(raster[60 * 100 + 60], 0);
    });

    test('rasterize: kapsul eksak tanpa gerigi di tepi (regresi bug '
        'gerigi)', () {
      // Regresi: rasterisasi lama memakai lingkaran-lingkaran
      // berjarak r/2 sehingga tepi kapsul bergerigi — piksel putih
      // tulisan di celah gerigi tak bermasker dan BFS inpaint
      // menyebarkannya ke seluruh isian (visual QA 2026-12-06).
      // Kapsul eksak harus padat penuh sampai radius+3 di semua x.
      const mask = EraseMask([
        EraseStroke([0.1, 0.5, 0.9, 0.5], 0.03),
      ]);
      final m = mask.rasterize(1200, 900);
      // Radius = 0.03*1200 + 3 = 39; pusat y = 450.
      for (var x = 150; x <= 1050; x += 7) {
        expect(m[489 * 1200 + x], 1, reason: 'tepi bawah x=$x');
        expect(m[411 * 1200 + x], 1, reason: 'tepi atas x=$x');
        expect(m[490 * 1200 + x], 0, reason: 'di luar tepi bawah x=$x');
        expect(m[410 * 1200 + x], 0, reason: 'di luar tepi atas x=$x');
      }
    });

    test('blok/kolom menutupi areanya (dengan margin 3px)', () {
      const mask = EraseMask([], blocks: [EraseBlock(0.25, 0.25, 0.5, 0.5)]);
      final raster = mask.rasterize(100, 100);
      expect(raster[50 * 100 + 50], 1, reason: 'tengah blok');
      // Tepi blok (25..75) + margin 3px.
      expect(raster[22 * 100 + 22], 1, reason: 'dalam margin');
      // Jauh di luar blok tidak termasker.
      expect(raster[10 * 100 + 10], 0);
      expect(raster[90 * 100 + 90], 0);
    });

    test('blok saja membuat masker tidak kosong; blok nol diabaikan', () {
      const mask = EraseMask([], blocks: [EraseBlock(0.1, 0.1, 0.2, 0.1)]);
      expect(mask.isEmpty, isFalse);
      const empty = EraseMask([], blocks: [EraseBlock(0.1, 0.1, 0, 0)]);
      expect(empty.isEmpty, isTrue);
      expect(empty.rasterize(50, 50).every((v) => v == 0), isTrue);
    });
  });
}
