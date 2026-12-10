import 'dart:math';

import 'package:excel/excel.dart' as xl;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:tm_app/admin_import.dart';
import 'package:tm_app/db.dart';
import 'package:tm_app/main.dart' as app;
import 'package:tm_app/models.dart';
import 'package:tm_app/receipt.dart';
import 'package:tm_app/screens/customers_screen.dart';
import 'package:tm_app/screens/documents_screen.dart';
import 'package:tm_app/screens/home_screen.dart';
import 'package:tm_app/screens/import_screen.dart';
import 'package:tm_app/screens/notes_screen.dart';
import 'package:tm_app/screens/print_history_screen.dart';
import 'package:tm_app/screens/receipt_screen.dart';
import 'package:tm_app/theme.dart';

/// Tes level DB untuk Revisi X (hapus data per berkas Excel) memakai
/// factory ffi agar AppDb bisa berjalan di mesin tes. Berkas DB uji
/// berada di .dart_tool (terabaikan git); setUp membersihkan tabel
/// yang relevan lewat AppDb.deleteAllData().
///
/// Berkas ini juga menampung tes DB Revisi Z (hapus catatan Riwayat
/// Import): SEMUA tes yang menyentuh AppDb harus tinggal dalam satu
/// berkas/isolate — dua berkas tes DB yang berjalan sejajar berebut
/// berkas SQLite yang sama dan gagal "database is locked".
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await AppDb.deleteAllData();
  });

  Future<int> addCustomer(String idpel, String source) => AppDb.insertCustomer(
    Customer(idpel: idpel, name: 'Pelanggan $idpel', sourceFile: source),
  );

  Future<void> addBill(int customerId) => AppDb.upsertBill(
    Bill(
      customerId: customerId,
      period: '2026-12',
      amount: 50000,
      adminFee: 3000,
    ),
  );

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
      await AppDb.insertDocument(
        ReceiptDocument(
          number: 'DOK-20261202-0001',
          customerId: a1,
          customerName: 'Pelanggan 111',
          period: '2026-12',
          amount: 50000,
          adminFee: 3000,
          renderedText: 'struk',
          createdAt: '2026-12-02T10:00:00',
        ),
      );
      await AppDb.insertPrintLog(
        PrintLogEntry(
          printedAt: '2026-12-02T10:05:00',
          documentNumber: 'DOK-20261202-0001',
          customerName: 'Pelanggan 111',
          total: 53000,
        ),
      );
      // Riwayat import: entri berkas sasaran ikut hilang, entri lain utuh.
      await AppDb.insertImportRecord(
        ImportRecord(
          fileName: 'RBM Diar.xlsx',
          sheetName: 'Lembar1',
          total: 2,
          added: 2,
          updated: 0,
          skipped: 0,
          failed: 0,
          createdAt: '2026-12-02T09:00:00',
        ),
      );
      await AppDb.insertImportRecord(
        ImportRecord(
          fileName: 'Lain.xlsx',
          sheetName: 'Lembar1',
          total: 1,
          added: 1,
          updated: 0,
          skipped: 0,
          failed: 0,
          createdAt: '2026-12-02T09:30:00',
        ),
      );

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
    },
  );

  test(
    'hapus kelompok lama "Import awal" (source kosong) (revisi X)',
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
    },
  );

  testWidgets('dialog konfirmasi hapus file menyebut nama berkas + jumlah '
      'terformat ribuan (revisi X)', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () async {
                result = await confirmDeleteSourceDialog(
                  ctx,
                  'RBM Diar.xlsx',
                  1380,
                );
              },
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );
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

  // ---------- Revisi Z: hapus catatan Riwayat Import ----------

  Future<int> addRecord(String fileName, String createdAt) =>
      AppDb.insertImportRecord(
        ImportRecord(
          fileName: fileName,
          sheetName: 'Lembar1',
          total: 10,
          added: 10,
          updated: 0,
          skipped: 0,
          failed: 0,
          createdAt: createdAt,
        ),
      );

  test('hapus satu entri riwayat: hanya baris itu hilang, entri lain + '
      'pelanggan hasil import utuh (revisi Z)', () async {
    final id1 = await addRecord('RBM Diar.xlsx', '2026-12-02T09:00:00');
    await addRecord('LBD mang asan.xlsx', '2026-12-02T10:00:00');
    // Pelanggan hasil import berkas sasaran: TIDAK boleh ikut terhapus.
    await addCustomer('111', 'RBM Diar.xlsx');

    await AppDb.deleteImportRecord(id1);

    final history = await AppDb.importHistory();
    expect(history.map((r) => r.fileName), ['LBD mang asan.xlsx']);
    expect(await AppDb.customerByIdpel('111'), isNotNull);
    expect(await AppDb.customerCount(sourceFile: 'RBM Diar.xlsx'), 1);
  });

  test('hapus semua riwayat: import_history kosong, pelanggan hasil '
      'import utuh (revisi Z)', () async {
    await addRecord('RBM Diar.xlsx', '2026-12-02T09:00:00');
    await addRecord('LBD mang asan.xlsx', '2026-12-02T10:00:00');
    await addCustomer('222', 'LBD mang asan.xlsx');

    await AppDb.deleteAllImportHistory();

    expect(await AppDb.importHistory(), isEmpty);
    expect(await AppDb.customerByIdpel('222'), isNotNull);
  });

  testWidgets('dialog hapus satu riwayat menyebut nama berkas + penegasan '
      'hanya catatan (revisi Z)', (tester) async {
    bool? result;
    const record = ImportRecord(
      id: 7,
      fileName: 'RBM Diar.xlsx',
      sheetName: 'Lembar1',
      total: 1380,
      added: 1380,
      updated: 0,
      skipped: 0,
      failed: 0,
      createdAt: '2026-12-02T09:00:00',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () async {
                result = await confirmDeleteImportRecordDialog(ctx, record);
              },
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus riwayat import ini?'), findsOneWidget);
    expect(find.textContaining('RBM Diar.xlsx'), findsOneWidget);
    expect(
      find.textContaining('Hanya catatan riwayatnya yang dihapus'),
      findsOneWidget,
    );
    expect(find.textContaining('TIDAK ikut terhapus'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('dialog hapus semua riwayat: penegasan sama, Batal mengembalikan '
      'false (revisi Z)', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () async {
                result = await confirmDeleteAllImportHistoryDialog(ctx);
              },
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus semua riwayat import?'), findsOneWidget);
    expect(
      find.textContaining('Hanya catatan riwayatnya yang dihapus'),
      findsOneWidget,
    );
    expect(find.textContaining('TIDAK ikut terhapus'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  // ---------- Revisi AB: hapus dokumen di Cari Dokumen ----------

  Future<int> addDocument(
    int customerId,
    String number,
    String customerName,
  ) => AppDb.insertDocument(
    ReceiptDocument(
      number: number,
      customerId: customerId,
      customerName: customerName,
      period: '2026-12',
      amount: 50000,
      adminFee: 3000,
      renderedText: 'struk',
      createdAt: '2026-12-03T01:00:00',
    ),
  );

  test('hapus satu dokumen: hanya dokumen itu hilang, dokumen lain + '
      'pelanggan + tagihan + print_log utuh (revisi AB)', () async {
    final c1 = await addCustomer('111', 'RBM Diar.xlsx');
    await addBill(c1);
    final d1 = await addDocument(c1, 'DOK-20261203-0001', 'Pelanggan 111');
    await addDocument(c1, 'DOK-20261203-0002', 'Pelanggan 111');
    await AppDb.insertPrintLog(
      PrintLogEntry(
        printedAt: '2026-12-03T01:05:00',
        documentNumber: 'DOK-20261203-0001',
        customerName: 'Pelanggan 111',
        total: 53000,
      ),
    );

    await AppDb.deleteDocument(d1);

    final docs = await AppDb.searchDocuments('');
    expect(docs.map((d) => d.number), ['DOK-20261203-0002']);
    expect(await AppDb.customerByIdpel('111'), isNotNull);
    expect(await AppDb.billsForCustomer(c1), hasLength(1));
    expect(await AppDb.printLog(), hasLength(1));
  });

  test('hapus sekelompok dokumen by id: hanya id sasaran hilang, '
      'sisanya utuh; daftar kosong tidak mengubah apa pun (revisi AB)',
      () async {
    final c1 = await addCustomer('222', 'Lain.xlsx');
    final d1 = await addDocument(c1, 'DOK-20261203-0011', 'Pelanggan 222');
    final d2 = await addDocument(c1, 'DOK-20261203-0012', 'Pelanggan 222');
    await addDocument(c1, 'DOK-20261203-0013', 'Pelanggan 222');

    await AppDb.deleteDocuments([d1, d2]);

    final docs = await AppDb.searchDocuments('');
    expect(docs.map((d) => d.number), ['DOK-20261203-0013']);

    await AppDb.deleteDocuments(const []);
    expect(await AppDb.searchDocuments(''), hasLength(1));
    expect(await AppDb.customerByIdpel('222'), isNotNull);
  });

  testWidgets('dialog hapus satu dokumen menyebut nomor dokumen + nama '
      'pelanggan + penegasan hanya dokumen (revisi AB)', (tester) async {
    bool? result;
    const doc = ReceiptDocument(
      id: 9,
      number: 'DOK-20261203-3815',
      customerId: 1,
      customerName: 'NINING KURNIA NINGSIH',
      period: '2026-12',
      amount: 50000,
      adminFee: 3000,
      renderedText: 'struk',
      createdAt: '2026-12-03T01:00:00',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () async {
                result = await confirmDeleteDocumentDialog(ctx, doc);
              },
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus dokumen ini?'), findsOneWidget);
    expect(find.textContaining('DOK-20261203-3815'), findsOneWidget);
    expect(find.textContaining('NINING KURNIA NINGSIH'), findsOneWidget);
    expect(
      find.textContaining('Hanya dokumennya yang dihapus'),
      findsOneWidget,
    );
    expect(find.textContaining('TIDAK ikut terhapus'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('dialog hapus semua dokumen: jumlah terformat + penegasan '
      'sama, Batal mengembalikan false (revisi AB)', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () async {
                result = await confirmDeleteAllDocumentsDialog(
                  ctx,
                  1380,
                  filtered: false,
                );
              },
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus semua dokumen?'), findsOneWidget);
    expect(find.textContaining('Seluruh 1.380 dokumen'), findsOneWidget);
    expect(find.textContaining('TIDAK ikut terhapus'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  // ---------- Revisi AF: Riwayat Cetak ringkas + hapus catatan ----------
  test('deletePrintLogEntry: satu catatan hilang, total ikut turun (AF)',
      () async {
    final idTester = await AppDb.insertPrintLog(const PrintLogEntry(
      printedAt: '2026-12-03T07:07:00',
      documentNumber: 'DOK-20261203-2747',
      customerName: 'ADI TESTER',
      total: 33000,
    ));
    await AppDb.insertPrintLog(const PrintLogEntry(
      printedAt: '2026-12-03T08:00:00',
      documentNumber: 'DOK-20261203-3000',
      customerName: 'BUDI ASLI',
      total: 20000,
    ));
    await AppDb.deletePrintLogEntry(idTester);
    final remaining = await AppDb.printLog();
    expect(remaining, hasLength(1));
    expect(remaining.single.customerName, 'BUDI ASLI');
    // Total rupiah + lembar dihitung dari tabel ini: cetakan tester
    // yang terhapus tidak lagi masuk penjumlahan (inti Revisi AF).
    final summary = summarizePrintEntries(remaining);
    expect(summary.sheets, 1);
    expect(summary.totalRupiah, 20000);
  });

  testWidgets('dialog hapus catatan cetak menyebut dokumen + akibatnya (AF)',
      (tester) async {
    bool? result;
    const entry = PrintLogEntry(
      id: 7,
      printedAt: '2026-12-03T07:07:00',
      documentNumber: 'DOK-20261203-2747',
      customerName: 'ADI',
      total: 33000,
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () async {
                result = await confirmDeletePrintEntryDialog(context, entry);
              },
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus catatan cetak ini?'), findsOneWidget);
    expect(find.textContaining('DOK-20261203-2747'), findsOneWidget);
    expect(find.textContaining('Rp 33.000'), findsWidgets);
    expect(find.textContaining('tidak lagi dihitung'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('Riwayat Cetak: hari ini di balik baris yang diketuk (AF)',
      (tester) async {
    // Semua sentuhan DB harus di dalam runAsync: di zona async
    // palsu testWidgets, await I/O asli (sqflite ffi) tidak pernah
    // selesai dan tes menggantung sampai batas waktu.
    await tester.runAsync(() async {
      await AppDb.insertPrintLog(PrintLogEntry(
        printedAt: DateTime.now().toIso8601String(),
        documentNumber: 'DOK-TESTER-AF',
        customerName: 'PELANGGAN TESTER AF',
        total: 33000,
      ));
    });
    await tester.pumpWidget(
      const MaterialApp(home: PrintHistoryScreen()),
    );
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pump();
    // Nama pelanggan TIDAK berderet panjang di layar utama — yang
    // ada hanya baris pintasnya (inti Revisi AF).
    expect(find.text('Lihat pelanggan yang dicetak'), findsOneWidget);
    expect(find.text('PELANGGAN TESTER AF'), findsNothing);
    // Ketuk barisnya → rincian hari ini menampilkan pelanggan itu.
    await tester.tap(find.text('Lihat pelanggan yang dicetak'));
    await tester.pump();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Dicetak Hari Ini'), findsOneWidget);
    expect(find.text('PELANGGAN TESTER AF'), findsOneWidget);
  });

  // ---------- Revisi AG: menu Catatan ----------
  test('catatan: simpan, urut terakhir diubah, ubah, hapus (AG)', () async {
    final id1 = await AppDb.insertNote(const NoteEntry(
      title: 'Ingat beli kabel',
      body: 'Kabel 2x1,5 untuk gardu',
      updatedAt: '2026-12-03T07:00:00',
    ));
    await AppDb.insertNote(const NoteEntry(
      title: '',
      body: 'Hubungi Pak RT soal jadwal',
      updatedAt: '2026-12-03T08:00:00',
    ));
    var all = await AppDb.notes();
    expect(all, hasLength(2));
    // Urut terakhir diubah dulu; judul kosong memakai baris
    // pertama isi sebagai judul tampil.
    expect(all.first.displayTitle, 'Hubungi Pak RT soal jadwal');
    expect(all.last.id, id1);
    await AppDb.updateNote(NoteEntry(
      id: id1,
      title: 'Ingat beli kabel',
      body: 'Kabel 3x2,5 untuk gardu',
      updatedAt: '2026-12-03T09:00:00',
    ));
    all = await AppDb.notes();
    expect(all.first.id, id1);
    expect(all.first.body, contains('3x2,5'));
    await AppDb.deleteNote(id1);
    all = await AppDb.notes();
    expect(all, hasLength(1));
  });

  test('nama + isi berkas ekspor catatan dibersihkan (AG)', () {
    const n = NoteEntry(
      title: 'Ingat: Beli Kabel & Klem!',
      body: 'Untuk gardu B',
      updatedAt: '2026-12-03T07:00:00',
    );
    expect(noteExportFileName(n), 'ingat-beli-kabel-klem.txt');
    expect(noteExportText(n), 'Ingat: Beli Kabel & Klem!\n\nUntuk gardu B');
    const untitled = NoteEntry(
      title: '',
      body: 'Catatan tanpa judul',
      updatedAt: '2026-12-03T07:00:00',
    );
    expect(noteExportFileName(untitled), 'catatan-tanpa-judul.txt');
    expect(noteExportText(untitled), 'Catatan tanpa judul');
  });

  testWidgets('dialog hapus catatan menyebut judul tampil (AG)',
      (tester) async {
    bool? result;
    const note = NoteEntry(
      id: 3,
      title: 'Ingat beli kabel',
      body: 'Kabel 2x1,5',
      updatedAt: '2026-12-03T07:00:00',
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () async {
                result = await confirmDeleteNoteDialog(context, note);
              },
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus catatan ini?'), findsOneWidget);
    expect(find.textContaining('Ingat beli kabel'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  // ---------- Revisi AI: pemilih tema manual (6 gaya) ----------
  test('tema: 6 gaya terdaftar, bawaan Midnight Neon, palet berganti (AI)',
      () async {
    expect(TmThemeChoice.values, hasLength(6));
    // Bawaan: Midnight Neon (gaya pilihan user 2026-12-02).
    tmTheme.value = TmThemeChoice.midnightNeon;
    expect(TmColors.background, const Color(0xFF050914));
    expect(buildTmTheme().brightness, Brightness.dark);
    // Tema terang: Fintech Terang.
    tmTheme.value = TmThemeChoice.fintechTerang;
    expect(TmColors.background, const Color(0xFFF5F8FC));
    expect(buildTmTheme().brightness, Brightness.light);
    // Tema lain punya aksen khasnya.
    tmTheme.value = TmThemeChoice.cyberTerminal;
    expect(TmColors.accent, const Color(0xFF33FF66));
    expect(tmThemeLabel(TmThemeChoice.royalHitamEmas), 'Royal Hitam-Emas');
    // Pilihan tema bertahan lewat settings (dimuat main.dart).
    await AppDb.setSetting('theme_mode', TmThemeChoice.royalHitamEmas.name);
    expect(await AppDb.getSetting('theme_mode'), 'royalHitamEmas');
    // Kembalikan bawaan agar tes lain tidak terpengaruh.
    tmTheme.value = TmThemeChoice.midnightNeon;
  });

  testWidgets('pemilih tema: 6 pilihan tampil, OK mengembalikan pilihan (AI)',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    TmThemeChoice? result;
    tmTheme.value = TmThemeChoice.midnightNeon;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () async {
                result = await showTmThemePicker(context);
              },
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Tema'), findsOneWidget);
    for (final c in TmThemeChoice.values) {
      expect(find.text(tmThemeLabel(c)), findsWidgets);
    }
    await tester.tap(find.text('Pastel Estetik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(result, TmThemeChoice.pastelEstetik);
    tmTheme.value = TmThemeChoice.midnightNeon;
  });

  testWidgets('teks berjalan bisa diketuk (AI)', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: MarqueeStrip(onTap: () => taps++)),
    ));
    await tester.pump();
    await tester.tap(find.byType(MarqueeStrip));
    expect(taps, 1);
  });

  // ---------- Revisi AI: setiap tema bebas bug keterbacaan ----------
  // Keputusan user 2026-12-03: tema apa pun yang dipakai tidak
  // boleh membuat bug seperti nama tertutup/tidak terbaca. Dua
  // lapis pemeriksaan: (1) kontras WCAG pasangan warna kritis di
  // SETIAP palet; (2) tes asap merender contoh elemen kunci di
  // lebar HP sempit (360) untuk setiap tema — overflow/error
  // render apa pun menggagalkan tes.
  test('kontras warna kritis aman di semua tema (AI)', () {
    double lum(Color c) {
      double lin(double v) =>
          v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
      return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
    }

    double contrast(Color a, Color b) {
      final la = lum(a), lb = lum(b);
      final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
      return (hi + 0.05) / (lo + 0.05);
    }

    final failures = <String>[];
    void check(TmThemeChoice c, String what, Color fg, Color bg, double min) {
      final v = contrast(fg, bg);
      if (v < min) {
        failures.add('${tmThemeLabel(c)}: $what kontrasnya '
            '${v.toStringAsFixed(2)} < $min');
      }
    }

    for (final c in TmThemeChoice.values) {
      final p = tmPaletteFor(c);
      // Teks utama & sekunder di atas permukaan-permukaan utama.
      for (final surface in [p.background, p.card, p.cardSoft]) {
        check(c, 'teks', p.text, surface, 4.5);
        check(c, 'teks redup', p.textDim, surface, 4.5);
      }
      // Detail sekunder kecil (alamat, ID) — lantai 3.0.
      check(c, 'teks samar', p.textFaint, p.card, 3.0);
      check(c, 'teks samar', p.textFaint, p.background, 3.0);
      // Aksen & angka uang (teks/ikon besar) — lantai 3.0.
      check(c, 'aksen', p.accent, p.card, 3.0);
      check(c, 'aksen', p.accent, p.background, 3.0);
      check(c, 'uang', p.money, p.card, 3.0);
      check(c, 'uang', p.money, p.background, 3.0);
      // Teks di atas tombol aksen.
      check(c, 'teks di aksen', p.onAccent, p.accent, 4.5);
      // Pasangan khusus.
      check(c, 'bahaya', p.dangerText, p.dangerBg, 4.5);
      check(c, 'info', p.infoText, p.infoBg, 4.5);
      // Huruf avatar (besar, tebal) di atas kartu.
      for (final a in p.avatarPalette) {
        check(c, 'avatar', a, p.card, 3.0);
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  testWidgets('semua tema merender elemen kunci tanpa error (AI)',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    for (final c in TmThemeChoice.values) {
      tmTheme.value = c;
      await tester.pumpWidget(MaterialApp(
        theme: buildTmTheme(),
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const ScreenTitle('Pelanggan', showBack: false),
              MenuRowCard(
                icon: Icons.search,
                title: 'Cari Dokumen',
                subtitle: 'Cari dokumen rincian tagihan yang sudah dibuat.',
                onTap: () {},
              ),
              Card(
                child: ListTile(
                  leading: const NeonAvatar(name: 'ADI', size: 46),
                  title: Text('A D I',
                      style: TextStyle(
                          color: TmColors.text,
                          fontSize: 18.5,
                          fontWeight: FontWeight.w700)),
                  subtitle: Text('ID: 534680481220 • Tarif: R1M • Daya: 900 VA',
                      style: TextStyle(color: TmColors.textFaint)),
                ),
              ),
              PillButton(label: 'Import Excel', onPressed: () {}),
              const SizedBox(height: 12),
              const InfoCard('Catatan info untuk memeriksa pasangan warna.'),
            ],
          ),
        ),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull,
          reason: '${tmThemeLabel(c)} melempar error render');
      expect(find.text('A D I'), findsOneWidget);
    }
    tmTheme.value = TmThemeChoice.midnightNeon;
  });

  ajTests();
  akTests();
  alTests();
  amTests();
  atTests();
  aoTests();
  aqTests();
  apTests();
  asTests();
  auTests();
  avTests();
  awTests();
  axTests();
  azTests();
  bcTests();
  bdTests();
}

// ---------- Revisi AJ: format baris catatan (ceklis & nomor) ----------
void ajTests() {
  test('catatan: urai & rangkai baris ceklis/nomor (AJ)', () {
    final lines = parseNoteBody('Beli kabel\n'
        '[ ] Pasang lampu\n'
        '[x] Cek tegangan\n'
        '5. Pertama\n'
        '9. Kedua\n'
        'Teks biasa');
    expect(lines.map((l) => l.type), [
      NoteLineType.text,
      NoteLineType.check,
      NoteLineType.check,
      NoteLineType.number,
      NoteLineType.number,
      NoteLineType.text,
    ]);
    expect(lines[1].done, isFalse);
    expect(lines[2].done, isTrue);
    expect(lines[2].text, 'Cek tegangan');
    expect(lines[3].text, 'Pertama');
    // Rangkai balik: nomor urut ditulis ulang 1, 2.
    expect(
      serializeNoteBody(lines),
      'Beli kabel\n'
      '[ ] Pasang lampu\n'
      '[x] Cek tegangan\n'
      '1. Pertama\n'
      '2. Kedua\n'
      'Teks biasa',
    );
    // Teks tampilan membuang penanda ceklis, nomor dipertahankan.
    expect(noteLineDisplayText('[ ] Pasang lampu'), 'Pasang lampu');
    expect(noteLineDisplayText('[x] Cek tegangan'), 'Cek tegangan');
    expect(noteLineDisplayText('1. Pertama'), '1. Pertama');
    // Judul/cuplikan daftar catatan bebas penanda.
    const n = NoteEntry(
      id: 1,
      title: '',
      body: '[ ] Beli kabel\n[x] Selesai dicek',
      updatedAt: '2026-12-03T09:00:00',
    );
    expect(n.displayTitle, 'Beli kabel');
    expect(n.preview, 'Selesai dicek');
  });

  testWidgets('editor catatan: ceklis bisa dicentang lalu dicoret (AJ)',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: NoteEditorScreen()));
    await tester.pump();
    expect(find.byType(Checkbox), findsNothing);
    // Tambah baris ceklis dari bilah format.
    await tester.tap(find.text('Ceklis'));
    await tester.pump();
    expect(find.byType(Checkbox), findsOneWidget);
    // Ketik isi baris ceklis (kolom teks terakhir).
    await tester.enterText(find.byType(TextField).last, 'Pasang lampu');
    await tester.pump();
    // Centang → teks baris tampil dicoret.
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField).last);
    expect(field.style?.decoration, TextDecoration.lineThrough);
    // Tambah baris bernomor → nomor urut "1." tampil.
    await tester.tap(find.text('Nomor'));
    await tester.pump();
    expect(find.text('1.'), findsOneWidget);
  });
}

// ---------- Revisi AK: status kunjungan/pembayaran pelanggan ----------
void akTests() {
  test('status kunjungan: label + tanggal Indonesia (AK)', () {
    expect(visitStatusLabel(kVisitPaid, ''), 'Lunas');
    expect(visitStatusLabel(kVisitVisited, ''), 'Sudah dikunjungi');
    expect(visitStatusLabel(kVisitPromise, ''), 'Janji bayar');
    expect(visitStatusLabel(kVisitPromise, '2026-12-10'),
        'Janji bayar: 10 Desember 2026');
    expect(formatDateId('2026-01-05'), '5 Januari 2026');
    expect(formatDateId('bukan-tanggal'), 'bukan-tanggal');
    // Warna latar status: belum lunas memakai merah lembut tema.
    tmTheme.value = TmThemeChoice.midnightNeon;
    expect(TmColors.statusUnpaidBg, TmColors.dangerBg);
    expect(TmColors.statusPaidBg, isNot(TmColors.card));
  });

  test('status kunjungan: terbaru per pelanggan + hapus mundur (AK)',
      () async {
    await AppDb.deleteAllData();
    await AppDb.insertVisitStatus(const VisitRecord(
        customerKey: '111',
        customerName: 'A',
        status: kVisitVisited,
        createdAt: '2026-12-03T08:00:00'));
    await AppDb.insertVisitStatus(const VisitRecord(
        customerKey: '111',
        customerName: 'A',
        status: kVisitPromise,
        promiseDate: '2026-12-10',
        createdAt: '2026-12-03T09:00:00'));
    await AppDb.insertVisitStatus(const VisitRecord(
        customerKey: '222',
        customerName: 'B',
        status: kVisitPaid,
        createdAt: '2026-12-03T09:30:00'));
    var latest = await AppDb.latestVisitStatusByCustomer();
    expect(latest['111']!.status, kVisitPromise);
    expect(latest['111']!.label, 'Janji bayar: 10 Desember 2026');
    expect(latest['222']!.isPaid, isTrue);
    expect((await AppDb.visitStatuses()).length, 3);
    // Hapus catatan terbaru A → statusnya mundur ke dikunjungi.
    await AppDb.deleteVisitStatus(latest['111']!.id!);
    latest = await AppDb.latestVisitStatusByCustomer();
    expect(latest['111']!.status, kVisitVisited);
    // Hapus semua data membersihkan catatan status juga.
    await AppDb.deleteAllData();
    expect(await AppDb.visitStatuses(), isEmpty);
  });

  testWidgets('popup status kunjungan: pilihan dikembalikan (AK)',
      (tester) async {
    String? result;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () async {
                result = await showVisitStatusDialog(
                  context,
                  const Customer(idpel: '111', name: 'Pelanggan A'),
                  hasStatus: false,
                );
              },
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    expect(find.text('Status kunjungan'), findsOneWidget);
    expect(find.text('Sudah dikunjungi'), findsOneWidget);
    expect(find.text('Janji bayar'), findsOneWidget);
    // Tanpa status sebelumnya, opsi hapus tidak tampil.
    expect(find.text('Hapus status terakhir'), findsNothing);
    await tester.tap(find.text('Lunas'));
    await tester.pumpAndSettle();
    expect(result, kVisitPaid);
  });
}

// ---------- Revisi AL: lokalisasi bahasa Indonesia ----------
void alTests() {
  testWidgets('kalender pemilih tanggal berbahasa Indonesia (AL)',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: app.tmLocale,
      supportedLocales: app.tmSupportedLocales,
      localizationsDelegates: app.tmLocalizationsDelegates,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => showDatePicker(
                context: context,
                initialDate: DateTime(2026, 12, 6),
                firstDate: DateTime(2026, 1, 1),
                lastDate: DateTime(2027, 12, 31),
              ),
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    // Kepala kalender memakai nama bulan Indonesia.
    expect(find.text('Desember 2026'), findsOneWidget);
    expect(find.text('December 2026'), findsNothing);
    // Kepala tanggal terpilih juga Indonesia (6 Des 2026 = Minggu).
    expect(find.text('Min, 6 Des'), findsOneWidget);
  });
}

// ---------- Revisi AM: keterangan Excel + saring status + per hari ----------
void amTests() {
  test('catatan status: kelompok per hari + label hari (AM)', () {
    VisitRecord r(String at) => VisitRecord(
        customerKey: '1', customerName: 'A', status: kVisitPaid, createdAt: at);
    final groups = groupVisitRecordsByDay([
      r('2026-12-03T10:30:00'),
      r('2026-12-03T09:15:00'),
      r('2026-12-02T16:00:00'),
    ]);
    expect(groups.length, 2);
    expect(groups[0].date, '2026-12-03');
    expect(groups[0].records.length, 2);
    expect(groups[1].records.length, 1);
    final now = DateTime(2026, 12, 3, 12, 0);
    expect(visitDayLabel('2026-12-03', now),
        'Hari ini • Kamis, 3 Desember 2026');
    expect(visitDayLabel('2026-12-02', now),
        'Kemarin • Rabu, 2 Desember 2026');
    expect(visitDayLabel('2026-11-30', now), 'Senin, 30 November 2026');
  });

  test('catatan status: potret berkas Excel tersimpan (AM)', () async {
    await AppDb.deleteAllData();
    await AppDb.insertVisitStatus(const VisitRecord(
        customerKey: '999',
        customerName: 'Sumber',
        status: kVisitPaid,
        createdAt: '2026-12-03T10:00:00',
        sourceFile: 'WO_KHUSUS.xlsx'));
    final all = await AppDb.visitStatuses();
    expect(all.single.sourceFile, 'WO_KHUSUS.xlsx');
    await AppDb.deleteAllData();
  });

  test('janji bayar: label menyertakan jam (AM)', () {
    expect(
      visitStatusLabel(kVisitPromise, '2026-12-07', promiseTime: '14:30'),
      'Janji bayar: 7 Desember 2026, 14.30',
    );
    // Tanpa jam, label tanggal saja (catatan lama tetap rapi).
    expect(visitStatusLabel(kVisitPromise, '2026-12-07'),
        'Janji bayar: 7 Desember 2026');
  });

  testWidgets('cari dokumen: saring status + keterangan Excel (AM)',
      (tester) async {
    await tester.runAsync(() async {
      await AppDb.deleteAllData();
      // Revisi AO: tab status menampilkan hari ini secara
      // bawaan, jadi catatan uji memakai waktu sekarang.
      final nowIso = DateTime.now().toIso8601String();
      await AppDb.insertVisitStatus(VisitRecord(
          customerKey: '111',
          customerName: 'LUNAS ORANG',
          status: kVisitPaid,
          createdAt: nowIso,
          sourceFile: 'EXCEL SATU.xlsx'));
      await AppDb.insertVisitStatus(VisitRecord(
          customerKey: '222',
          customerName: 'JANJI ORANG',
          status: kVisitPromise,
          promiseDate: '2026-12-07',
          createdAt: nowIso,
          sourceFile: 'EXCEL DUA.xlsx'));
    });
    await tester.runAsync(() async {
      await tester.pumpWidget(
          const MaterialApp(home: DocumentSearchScreen()));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pump();
    // Kedua catatan + keterangan Excel-nya tampil, ada baris
    // kalender dengan hitungan kunjungan (Revisi AO: keterangan
    // Excel menyatu di baris info kartu ringkas).
    expect(find.text('LUNAS ORANG'), findsOneWidget);
    expect(find.text('JANJI ORANG'), findsOneWidget);
    expect(find.textContaining('EXCEL SATU.xlsx'), findsOneWidget);
    expect(find.textContaining('kunjungan'), findsWidgets);
    // Saring "Lunas": catatan janji bayar hilang dari daftar.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Lunas'));
    await tester.pump();
    expect(find.text('LUNAS ORANG'), findsOneWidget);
    expect(find.text('JANJI ORANG'), findsNothing);
    await tester.runAsync(() => AppDb.deleteAllData());
  });
}

// ---------- Revisi AT: gaya seluruh catatan + tombol Salin ----------
// (Menggantikan tes Revisi AN: tombol Bebas/Mode Baris kini menjadi
// pengalih gaya Bebas | Ceklis | Nomor untuk seluruh catatan.)
void atTests() {
  testWidgets('editor catatan: teks bebas beralih ke Ceklis mengubah '
      'semua baris jadi kotak centang (AT)', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: NoteEditorScreen()));
    await tester.pump();
    // Bawaan catatan baru: gaya Bebas — satu kolom teks utuh,
    // belum ada kotak centang.
    expect(find.byType(Checkbox), findsNothing);
    // Tempel teks banyak baris apa adanya (seperti dari WhatsApp).
    await tester.enterText(find.byType(TextField).last,
        '[x] AKIK — Rp298.527\n[ ] SAMIN B MAIL — Rp41.649');
    await tester.pump();
    // Beralih ke Ceklis: SEMUA baris menjadi kotak centang
    // sungguhan, teksnya bersih dari penanda, status [x]
    // dipertahankan.
    await tester.tap(find.text('Ceklis'));
    await tester.pump();
    expect(find.byType(Checkbox), findsNWidgets(2));
    expect(find.text('AKIK — Rp298.527'), findsOneWidget);
    expect(find.text('SAMIN B MAIL — Rp41.649'), findsOneWidget);
    final boxes = tester
        .widgetList<Checkbox>(find.byType(Checkbox))
        .map((c) => c.value)
        .toList();
    expect(boxes, [true, false]);
    // Beralih ke Nomor: semua baris menjadi daftar bernomor.
    await tester.tap(find.text('Nomor'));
    await tester.pump();
    expect(find.byType(Checkbox), findsNothing);
    expect(find.text('1.'), findsOneWidget);
    expect(find.text('2.'), findsOneWidget);
    // Kembali ke Bebas: isi utuh lagi dalam satu kolom teks,
    // lengkap dengan penanda nomornya.
    await tester.tap(find.text('Bebas'));
    await tester.pump();
    final free = tester.widget<TextField>(find.byType(TextField).last);
    expect(free.controller?.text, contains('1. AKIK — Rp298.527'));
    expect(free.controller?.text, contains('2. SAMIN B MAIL — Rp41.649'));
  });

  testWidgets('editor catatan: simpan dari gaya Bebas menyimpan '
      'teks apa adanya (AT)', (tester) async {
    await tester.runAsync(() => AppDb.deleteAllData());
    await tester.pumpWidget(const MaterialApp(home: NoteEditorScreen()));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'GALANGAN');
    await tester.enterText(find.byType(TextField).last,
        'Baris satu\nBaris dua — Rp1.000');
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    // Beri waktu I/O basis data asli berjalan; penutup layar
    // tidak diperiksa di sini karena pada harness uji editor
    // adalah rute akar (di aplikasi ia ditumpuk di atas daftar
    // catatan dan tertutup normal) — yang diperiksa isi
    // tersimpannya.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pump();
    await tester.runAsync(() async {
      final notes = await AppDb.notes();
      expect(notes.single.title, 'GALANGAN');
      expect(notes.single.body, 'Baris satu\nBaris dua — Rp1.000');
      await AppDb.deleteAllData();
    });
  });

  testWidgets('editor catatan: tombol Salin menyalin judul + isi '
      'ke clipboard (AT)', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied =
              (call.arguments as Map<dynamic, dynamic>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(const MaterialApp(home: NoteEditorScreen()));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'GALANGAN');
    await tester.enterText(
        find.byType(TextField).last, 'akim 62.559');
    await tester.tap(find.byIcon(Icons.content_copy));
    await tester.pump();
    expect(copied, contains('GALANGAN'));
    expect(copied, contains('akim 62.559'));
    expect(find.text('Catatan tersalin — tinggal tempel.'), findsOneWidget);
  });
}

// ---------- Revisi AO: Cari Dokumen dua tab + kalender tanggal ----------
void aoTests() {
  testWidgets('cari dokumen: kalender memilih hari + tab Detail '
      'rekap kunjungan (AO/AR)', (tester) async {
    final now = DateTime.now();
    String iso(DateTime t) => t.toIso8601String();
    await tester.runAsync(() async {
      await AppDb.deleteAllData();
      await AppDb.insertVisitStatus(VisitRecord(
          customerKey: '111',
          customerName: 'ORANG HARI INI',
          status: kVisitPaid,
          createdAt: iso(now),
          sourceFile: 'EXCEL.xlsx'));
      await AppDb.insertVisitStatus(VisitRecord(
          customerKey: '222',
          customerName: 'ORANG KEMARIN',
          status: kVisitVisited,
          createdAt: iso(now.subtract(const Duration(days: 1))),
          sourceFile: 'EXCEL.xlsx'));
    });
    await tester.runAsync(() async {
      await tester.pumpWidget(
          const MaterialApp(home: DocumentSearchScreen()));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pump();
    // Bawaan: hari ini saja yang tampil, dengan hitungan
    // kunjungan di baris kalender.
    expect(find.text('ORANG HARI INI'), findsOneWidget);
    expect(find.text('ORANG KEMARIN'), findsNothing);
    expect(find.textContaining('1 kunjungan'), findsOneWidget);
    // Panah kiri → kemarin tampil, hari ini hilang.
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pump();
    expect(find.text('ORANG KEMARIN'), findsOneWidget);
    expect(find.text('ORANG HARI INI'), findsNothing);
    // Tab Detail (Revisi AR — menggantikan tab Dokumen): rekap
    // kunjungan tanggal terpilih (kemarin: 1 kunjungan, sudah
    // dikunjungi) tampil sebagai kartu angka; tidak ada kartu
    // catatan di sana.
    await tester.tap(find.text('Detail'));
    await tester.pump();
    expect(find.text('Total Kunjungan'), findsOneWidget);
    expect(find.text('Sudah dikunjungi'), findsOneWidget);
    expect(find.text('Janji bayar'), findsOneWidget);
    expect(find.text('Lunas'), findsOneWidget);
    expect(find.text('ORANG KEMARIN'), findsNothing);
    await tester.runAsync(() => AppDb.deleteAllData());
  });
}

// ---------- Revisi AQ: format struk mengikuti lebar kertas ----------
void aqTests() {
  test('format struk 58mm: semua baris ≤32 karakter, token panjang '
      'dipotong rapi (AQ)', () {
    expect(receiptCharsPerLine(58), 32);
    expect(receiptCharsPerLine(80), 48);
    const raw = 'REF          : 034060200040801201234567890123456789\n'
        'PLN MENYATAKAN STRUK INI SEBAGAI BUKTI PEMBAYARAN YANG SAH';
    final out = formatReceiptForPrint(raw, 58);
    final lines = out.split('\n');
    for (final l in lines) {
      expect(l.length, lessThanOrEqualTo(32), reason: 'baris: "$l"');
    }
    // Kalimat panjang dibungkus per kata, bukan dipotong di
    // tengah kata.
    expect(lines, contains('PLN MENYATAKAN STRUK INI SEBAGAI'));
    expect(lines, contains('BUKTI PEMBAYARAN YANG SAH'));
    // Baris pendek tidak berubah sama sekali.
    expect(formatReceiptForPrint('Nama : BUDI', 58), 'Nama : BUDI');
    // Kertas 80mm menampung 48 karakter per baris.
    final wide = formatReceiptForPrint(raw, 80).split('\n');
    for (final l in wide) {
      expect(l.length, lessThanOrEqualTo(48), reason: 'baris: "$l"');
    }
  });
}

// ---------- Revisi AP: tipografi Detail Pelanggan ----------
void apTests() {
  testWidgets('detail pelanggan: nilai kolom lebih besar dari label '
      'tetapi tidak melebihi nama (AP)', (tester) async {
    await tester.runAsync(() async {
      await AppDb.deleteAllData();
      await tester.pumpWidget(const MaterialApp(
        home: CustomerDetailScreen(
          customer: Customer(
            id: 1,
            idpel: '123456789',
            name: 'UJI NAMA',
            kddk: 'TDCCCHD24600',
            tariff: 'B1',
            powerVa: 900,
            address: 'Jalan Uji No. 1',
          ),
        ),
      ));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pump();
    final nameStyle = tester.widget<Text>(find.text('UJI NAMA')).style;
    final tariffStyle = tester.widget<Text>(find.text('B1')).style;
    expect(nameStyle?.fontSize, 21);
    expect(tariffStyle?.fontSize, 17);
    expect(tariffStyle!.fontSize!, lessThan(nameStyle!.fontSize!));
    await tester.runAsync(() => AppDb.deleteAllData());
  });
}

// ---------- Revisi AS: Riwayat Cetak bisa diklik + grafik per hari ----------
void asTests() {
  test('documentByNumber: dokumen ketemu dari nomornya, nomor asing '
      'kosong (AS)', () async {
    await AppDb.deleteAllData();
    await AppDb.insertDocument(ReceiptDocument(
      number: 'DOK-UJI-AS',
      customerId: 0,
      customerName: 'Uji AS',
      period: '2026-12',
      amount: 1000,
      adminFee: 3000,
      renderedText: 'struk',
      createdAt: '2026-12-03T01:00:00',
    ));
    final found = await AppDb.documentByNumber('DOK-UJI-AS');
    expect(found?.customerName, 'Uji AS');
    expect(await AppDb.documentByNumber('DOK-TIDAK-ADA'), isNull);
    await AppDb.deleteAllData();
  });

  testWidgets('riwayat cetak: grafik bawaan per hari, bisa beralih '
      'per bulan (AS)', (tester) async {
    await tester.runAsync(() async {
      await AppDb.deleteAllData();
      await AppDb.insertPrintLog(PrintLogEntry(
        printedAt: DateTime.now().toIso8601String(),
        documentNumber: 'DOK-AS-1',
        customerName: 'UJI AS',
        total: 53000,
      ));
    });
    await tester.runAsync(() async {
      await tester.pumpWidget(
          const MaterialApp(home: PrintHistoryScreen()));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pump();
    expect(find.byType(DailyPrintBarChart), findsOneWidget);
    expect(find.byType(MonthlyPrintBarChart), findsNothing);
    await tester.tap(find.text('Per bulan'));
    await tester.pump();
    expect(find.byType(MonthlyPrintBarChart), findsOneWidget);
    await tester.runAsync(() => AppDb.deleteAllData());
  });

  testWidgets('riwayat cetak: ketuk catatan membuka Rincian Tagihan '
      'dokumennya (AS)', (tester) async {
    await tester.runAsync(() async {
      await AppDb.deleteAllData();
      await AppDb.insertDocument(ReceiptDocument(
        number: 'DOK-AS-2',
        customerId: 0,
        customerName: 'UJI BUKA',
        period: '2026-12',
        amount: 50000,
        adminFee: 3000,
        renderedText: 'STRUK UJI',
        createdAt: '2026-12-03T01:00:00',
      ));
      await AppDb.insertPrintLog(PrintLogEntry(
        printedAt: DateTime.now().toIso8601String(),
        documentNumber: 'DOK-AS-2',
        customerName: 'UJI BUKA',
        total: 53000,
      ));
    });
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
          home: PrintEntryListScreen.forDay(day: DateTime.now())));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pump();
    expect(find.text('UJI BUKA'), findsOneWidget);
    await tester.tap(find.text('UJI BUKA'));
    // Buka entri menelusuri dua kueri DB berurutan (dokumen lalu
    // pelanggan) sebelum navigasi — beri dua putaran waktu asli.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pump();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pump();
    await tester.pump();
    expect(find.byType(ReceiptScreen), findsOneWidget);
    await tester.runAsync(() => AppDb.deleteAllData());
  });
}

// ---------- Revisi AU: bagikan struk (gambar/teks) ----------
void auTests() {
  testWidgets('rincian tagihan: tombol bagikan membuka pilihan gambar '
      'atau teks (AU)', (tester) async {
    await tester.runAsync(() async {
      await AppDb.deleteAllData();
      await tester.pumpWidget(const MaterialApp(
        home: ReceiptScreen(
          customer: Customer(idpel: '111', name: 'UJI BAGI'),
          document: ReceiptDocument(
            number: 'DOK-AU-1',
            customerId: 0,
            customerName: 'UJI BAGI',
            period: '2026-12',
            amount: 50000,
            adminFee: 3000,
            renderedText: 'STRUK UJI BAGI',
            createdAt: '2026-12-03T01:00:00',
          ),
        ),
      ));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pump();
    expect(find.byIcon(Icons.share), findsOneWidget);
    await tester.tap(find.byIcon(Icons.share));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Bagikan sebagai gambar'), findsOneWidget);
    expect(find.text('Bagikan sebagai teks'), findsOneWidget);
    await tester.runAsync(() => AppDb.deleteAllData());
  });
}

// ---------- Revisi AV: cetak mengikuti template di semua printer ----------
void avTests() {
  test('sanitasi struk: aksara non-ASCII dipetakan ke ASCII (AV)', () {
    expect(
      sanitizeReceiptText('A–B — “x” ‘y’ … • z'),
      'A-B - "x" \'y\' ... - z',
    );
    expect(sanitizeReceiptText('Rp298.527'), 'Rp298.527');
    // Terapan lewat format: pratinjau == yang dikirim ke printer.
    expect(formatReceiptForPrint('Total — lunas', 58), 'Total - lunas');
  });

  test('muatan cetak: diawali penyiapan ESC/POS baku, diakhiri umpan '
      'kertas (AV)', () {
    final bytes = buildReceiptPrintBytes('HALO');
    expect(
      bytes.sublist(0, 13),
      [
        0x1B, 0x40, // ESC @
        0x1B, 0x61, 0x00, // ESC a 0 — rata kiri (AZ)
        0x1B, 0x4D, 0x00, // ESC M 0
        0x1D, 0x21, 0x00, // GS ! 0
        0x1B, 0x32, // ESC 2
      ],
    );
    expect(bytes.sublist(bytes.length - 3), [0x0A, 0x0A, 0x0A]);
    expect(String.fromCharCodes(bytes.sublist(13, 17)), 'HALO');
  });
}

// ---------- Revisi AW: import berkelompok satu transaksi ----------
void awTests() {
  ImportBatchRow row(String idpel, int amount, {String name = 'UJI AW'}) =>
      ImportBatchRow(
        name: name,
        idpel: idpel,
        kddk: 'TDCCCHD24600',
        tariff: 'R1',
        powerVa: 900,
        meterNo: '',
        address: 'Jalan Uji',
        phone: '',
        note: '',
        amount: amount,
        period: '2026-12',
      );

  test('importBatch: 300 baris masuk utuh + tagihan terbentuk; '
      'lewati/perbarui duplikat benar (AW)', () async {
    await AppDb.deleteAllData();
    final rows = [
      for (var i = 1; i <= 300; i++)
        row('AW-${i.toString().padLeft(4, '0')}', i == 7 ? 0 : 50000),
    ];
    final first =
        await AppDb.importBatch(rows, updateDuplicates: false, sourceFile: 'AW.xlsx');
    expect(first.added, 300);
    expect(first.updated, 0);
    expect(first.skipped, 0);
    final c150 = await AppDb.customerByIdpel('AW-0150');
    expect(c150, isNotNull);
    expect(c150!.sourceFile, 'AW.xlsx');
    expect(await AppDb.billsForCustomer(c150.id!), hasLength(1));
    // Baris tanpa RPTAG (baris ke-7) tidak membentuk tagihan.
    final c7 = await AppDb.customerByIdpel('AW-0007');
    expect(await AppDb.billsForCustomer(c7!.id!), isEmpty);
    // Jalankan lagi, kebijakan lewati: semua terlewati.
    final second =
        await AppDb.importBatch(rows, updateDuplicates: false, sourceFile: 'AW.xlsx');
    expect(second.skipped, 300);
    expect(second.added, 0);
    // Jalankan lagi, kebijakan perbarui: semua diperbarui, kolom
    // kosong pada berkas tidak menghapus data lama.
    final third = await AppDb.importBatch(
      [row('AW-0150', 75000, name: '')],
      updateDuplicates: true,
      sourceFile: 'AW2.xlsx',
    );
    expect(third.updated, 1);
    final c150b = await AppDb.customerByIdpel('AW-0150');
    expect(c150b!.name, 'UJI AW'); // nama lama dipertahankan
    expect(c150b.sourceFile, 'AW2.xlsx');
    final bills = await AppDb.billsForCustomer(c150b.id!);
    expect(bills.single.amount, 75000); // RPTAG baru menimpa tagihan
    await AppDb.deleteAllData();
  });
}

// ---------- Revisi AX: baca Excel menjadi kisi teks (isolate latar) ----------
void axTests() {
  test('decodeExcelGrids: nilai sel menjadi teks bersih per sheet (AX)',
      () {
    final ex = xl.Excel.createExcel();
    final sheet = ex['Sheet1'];
    sheet.updateCell(
        xl.CellIndex.indexByString('A1'), xl.TextCellValue('IDPEL'));
    sheet.updateCell(
        xl.CellIndex.indexByString('B1'), xl.TextCellValue('NAMA'));
    sheet.updateCell(
        xl.CellIndex.indexByString('A2'), xl.IntCellValue(534680726167));
    sheet.updateCell(xl.CellIndex.indexByString('B2'),
        xl.TextCellValue('  WACIM  '));
    sheet.updateCell(
        xl.CellIndex.indexByString('A3'), xl.DoubleCellValue(900.0));
    sheet.updateCell(
        xl.CellIndex.indexByString('B3'), xl.DoubleCellValue(12.5));
    final bytes = ex.encode();
    expect(bytes, isNotNull);
    final grids = decodeExcelGrids(bytes!);
    expect(grids.keys, contains('Sheet1'));
    final rows = grids['Sheet1']!;
    expect(rows[0][0], 'IDPEL');
    expect(rows[0][1], 'NAMA');
    expect(rows[1][0], '534680726167'); // bilangan bulat tanpa desimal
    expect(rows[1][1], 'WACIM'); // teks dipangkas
    expect(rows[2][0], '900'); // 900.0 menjadi '900'
    expect(rows[2][1], '12.5');
  });
}

// ---------- Revisi AZ: rata kiri tegas untuk printer Epson ----------
void azTests() {
  test('muatan cetak memuat perintah rata kiri ESC a 0 tepat setelah '
      'inisialisasi (AZ)', () {
    final bytes = buildReceiptPrintBytes('STRUK');
    // ESC @ di 0..1, lalu ESC a 0 di 2..4 — sebelum font/ukuran.
    expect(bytes.sublist(0, 5), [0x1B, 0x40, 0x1B, 0x61, 0x00]);
  });
}

// ---------- Revisi BC: kiriman admin terlindungi + bisa dipulihkan ----
void bcTests() {
  // Berkas Excel mungil 2 pelanggan, dibuat dengan pustaka yang
  // sama seperti berkas asli.
  List<int> tinyXlsx() {
    final ex = xl.Excel.createExcel();
    final sheet = ex['Sheet1'];
    final headers = ['IDPEL', 'NAMA', 'TARIF', 'DAYA', 'RPTAG', 'KDDK'];
    for (var i = 0; i < headers.length; i++) {
      sheet.updateCell(
        xl.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
        xl.TextCellValue(headers[i]),
      );
    }
    final data = [
      ['9001', 'TES SATU', 'R1', '900', '51000', 'K1'],
      ['9002', 'TES DUA', 'R1', '1300', '62000', 'K2'],
    ];
    for (var r = 0; r < data.length; r++) {
      for (var i = 0; i < data[r].length; i++) {
        sheet.updateCell(
          xl.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: r + 1),
          xl.TextCellValue(data[r][i]),
        );
      }
    }
    return ex.encode()!;
  }

  const mappingJson =
      '{"sheet":"Sheet1","headerRow":0,"fields":{"idpel":0,"name":1,'
      '"tariff":2,"power":3,"amount":4,"kddk":5}}';

  ImportRecord adminRecord() => ImportRecord(
        fileName: 'Kiriman Admin.xlsx',
        sheetName: 'Sheet1',
        total: 2,
        added: 2,
        updated: 0,
        skipped: 0,
        failed: 0,
        createdAt: '2026-12-03T22:00:00',
        origin: 'admin',
        payloadPath: '/tmp/cadangan.xlsx',
        mappingJson: mappingJson,
        period: '2026-12',
      );

  test('BC: kelompok kiriman admin terhapus dari Pilih File, catatan '
      'Riwayat Import TETAP ada, lalu pulih penuh dari cadangan',
      () async {
    final bytes = tinyXlsx();
    final rec = adminRecord();
    // Impor awal (meniru pemroses kiriman) + catat sebagai admin.
    final first = await restoreAdminImport(rec, bytes);
    expect(first.added, 2);
    await AppDb.insertImportRecord(rec);
    // Catatan lokal bernama sama (mis. pernah impor manual).
    await AppDb.insertImportRecord(
      ImportRecord(
        fileName: 'Kiriman Admin.xlsx',
        sheetName: 'Sheet1',
        total: 1,
        added: 1,
        updated: 0,
        skipped: 0,
        failed: 0,
        createdAt: '2026-12-03T21:00:00',
      ),
    );
    expect(
        await AppDb.customerCount(sourceFile: 'Kiriman Admin.xlsx'), 2);

    // User menghapus kelompok berkas di sheet Pilih File (Revisi X).
    await AppDb.deleteSourceGroup('Kiriman Admin.xlsx');
    expect(
        await AppDb.customerCount(sourceFile: 'Kiriman Admin.xlsx'), 0);
    // Catatan LOKAL ikut hilang (perilaku X), catatan ADMIN tetap.
    final history = await AppDb.importHistory();
    expect(history.length, 1);
    expect(history.single.isAdmin, isTrue);
    expect(history.single.fileName, 'Kiriman Admin.xlsx');

    // Pulihkan dari Riwayat Import → kelompok + data kembali.
    final restored = await restoreAdminImport(history.single, bytes);
    expect(restored.added, 2);
    expect(
        await AppDb.customerCount(sourceFile: 'Kiriman Admin.xlsx'), 2);
    final c = await AppDb.customerByIdpel('9001');
    expect(c, isNotNull);
    expect(c!.name, 'TES SATU');
  });
}

// ---------- Revisi BD: salin + kirim ID di Status Kunjungan ----------
void bdTests() {
  test('teks kirim ID: kelompok status + tanggal, satu ID per baris, '
      'ID ganda sekali saja (BD)', () {
    VisitRecord rec(String id, String status,
            {String promise = '', required String at}) =>
        VisitRecord(
          customerKey: id,
          customerName: 'Pelanggan $id',
          status: status,
          promiseDate: promise,
          createdAt: at,
        );
    final text = visitIdShareText([
      rec('111', kVisitPromise,
          promise: '2026-12-11', at: '2026-12-10T14:42:00'),
      rec('222', kVisitPromise,
          promise: '2026-12-11', at: '2026-12-10T14:35:00'),
      rec('333', kVisitPaid, at: '2026-12-10T14:57:00'),
      // ID yang sama pada kelompok yang sama: ditulis sekali.
      rec('111', kVisitPromise,
          promise: '2026-12-11', at: '2026-12-10T15:01:00'),
      // Janji untuk tanggal lain: kelompoknya sendiri.
      rec('444', kVisitPromise,
          promise: '2026-12-15', at: '2026-12-10T14:37:00'),
      rec('555', kVisitVisited, at: '2026-12-10T09:15:00'),
    ]);
    expect(
      text,
      'Janji Bayar 11 Desember 2026\n'
      '111\n'
      '222\n'
      '\n'
      'Lunas 10 Desember 2026\n'
      '333\n'
      '\n'
      'Janji Bayar 15 Desember 2026\n'
      '444\n'
      '\n'
      'Sudah Dikunjungi 10 Desember 2026\n'
      '555',
    );
    // Daftar kosong / tanpa ID: teks kosong.
    expect(visitIdShareText(const []), '');
    expect(
      visitIdShareText([
        rec('', kVisitPaid, at: '2026-12-10T14:57:00'),
      ]),
      '',
    );
  });

  testWidgets('status kunjungan: ketuk nama menyalin ID; tombol '
      'Kirim ID membagikan teks kelompok (BD)', (tester) async {
    String? clipboardText;
    Map<dynamic, dynamic>? shareArgs;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform,
        (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboardText = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    messenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/share'),
        (call) async {
      if (call.method == 'share') {
        shareArgs = call.arguments as Map<dynamic, dynamic>;
      }
      return 'ok';
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/share'), null);
    });

    final nowIso = DateTime.now().toIso8601String();
    await tester.runAsync(() async {
      await AppDb.deleteAllData();
      await AppDb.insertVisitStatus(VisitRecord(
          customerKey: '5346111',
          customerName: 'SALIN ORANG',
          status: kVisitPaid,
          createdAt: nowIso,
          sourceFile: 'EXCEL.xlsx'));
      await AppDb.insertVisitStatus(VisitRecord(
          customerKey: '5346222',
          customerName: 'JANJI ORANG',
          status: kVisitPromise,
          promiseDate: '2026-12-11',
          createdAt: nowIso,
          sourceFile: 'EXCEL.xlsx'));
    });
    await tester.runAsync(() async {
      await tester.pumpWidget(
          const MaterialApp(home: DocumentSearchScreen()));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await tester.pump();
    expect(find.text('SALIN ORANG'), findsOneWidget);
    expect(find.text('Kirim ID'), findsOneWidget);

    // Ketuk nama -> ID orang itu tersalin + snackbar konfirmasi.
    await tester.tap(find.text('SALIN ORANG'));
    await tester.pump();
    expect(clipboardText, '5346111');
    expect(find.text('ID pelanggan disalin.'), findsOneWidget);

    // Kirim ID -> lembar berbagi menerima teks per kelompok
    // status dari daftar yang sedang tampil.
    await tester.tap(find.text('Kirim ID'));
    await tester.pump();
    await tester.pump();
    expect(shareArgs, isNotNull);
    final shared = shareArgs!['text'] as String;
    expect(shared, contains('Janji Bayar 11 Desember 2026\n5346222'));
    expect(shared, contains('5346111'));
    expect(shared, contains('Lunas'));
    await tester.runAsync(() => AppDb.deleteAllData());
  });
}
