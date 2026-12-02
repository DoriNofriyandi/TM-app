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

  test('RBM dari KDDK deterministik A-E', () {
    final r = rbmFromKddk('TDCCCHD24600');
    expect('ABCDE'.contains(r), isTrue);
    expect(rbmFromKddk('TDCCCHD24600'), r);
    expect(rbmFromKddk(''), '');
  });

  test('label penanda sumber pelanggan (revisi C)', () {
    expect(sourceFileLabel(''), 'Import awal');
    expect(sourceFileLabel(kSourceManual), 'Input manual');
    expect(sourceFileLabel('WO_KHUSUS.xlsx'), 'WO_KHUSUS.xlsx');
  });
}
