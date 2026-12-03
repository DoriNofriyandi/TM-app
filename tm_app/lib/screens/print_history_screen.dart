import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../theme.dart';

/// Riwayat Cetak — menggantikan menu "Tampilkan Pelanggan Arsip"
/// (keputusan user 2026-12-02): struk yang dicetak HARI INI (total
/// rupiah + jumlah lembar; daftar pelanggannya di balik satu baris
/// yang bisa diketuk — Revisi AF, tidak lagi berderet panjang di
/// sini) dan REKAP BULANAN (grafik batang total rupiah per bulan +
/// daftar bulan; ketuk bulan/bar batang untuk melihat rincian
/// cetakan bulan itu). Di layar rincian, setiap catatan bisa
/// digeser kiri untuk dihapus (Revisi AF) agar cetakan percobaan
/// tidak ikut terhitung.
class PrintHistoryScreen extends StatefulWidget {
  const PrintHistoryScreen({super.key});

  @override
  State<PrintHistoryScreen> createState() => _PrintHistoryScreenState();
}

class _PrintHistoryScreenState extends State<PrintHistoryScreen> {
  List<PrintLogEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entries = await AppDb.printLog();
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _loading = false;
    });
  }

  /// Buka rincian satu cakupan (hari ini / satu bulan); setelah
  /// kembali, muat ulang — di rincian catatan bisa dihapus
  /// (Revisi AF) dan total di layar ini harus ikut berubah.
  Future<void> _openEntries(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
    _load();
  }

  void _openMonth(PrintMonthSummary month) {
    _openEntries(PrintEntryListScreen.forMonth(period: month.period));
  }

  void _openToday() {
    _openEntries(PrintEntryListScreen.forDay(day: DateTime.now()));
  }

  @override
  Widget build(BuildContext context) {
    final today = printEntriesForDay(_entries, DateTime.now());
    final todaySummary = summarizePrintEntries(today);
    final months = summarizePrintMonths(_entries);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScreenTitle('Riwayat Cetak'),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        children: [
                          const _SectionHeader('Hari Ini'),
                          _TodaySummaryCard(summary: todaySummary),
                          const SizedBox(height: 12),
                          if (today.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'Belum ada struk yang dicetak hari ini.',
                                style: TextStyle(color: TmColors.textDim),
                              ),
                            )
                          else
                            // Revisi AF: daftar hari ini TIDAK lagi
                            // berderet panjang di layar ini — cukup
                            // satu baris yang bisa diketuk untuk
                            // melihat pelanggan yang dicetak (pola
                            // sama dengan baris bulan di bawah).
                            Card(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              child: ListTile(
                                title: const Text(
                                  'Lihat pelanggan yang dicetak',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  '${todaySummary.sheets} lembar',
                                  style: const TextStyle(
                                      color: TmColors.textDim),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      formatRupiah(todaySummary.totalRupiah),
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600),
                                    ),
                                    const Icon(Icons.chevron_right,
                                        color: TmColors.textDim),
                                  ],
                                ),
                                onTap: _openToday,
                              ),
                            ),
                          const SizedBox(height: 20),
                          const _SectionHeader('Rekap Bulanan'),
                          if (months.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'Belum ada riwayat cetak.',
                                style: TextStyle(color: TmColors.textDim),
                              ),
                            )
                          else ...[
                            MonthlyPrintBarChart(
                              months: months,
                              onTap: _openMonth,
                            ),
                            const SizedBox(height: 12),
                            for (final m in months)
                              Card(
                                margin:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: ListTile(
                                  title: Text(periodLabel(m.period),
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600)),
                                  subtitle: Text('${m.sheets} lembar',
                                      style: const TextStyle(
                                          color: TmColors.textDim)),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(formatRupiah(m.totalRupiah),
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600)),
                                      const Icon(Icons.chevron_right,
                                          color: TmColors.textDim),
                                    ],
                                  ),
                                  onTap: () => _openMonth(m),
                                ),
                              ),
                          ],
                          const SizedBox(height: 16),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Kartu ringkasan hari ini: total rupiah tercetak + jumlah lembar.
class _TodaySummaryCard extends StatelessWidget {
  final PrintPeriodSummary summary;
  const _TodaySummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TmColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TmColors.edge),
      ),
      child: Row(
        children: [
          Expanded(
            // Angka uang memakai amber ala Midnight Neon.
            child: _stat('Total rupiah hari ini',
                formatRupiah(summary.totalRupiah),
                valueColor: TmColors.money),
          ),
          Container(width: 1, height: 44, color: const Color(0xFF1C2B4D)),
          Expanded(
            child: _stat('Lembar hari ini', '${summary.sheets} lembar'),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, {Color? valueColor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: TmColors.textDim, fontSize: 12)),
        const SizedBox(height: 6),
        Text(value,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: valueColor ?? Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700)),
      ],
    );
  }
}

/// Grafik batang total rupiah per bulan — widget Flutter bawaan saja
/// (tanpa dependensi grafik): satu batang per bulan, tinggi sebanding
/// total rupiah, aksen cyan di atas kartu gelap, nilai Rp ringkas di
/// atas batang, label bulan pendek di bawahnya. Menampilkan maks 6
/// bulan terakhir (terlama di kiri, terbaru di kanan); batang bisa
/// diketuk untuk membuka rincian bulan itu.
class MonthlyPrintBarChart extends StatelessWidget {
  final List<PrintMonthSummary> months; // urut terbaru dulu
  final ValueChanged<PrintMonthSummary> onTap;
  const MonthlyPrintBarChart(
      {super.key, required this.months, required this.onTap});

  static const double _chartHeight = 110;

  @override
  Widget build(BuildContext context) {
    // Kronologis untuk grafik: terlama di kiri, terbaru di kanan.
    final shown = months.take(6).toList().reversed.toList();
    final maxTotal =
        shown.fold(0, (m, e) => e.totalRupiah > m ? e.totalRupiah : m);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
      decoration: BoxDecoration(
        color: TmColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TmColors.edge),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final m in shown)
            Expanded(child: _bar(context, m, maxTotal)),
        ],
      ),
    );
  }

  Widget _bar(BuildContext context, PrintMonthSummary m, int maxTotal) {
    final double barHeight = maxTotal <= 0
        ? 4
        : math.max(4.0, _chartHeight * m.totalRupiah / maxTotal);
    return InkWell(
      onTap: () => onTap(m),
      borderRadius: BorderRadius.circular(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formatRupiahCompact(m.totalRupiah),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: TmColors.textDim, fontSize: 10.5),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: _chartHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: 30,
                height: barHeight,
                decoration: const BoxDecoration(
                  color: TmColors.accent,
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(6)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            periodShortLabel(m.period),
            style: const TextStyle(color: Colors.white, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// Dialog konfirmasi hapus SATU catatan cetak (Revisi AF —
/// keputusan user 2026-12-03: cetakan percobaan/tester harus bisa
/// dikeluarkan dari Riwayat Cetak). Menyebut nomor dokumen + nama
/// pelanggan dan menegaskan akibatnya: catatan ini tidak lagi
/// dihitung dalam total rupiah dan jumlah lembar. Pola sama dengan
/// dialog hapus lain: Batal tombol teks, Hapus merah. Mengembalikan
/// true HANYA bila user menekan Hapus.
Future<bool> confirmDeletePrintEntryDialog(
  BuildContext context,
  PrintLogEntry e,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus catatan cetak ini?'),
      content: Text(
        "Catatan cetak dokumen '${e.documentNumber}' untuk "
        '${e.customerName}'
        '${e.total == null ? '' : ' (${formatRupiah(e.total!)})'} '
        'akan dihapus. Catatan yang dihapus tidak lagi dihitung '
        'dalam total rupiah dan jumlah lembar.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Latar yang tersingkap saat baris catatan cetak digeser ke kiri
/// (Revisi AF): merah, ikon tempat sampah di kanan — pola yang sama
/// dengan latar geser-hapus daftar Pelanggan, Riwayat Import, dan
/// Cari Dokumen.
class _PrintDeleteBackground extends StatelessWidget {
  const _PrintDeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.redAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 22),
      child: const Icon(Icons.delete, color: Colors.white),
    );
  }
}

/// Rincian catatan cetak satu cakupan: HARI INI (dari baris "Lihat
/// pelanggan yang dicetak") atau SATU BULAN (dari Rekap Bulanan).
/// Menggantikan layar rincian bulan statis sebelumnya. Setiap
/// baris bisa digeser kiri untuk dihapus (Revisi AF) — ringkasan
/// di kepala layar ini langsung berubah, dan layar Riwayat Cetak
/// memuat ulang setelah kembali dari sini.
class PrintEntryListScreen extends StatefulWidget {
  final String title;
  final bool Function(PrintLogEntry) inScope;
  final bool showClock;

  const PrintEntryListScreen._({
    required this.title,
    required this.inScope,
    required this.showClock,
  });

  factory PrintEntryListScreen.forDay({required DateTime day}) {
    return PrintEntryListScreen._(
      title: 'Dicetak Hari Ini',
      inScope: (e) {
        final d = e.printedDate;
        return d != null &&
            d.year == day.year &&
            d.month == day.month &&
            d.day == day.day;
      },
      showClock: true,
    );
  }

  factory PrintEntryListScreen.forMonth({required String period}) {
    return PrintEntryListScreen._(
      title: periodLabel(period),
      inScope: (e) {
        final d = e.printedDate;
        if (d == null) return false;
        final p = '${d.year}-${d.month.toString().padLeft(2, '0')}';
        return p == period;
      },
      showClock: false,
    );
  }

  @override
  State<PrintEntryListScreen> createState() => _PrintEntryListScreenState();
}

class _PrintEntryListScreenState extends State<PrintEntryListScreen> {
  List<PrintLogEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await AppDb.printLog();
    if (!mounted) return;
    setState(() {
      _entries = all.where(widget.inScope).toList()
        ..sort((a, b) => b.printedAt.compareTo(a.printedAt));
      _loading = false;
    });
  }

  /// Hapus satu catatan setelah geseran dikonfirmasi user (Revisi
  /// AF): keluarkan dari daftar lebih dulu (syarat Dismissible),
  /// lalu hapus baris print_log-nya dan muat ulang. Hanya catatan
  /// cetaknya — dokumen dan data pelanggan tidak disentuh.
  Future<void> _deleteEntry(PrintLogEntry e) async {
    setState(() => _entries.removeWhere((x) => x.id == e.id));
    if (e.id != null) await AppDb.deletePrintLogEntry(e.id!);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final summary = summarizePrintEntries(_entries);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenTitle(widget.title),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text(
                  '${summary.sheets} lembar • '
                  '${formatRupiah(summary.totalRupiah)}',
                  style: const TextStyle(color: TmColors.textDim),
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _entries.isEmpty
                        ? const EmptyState(
                            icon: Icons.print_outlined,
                            title: 'Belum ada catatan cetak',
                            message:
                                'Catatan cetak pada cakupan ini tampil '
                                'di sini.',
                          )
                        : ListView.builder(
                            itemCount: _entries.length,
                            itemBuilder: (ctx, i) {
                              final e = _entries[i];
                              // Revisi AF: geser ke kiri = hapus
                              // catatan, pola sama dengan layar
                              // lain — dialog konfirmasi menentukan
                              // jadi/tidak; Batal mengembalikan
                              // baris ke posisi semula.
                              return Dismissible(
                                key: ValueKey('print-log-${e.id}'),
                                direction: DismissDirection.endToStart,
                                background: const _PrintDeleteBackground(),
                                confirmDismiss: (_) =>
                                    confirmDeletePrintEntryDialog(context, e),
                                onDismissed: (_) => _deleteEntry(e),
                                child: Card(
                                  margin:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: ListTile(
                                    leading: widget.showClock
                                        ? Text(
                                            printClockLabel(e.printedAt),
                                            style: const TextStyle(
                                              color: TmColors.accent,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15,
                                            ),
                                          )
                                        : null,
                                    title: Text(e.customerName,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600)),
                                    subtitle: Text(
                                      widget.showClock
                                          ? e.documentNumber
                                          : '${formatUpdatedAt(e.printedAt)} • '
                                              '${e.documentNumber}',
                                      style: TextStyle(
                                        fontFamily: widget.showClock
                                            ? 'monospace'
                                            : null,
                                        color: TmColors.textDim,
                                      ),
                                    ),
                                    trailing: Text(
                                      e.total == null
                                          ? '-'
                                          : formatRupiah(e.total!),
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
