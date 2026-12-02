// Tes unit Revisi T: bagikan & impor template struk.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tm_app/models.dart';
import 'package:tm_app/template_share.dart';

void main() {
  group('encode/decode template (Revisi T)', () {
    test('roundtrip mempertahankan nama dan isi', () {
      const t = ReceiptTemplate(
        name: 'Struk PLN 58 mm',
        content: 'RINCIAN TAGIHAN\nNama: {{customer_name}}\n'
            'Total: {{total_amount}}',
      );
      final text = encodeTemplateShare(t);
      final decoded =
          decodeTemplateFile(fileName: 'template-tm-struk-pln-58-mm.json', text: text);
      expect(decoded.name, t.name);
      expect(decoded.content, t.content);
      expect(decoded.isDefault, isFalse);
    });

    test('berkas hasil encode memuat penanda aplikasi dan versi', () {
      final map = jsonDecode(encodeTemplateShare(
              const ReceiptTemplate(name: 'X', content: 'isi')))
          as Map<String, Object?>;
      expect(map['app'], kTemplateShareApp);
      expect(map['kind'], kTemplateShareKind);
      expect(map['version'], kTemplateShareVersion);
    });
  });

  group('validasi berkas impor', () {
    test('JSON tanpa penanda TM ditolak', () {
      expect(
        () => decodeTemplateFile(
          fileName: 'lain.json',
          text: jsonEncode({'name': 'X', 'content': 'isi'}),
        ),
        throwsFormatException,
      );
    });

    test('JSON rusak ditolak', () {
      expect(
        () => decodeTemplateFile(
            fileName: 'rusak.json', text: '{ini bukan json'),
        throwsFormatException,
      );
    });

    test('versi format lebih baru ditolak', () {
      final text = jsonEncode({
        'app': kTemplateShareApp,
        'kind': kTemplateShareKind,
        'version': kTemplateShareVersion + 1,
        'name': 'X',
        'content': 'isi',
      });
      expect(
        () => decodeTemplateFile(fileName: 'baru.json', text: text),
        throwsFormatException,
      );
    });

    test('nama kosong pada berkas ditolak', () {
      final text = jsonEncode({
        'app': kTemplateShareApp,
        'kind': kTemplateShareKind,
        'version': kTemplateShareVersion,
        'name': '  ',
        'content': 'isi',
      });
      expect(
        () => decodeTemplateFile(fileName: 'x.json', text: text),
        throwsFormatException,
      );
    });

    test('isi kosong pada berkas ditolak', () {
      final text = jsonEncode({
        'app': kTemplateShareApp,
        'kind': kTemplateShareKind,
        'version': kTemplateShareVersion,
        'name': 'X',
        'content': '   ',
      });
      expect(
        () => decodeTemplateFile(fileName: 'x.json', text: text),
        throwsFormatException,
      );
    });

    test('ekstensi tak didukung ditolak', () {
      expect(
        () => decodeTemplateFile(fileName: 'x.pdf', text: 'apa pun'),
        throwsFormatException,
      );
    });
  });

  group('berkas .txt polos', () {
    test('isi menjadi isi template, nama dari nama berkas', () {
      final t = decodeTemplateFile(
        fileName: 'Struk Toko Saya.txt',
        text: 'HALO {{customer_name}}\nTerima kasih',
      );
      expect(t.name, 'Struk Toko Saya');
      expect(t.content, 'HALO {{customer_name}}\nTerima kasih');
    });

    test('berkas teks kosong ditolak', () {
      expect(
        () => decodeTemplateFile(fileName: 'kosong.txt', text: '   '),
        throwsFormatException,
      );
    });
  });

  group('nama berkas bagikan', () {
    test('slug aman dari nama template', () {
      expect(templateShareFileName('Struk PLN 58 mm'),
          'template-tm-struk-pln-58-mm.json');
      expect(templateShareFileName('Aneh!! Nama (Baru)'),
          'template-tm-aneh-nama-baru.json');
      expect(templateShareFileName('!!!'), 'template-tm-template.json');
    });
  });

  group('nama unik hasil impor', () {
    test('nama baru dipakai apa adanya', () {
      expect(uniqueTemplateName('Baru', ['Lama']), 'Baru');
    });

    test('nama bentrok diberi akhiran (2), (3), ...', () {
      expect(uniqueTemplateName('Sama', ['Sama']), 'Sama (2)');
      expect(uniqueTemplateName('Sama', ['Sama', 'Sama (2)']), 'Sama (3)');
      // Tidak peka huruf besar/kecil.
      expect(uniqueTemplateName('sama', ['SAMA']), 'sama (2)');
    });
  });
}
