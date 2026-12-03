import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:tm_app/db.dart';
import 'package:tm_app/main.dart' as app;
import 'package:tm_app/models.dart';
import 'package:tm_app/screens/documents_screen.dart';
import 'package:tm_app/screens/home_screen.dart';
import 'package:tm_app/screens/import_screen.dart';
import 'package:tm_app/screens/notes_screen.dart';
import 'package:tm_app/screens/print_history_screen.dart';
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
  anTests();
  aoTests();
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

// ---------- Revisi AN: mode teks bebas di editor Catatan ----------
void anTests() {
  testWidgets('editor catatan: tempel utuh di mode Bebas, kembali '
      'ke baris jadi ceklis (AN)', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: NoteEditorScreen()));
    await tester.pump();
    // Beralih ke mode teks bebas: satu kolom utuh.
    await tester.tap(find.text('Bebas'));
    await tester.pump();
    expect(find.text('Mode Baris'), findsOneWidget);
    // Tempel teks banyak baris apa adanya (seperti dari WhatsApp).
    await tester.enterText(find.byType(TextField).last,
        '[x] AKIK — Rp298.527\n[ ] SAMIN B MAIL — Rp41.649');
    await tester.pump();
    // Kembali ke mode baris: penanda dikenali menjadi kotak
    // centang sungguhan, teksnya bersih dari penanda.
    await tester.tap(find.text('Mode Baris'));
    await tester.pump();
    expect(find.byType(Checkbox), findsNWidgets(2));
    expect(find.text('AKIK — Rp298.527'), findsOneWidget);
    expect(find.text('SAMIN B MAIL — Rp41.649'), findsOneWidget);
    // Baris pertama (yang [x]) tercentang.
    final boxes = tester
        .widgetList<Checkbox>(find.byType(Checkbox))
        .map((c) => c.value)
        .toList();
    expect(boxes, [true, false]);
  });

  testWidgets('editor catatan: simpan dari mode Bebas menyimpan '
      'teks apa adanya (AN)', (tester) async {
    await tester.runAsync(() => AppDb.deleteAllData());
    await tester.pumpWidget(const MaterialApp(home: NoteEditorScreen()));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'GALANGAN');
    await tester.tap(find.text('Bebas'));
    await tester.pump();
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
}

// ---------- Revisi AO: Cari Dokumen dua tab + kalender tanggal ----------
void aoTests() {
  testWidgets('cari dokumen: kalender memilih hari + tab Dokumen '
      'terpisah (AO)', (tester) async {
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
    // Tab Dokumen terpisah: tidak ada kartu kunjungan di sana,
    // yang tampil keadaan kosong dokumen.
    await tester.tap(find.text('Dokumen'));
    await tester.pump();
    expect(find.text('Belum ada dokumen'), findsOneWidget);
    expect(find.text('ORANG KEMARIN'), findsNothing);
    await tester.runAsync(() => AppDb.deleteAllData());
  });
}
