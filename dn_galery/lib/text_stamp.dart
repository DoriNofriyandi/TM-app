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

  TextStamp({
    required this.text,
    required this.centerX,
    required this.centerY,
    required this.heightFraction,
    this.color = 0xFFFFFFFF,
    this.bold = true,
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
TextStyle textStampStyle(TextStamp stamp, double fontSize) {
  final color = Color(stamp.color);
  final light = color.computeLuminance() > 0.5;
  final shadowColor = light ? const Color(0x99000000) : const Color(0x99FFFFFF);
  final offset = (fontSize * 0.035).clamp(1.0, 6.0).toDouble();
  return TextStyle(
    fontFamily: 'Inter',
    fontSize: fontSize,
    fontWeight: stamp.bold ? FontWeight.w700 : FontWeight.w400,
    color: color,
    height: 1.0,
    shadows: [
      Shadow(
        color: shadowColor,
        offset: Offset(offset, offset),
        blurRadius: offset * 1.5,
      ),
    ],
  );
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
  final painter = TextPainter(
    text: TextSpan(text: text, style: textStampStyle(stamp, fontSize)),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  // Ruang untuk bayangan di tepi teks.
  const pad = 8.0;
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
