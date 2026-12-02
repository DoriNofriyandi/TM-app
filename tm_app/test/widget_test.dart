// Tes unit dasar untuk logika struk, periode, dan RBM.
import 'package:flutter_test/flutter_test.dart';

import 'package:tm_app/models.dart';
import 'package:tm_app/receipt.dart';

void main() {
  test('struk tanpa tagihan: baris Rupiah tagihan hilang (revisi A)', () {
    const c = Customer(idpel: '12345', name: 'Budi', tariff: 'R1', powerVa: 900);
    final out = renderReceipt(
      template: kDefaultTemplate,
      customer: c,
      bill: null,
      now: DateTime(2026, 12, 2, 18, 5),
    );
    expect(out.contains('Budi'), isTrue);
    // Revisi A: baris {{billing_amount}} dihilangkan selama nominal kosong.
    expect(out.contains('Rupiah tagihan'), isFalse);
    expect(out.contains('TOTAL BAYAR: -'), isTrue);
    expect(out.contains('Tanggal     : 02/12/2026'), isTrue);
    expect(out.contains('Daya        : 900 VA'), isTrue);
  });

  test('baris berisi {{billing_amount}} utuh hilang bila nominal kosong',
      () {
    const c = Customer(idpel: '12345', name: 'Budi');
    final out = renderReceipt(
      template: 'Halo {{customer_name}}\nTagihan: {{billing_amount}} per '
          'bulan\nSelesai',
      customer: c,
      bill: null,
      now: DateTime(2026, 12, 2, 18, 5),
    );
    expect(out, 'Halo Budi\nSelesai');
  });

  test('placeholder jam dokumen terisi format HH:mm (revisi 4)', () {
    const c = Customer(idpel: '12345', name: 'Budi');
    final out = renderReceipt(
      template: '{{document_time}}',
      customer: c,
      bill: null,
      now: DateTime(2026, 12, 2, 18, 5),
    );
    expect(out, '18:05');
  });

  test('struk dengan tagihan menjumlahkan admin ke total', () {
    const c = Customer(idpel: '12345', name: 'Budi');
    const b = Bill(
        customerId: 1, period: '2026-12', amount: 50000, adminFee: 2500);
    final out = renderReceipt(
      template: kDefaultTemplate,
      customer: c,
      bill: b,
      now: DateTime(2026, 12, 2, 9, 30),
    );
    expect(out.contains('Rp 52.500'), isTrue);
    // Revisi A: baris Rupiah tagihan tampil setelah nominal terisi.
    expect(out.contains('Rupiah tagihan  : Rp 50.000'), isTrue);
    expect(out.contains('Bulan       : Desember 2026'), isTrue);
  });

  test('format periode berjalan YYYY-MM', () {
    expect(currentPeriod().length, 7);
    expect(currentPeriod()[4], '-');
  });

  test('label periode Indonesia', () {
    expect(periodLabel('2026-12'), 'Desember 2026');
    expect(periodLabel('2026-01'), 'Januari 2026');
  });

  test('urai teks bulan dari Excel', () {
    expect(parsePeriodText('2026-12'), '2026-12');
    expect(parsePeriodText('12/2026'), '2026-12');
    expect(parsePeriodText('Desember 2026'), '2026-12');
    expect(parsePeriodText(''), isNull);
    expect(parsePeriodText('acak'), isNull);
  });

  test('RBM dari KDDK: huruf sebelum angka ujung (aturan asli)', () {
    // Contoh nyata dari berkas user Buku__26.xlsx.
    expect(rbmFromKddk('TDCCCHA12700'), 'A');
    expect(rbmFromKddk('TDCCCHB08000'), 'B');
    expect(rbmFromKddk('TDCCCHC01100'), 'C');
    // Koreksi asumsi lama: TDCCCHD24600 adalah RBM D, BUKAN A.
    expect(rbmFromKddk('TDCCCHD24600'), 'D');
    expect(rbmFromKddk('TDCCCHE05200'), 'E');
    // Huruf kecil dan spasi pinggir ditoleransi.
    expect(rbmFromKddk(' tdccha12700 '), 'A');
    // Di luar pola -> tidak masuk RBM mana pun.
    expect(rbmFromKddk('TDCCCHF12300'), ''); // huruf di luar A–E
    expect(rbmFromKddk('TDCCCHD'), ''); // tanpa angka ujung
    expect(rbmFromKddk('24600'), ''); // tanpa huruf
    expect(rbmFromKddk(''), '');
  });

  test('nomor urut dari angka ujung KDDK', () {
    expect(kddkSeqNo('TDCCCHA12700'), 12700);
    expect(kddkSeqNo('TDCCCHC01100'), 1100);
    expect(kddkSeqNo('TDCCCHE05200'), 5200);
    expect(kddkSeqNo('TDCCCHD'), isNull);
    expect(kddkSeqNo(''), isNull);
  });

  test('label penanda sumber pelanggan (revisi C)', () {
    expect(sourceFileLabel(''), 'Import awal');
    expect(sourceFileLabel(kSourceManual), 'Input manual');
    expect(sourceFileLabel('WO_KHUSUS.xlsx'), 'WO_KHUSUS.xlsx');
  });
}
