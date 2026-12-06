// Test visual "Hapus Tulisan" pada foto sintetis mirip foto kerja user
// (langit + rumah + rumput + 3 baris stempel GPS putih + kotak logo
// putih). Menjaga regresi bug gerigi kapsul (2026-12-06): sebelum
// perbaikan, pita putih tersisa di baris 748-839.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dn_galery/erase_engine.dart';
import 'package:dn_galery/erase_mask.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Foto 1200x900: langit + rumah + rumput + stempel GPS + kotak logo.
Uint8List buildScene() {
  const w = 1200, h = 900;
  final photo = img.Image(width: w, height: h);
  final rng = Random(11);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (y < 300) {
        photo.setPixelRgb(x, y, 180 + rng.nextInt(30), 210 + rng.nextInt(30),
            235 + rng.nextInt(15));
      } else if (y < 560) {
        photo.setPixelRgb(x, y, 150 + rng.nextInt(40), 120 + rng.nextInt(30),
            80 + rng.nextInt(20));
      } else {
        photo.setPixelRgb(x, y, 30 + rng.nextInt(40), 90 + rng.nextInt(70),
            20 + rng.nextInt(30));
      }
    }
  }
  // 3 baris stempel GPS putih (kanan bawah).
  for (var y = 700; y < 740; y++) {
    for (var x = 620; x < 1150; x++) {
      if ((x + y) % 3 != 0) photo.setPixelRgb(x, y, 245, 245, 245);
    }
  }
  for (var y = 750; y < 790; y++) {
    for (var x = 700; x < 1150; x++) {
      if ((x * 7 + y * 3) % 5 != 0) photo.setPixelRgb(x, y, 245, 245, 245);
    }
  }
  for (var y = 800; y < 840; y++) {
    for (var x = 800; x < 1150; x++) {
      if ((x + y * 2) % 4 != 0) photo.setPixelRgb(x, y, 245, 245, 245);
    }
  }
  // Kotak logo putih (kiri bawah).
  for (var y = 760; y < 870; y++) {
    for (var x = 20; x < 220; x++) {
      photo.setPixelRgb(x, y, 250, 250, 250);
    }
  }
  return Uint8List.fromList(img.encodeJpg(photo, quality: 92));
}

int countWhite(img.Image im, int y0, int y1, int x0, int x1) {
  var n = 0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final px = im.getPixel(x, y);
      if ((px.r.toInt() + px.g.toInt() + px.b.toInt()) ~/ 3 > 200) n++;
    }
  }
  return n;
}

void main() {
  test('visual: stempel GPS + logo hilang, tidak ada putih tersisa', () {
    final before = buildScene();
    File('/tmp/erase_before.jpg').writeAsBytesSync(before);
    const mask = EraseMask([
      EraseStroke([0.51, 0.77, 0.96, 0.77], 0.03),
      EraseStroke([0.51, 0.83, 0.96, 0.83], 0.03),
      EraseStroke([0.51, 0.89, 0.96, 0.89], 0.03),
      EraseStroke([0.015, 0.84, 0.185, 0.84], 0.04),
      EraseStroke([0.015, 0.90, 0.185, 0.90], 0.04),
      EraseStroke([0.015, 0.96, 0.185, 0.96], 0.04),
    ]);
    final result = EraseEngine.erase(before, 'foto.jpg', mask);
    File('/tmp/erase_after.jpg').writeAsBytesSync(result.bytes);
    final out = img.decodeImage(result.bytes)!;
    // Piksel paling putih di area stempel harus hijau rumput (< 200).
    var whitest = 0;
    for (var y = 700; y < 840; y++) {
      for (var x = 620; x < 1150; x += 3) {
        final px = out.getPixel(x, y);
        final lum = (px.r.toInt() + px.g.toInt() + px.b.toInt()) ~/ 3;
        if (lum > whitest) whitest = lum;
      }
    }
    expect(whitest, lessThan(200));
    expect(countWhite(out, 760, 870, 20, 220), 0);
  });

  test('teks saja 1200x900: tidak ada putih tersisa', () {
    final before = buildScene();
    const mask = EraseMask([
      EraseStroke([0.51, 0.77, 0.96, 0.77], 0.03),
      EraseStroke([0.51, 0.83, 0.96, 0.83], 0.03),
      EraseStroke([0.51, 0.89, 0.96, 0.89], 0.03),
    ]);
    final out = img.decodeImage(
        EraseEngine.erase(before, 'foto.jpg', mask).bytes)!;
    expect(countWhite(out, 750, 800, 700, 1100), 0);
  });

  test('teks + logo 1200x900: tidak ada putih tersisa', () {
    final before = buildScene();
    const mask = EraseMask([
      EraseStroke([0.51, 0.77, 0.96, 0.77], 0.03),
      EraseStroke([0.51, 0.83, 0.96, 0.83], 0.03),
      EraseStroke([0.51, 0.89, 0.96, 0.89], 0.03),
      EraseStroke([0.015, 0.84, 0.185, 0.84], 0.04),
      EraseStroke([0.015, 0.90, 0.185, 0.90], 0.04),
      EraseStroke([0.015, 0.96, 0.185, 0.96], 0.04),
    ]);
    final out = img.decodeImage(
        EraseEngine.erase(before, 'foto.jpg', mask).bytes)!;
    expect(countWhite(out, 750, 800, 700, 1100), 0);
    expect(countWhite(out, 760, 870, 20, 220), 0);
  });
}
