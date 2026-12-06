// Mesin "Hapus Tulisan": inpainting murni Dart (paket `image`) —
// GRATIS, offline, tanpa API key, tanpa internet.
//
// Rute yang DIPILIH dan alasannya (riset 2026-12-06):
//  - opencv_dart/dartcv4 DITOLAK: hook build-nya meng-compile OpenCV
//    DARI SOURCE saat build aplikasi (download ~100 MB + CMake) —
//    build di HP via Aluna hampir pasti gagal/kelewat lama.
//  - Model TFLite LaMa DITOLAK: jalan di 256/512 px lalu di-upscale
//    (melanggar syarat inpaint resolusi penuh) + aset model 15-40 MB.
//  - Isi diffusion BFS di sini: nol dependensi native, nol tambahan
//    ukuran APK, dan BISA DITES sungguhan di VM (JPEG asli decode ->
//    inpaint -> encode -> verifikasi piksel).
//
// Diukur (VM, foto sintetis 4000x3000, masker 4,8%): decode ~2,1 dtk,
// inpaint ~0,6 dtk, encode ~3,0 dtk — total ~6 dtk/foto (JIT; di HP
// AOT biasanya lebih cepat). Batch 400 foto berarti ~25-40 menit:
// dialog progres menampilkan foto ke-berapa yang sedang diproses dan
// bisa dibatalkan di antara foto. Satu foto diproses dalam satu
// waktu; isolate dibuang sesudahnya supaya memori kembali.
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'erase_mask.dart';

/// Hasil penghapusan satu foto.
class EraseResult {
  /// Byte foto hasil edit (JPEG, kecuali input PNG -> PNG).
  final Uint8List bytes;

  /// Nama file hasil. Sama dengan nama asli, kecuali input bukan
  /// JPEG/PNG (mis. WebP/GIF) — hasil JPEG memakai stem + '.jpg'.
  final String fileName;

  const EraseResult(this.bytes, this.fileName);
}

class EraseEngine {
  /// Kualitas JPEG hasil (0-100).
  static const int jpegQuality = 92;

  /// Hapus tulisan dari [bytes] foto memakai [mask] — di thread ini.
  /// Mengembalikan byte + nama file hasil. Lempar [StateError] bila
  /// byte bukan gambar yang bisa di-decode (mis. HEIC) atau masker
  /// kosong.
  static EraseResult erase(
    Uint8List bytes,
    String fileName,
    EraseMask mask, {
    int quality = jpegQuality,
  }) {
    if (mask.isEmpty) {
      throw StateError('Belum ada coretan untuk dihapus');
    }
    final image = img.decodeImage(bytes);
    if (image == null) {
      throw StateError(
        'Foto tidak bisa dibaca (format mungkin HEIC — belum didukung)',
      );
    }
    final w = image.width, h = image.height;
    final maskBytes = mask.rasterize(w, h);
    _inpaint(image, maskBytes);
    final ext = fileName.toLowerCase().split('.').lastOrNull ?? '';
    if (ext == 'png') {
      return EraseResult(
        Uint8List.fromList(img.encodePng(image)),
        fileName,
      );
    }
    final stem = fileName.contains('.')
        ? fileName.substring(0, fileName.lastIndexOf('.'))
        : fileName;
    return EraseResult(
      Uint8List.fromList(img.encodeJpg(image, quality: quality)),
      ext == 'jpg' || ext == 'jpeg' ? fileName : '$stem.jpg',
    );
  }

  /// Sama seperti [erase], tapi di isolate baru supaya UI tidak
  /// membeku. Isolate dibuang sesudahnya — memori gambar kembali.
  static Future<EraseResult> eraseInIsolate(
    Uint8List bytes,
    String fileName,
    EraseMask mask, {
    int quality = jpegQuality,
  }) {
    return Isolate.run(
      () => erase(bytes, fileName, mask, quality: quality),
    );
  }

  /// Isi diffusion BFS: piksel bermasker diisi gelombang demi
  /// gelombang dari tepi masker ke dalam; tiap piksel mengambil
  /// rata-rata tetangga-4 yang sudah diketahui. Berjalan di tempat
  /// pada [image]; [mask] dipakai habis (0 = sudah terisi).
  ///
  /// Untuk tulisan tipis di atas rumput/langit/dinding, isian halus
  /// ini terlihat bersih. Kotak logo besar yang solid akan terlihat
  /// seperti bercak halus (kasus jarang — diterima).
  static void _inpaint(img.Image image, Uint8List mask) {
    final w = image.width, h = image.height;
    final inQueue = Uint8List(w * h);
    final queue = <int>[];
    // Benih: piksel bermasker yang menyentuh piksel yang diketahui.
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if (mask[i] != 1) continue;
        final touchesKnown =
            (x > 0 && mask[i - 1] == 0) ||
            (x + 1 < w && mask[i + 1] == 0) ||
            (y > 0 && mask[i - w] == 0) ||
            (y + 1 < h && mask[i + w] == 0);
        if (touchesKnown) {
          queue.add(i);
          inQueue[i] = 1;
        }
      }
    }
    var head = 0;
    while (head < queue.length) {
      final i = queue[head++];
      final x = i % w, y = i ~/ w;
      var r = 0, g = 0, b = 0, n = 0;
      void consider(int j) {
        if (mask[j] == 0) {
          final px = image.getPixel(j % w, j ~/ w);
          r += px.r.toInt();
          g += px.g.toInt();
          b += px.b.toInt();
          n++;
        }
      }

      if (x > 0) consider(i - 1);
      if (x + 1 < w) consider(i + 1);
      if (y > 0) consider(i - w);
      if (y + 1 < h) consider(i + w);
      if (n > 0) {
        image.setPixelRgb(x, y, r ~/ n, g ~/ n, b ~/ n);
      }
      mask[i] = 0; // sekarang diketahui
      void push(int j) {
        if (mask[j] == 1 && inQueue[j] == 0) {
          queue.add(j);
          inQueue[j] = 1;
        }
      }

      if (x > 0) push(i - 1);
      if (x + 1 < w) push(i + 1);
      if (y > 0) push(i - w);
      if (y + 1 < h) push(i + w);
    }
  }
}
