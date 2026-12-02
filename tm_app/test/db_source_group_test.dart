import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:tm_app/db.dart';
import 'package:tm_app/models.dart';
import 'package:tm_app/screens/home_screen.dart';

/// Tes level DB untuk Revisi X (hapus data per berkas Excel) memakai
/// factory ffi agar AppDb bisa berjalan di mesin tes. Berkas DB uji
/// berada di .dart_tool (terabaikan git); setUp membersihkan tabel
/// yang relevan lewat AppDb.deleteAllData().
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await AppDb.deleteAllData();
  });

  Future<int> addCustomer(String idpel, String source) =>
      AppDb.insertCustomer(Customer(
        idpel: idpel,
        name: 'Pelanggan $idpel',
        sourceFile: source,
      ));

  Future<void> addBill(int customerId) => AppDb.upsertBill(Bill(
        customerId: customerId,
        period: '2026-12',
        amount: 50000,
        adminFee: 3000,
      ));

  test(
      'hapus kelompok berkas: pelanggan + tagihan kelompok sasaran hilang, '
      'kelompok lain + dokumen + print_log + riwayat lain utuh (revisi X)',
      () async {
    // Kelompok sasaran: 2 pelanggan, masing-masing bertagihan.
    final a1 = await addCustomer('111', 'RBM Diar.xlsx');
    final a2 = await addCustomer('222', 'RBM Diar.xlsx');
    await addBill(a1);
    await addBill(a2);
    // Kelompok lain + kelompok lama tanpa penanda: tidak boleh tersentuh.
    final b1 = await addCustomer('333', 'Lain.xlsx');
    await addBill(b1);
    final c1 = await addCustomer('444', '');
    await addBill(c1);
    // Snapshot historis milik pelanggan sasaran: TIDAK ikut terhapus.
    await AppDb.insertDocument(ReceiptDocument(
      number: 'DOK-20261202-0001',
      customerId: a1,
      customerName: 'Pelanggan 111',
      period: '2026-12',
      amount: 50000,
      adminFee: 3000,
      renderedText: 'struk',
      createdAt: '2026-12-02T10:00:00',
    ));
    await AppDb.insertPrintLog(PrintLogEntry(
      printedAt: '2026-12-02T10:05:00',
      documentNumber: 'DOK-20261202-0001',
      customerName: 'Pelanggan 111',
      total: 53000,
    ));
    // Riwayat import: entri berkas sasaran ikut hilang, entri lain utuh.
    await AppDb.insertImportRecord(ImportRecord(
      fileName: 'RBM Diar.xlsx',
      sheetName: 'Lembar1',
      total: 2,
      added: 2,
      updated: 0,
      skipped: 0,
      failed: 0,
      createdAt: '2026-12-02T09:00:00',
    ));
    await AppDb.insertImportRecord(ImportRecord(
      fileName: 'Lain.xlsx',
      sheetName: 'Lembar1',
      total: 1,
      added: 1,
      updated: 0,
      skipped: 0,
      failed: 0,
      createdAt: '2026-12-02T09:30:00',
    ));

    await AppDb.deleteSourceGroup('RBM Diar.xlsx');

    expect(await AppDb.customerCount(sourceFile: 'RBM Diar.xlsx'), 0);
    expect(await AppDb.customerByIdpel('111'), isNull);
    expect(await AppDb.customerByIdpel('222'), isNull);
    expect(await AppDb.billsForCustomer(a1), isEmpty);
    expect(await AppDb.billsForCustomer(a2), isEmpty);
    // Kelompok lain utuh, pelanggan + tagihannya.
    expect(await AppDb.customerCount(sourceFile: 'Lain.xlsx'), 1);
    expect(await AppDb.customerCount(sourceFile: ''), 1);
    expect(await AppDb.billsForCustomer(b1), hasLength(1));
    expect(await AppDb.billsForCustomer(c1), hasLength(1));
    // Snapshot historis tidak tersentuh.
    expect(await AppDb.documentsForCustomer(a1), hasLength(1));
    expect(await AppDb.printLog(), hasLength(1));
    // Riwayat import: sasaran hilang, lainnya tetap.
    final history = await AppDb.importHistory();
    expect(history.map((r) => r.fileName), ['Lain.xlsx']);
  });

  test('hapus kelompok lama "Import awal" (source kosong) (revisi X)',
      () async {
    final c1 = await addCustomer('555', '');
    await addBill(c1);
    final b1 = await addCustomer('666', 'RBM Diar.xlsx');
    await addBill(b1);

    await AppDb.deleteSourceGroup('');

    expect(await AppDb.customerCount(sourceFile: ''), 0);
    expect(await AppDb.billsForCustomer(c1), isEmpty);
    expect(await AppDb.customerCount(sourceFile: 'RBM Diar.xlsx'), 1);
    expect(await AppDb.billsForCustomer(b1), hasLength(1));
  });

  testWidgets(
      'dialog konfirmasi hapus file menyebut nama berkas + jumlah '
      'terformat ribuan (revisi X)', (tester) async {
    bool? result;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (ctx) => TextButton(
            onPressed: () async {
              result =
                  await confirmDeleteSourceDialog(ctx, 'RBM Diar.xlsx', 1380);
            },
            child: const Text('buka'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus file?'), findsOneWidget);
    expect(find.textContaining('RBM Diar.xlsx'), findsOneWidget);
    expect(find.textContaining('1.380 pelanggan'), findsOneWidget);
    expect(find.textContaining('tidak ikut terhapus'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });
}
