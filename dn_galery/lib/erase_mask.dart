// Model masker "Hapus Tulisan": coretan/kuas user + blok/kolom di atas foto.
//
// Semua koordinat disimpan RELATIF (0..1 terhadap lebar/tinggi foto)
// supaya satu masker yang sama bisa dipakai ulang untuk foto lain
// dalam satu album (mode batch) — stempel kamera GPS selalu duduk di
// tempat yang sama di semua foto, walau resolusinya beda.
//
// Rasterisasi ke bitmap masker penuh-resolusi dilakukan di
// [EraseMask.rasterize] — dipakai mesin inpaint di isolate.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Satu coretan: rangkaian titik (relatif 0..1) + radius kuas
/// (relatif terhadap LEBAR foto — supaya kuas yang sama terasa sama
/// di foto 4000 px maupun 2000 px).
class EraseStroke {
  /// Titik-titik coretan, diratakan [x0, y0, x1, y1, ...] (relatif).
  final List<double> points;

  /// Radius kuas relatif terhadap lebar foto (mis. 0.01 = 1% lebar).
  final double radius;

  const EraseStroke(this.points, this.radius);

  bool get isEmpty => points.length < 2;
}

/// Satu blok/kolom persegi (relatif 0..1) — dipakai mode Blok supaya
/// area tulisan bisa dipilih dan digeser tanpa harus mencoret.
class EraseBlock {
  /// Sisi kiri atas + ukuran, semuanya relatif terhadap foto (0..1).
  final double left;
  final double top;
  final double width;
  final double height;

  const EraseBlock(this.left, this.top, this.width, this.height);

  bool get isEmpty => width <= 0 || height <= 0;
}

/// Kumpulan coretan + blok = masker untuk satu foto (atau satu album).
class EraseMask {
  final List<EraseStroke> strokes;
  final List<EraseBlock> blocks;

  const EraseMask(this.strokes, {this.blocks = const []});

  const EraseMask.empty() : strokes = const [], blocks = const [];

  bool get isEmpty =>
      strokes.every((s) => s.isEmpty) && blocks.every((b) => b.isEmpty);

  /// Rasterisasi coretan + blok menjadi bitmap masker [width] x
  /// [height] (1 = hapus, 0 = biarkan). Tiap segmen coretan digambar
  /// sebagai kapsul EKSAK (jarak titik-ke-segmen <= radius) — bukan
  /// lingkaran-lingkaran terpisah, supaya tepi kapsul tidak
  /// bergerigi. Gerigi 1-2 px di tepi kapsul bisa membiarkan piksel
  /// putih tulisan tak bermasker, lalu inpaint menganggapnya
  /// "diketahui" dan menyebarkan putih ke seluruh isian (bug
  /// ditemukan lewat visual QA 2026-12-06: 13.469 piksel terisi
  /// putih dari satu piksel putih tak bermasker di (801,839)).
  /// Radius ditambah 3 px supaya tepi tulisan yang anti-alias ikut
  /// tertutup (pengganti dilasi — sama hasilnya untuk kapsul).
  Uint8List rasterize(int width, int height) {
    final mask = Uint8List(width * height);
    for (final block in blocks) {
      if (block.isEmpty) continue;
      final minX = math.max(0, ((block.left * width) - 3).floor());
      final maxX = math.min(
        width - 1,
        ((block.left + block.width) * width + 3).ceil(),
      );
      final minY = math.max(0, ((block.top * height) - 3).floor());
      final maxY = math.min(
        height - 1,
        ((block.top + block.height) * height + 3).ceil(),
      );
      for (var y = minY; y <= maxY; y++) {
        final row = y * width;
        for (var x = minX; x <= maxX; x++) {
          mask[row + x] = 1;
        }
      }
    }
    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      final r = math.max(1.0, stroke.radius * width) + 3;
      final pts = stroke.points;
      if (pts.length == 2) {
        // Ketukan tanpa geser: satu titik.
        _capsule(
          mask,
          width,
          height,
          pts[0] * width,
          pts[1] * height,
          pts[0] * width,
          pts[1] * height,
          r,
        );
        continue;
      }
      for (var i = 2; i + 1 < pts.length; i += 2) {
        _capsule(
          mask,
          width,
          height,
          pts[i - 2] * width,
          pts[i - 1] * height,
          pts[i] * width,
          pts[i + 1] * height,
          r,
        );
      }
    }
    return mask;
  }

  /// Isi kapsul (segmen + tutup bulat) ke [mask]: piksel yang
  /// jarak pusatnya ke segmen <= [r] menjadi 1.
  static void _capsule(
    Uint8List mask,
    int width,
    int height,
    double x0,
    double y0,
    double x1,
    double y1,
    double r,
  ) {
    final minX = math.max(0, (math.min(x0, x1) - r).floor());
    final maxX = math.min(width - 1, (math.max(x0, x1) + r).ceil());
    final minY = math.max(0, (math.min(y0, y1) - r).floor());
    final maxY = math.min(height - 1, (math.max(y0, y1) + r).ceil());
    final dx = x1 - x0, dy = y1 - y0;
    final lenSq = dx * dx + dy * dy;
    final rSq = r * r;
    for (var y = minY; y <= maxY; y++) {
      for (var x = minX; x <= maxX; x++) {
        var t = 0.0;
        if (lenSq > 0) {
          t = ((x - x0) * dx + (y - y0) * dy) / lenSq;
          t = t.clamp(0.0, 1.0);
        }
        final px = x0 + t * dx, py = y0 + t * dy;
        final ddx = x - px, ddy = y - py;
        if (ddx * ddx + ddy * ddy <= rSq) mask[y * width + x] = 1;
      }
    }
  }
}

/// Hitung rect foto di dalam container bila ditampilkan dengan
/// BoxFit.contain (foto utuh, tanpa zoom) — dipakai layar coret
/// untuk memetakan titik layar ke koordinat relatif foto.
ui.Rect displayedRect(ui.Size container, ui.Size image) {
  if (image.width <= 0 || image.height <= 0) {
    return ui.Rect.fromLTWH(0, 0, container.width, container.height);
  }
  final scale = math.min(
    container.width / image.width,
    container.height / image.height,
  );
  final w = image.width * scale;
  final h = image.height * scale;
  return ui.Rect.fromLTWH(
    (container.width - w) / 2,
    (container.height - h) / 2,
    w,
    h,
  );
}

/// Petakan satu titik layar (di dalam container) ke koordinat relatif
/// foto (0..1). Titik di luar foto dijepit ke tepi terdekat.
ui.Offset screenToRelative(ui.Offset point, ui.Rect displayed) {
  final x = ((point.dx - displayed.left) / displayed.width).clamp(0.0, 1.0);
  final y = ((point.dy - displayed.top) / displayed.height).clamp(0.0, 1.0);
  return ui.Offset(x, y);
}

/// Petakan satu titik relatif foto (0..1) kembali ke titik layar.
ui.Offset relativeToScreen(ui.Offset relative, ui.Rect displayed) {
  return ui.Offset(
    displayed.left + relative.dx * displayed.width,
    displayed.top + relative.dy * displayed.height,
  );
}
