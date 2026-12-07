// Deteksi angka/tulisan otomatis di foto memakai ML Kit Text
// Recognition (on-device, offline). Dipakai tombol "Deteksi Angka
// Otomatis" di layar Hapus / Ganti Tulisan: hasil deteksi berupa
// daftar angka + kotak posisinya, user tinggal memilih salah satu.
import 'dart:ui' as ui;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Satu angka/teks pendek hasil deteksi. [box] dalam piksel foto.
class ScannedNumber {
  final String text;
  final ui.Rect box;

  const ScannedNumber(this.text, this.box);
}

/// Deteksi angka di [path] (foto). Mengembalikan daftar kandidat
/// angka, urut atas→bawah lalu kiri→kanan. Hasil ganda (baris dan
/// elemen yang sama) dibuang.
///
/// Angka pendek (<= 24 karakter) yang mengandung digit dianggap
/// kandidat; teks panjang (judul, alamat) dilewati.
Future<List<ScannedNumber>> scanNumbers(String path) async {
  final recognizer = TextRecognizer();
  try {
    final recognized = await recognizer.processImage(
      InputImage.fromFilePath(path),
    );
    final found = <ScannedNumber>[];
    for (final block in recognized.blocks) {
      for (final line in block.lines) {
        if (_isCandidate(line.text)) {
          _addUnique(found, ScannedNumber(line.text.trim(), line.boundingBox));
        } else {
          // Baris campuran (mis. "METER 37.06"): ambil elemen yang
          // berupa angka saja.
          for (final element in line.elements) {
            if (_isCandidate(element.text)) {
              _addUnique(
                found,
                ScannedNumber(element.text.trim(), element.boundingBox),
              );
            }
          }
        }
      }
    }
    found.sort((a, b) {
      final dy = a.box.top.compareTo(b.box.top);
      if (dy != 0) return dy;
      return a.box.left.compareTo(b.box.left);
    });
    return found;
  } finally {
    await recognizer.close();
  }
}

bool _isCandidate(String raw) {
  final text = raw.trim();
  if (text.isEmpty || text.length > 24) return false;
  if (!RegExp(r'\d').hasMatch(text)) return false;
  return RegExp(r'^[0-9.,:/\-\s]+$').hasMatch(text);
}

/// Buang hasil deteksi yang kotaknya hampir sama dengan yang sudah
/// ada (ML Kit kadang mengembalikan baris dan elemen yang sama).
void _addUnique(List<ScannedNumber> found, ScannedNumber item) {
  for (final existing in found) {
    if (existing.text == item.text) {
      final a = existing.box;
      final b = item.box;
      final overlapW =
          (a.right < b.right ? a.right : b.right) -
          (a.left > b.left ? a.left : b.left);
      final overlapH =
          (a.bottom < b.bottom ? a.bottom : b.bottom) -
          (a.top > b.top ? a.top : b.top);
      if (overlapW > 0 && overlapH > 0) return;
    }
  }
  found.add(item);
}
