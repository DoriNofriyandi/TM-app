import 'package:flutter/services.dart';

/// Revisi W — pemformat kolom nominal rupiah: saat mengetik, angka
/// otomatis diberi titik pemisah ribuan gaya Indonesia (mengetik
/// 2000000 tampil sebagai 2.000.000) supaya tidak terjadi kelebihan
/// digit saat input. Dipakai di SEMUA kolom isian nominal rupiah
/// aplikasi — dialog "Rupiah tagihan" pada Rincian Tagihan dan
/// "Biaya admin global" pada Pengaturan — agar konsisten.
///
/// Nilai yang disimpan tetap angka murni: uraian saat simpan memakai
/// [parseRupiahInput] yang membuang semua non-digit.
class RupiahInputFormatter extends TextInputFormatter {
  /// Batas digit agar nilai selalu muat di int dan masuk akal sebagai
  /// nominal rupiah (maks. 999 triliun); ketikan melewati batas ini
  /// diabaikan (nilai lama dipertahankan).
  static const int maxDigits = 15;

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    if (digits.length > maxDigits) return oldValue;
    final text = formatRupiahInputText(digits);
    // Kursor selalu di akhir teks — perilaku lazim kolom nominal.
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Memformat teks bebas menjadi tampilan nominal berkelompok: semua
/// non-digit dibuang, lalu digit dikelompokkan dengan "." per tiga
/// (gaya Indonesia). Teks tanpa digit menghasilkan '' — kosong tetap
/// kosong.
String formatRupiahInputText(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';
  final v = int.tryParse(digits);
  if (v == null) return '';
  return groupThousands(v);
}

/// Mengelompokkan angka dengan titik pemisah ribuan gaya Indonesia:
/// 2000000 → "2.000.000", 680000 → "680.000", 500 → "500".
String groupThousands(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// Menguraikan teks kolom nominal kembali ke angka murni ("2.000.000"
/// → 2000000). Menghasilkan null bila teks kosong/tanpa digit —
/// nominal dianggap tidak tersedia (perilaku Revisi R).
int? parseRupiahInput(String text) {
  final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return int.tryParse(digits);
}
