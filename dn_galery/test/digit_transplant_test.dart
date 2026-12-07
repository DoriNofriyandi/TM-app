// Tes "transplant angka": glyph asli dipotong dari foto, disusun ulang
// menjadi angka baru, dan karakter yang tidak ada diganti glyph font.
import 'dart:typed_data';

import 'package:dn_galery/digit_transplant.dart';
import 'package:dn_galery/erase_engine.dart';
import 'package:dn_galery/erase_mask.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Foto uji: latar gelap (seperti layar meteran) + angka terang.
img.Image makeMeterPhoto() {
  const w = 240, h = 100;
  final photo = img.Image(width: w, height: h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      photo.setPixelRgb(x, y, 24 + (x % 5), 44, 32);
    }
  }
  img.drawString(
    photo,
    '37.06',
    font: img.arial24,
    x: 28,
    y: 34,
    color: img.ColorRgb8(242, 246, 240),
  );
  return photo;
}

const box = (left: 20, top: 28, right: 212, bottom: 70);

EraseMask maskForBox() => const EraseMask(
  [],
  blocks: [EraseBlock(20 / 240, 28 / 100, 192 / 240, 42 / 100)],
);

void main() {
  test('normalizeNumberText menerima angka dan menolak teks', () {
    expect(normalizeNumberText(' 37.06 '), '37.06');
    expect(normalizeNumberText('12:34'), '12:34');
    expect(normalizeNumberText('METER 37'), isNull);
    expect(normalizeNumberText('...'), isNull);
    expect(normalizeNumberText(''), isNull);
  });

  test('extractGlyphs memotong tiap digit asli + metrik tata letak', () {
    final original = makeMeterPhoto();
    final mask = maskForBox();
    final erased = EraseEngine.erase(
      Uint8List.fromList(img.encodePng(original)),
      'meter.png',
      mask,
    );
    final set = extractGlyphs(
      original: original,
      erased: img.decodePng(erased.bytes)!,
      originalText: '37.06',
      left: box.left,
      top: box.top,
      right: box.right,
      bottom: box.bottom,
    );
    expect(set, isNotNull, reason: 'segmentasi harus berhasil');
    expect(set!.glyphs.keys.toSet(), {'3', '7', '.', '0', '6'});
    expect(set.digitHeight, inInclusiveRange(10, 26));
    expect(set.baselineAbs, inInclusiveRange(box.top + 10, box.bottom));
    expect(set.pitch, greaterThan(set.digitHeight));
    // Glyph asli membawa alpha (bukan kotak penuh).
    final three = set.glyphs['3']!;
    expect(three.image.numChannels, 4);
    var transparent = 0;
    for (var y = 0; y < three.height; y++) {
      for (var x = 0; x < three.width; x++) {
        if (three.image.getPixel(x, y).a == 0) transparent++;
      }
    }
    expect(transparent, greaterThan(0));
  });

  test('extractGlyphs menolak bila jumlah huruf tidak cocok', () {
    final original = makeMeterPhoto();
    final erased = EraseEngine.erase(
      Uint8List.fromList(img.encodePng(original)),
      'meter.png',
      maskForBox(),
    );
    final set = extractGlyphs(
      original: original,
      erased: img.decodePng(erased.bytes)!,
      originalText: '37.0',
      left: box.left,
      top: box.top,
      right: box.right,
      bottom: box.bottom,
    );
    expect(set, isNull);
  });

  test('replaceNumberInIsolate: digit lama dipakai ulang, digit baru '
      'digambar dari glyph font', () async {
    final original = makeMeterPhoto();
    final originalBytes = Uint8List.fromList(img.encodePng(original));
    final erased = EraseEngine.erase(originalBytes, 'meter.png', maskForBox());
    // Glyph pengganti '8' (putih) — disederhanakan jadi balok.
    final fallback = img.Image(width: 18, height: 40, numChannels: 4);
    for (var y = 4; y < 36; y++) {
      for (var x = 3; x < 15; x++) {
        fallback.setPixelRgba(x, y, 245, 245, 245, 255);
      }
    }
    final result = await EraseEngine.replaceNumberInIsolate(
      base: erased,
      originalBytes: originalBytes,
      originalText: '37.06',
      newText: '37.08',
      left: box.left,
      top: box.top,
      right: box.right,
      bottom: box.bottom,
      centerX: (box.left + box.right) / 2,
      centerY: (box.top + box.bottom) / 2,
      fallbackPngs: {'8': Uint8List.fromList(img.encodePng(fallback))},
    );
    expect(result, isNotNull);
    final out = img.decodePng(result!.bytes)!;
    expect(out.width, 240);
    expect(out.height, 100);

    int bright(int x0, int y0, int x1, int y1) {
      var n = 0;
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final p = out.getPixel(x, y);
          final lum = p.r * 0.299 + p.g * 0.587 + p.b * 0.114;
          if (lum > 130) n++;
        }
      }
      return n;
    }

    // Dua digit pertama disalin dari glyph asli.
    expect(bright(28, 34, 90, 66), greaterThan(40));
    // Digit terakhir berasal dari glyph font pengganti.
    expect(bright(150, 34, 212, 66), greaterThan(40));
    // Latar di luar area angka tetap gelap (tidak ada tambalan terang).
    expect(bright(0, 0, 24, 24), lessThan(3));
  });

  test('replaceNumberInIsolate mengembalikan null bila teks asli tidak '
      'cocok (pemanggil pakai teks biasa)', () async {
    final original = makeMeterPhoto();
    final originalBytes = Uint8List.fromList(img.encodePng(original));
    final erased = EraseEngine.erase(originalBytes, 'meter.png', maskForBox());
    final result = await EraseEngine.replaceNumberInIsolate(
      base: erased,
      originalBytes: originalBytes,
      originalText: '99.999',
      newText: '37.08',
      left: box.left,
      top: box.top,
      right: box.right,
      bottom: box.bottom,
      centerX: 120,
      centerY: 50,
      fallbackPngs: const {},
    );
    expect(result, isNull);
  });
}
