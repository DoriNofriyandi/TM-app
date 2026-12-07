// "Transplant angka": alih-alih menggambar angka baru dengan font
// aplikasi (yang hampir pasti beda bentuk), ambil GLYPH ASLI dari foto
// — potongan piksel tiap digit beserta anti-alias dan warnanya — lalu
// susun ulang angka baru dari potongan itu. Digit yang tidak ada di
// angka lama (mis. 6 -> 8) baru digambar dengan font, diskalakan agar
// tinggi & posisinya sama.
//
// Kenapa ini penting: pada foto meteran/LCD, bentuk digit, ketebalan,
// glow, dan warna tiap digit adalah "sidik jari" perangkat. Menyalin
// piksel asli membuat hasil hampir tidak bisa dibedakan, sementara
// menggambar ulang selalu terlihat sebagai tempelan.
//
// Cara kerja:
//  1. Bandingkan foto ASLI dengan hasil hapus (inpaint) di area yang
//     ditandai. Selisih luminansi = tinta tulisan; hasil hapus dipakai
//     sebagai perkiraan latar LOKAL (jadi warna latar yang tidak rata
//     ikut diperhitungkan).
//  2. Hitung alpha tiap piksel dari selisih itu, lalu "unpremultiply"
//     warna supaya tepi anti-alias tidak terlihat gelap/berbayang.
//  3. Kelompokkan piksel menjadi huruf (connected component + gabung
//     komponen yang tumpang-tindih secara horizontal, mis. titik dua).
//  4. Cocokkan jumlah huruf dengan teks asli (hasil OCR / input user)
//     supaya tiap glyph punya label karakter yang benar.
//  5. Susun angka baru: glyph yang karakternya ada dipakai apa adanya;
//     sisanya digambar dari PNG font lalu diskalakan ke tinggi digit.
//
// Semua fungsi di sini murni (tanpa Flutter) supaya bisa diuji di VM
// dan dijalankan di isolate.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Satu glyph hasil potong: RGBA, latar transparan, sudah di-crop ke
/// kotak tinta (bukan kotak sel huruf).
class GlyphTemplate {
  final img.Image image;
  const GlyphTemplate(this.image);

  int get width => image.width;
  int get height => image.height;
}

/// Kumpulan glyph + metrik tata letak dari satu angka asli.
class GlyphSet {
  /// Karakter -> glyph asli (warna & anti-alias asli).
  final Map<String, GlyphTemplate> glyphs;

  /// Karakter -> lebar langkah (advance) dalam piksel, diambil dari
  /// jarak antarhuruf asli.
  final Map<String, double> advances;

  /// Garis dasar (baseline) dalam koordinat piksel foto.
  final int baselineAbs;

  /// Kotak area angka asli (piksel foto).
  final InkBox box;

  /// Tinggi tinta digit (piksel) — acuan untuk glyph pengganti.
  final int digitHeight;

  /// Jarak tengah-ke-tengah antardigit (piksel).
  final double pitch;

  const GlyphSet({
    required this.glyphs,
    required this.advances,
    required this.baselineAbs,
    required this.box,
    required this.digitHeight,
    required this.pitch,
  });
}

/// Buang spasi & normalisasi teks angka. Null bila bukan angka.
String? normalizeNumberText(String raw) {
  final text = raw.replaceAll(RegExp(r'\s+'), '');
  if (text.isEmpty) return null;
  if (!RegExp(r'^[0-9.,:/\-]+$').hasMatch(text)) return null;
  if (!RegExp(r'[0-9]').hasMatch(text)) return null;
  return text;
}

double _lum(int r, int g, int b) => r * 0.299 + g * 0.587 + b * 0.114;

/// Ekstrak glyph dari [original] memakai [erased] (hasil inpaint area
/// yang sama) sebagai perkiraan latar. Null bila segmentasi gagal
/// (mis. jumlah huruf tidak cocok dengan [originalText]).
GlyphSet? extractGlyphs({
  required img.Image original,
  required img.Image erased,
  required String originalText,
  required int left,
  required int top,
  required int right,
  required int bottom,
}) {
  final text = normalizeNumberText(originalText);
  if (text == null) return null;
  if (original.width != erased.width || original.height != erased.height) {
    return null;
  }
  final box = InkBox(
    left.clamp(0, original.width - 1),
    top.clamp(0, original.height - 1),
    right.clamp(1, original.width),
    bottom.clamp(1, original.height),
  );
  final bw = box.width, bh = box.height;
  if (bw < 8 || bh < 6) return null;
  final area = bw * bh;

  // ---- 1. alpha tiap piksel + statistik tinta ----
  final alpha = Uint8List(area);
  final origLum = Float32List(area);
  final bgLum = Float32List(area);
  var maxDiff = 0.0;
  for (var y = 0; y < bh; y++) {
    final sy = box.top + y;
    for (var x = 0; x < bw; x++) {
      final sx = box.left + x;
      final o = original.getPixel(sx, sy);
      final b = erased.getPixel(sx, sy);
      final lo = _lum(o.r.toInt(), o.g.toInt(), o.b.toInt());
      final lb = _lum(b.r.toInt(), b.g.toInt(), b.b.toInt());
      final i = y * bw + x;
      origLum[i] = lo;
      bgLum[i] = lb;
      final d = (lo - lb).abs();
      if (d > maxDiff) maxDiff = d;
    }
  }
  if (maxDiff < 18) return null;

  // Polaritas: tinta terang di latar gelap, atau sebaliknya.
  var signed = 0.0;
  final strong = <int>[];
  for (var i = 0; i < area; i++) {
    final d = origLum[i] - bgLum[i];
    if (d.abs() >= maxDiff * 0.45) {
      signed += d;
      strong.add(i);
    }
  }
  if (strong.length < 12) return null;
  final light = signed >= 0;

  // Tingkat acuan tinta (persentil ekstrem) dan warna tinta rata-rata.
  final sorted = [for (final i in strong) origLum[i]]..sort();
  final p = light ? sorted[(sorted.length * 0.93).floor()] : sorted[0];
  var fr = 0.0, fg = 0.0, fb = 0.0;
  var fcount = 0;
  for (final i in strong) {
    final v = origLum[i];
    final extreme = light ? v >= p - 4 : v <= p + 4;
    if (!extreme) continue;
    final sy = box.top + i ~/ bw, sx = box.left + i % bw;
    final px = original.getPixel(sx, sy);
    fr += px.r.toDouble();
    fg += px.g.toDouble();
    fb += px.b.toDouble();
    fcount++;
  }
  if (fcount == 0) return null;
  final fgLum = _lum(
    (fr / fcount).round(),
    (fg / fcount).round(),
    (fb / fcount).round(),
  );

  // Alpha dari selisih luminansi terhadap latar lokal; buang noise.
  const floor = 0.12;
  for (var i = 0; i < area; i++) {
    var a = light
        ? (origLum[i] - bgLum[i]) / math.max(12.0, fgLum - bgLum[i])
        : (bgLum[i] - origLum[i]) / math.max(12.0, bgLum[i] - fgLum);
    if (a <= floor) continue;
    a = (a - floor) / (1 - floor);
    if (a > 1) a = 1;
    alpha[i] = (a * 255).round();
  }

  // ---- 2. connected components (8 arah) ----
  const minAlpha = 56;
  final visited = Uint8List(area);
  final comps = <_Component>[];
  final stack = <int>[];
  for (var start = 0; start < area; start++) {
    if (visited[start] != 0 || alpha[start] < minAlpha) continue;
    var minX = bw, minY = bh, maxX = -1, maxY = -1, count = 0;
    stack
      ..clear()
      ..add(start);
    visited[start] = 1;
    while (stack.isNotEmpty) {
      final i = stack.removeLast();
      final x = i % bw, y = i ~/ bw;
      count++;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
      for (var dy = -1; dy <= 1; dy++) {
        final ny = y + dy;
        if (ny < 0 || ny >= bh) continue;
        for (var dx = -1; dx <= 1; dx++) {
          final nx = x + dx;
          if (nx < 0 || nx >= bw || (dx == 0 && dy == 0)) continue;
          final ni = ny * bw + nx;
          if (visited[ni] != 0 || alpha[ni] < minAlpha) continue;
          visited[ni] = 1;
          stack.add(ni);
        }
      }
    }
    if (count < math.max(3, (area * 0.0004).round())) continue;
    comps.add(_Component(minX, minY, maxX, maxY, count));
  }
  if (comps.isEmpty) return null;

  // ---- 3. gabungkan komponen yang satu huruf (., :, i) ----
  comps.sort((a, b) => a.minX.compareTo(b.minX));
  final groups = <_Component>[];
  for (final c in comps) {
    _Component? match;
    for (final g in groups.reversed) {
      final overlap = math.min(g.maxX, c.maxX) - math.max(g.minX, c.minX) + 1;
      final narrower = math.min(g.width, c.width);
      if (overlap >= narrower * 0.6 &&
          c.minY - g.maxY <= math.max(3, bh * 0.25)) {
        match = g;
        break;
      }
    }
    if (match == null) {
      groups.add(_Component(c.minX, c.minY, c.maxX, c.maxY, c.count));
    } else {
      match
        ..minX = math.min(match.minX, c.minX)
        ..minY = math.min(match.minY, c.minY)
        ..maxX = math.max(match.maxX, c.maxX)
        ..maxY = math.max(match.maxY, c.maxY)
        ..count += c.count;
    }
  }
  if (groups.length != text.length) return null;

  // ---- 4. potong tiap glyph (RGBA, alpha di-unpremultiply) ----
  final glyphs = <String, GlyphTemplate>{};
  for (var gi = 0; gi < groups.length; gi++) {
    final g = groups[gi];
    final ch = text[gi];
    if (glyphs.containsKey(ch)) continue;
    final gw = g.width, gh = g.height;
    final out = img.Image(width: gw, height: gh, numChannels: 4);
    for (var y = 0; y < gh; y++) {
      final sy = box.top + g.minY + y;
      for (var x = 0; x < gw; x++) {
        final sx = box.left + g.minX + x;
        final i = (g.minY + y) * bw + (g.minX + x);
        final a = alpha[i];
        if (a == 0) continue;
        final o = original.getPixel(sx, sy);
        final b = erased.getPixel(sx, sy);
        final af = a / 255.0;
        int un(double c, double bc) =>
            ((c - (1 - af) * bc) / af).round().clamp(0, 255);
        out.setPixelRgba(
          x,
          y,
          un(o.r.toDouble(), b.r.toDouble()),
          un(o.g.toDouble(), b.g.toDouble()),
          un(o.b.toDouble(), b.b.toDouble()),
          a,
        );
      }
    }
    glyphs[ch] = GlyphTemplate(out);
  }
  if (glyphs.isEmpty) return null;

  // ---- 5. metrik: baseline, tinggi digit, pitch ----
  final digitHeights = <int>[];
  var baseline = 0;
  for (var gi = 0; gi < groups.length; gi++) {
    final ch = text[gi];
    final glyph = glyphs[ch];
    if (glyph == null) continue;
    final bottom = box.top + groups[gi].maxY;
    if (bottom > baseline) baseline = bottom;
    if (RegExp(r'[0-9]').hasMatch(ch)) digitHeights.add(glyph.height);
  }
  if (digitHeights.isEmpty) {
    digitHeights.addAll(glyphs.values.map((g) => g.height));
  }
  digitHeights.sort();
  final digitHeight = digitHeights[digitHeights.length ~/ 2];

  final starts = <int>[];
  for (final g in groups) {
    starts.add(g.minX);
  }
  final gaps = <double>[];
  for (var i = 1; i < starts.length; i++) {
    final d = (starts[i] - starts[i - 1]).toDouble();
    if (d > digitHeight * 0.25) gaps.add(d);
  }
  gaps.sort();
  var pitch = gaps.isEmpty ? digitHeight * 1.25 : gaps[gaps.length ~/ 2];
  if (pitch < digitHeight * 1.02) pitch = digitHeight * 1.15;

  final advances = <String, double>{};
  for (var gi = 0; gi < groups.length; gi++) {
    final ch = text[gi];
    if (advances.containsKey(ch)) continue;
    final glyph = glyphs[ch]!;
    final punct = RegExp(r'[.,:;]').hasMatch(ch);
    advances[ch] = punct ? math.max(glyph.width + 1.0, pitch * 0.42) : pitch;
  }

  return GlyphSet(
    glyphs: glyphs,
    advances: advances,
    baselineAbs: baseline,
    box: box,
    digitHeight: digitHeight,
    pitch: pitch,
  );
}

/// Susun [newText] di atas [base] (foto yang sudah dihapus) memakai
/// glyph asli [glyphs]. [fallbacks] = PNG font per karakter untuk
/// karakter yang tidak ada di angka lama. [centerX]/[centerY] =
/// titik tengah teks (piksel foto) — mengikuti geseran user.
/// Kembalikan false bila tidak ada yang bisa digambar.
bool composeNumber({
  required img.Image base,
  required GlyphSet glyphs,
  required String newText,
  required Map<String, img.Image> fallbacks,
  required double centerX,
  required double centerY,
}) {
  final text = normalizeNumberText(newText);
  if (text == null) return false;

  // Lebar total (belum diskalakan).
  var total = 0.0;
  for (final ch in text.split('')) {
    final adv = glyphs.advances[ch];
    total +=
        adv ??
        (RegExp(r'[.,:;]').hasMatch(ch) ? glyphs.pitch * 0.45 : glyphs.pitch);
  }
  if (total <= 0) return false;

  final maxW = glyphs.box.width * 1.35;
  var scale = 1.0;
  if (total > maxW) scale = maxW / total;
  if (scale < 0.5) return false;

  final baseline = glyphs.baselineAbs + (centerY - glyphs.box.centerY).round();
  var x = centerX - total * scale / 2;

  final punct = RegExp(r'[.,:;]');
  for (final ch in text.split('')) {
    final adv =
        (glyphs.advances[ch] ??
            (punct.hasMatch(ch) ? glyphs.pitch * 0.45 : glyphs.pitch)) *
        scale;

    img.Image? piece;
    final known = glyphs.glyphs[ch];
    final isPunct = punct.hasMatch(ch);
    if (known != null) {
      final w = (known.width * scale).round().clamp(1, base.width);
      final h = (known.height * scale).round().clamp(1, base.height);
      piece = (w == known.width && h == known.height)
          ? known.image
          : img.copyResize(
              known.image,
              width: w,
              height: h,
              interpolation: img.Interpolation.cubic,
            );
    } else {
      final fb = fallbacks[ch];
      if (fb == null) {
        x += adv;
        continue;
      }
      final crop = _alphaBounds(fb);
      if (crop == null) {
        x += adv;
        continue;
      }
      final targetH =
          (isPunct
              ? math.max(2.0, glyphs.digitHeight * 0.30)
              : glyphs.digitHeight.toDouble()) *
          scale;
      final srcH = crop.height.toDouble();
      final targetW = math.max(1.0, crop.width * targetH / srcH);
      piece = img.copyResize(
        img.copyCrop(
          fb,
          x: crop.left,
          y: crop.top,
          width: crop.width,
          height: crop.height,
        ),
        width: targetW.round(),
        height: targetH.round(),
        interpolation: img.Interpolation.cubic,
      );
    }

    final dstX = (x + (adv - piece.width) / 2).round();
    final dstY = baseline - piece.height;
    img.compositeImage(
      base,
      piece,
      dstX: dstX.clamp(0, math.max(0, base.width - 1)),
      dstY: dstY.clamp(0, math.max(0, base.height - 1)),
    );
    x += adv;
  }
  return true;
}

/// Kotak terkecil yang memuat piksel tidak transparan.
InkBox? _alphaBounds(img.Image image) {
  var minX = image.width, minY = image.height, maxX = -1, maxY = -1;
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      if (image.getPixel(x, y).a < 16) continue;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
  }
  if (maxX < minX || maxY < minY) return null;
  return InkBox(minX, minY, maxX + 1, maxY + 1);
}

class _Component {
  int minX, minY, maxX, maxY, count;

  _Component(this.minX, this.minY, this.maxX, this.maxY, this.count);

  int get width => maxX - minX + 1;
  int get height => maxY - minY + 1;
}

/// Kotak sederhana (tanpa dart:ui agar bisa jalan di isolate murni).
class InkBox {
  final int left, top, right, bottom;

  const InkBox(this.left, this.top, this.right, this.bottom);

  int get width => right - left;
  int get height => bottom - top;
  double get centerX => (left + right) / 2;
  double get centerY => (top + bottom) / 2;
}
