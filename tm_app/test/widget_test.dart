// Tes unit dasar untuk logika struk, periode, dan RBM.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tm_app/models.dart';
import 'package:tm_app/receipt.dart';
import 'package:tm_app/screens/home_screen.dart';
import 'package:tm_app/screens/print_history_screen.dart';
import 'package:tm_app/screens/templates_screen.dart';
import 'package:tm_app/theme.dart';

void main() {
  test('struk tanpa tagihan: Rupiah tagihan tampil "-" (revisi R)', () {
    const c = Customer(idpel: '12345', name: 'Budi', tariff: 'R1', powerVa: 900);
    final out = renderReceipt(
      template: kDefaultTemplate,
      customer: c,
      bill: null,
      now: DateTime(2026, 12, 2, 18, 5),
    );
    expect(out.contains('Budi'), isTrue);
    // Revisi R (menggantikan sembunyi-baris Revisi A): baris
    // {{billing_amount}} TETAP tampil, nilainya "-".
    expect(out.contains('Rupiah tagihan  : -'), isTrue);
    expect(out.contains('TOTAL BAYAR: -'), isTrue);
    expect(out.contains('Tanggal     : 02/12/2026'), isTrue);
    expect(out.contains('Daya        : 900 VA'), isTrue);
  });

  test('baris berisi {{billing_amount}} tetap tampil "-" bila kosong',
      () {
    const c = Customer(idpel: '12345', name: 'Budi');
    final out = renderReceipt(
      template: 'Halo {{customer_name}}\nTagihan: {{billing_amount}} per '
          'bulan\nSelesai',
      customer: c,
      bill: null,
      now: DateTime(2026, 12, 2, 18, 5),
    );
    expect(out, 'Halo Budi\nTagihan: - per bulan\nSelesai');
  });

  test('dokumen baru tidak menyalin nominal tagihan (revisi R)', () {
    // Kasus user: pelanggan punya tagihan RPTAG Rp 13.330 dari Excel,
    // tetapi dokumen barunya harus mulai TANPA nominal.
    const c = Customer(
        id: 9, idpel: '534680061341', name: 'KENCONG BINTI MAITAM');
    const bill = Bill(
        customerId: 9, period: '2026-12', amount: 13330, adminFee: 5000);
    final doc = blankReceiptDocument(
      number: 'DOK-20261202-7249',
      customer: c,
      adminFee: 5000,
      now: DateTime(2026, 12, 2, 23, 18),
    );
    expect(doc.amount, isNull);
    expect(doc.total, isNull);
    expect(doc.period, '2026-12'); // bulan berjalan (Revisi B)
    expect(doc.adminFee, 5000); // admin global tetap dari pengaturan
    // Render seperti layar Rincian Tagihan (override dari dokumen):
    // nominal tagihan TIDAK muncul; Rupiah tagihan dan total "-".
    final out = renderReceipt(
      template: kDefaultTemplate,
      customer: c,
      bill: null,
      periodOverride: doc.period,
      amountOverride: doc.amount,
      clearAmount: doc.amount == null,
      adminFee: doc.adminFee,
      now: DateTime(2026, 12, 2, 23, 18),
    );
    expect(out.contains('13.330'), isFalse);
    expect(out.contains('Rupiah tagihan  : -'), isTrue);
    expect(out.contains('Admin global    : Rp 5.000'), isTrue);
    expect(out.contains('TOTAL BAYAR: -'), isTrue);
    // Tagihan aslinya sendiri tidak berubah (dokumen lama/bill utuh).
    expect(bill.amount, 13330);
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

  test('tanggal & jam dokumen: format dd/MM/yyyy dan HH:mm (revisi G)',
      () {
    const c = Customer(idpel: '12345', name: 'Budi');
    final out = renderReceipt(
      template: '{{document_date}} {{document_time}}',
      customer: c,
      bill: null,
      now: DateTime(2026, 11, 2, 19, 5),
    );
    // Contoh persis dari user: 02/11/2026, jam 24 jam.
    expect(out, '02/11/2026 19:05');
    expect(
        RegExp(r'^\d{2}/\d{2}/\d{4} \d{2}:\d{2}$').hasMatch(out), isTrue);
  });

  test('tanggal & jam dokumen bawaan berasal dari waktu render (revisi G)',
      () {
    const c = Customer(idpel: '12345', name: 'Budi');
    final before = DateTime.now();
    final out = renderReceipt(
      template: '{{document_date}} {{document_time}}',
      customer: c,
      bill: null,
    );
    final after = DateTime.now();
    // Tanpa argumen now, nilainya harus waktu render: tanggal hari ini
    // dan jam saat ini (toleransi pergantian menit/tengah malam di
    // antara sebelum dan sesudah render).
    String d(DateTime t) =>
        '${t.day.toString().padLeft(2, '0')}/'
        '${t.month.toString().padLeft(2, '0')}/${t.year}';
    String h(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}';
    final parts = out.split(' ');
    expect(parts.length, 2);
    expect({d(before), d(after)}.contains(parts[0]), isTrue);
    expect({h(before), h(after)}.contains(parts[1]), isTrue);
  });

  testWidgets('chip placeholder editor kecil dan lengkap 10 (revisi H)',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: TemplateEditorScreen()),
    );
    await tester.pump();
    // Semua 10 chip ada dengan urutan label sesuai kPlaceholders.
    final chips = find.byType(ActionChip);
    expect(chips, findsNWidgets(kPlaceholders.length));
    for (final p in kPlaceholders) {
      expect(find.text(p['label']!), findsOneWidget);
    }
    // Chip terakhir adalah "Jam dokumen" dan chip memang kecil (< 36px).
    final lastRect = tester.getRect(chips.last);
    expect(lastRect.height, lessThan(36));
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
    // Revisi R: baris Rupiah tagihan tampil dengan nominal setelah terisi.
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

  PrintLogEntry cetak(String at, int? total, [String nama = 'Budi']) =>
      PrintLogEntry(
        printedAt: at,
        documentNumber: 'DOK-20261202-0001',
        customerName: nama,
        total: total,
      );

  test('riwayat cetak: agregasi hari ini (lembar + total rupiah)', () {
    final entries = [
      cetak('2026-12-02T08:00:00.000', 50000),
      cetak('2026-12-02T09:30:00.000', 25000),
      // Tanpa nominal: lembarnya tetap dihitung, rupiahnya 0.
      cetak('2026-12-02T10:15:00.000', null),
      cetak('2026-12-01T21:00:00.000', 70000), // kemarin — bukan hari ini
    ];
    final today = printEntriesForDay(entries, DateTime(2026, 12, 2));
    expect(today.length, 3);
    // Urut terbaru dulu.
    expect(today.first.printedAt, '2026-12-02T10:15:00.000');
    final sum = summarizePrintEntries(today);
    expect(sum.sheets, 3);
    expect(sum.totalRupiah, 75000);
  });

  test('riwayat cetak: agregasi per bulan urut terbaru dulu', () {
    final entries = [
      cetak('2026-11-15T07:30:00.000', 30000),
      cetak('2026-12-02T08:00:00.000', 50000),
      cetak('2026-11-30T07:00:00.000', 10000),
      cetak('2026-12-01T21:00:00.000', 70000),
    ];
    final months = summarizePrintMonths(entries);
    expect(months.map((m) => m.period).toList(), ['2026-12', '2026-11']);
    expect(months[0].sheets, 2);
    expect(months[0].totalRupiah, 120000);
    expect(months[1].sheets, 2);
    expect(months[1].totalRupiah, 40000);
    // Entri di dalam bulan juga terbaru dulu.
    expect(months[0].entries.first.printedAt, '2026-12-02T08:00:00.000');
    expect(months[1].entries.first.printedAt, '2026-11-30T07:00:00.000');
  });

  test('riwayat cetak: entri bolak-balik map + label jam', () {
    const e = PrintLogEntry(
      id: 7,
      printedAt: '2026-12-02T19:05:00.000',
      documentNumber: 'DOK-20261202-1234',
      customerName: 'Budi',
      total: 52500,
    );
    final back = PrintLogEntry.fromMap(e.toMap());
    expect(back.id, 7);
    expect(back.printedAt, e.printedAt);
    expect(back.documentNumber, 'DOK-20261202-1234');
    expect(back.customerName, 'Budi');
    expect(back.total, 52500);
    expect(printClockLabel(e.printedAt), '19:05');
    expect(printClockLabel(''), '-');
  });

  test('format rupiah ringkas untuk label grafik', () {
    expect(formatRupiahCompact(2500000), 'Rp 2,5 jt');
    expect(formatRupiahCompact(2000000), 'Rp 2 jt');
    expect(formatRupiahCompact(850000), 'Rp 850 rb');
    expect(formatRupiahCompact(75000), 'Rp 75 rb');
    expect(formatRupiahCompact(500), 'Rp 500');
    expect(formatRupiahCompact(0), 'Rp 0');
  });

  test('label pendek periode untuk grafik batang', () {
    expect(periodShortLabel('2026-12'), 'Des 26');
    expect(periodShortLabel('2026-01'), 'Jan 26');
    expect(periodShortLabel('2025-05'), 'Mei 25');
    expect(periodShortLabel('acak'), 'acak');
  });

  testWidgets('grafik batang rekap bulanan: label + ketuk batang',
      (tester) async {
    PrintMonthSummary bulan(String p, int total) => PrintMonthSummary(
          period: p,
          sheets: 3,
          totalRupiah: total,
          entries: const [],
        );
    PrintMonthSummary? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonthlyPrintBarChart(
            // Urut terbaru dulu, seperti keluaran summarizePrintMonths.
            months: [bulan('2026-12', 120000), bulan('2026-11', 40000)],
            onTap: (m) => tapped = m,
          ),
        ),
      ),
    );
    await tester.pump();
    // Label bulan pendek + nilai ringkas tampil.
    expect(find.text('Des 26'), findsOneWidget);
    expect(find.text('Nov 26'), findsOneWidget);
    expect(find.text('Rp 120 rb'), findsOneWidget);
    expect(find.text('Rp 40 rb'), findsOneWidget);
    // Ketuk batang bulan Desember membuka rinciannya.
    await tester.tap(find.text('Des 26'));
    await tester.pump();
    expect(tapped?.period, '2026-12');
  });

  test('label penanda sumber pelanggan (revisi C)', () {
    expect(sourceFileLabel(''), 'Import awal');
    expect(sourceFileLabel(kSourceManual), 'Input manual');
    expect(sourceFileLabel('WO_KHUSUS.xlsx'), 'WO_KHUSUS.xlsx');
  });

  test('normalisasi nama kelompok sumber (revisi P)', () {
    expect(normalizedSourceName('Buku (26).xlsx'), 'Buku (26).xlsx');
    expect(normalizedSourceName('  RBM Diar.xlsx  '), 'RBM Diar.xlsx');
    expect(normalizedSourceName(''), isNull);
    expect(normalizedSourceName('   '), isNull);
  });

  testWidgets('dialog ganti nama file: terisi nama kelompok, kosong '
      'nonaktif, Simpan mengembalikan nama baru (revisi P)',
      (tester) async {
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTmTheme(),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Center(
              child: FilledButton(
                onPressed: () async {
                  result = await renameSourceDialog(ctx, '');
                },
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    expect(find.text('Ganti nama file'), findsOneWidget);
    // Field terisi nama kelompok saat ini ("Import awal" untuk raw '').
    expect(find.text('Import awal'), findsOneWidget);

    // Kosongkan field -> tombol Simpan nonaktif.
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    final simpan = tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Simpan'));
    expect(simpan.onPressed, isNull);

    // Isi nama berkas asli -> Simpan -> nama baru dikembalikan.
    await tester.enterText(find.byType(TextField), 'Buku (26).xlsx');
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Ganti nama file'), findsNothing);
    expect(result, 'Buku (26).xlsx');
  });

  testWidgets('geser kiri pelanggan: dialog konfirmasi — Batal menahan, '
      'Hapus menghilangkan (revisi geser-hapus)', (tester) async {
    const c = Customer(id: 7, idpel: '12345', name: 'BUDI SANTOSO');
    await tester.pumpWidget(const _SwipeDeleteHarness(customer: c));
    expect(find.text('BUDI SANTOSO'), findsOneWidget);

    // Geser ke kiri -> dialog konfirmasi berisi nama pelanggan.
    await tester.drag(find.text('BUDI SANTOSO'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Hapus pelanggan?'), findsOneWidget);
    expect(find.textContaining('BUDI SANTOSO'), findsWidgets);

    // Batal -> dialog tertutup, baris kembali dan tidak terhapus.
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus pelanggan?'), findsNothing);
    expect(find.text('BUDI SANTOSO'), findsOneWidget);

    // Geser lagi -> Hapus -> baris hilang dari daftar.
    await tester.drag(find.text('BUDI SANTOSO'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('BUDI SANTOSO'), findsNothing);
    expect(find.text('Daftar kosong'), findsOneWidget);
  });

  test('huruf awal avatar neon: satu huruf pertama nama (revisi O)', () {
    expect(initialsForName('A D I'), 'A');
    expect(initialsForName('A SATIBI B IYAS'), 'A');
    expect(initialsForName('AC B RUMIN'), 'A');
    expect(initialsForName('KENCONG BINTI MAITAM'), 'K');
    expect(initialsForName('BUDI'), 'B');
    expect(initialsForName('  siti  rahayu '), 'S');
    expect(initialsForName(''), '?');
  });

  test('warna avatar neon deterministik dari palet', () {
    expect(neonColorFor('A D I'), neonColorFor('A D I'));
    expect(TmColors.avatarPalette.contains(neonColorFor('A D I')), isTrue);
    expect(
        TmColors.avatarPalette.contains(neonColorFor('A SATIBI B IYAS')),
        isTrue);
  });

  test('font tema adalah Inter terbundel gaya iPhone (revisi S)', () {
    expect(buildTmTheme().textTheme.bodyMedium?.fontFamily, 'Inter');
  });

  testWidgets('strip teks berjalan menampilkan TM DESIGN BY DN (revisi M)',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTmTheme(),
        home: const Scaffold(body: MarqueeStrip()),
      ),
    );
    // Teks unit marquee dirender berulang untuk mengisi strip.
    expect(find.textContaining('TM DESIGN BY DN'), findsWidgets);
    // Animasi bergeser: posisi berubah seiring waktu.
    final strip = find.byType(MarqueeStrip);
    await tester.pump(const Duration(milliseconds: 300));
    expect(strip, findsOneWidget);
  });
}

/// Kerangka uji kecil untuk pola geser-hapus daftar Pelanggan: memakai
/// latar + dialog ASLI dari home_screen.dart, tanpa memompa HomeScreen
/// utuh (yang butuh database/izin) agar tesnya tidak rapuh.
class _SwipeDeleteHarness extends StatefulWidget {
  final Customer customer;
  const _SwipeDeleteHarness({required this.customer});

  @override
  State<_SwipeDeleteHarness> createState() => _SwipeDeleteHarnessState();
}

class _SwipeDeleteHarnessState extends State<_SwipeDeleteHarness> {
  bool _gone = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: buildTmTheme(),
      home: Scaffold(
        body: _gone
            ? const Center(child: Text('Daftar kosong'))
            // Builder memberi context DI BAWAH MaterialApp — context
            // State harness sendiri berada di atasnya dan tidak punya
            // MaterialLocalizations untuk showDialog.
            : Builder(
                builder: (innerCtx) => Dismissible(
                  key: ValueKey('customer-${widget.customer.id}'),
                  direction: DismissDirection.endToStart,
                  background: const CustomerDeleteBackground(),
                  confirmDismiss: (_) =>
                      confirmDeleteCustomerDialog(innerCtx, widget.customer),
                  onDismissed: (_) => setState(() => _gone = true),
                  child: Card(
                    child: ListTile(title: Text(widget.customer.name)),
                  ),
                ),
              ),
      ),
    );
  }
}
