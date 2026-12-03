import 'package:flutter_test/flutter_test.dart';
import 'package:tm_app/activation.dart';
import 'package:tm_app/admin_import.dart';

/// Fitur Kirim Excel (sisi TM): uraian kisi + pemetaan admin
/// menjadi baris impor — semantik sama seperti impor lokal.
void main() {
  final grids = <String, List<List<String>>>{
    'Sheet1': [
      ['IDPEL', 'NAMA', 'TARIF', 'DAYA', 'ALAMAT', 'RPTAG', 'KDDK', 'BILLER'],
      ['521001', 'BUDI', 'R1', '900', 'Jl. Melati', '75000', 'KDDK1', 'YOGI'],
      ['521002', 'SITI', 'R1/1300', '', 'Jl. Kenanga', 'Rp 120.500', 'KDDK2', 'YOGI'],
      ['', '', '', '', '', '', '', ''], // baris kosong: dilewati total
      ['521003', '', 'R1', '450', 'Jl. Anggrek', '10000', 'KDDK3', 'YOGI'], // tanpa nama: tidak valid
    ],
  };
  final mapping = <String, dynamic>{
    'sheet': 'Sheet1',
    'headerRow': 0,
    'fields': {
      'idpel': 0,
      'name': 1,
      'tariff': 2,
      'power': 3,
      'address': 4,
      'amount': 5,
      'kddk': 6,
    },
  };

  test('baris terbangun dengan semantik impor lokal', () {
    final p = buildAdminImportRows(grids, mapping, '2026-12');
    expect(p.sheetName, 'Sheet1');
    expect(p.totalRows, 3); // 2 valid + 1 tanpa nama; kosong tak dihitung
    expect(p.rows.length, 2);
    final a = p.rows[0];
    expect(a.idpel, '521001');
    expect(a.name, 'BUDI');
    expect(a.tariff, 'R1');
    expect(a.powerVa, 900);
    expect(a.amount, 75000);
    expect(a.period, '2026-12');
    expect(a.kddk, 'KDDK1');
    final b = p.rows[1];
    // Tarif gabungan "R1/1300" dipecah; RPTAG "Rp 120.500" → digit saja.
    expect(b.tariff, 'R1');
    expect(b.powerVa, 1300);
    expect(b.amount, 120500);
  });

  test('baris kepala ditemukan walau indeks dari admin meleset', () {
    final g2 = <String, List<List<String>>>{
      'Data': [
        ['LAPORAN RBM', '', '', ''],
        ['IDPEL', 'NAMA', 'RPTAG', 'KDDK'],
        ['521009', 'ANI', '45000', 'K1'],
      ],
    };
    final m2 = <String, dynamic>{
      'sheet': 'Data',
      'headerRow': 0, // salah — kepala sebenarnya baris ke-2
      'fields': {'idpel': 0, 'name': 1, 'amount': 2, 'kddk': 3},
    };
    final p = buildAdminImportRows(g2, m2, '2026-12');
    expect(p.rows.length, 1);
    expect(p.rows.single.name, 'ANI');
    expect(p.rows.single.amount, 45000);
  });

  test('pemetaan tanpa idpel/nama ditolak', () {
    expect(
      () => buildAdminImportRows(grids, {
        'sheet': 'Sheet1',
        'headerRow': 0,
        'fields': {'amount': 5},
      }, '2026-12'),
      throwsFormatException,
    );
  });

  test('label model perangkat (Revisi BB)', () {
    expect(buildDeviceModelLabel('OPPO', 'CPH2631'), 'OPPO CPH2631');
    expect(buildDeviceModelLabel('samsung', 'SM-A155F'), 'Samsung SM-A155F');
    expect(buildDeviceModelLabel('', 'CPH2631'), 'CPH2631');
    expect(buildDeviceModelLabel('Xiaomi', ''), 'Xiaomi');
  });
}
