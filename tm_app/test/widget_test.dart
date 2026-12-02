// Tes unit dasar untuk logika struk dan periode berjalan.
import 'package:flutter_test/flutter_test.dart';

import 'package:tm_app/models.dart';
import 'package:tm_app/receipt.dart';

void main() {
  test('struk tanpa tagihan memakai nominal "-" (revisi 1)', () {
    const c = Customer(idpel: '12345', name: 'Budi', tariff: 'R1', powerVa: 900);
    final out = renderReceipt(
      template: kDefaultTemplate,
      customer: c,
      bill: null,
      now: DateTime(2026, 12, 2, 18, 5),
    );
    expect(out.contains('Budi'), isTrue);
    expect(out.contains('Tagihan : -'), isTrue);
    expect(out.contains('Total   : -'), isTrue);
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
    expect(out.contains('Rp52.500'), isTrue);
  });

  test('format periode berjalan YYYY-MM', () {
    expect(currentPeriod().length, 7);
    expect(currentPeriod()[4], '-');
  });
}
