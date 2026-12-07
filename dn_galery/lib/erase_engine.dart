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
  /// Kualitas JPEG hasil (0-100). Dinaikkan dari 92 ke 95 supaya
  /// detail di luar area hapus tidak ikut terlihat kabur.
  static const int jpegQuality = 95;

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
    return _encode(image, fileName, quality);
  }

  /// Tempel teks pengganti (PNG transparan dari
  /// [renderTextStampPng]) ke foto hasil hapus, di isolate baru.
  /// [dstX]/[dstY] = pojok kiri atas teks dalam piksel foto.
  static Future<EraseResult> addTextInIsolate(
    EraseResult base,
    Uint8List stampPng,
    int dstX,
    int dstY,
  ) {
    return Isolate.run(() {
      final photo = img.decodeImage(base.bytes);
      final stamp = img.decodeImage(stampPng);
      if (photo == null || stamp == null) {
        throw StateError('Teks atau foto tidak bisa dibaca');
      }
      img.compositeImage(photo, stamp, dstX: dstX, dstY: dstY);
      return _encode(photo, base.fileName, jpegQuality);
    });
  }

  /// Encode ulang foto hasil edit: PNG tetap PNG; format lain jadi
  /// JPEG dengan nama .jpg (kecuali sudah .jpg/.jpeg).
  static EraseResult _encode(img.Image image, String fileName, int quality) {
    final ext = fileName.toLowerCase().split('.').lastOrNull ?? '';
    if (ext == 'png') {
      return EraseResult(Uint8List.fromList(img.encodePng(image)), fileName);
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
    return Isolate.run(() => erase(bytes, fileName, mask, quality: quality));
  }

  /// Isi piksel bermasker dengan warna dari piksel ASLI terdekat di
  /// tepi masker (multi-source BFS).
  ///
  /// Dulu isian memakai rata-rata 4 tetangga yang sudah terisi; cara
  /// itu menyebar rata sehingga tulisan hilang tapi bekasnya terlihat
  /// kabur/blur — keluhan user 2026-12-07. Sekarang tiap piksel
  /// menyalin warna piksel asli terdekat (bukan hasil rata-rata),
  /// jadi tekstur/noise foto di sekitar tulisan tetap tajam dan hasil
  /// lebih menyatu dengan foto aslinya. Untuk coretan tipis (teks/
  /// watermark) hasilnya bersih karena warna kiri-kanan tulisan
  /// memang latar aslinya.
  ///
  /// Berjalan di tempat pada [image]; [mask] dipakai habis
  /// (0 = sudah terisi).
  static void _inpaint(img.Image image, Uint8List mask) {
    final w = image.width, h = image.height;
    // Antrean BFS: pasangan (piksel tujuan, piksel sumber asli).
    // Dua list paralel — memori hanya sebesar area bermasker, bukan
    // sebesar seluruh foto (foto 12 MP perlu ~50 MB kalau memakai
    // array sumber penuh; di HP itu berisiko kehabisan memori).
    final queue = <int>[];
    final sources = <int>[];

    // Benih: piksel ASLI (mask==0) yang bersentuhan dengan masker.
    // Piksel inilah yang menyumbang warna ke area yang dihapus.
    for (var y = 0; y < h; y++) {
      final row = y * w;
      for (var x = 0; x < w; x++) {
        final i = row + x;
        if (mask[i] != 0) continue;
        final touchesMasked =
            (x > 0 && mask[i - 1] == 1) ||
            (x + 1 < w && mask[i + 1] == 1) ||
            (y > 0 && mask[i - w] == 1) ||
            (y + 1 < h && mask[i + w] == 1);
        if (!touchesMasked) continue;
        queue.add(i);
        sources.add(i);
      }
    }

    var head = 0;
    var lastSource = -1;
    var lastR = 0, lastG = 0, lastB = 0;
    while (head < queue.length) {
      final i = queue[head];
      final s = sources[head];
      head++;
      if (s != lastSource) {
        final px = image.getPixel(s % w, s ~/ w);
        lastR = px.r.toInt();
        lastG = px.g.toInt();
        lastB = px.b.toInt();
        lastSource = s;
      }
      final x = i % w, y = i ~/ w;

      // Isi tetangga bermasker; mask[j] langsung dinolkan supaya
      // tidak pernah dimasukkan dua kali (tidak perlu array queued).
      void fill(int j) {
        if (mask[j] != 1) return;
        mask[j] = 0;
        image.setPixelRgb(j % w, j ~/ w, lastR, lastG, lastB);
        queue.add(j);
        sources.add(s);
      }

      if (x > 0) fill(i - 1);
      if (x + 1 < w) fill(i + 1);
      if (y > 0) fill(i - w);
      if (y + 1 < h) fill(i + w);
    }
  }
}
