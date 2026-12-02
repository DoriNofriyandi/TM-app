// Tes unit Revisi W: pemisah ribuan saat mengetik nominal rupiah.
import 'package:flutter_test/flutter_test.dart';
import 'package:tm_app/rupiah_input.dart';

void main() {
  group('formatRupiahInputText (Revisi W)', () {
    test('2000000 dikelompokkan menjadi 2.000.000', () {
      expect(formatRupiahInputText('2000000'), '2.000.000');
    });

    test('680000 dikelompokkan menjadi 680.000', () {
      expect(formatRupiahInputText('680000'), '680.000');
    });

    test('angka kecil tampil tanpa titik', () {
      expect(formatRupiahInputText('500'), '500');
      expect(formatRupiahInputText('42'), '42');
      expect(formatRupiahInputText('0'), '0');
    });

    test('non-digit disaring sebelum dikelompokkan', () {
      expect(formatRupiahInputText('Rp 680.000'), '680.000');
      expect(formatRupiahInputText('2a0b0'), '200');
    });

    test('kosong tetap kosong', () {
      expect(formatRupiahInputText(''), '');
      expect(formatRupiahInputText('abc'), '');
    });
  });

  group('parseRupiahInput (Revisi W)', () {
    test('teks terformat kembali ke angka murni', () {
      expect(parseRupiahInput('2.000.000'), 2000000);
      expect(parseRupiahInput('680.000'), 680000);
      expect(parseRupiahInput('500'), 500);
    });

    test('kosong atau tanpa digit menghasilkan null', () {
      expect(parseRupiahInput(''), isNull);
      expect(parseRupiahInput('Rp '), isNull);
    });
  });

  group('RupiahInputFormatter (Revisi W)', () {
    final formatter = RupiahInputFormatter();

    test('mengetik 2000000 tampil 2.000.000 dengan kursor di akhir', () {
      final out = formatter.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(text: '2000000'),
      );
      expect(out.text, '2.000.000');
      expect(out.selection.baseOffset, out.text.length);
      expect(out.selection.extentOffset, out.text.length);
    });

    test('menambah digit mengelompokkan ulang dari nilai lama', () {
      final out = formatter.formatEditUpdate(
        const TextEditingValue(text: '680.000'),
        const TextEditingValue(text: '680.0000'),
      );
      expect(out.text, '6.800.000');
    });

    test('huruf yang ikut terketik disaring', () {
      final out = formatter.formatEditUpdate(
        const TextEditingValue(text: '680.000'),
        const TextEditingValue(text: '680.000x'),
      );
      expect(out.text, '680.000');
    });

    test('menghapus semua isi menghasilkan teks kosong', () {
      final out = formatter.formatEditUpdate(
        const TextEditingValue(text: '2.000.000'),
        const TextEditingValue(text: ''),
      );
      expect(out.text, '');
    });
  });
}
