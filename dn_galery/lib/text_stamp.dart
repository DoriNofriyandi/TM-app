// Teks pengganti untuk fitur "Ganti Angka/Teks" di layar Hapus Tulisan.
//
// Alur: user menandai angka lama (kuas/blok) -> Terapkan (inpaint) ->
// tombol "Tambah Angka/Teks" -> teks baru ditempel di atas foto,
// bisa digeser, diatur ukuran/warna/ketebalannya -> Simpan.
//
// Ukuran huruf disimpan RELATIF terhadap tinggi foto supaya pratinjau
// di layar dan hasil akhir (resolusi penuh) selalu sama. Teks dirender
// lewat Flutter (Canvas -> PNG transparan) agar hasilnya halus dan
// memakai font Inter yang sama dengan aplikasi, lalu ditempel ke foto
// di isolate oleh EraseEngine.addTextInIsolate.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Satu teks pengganti di atas foto. Koordinat & ukuran relatif (0..1).
class TextStamp {
  /// Isi teks (mis. "37.06").
  String text;

  /// Titik tengah teks, relatif terhadap lebar/tinggi foto.
  double centerX;
  double centerY;

  /// Ukuran huruf relatif terhadap TINGGI foto.
  /// 0.05 = 5% tinggi foto (mis. 150 px pada foto 3000 px).
  double heightFraction;

  /// Warna teks, format ARGB (0xAARRGGBB).
  int color;

  /// Teks tebal.
  bool bold;

  /// Pakai huruf monospace (cocok untuk digit meteran/angka yang
  /// lebarnya seragam). Bila false memakai Inter.
  bool mono;

  TextStamp({
    required this.text,
    required this.centerX,
    required this.centerY,
    required this.heightFraction,
    this.color = 0xFFFFFFFF,
    this.bold = true,
    this.mono = false,
  });

  bool get isEmpty => text.trim().isEmpty;
}

/// Hasil render teks: PNG transparan + ukuran pikselnya.
class RenderedStamp {
  final Uint8List bytes;
  final int width;
  final int height;

  const RenderedStamp(this.bytes, this.width, this.height);
}

/// Gaya teks yang dipakai PRATINJAU dan HASIL AKHIR — satu sumber
/// supaya yang terlihat di layar sama dengan yang tersimpan.
/// Teks terang diberi bayangan gelap (dan sebaliknya) agar tetap
/// terbaca di atas latar apa pun, seperti angka pada foto asli.
TextStyle textStampStyle(
  TextStamp stamp,
  double fontSize, {
  bool shadow = true,
}) {
  final color = Color(stamp.color);
  final light = color.computeLuminance() > 0.5;
  final shadowColor = light ? const Color(0x99000000) : const Color(0x99FFFFFF);
  final offset = (fontSize * 0.035).clamp(1.0, 6.0).toDouble();
  return TextStyle(
    fontFamily: stamp.mono ? 'monospace' : 'Inter',
    fontSize: fontSize,
    fontWeight: stamp.bold ? FontWeight.w700 : FontWeight.w400,
    color: color,
    height: 1.0,
    shadows: shadow
        ? [
            Shadow(
              color: shadowColor,
              offset: Offset(offset, offset),
              blurRadius: offset * 1.5,
            ),
          ]
        : null,
  );
}

/// Hitung ukuran huruf agar teks pas di dalam [bounds] (relatif foto):
/// lebar maksimal ~92% dan tinggi maksimal ~85% area. Dipakai saat
/// teks baru dipasang supaya otomatis mendekati ukuran angka lama;
/// user tetap bisa menggeser slider setelahnya.
double fitTextHeightFraction(
  TextStamp stamp,
  int imageWidth,
  int imageHeight,
  Rect bounds,
) {
  if (imageWidth <= 0 || imageHeight <= 0) return stamp.heightFraction;
  const probe = 100.0;
  final painter = TextPainter(
    text: TextSpan(
      text: stamp.text.trim().isEmpty ? '0' : stamp.text.trim(),
      style: textStampStyle(stamp, probe),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final targetW = bounds.width * imageWidth * 0.92;
  final targetH = bounds.height * imageHeight * 0.85;
  final byWidth = painter.width <= 0 ? probe : probe * targetW / painter.width;
  final byHeight = painter.height <= 0
      ? probe
      : probe * targetH / painter.height;
  final fontSize = byWidth < byHeight ? byWidth : byHeight;
  return (fontSize / imageHeight).clamp(0.008, 0.15).toDouble();
}

/// Render [stamp] menjadi PNG transparan berukuran piksel foto asli.
/// [imageWidth]/[imageHeight] = resolusi foto (bukan ukuran layar).
/// Kembalikan null bila teks kosong / ukuran tidak valid.
Future<RenderedStamp?> renderTextStampPng(
  TextStamp stamp,
  int imageWidth,
  int imageHeight,
) async {
  final text = stamp.text.trim();
  if (text.isEmpty || imageWidth <= 0 || imageHeight <= 0) return null;

  final fontSize = (stamp.heightFraction * imageHeight)
      .clamp(4.0, imageHeight * 0.5)
      .toDouble();
  return _paintPng(
    TextSpan(text: text, style: textStampStyle(stamp, fontSize)),
  );
}

/// Render SATU karakter (untuk glyph pengganti pada "transplant
/// angka") pada ukuran besar, tanpa bayangan. Nanti di isolate PNG ini
/// diskalakan ke tinggi digit asli, jadi resolusinya tetap tajam.
Future<Uint8List?> renderCharPng(
  TextStamp stamp,
  String ch, {
  double fontSize = 160,
}) async {
  if (ch.trim().isEmpty) return null;
  final rendered = await _paintPng(
    TextSpan(text: ch, style: textStampStyle(stamp, fontSize, shadow: false)),
  );
  return rendered?.bytes;
}

Future<RenderedStamp?> _paintPng(InlineSpan span) async {
  final painter = TextPainter(
    text: span,
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  if (painter.width <= 0 || painter.height <= 0) return null;

  const pad = 6.0;
  final width = (painter.width + pad * 2).ceil().clamp(1, 1 << 20);
  final height = (painter.height + pad * 2).ceil().clamp(1, 1 << 20);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  painter.paint(canvas, const Offset(pad, pad));
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();
  if (data == null) return null;
  return RenderedStamp(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    width,
    height,
  );
}
