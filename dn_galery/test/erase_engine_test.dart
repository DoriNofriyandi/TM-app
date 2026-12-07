// Test mesin inpaint "Hapus Tulisan": JPEG asli (dibangun sintetis)
// decode -> inpaint -> encode, lalu verifikasi piksel hasilnya.
import 'dart:math';
import 'dart:typed_data';

import 'package:dn_galery/erase_engine.dart';
import 'package:dn_galery/erase_mask.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Foto sintetis: latar hijau ber-noise + blok teks putih di bawah
/// (meniru stempel GPS) + kotak logo putih di kiri bawah.
Uint8List makeStampedPhoto({int width = 400, int height = 300}) {
  final photo = img.Image(width: width, height: height);
  final rng = Random(7);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      photo.setPixelRgb(
        x,
        y,
        30 + rng.nextInt(40),
        90 + rng.nextInt(70),
        20 + rng.nextInt(30),
      );
    }
  }
  // Blok teks putih kanan bawah.
  for (var y = 250; y < 275; y++) {
    for (var x = 200; x < 390; x++) {
      photo.setPixelRgb(x, y, 245, 245, 245);
    }
  }
  // Kotak logo putih kiri bawah.
  for (var y = 260; y < 290; y++) {
    for (var x = 10; x < 90; x++) {
      photo.setPixelRgb(x, y, 250, 250, 250);
    }
  }
  return Uint8List.fromList(img.encodeJpg(photo, quality: 92));
}

/// Luminansi maksimum di satu rect (0..255).
int maxLuminance(img.Image image, int x0, int y0, int x1, int y1) {
  var max = 0;
  for (var y = y0; y <= y1; y++) {
    for (var x = x0; x <= x1; x++) {
      final px = image.getPixel(x, y);
      final lum = (px.r.toInt() + px.g.toInt() + px.b.toInt()) ~/ 3;
      if (lum > max) max = lum;
    }
  }
  return max;
}

void main() {
  group('EraseEngine.erase', () {
    test('teks putih hilang, latar hijau kembali', () {
      final bytes = makeStampedPhoto();
      // Masker menutupi blok teks (relatif terhadap foto).
      const mask = EraseMask([
        EraseStroke([0.5, 0.83, 0.975, 0.83], 0.03),
        EraseStroke([0.5, 0.88, 0.975, 0.88], 0.03),
        EraseStroke([0.5, 0.92, 0.975, 0.92], 0.03),
      ]);
      final result = EraseEngine.erase(bytes, 'foto.jpg', mask);
      expect(result.fileName, 'foto.jpg');
      final out = img.decodeImage(result.bytes)!;
      expect(out.width, 400);
      expect(out.height, 300);
      // Blok teks (250-275) tidak lagi putih.
      expect(maxLuminance(out, 210, 252, 380, 272), lessThan(200));
      // Latar hijau di atas blok teks tidak berubah drastis.
      expect(maxLuminance(out, 50, 50, 150, 150), lessThan(200));
      // Kotak logo (tidak dimasker) tetap putih.
      expect(maxLuminance(out, 15, 265, 85, 285), greaterThan(230));
    });

    test('kotak logo besar ikut terhapus bila dimasker (hasil halus)', () {
      final bytes = makeStampedPhoto();
      const mask = EraseMask([
        EraseStroke([0.025, 0.87, 0.225, 0.87], 0.05),
        EraseStroke([0.025, 0.92, 0.225, 0.92], 0.05),
        EraseStroke([0.025, 0.96, 0.225, 0.96], 0.05),
      ]);
      final result = EraseEngine.erase(bytes, 'foto.jpg', mask);
      final out = img.decodeImage(result.bytes)!;
      expect(maxLuminance(out, 15, 265, 85, 285), lessThan(200));
    });

    test('eraseInIsolate memberi hasil yang sama', () async {
      final bytes = makeStampedPhoto();
      const mask = EraseMask([
        EraseStroke([0.5, 0.83, 0.975, 0.83], 0.03),
        EraseStroke([0.5, 0.88, 0.975, 0.88], 0.03),
      ]);
      final result = await EraseEngine.eraseInIsolate(bytes, 'foto.jpg', mask);
      final out = img.decodeImage(result.bytes)!;
      expect(maxLuminance(out, 210, 252, 380, 272), lessThan(200));
    });

    test('blok/kolom menghapus teks, area lain tetap utuh', () {
      final bytes = makeStampedPhoto();
      // Blok/kolom menutupi blok teks kanan bawah.
      const mask = EraseMask([], blocks: [EraseBlock(0.49, 0.80, 0.49, 0.17)]);
      final result = EraseEngine.erase(bytes, 'foto.jpg', mask);
      final out = img.decodeImage(result.bytes)!;
      expect(maxLuminance(out, 210, 252, 380, 272), lessThan(200));
      // Kotak logo (tidak termasuk blok) tetap putih.
      expect(maxLuminance(out, 15, 265, 85, 285), greaterThan(230));
    });

    test('isian mempertahankan tekstur asli, bukan rata-rata kabur', () {
      // Latar kotak-kotak 2 warna (meniru tekstur/noise foto). Tulisan
      // putih tipis di tengah. Inpaint lama (rata-rata 4 tetangga)
      // menghasilkan warna seragam (blur); yang baru menyalin piksel
      // asli terdekat sehingga pola kotak tetap tajam.
      const w = 200, h = 100;
      final photo = img.Image(width: w, height: h);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final dark = (x + y).isEven;
          photo.setPixelRgb(
            x,
            y,
            dark ? 0 : 60,
            dark ? 100 : 160,
            dark ? 0 : 20,
          );
        }
      }
      // Tulisan putih horizontal tebal 5 px.
      for (var y = 48; y < 53; y++) {
        for (var x = 20; x < 180; x++) {
          photo.setPixelRgb(x, y, 245, 245, 245);
        }
      }
      // PNG: tanpa noise kompresi JPEG.
      final bytes = Uint8List.fromList(img.encodePng(photo));
      const mask = EraseMask([
        EraseStroke([0.1, 0.5, 0.9, 0.5], 0.02),
      ]);
      final out = img.decodeImage(
        EraseEngine.erase(bytes, 'foto.png', mask).bytes,
      )!;
      var darkCount = 0, lightCount = 0;
      for (var y = 50; y <= 51; y++) {
        for (var x = 40; x < 160; x++) {
          final r = out.getPixel(x, y).r.toInt();
          if (r < 20) {
            darkCount++;
          } else if (r > 40) {
            lightCount++;
          }
        }
      }
      expect(darkCount, greaterThan(30), reason: 'pola gelap hilang (blur)');
      expect(lightCount, greaterThan(30), reason: 'pola terang hilang (blur)');
      // Tidak ada sisa putih tulisan.
      expect(maxLuminance(out, 20, 48, 180, 52), lessThan(200));
    });

    test('warna teks saran mengikuti tulisan asli (putih di latar gelap)', () {
      const w = 200, h = 100;
      final photo = img.Image(width: w, height: h);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          photo.setPixelRgb(x, y, 20, 30, 25); // latar gelap
        }
      }
      // Angka putih (mayoritas area tetap latar).
      for (var y = 42; y < 58; y++) {
        for (var x = 60; x < 140; x++) {
          if ((x ~/ 8 + y ~/ 8).isEven) {
            photo.setPixelRgb(x, y, 245, 245, 245);
          }
        }
      }
      final result = EraseEngine.erase(
        Uint8List.fromList(img.encodePng(photo)),
        'foto.png',
        const EraseMask([], blocks: [EraseBlock(0.25, 0.35, 0.5, 0.3)]),
      );
      final color = result.suggestedTextColor;
      expect((color >> 16) & 0xFF, greaterThan(200));
      expect((color >> 8) & 0xFF, greaterThan(200));
      expect(color & 0xFF, greaterThan(200));
    });

    test('warna teks saran hitam untuk angka di kertas terang', () {
      const w = 200, h = 100;
      final photo = img.Image(width: w, height: h);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          photo.setPixelRgb(x, y, 245, 245, 240); // kertas terang
        }
      }
      // Angka hitam.
      for (var y = 42; y < 58; y++) {
        for (var x = 60; x < 140; x++) {
          if ((x ~/ 8 + y ~/ 8).isEven) {
            photo.setPixelRgb(x, y, 15, 15, 15);
          }
        }
      }
      final result = EraseEngine.erase(
        Uint8List.fromList(img.encodePng(photo)),
        'foto.png',
        const EraseMask([], blocks: [EraseBlock(0.25, 0.35, 0.5, 0.3)]),
      );
      final color = result.suggestedTextColor;
      expect((color >> 16) & 0xFF, lessThan(60));
      expect((color >> 8) & 0xFF, lessThan(60));
      expect(color & 0xFF, lessThan(60));
    });

    test('masker kosong melempar StateError', () {
      expect(
        () => EraseEngine.erase(
          makeStampedPhoto(),
          'foto.jpg',
          const EraseMask.empty(),
        ),
        throwsStateError,
      );
    });

    test('byte bukan gambar melempar StateError', () {
      expect(
        () => EraseEngine.erase(
          Uint8List.fromList([1, 2, 3, 4, 5]),
          'foto.jpg',
          const EraseMask([
            EraseStroke([0.1, 0.1, 0.9, 0.1], 0.02),
          ]),
        ),
        throwsStateError,
      );
    });

    test('input PNG tetap PNG dengan nama sama', () {
      final photo = img.Image(width: 100, height: 80);
      for (var y = 0; y < 80; y++) {
        for (var x = 0; x < 100; x++) {
          photo.setPixelRgb(x, y, 40, 120, 40);
        }
      }
      for (var y = 60; y < 75; y++) {
        for (var x = 50; x < 95; x++) {
          photo.setPixelRgb(x, y, 250, 250, 250);
        }
      }
      final png = Uint8List.fromList(img.encodePng(photo));
      const mask = EraseMask([
        EraseStroke([0.5, 0.75, 0.95, 0.75], 0.03),
        EraseStroke([0.5, 0.83, 0.95, 0.83], 0.03),
        EraseStroke([0.5, 0.91, 0.95, 0.91], 0.03),
      ]);
      final result = EraseEngine.erase(png, 'foto.png', mask);
      expect(result.fileName, 'foto.png');
      // Magic byte PNG.
      expect(result.bytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
      final out = img.decodeImage(result.bytes)!;
      expect(maxLuminance(out, 55, 62, 90, 73), lessThan(200));
    });

    test('input WebP jadi JPEG dengan nama .jpg', () {
      final photo = img.Image(width: 100, height: 80);
      for (var y = 0; y < 80; y++) {
        for (var x = 0; x < 100; x++) {
          photo.setPixelRgb(x, y, 40, 120, 40);
        }
      }
      for (var y = 60; y < 75; y++) {
        for (var x = 50; x < 95; x++) {
          photo.setPixelRgb(x, y, 250, 250, 250);
        }
      }
      final webp = Uint8List.fromList(img.WebPEncoder().encode(photo));
      const mask = EraseMask([
        EraseStroke([0.5, 0.75, 0.95, 0.75], 0.03),
        EraseStroke([0.5, 0.83, 0.95, 0.83], 0.03),
        EraseStroke([0.5, 0.91, 0.95, 0.91], 0.03),
      ]);
      final result = EraseEngine.erase(webp, 'foto.webp', mask);
      expect(result.fileName, 'foto.jpg');
      // Magic byte JPEG.
      expect(result.bytes.sublist(0, 2), [0xFF, 0xD8]);
    });
  });
}
