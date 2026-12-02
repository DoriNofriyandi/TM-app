import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../theme.dart';

/// Riwayat Cetak — menggantikan menu "Tampilkan Pelanggan Arsip"
/// (keputusan user 2026-12-02): struk yang dicetak HARI INI (total
/// rupiah + jumlah lembar + daftarnya) dan REKAP BULANAN (grafik batang
/// total rupiah per bulan + daftar bulan; ketuk bulan/bar batang untuk
/// melihat rincian cetakan bulan itu).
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

  void _openMonth(PrintMonthSummary month) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PrintMonthDetailScreen(month: month)),
    );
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
                            for (final e in today) _entryRow(e),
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

  Widget _entryRow(PrintLogEntry e) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: Text(
          printClockLabel(e.printedAt),
          style: const TextStyle(
            color: TmColors.accent,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        title: Text(e.customerName,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w600)),
        subtitle: Text(e.documentNumber,
            style: const TextStyle(
                fontFamily: 'monospace', color: TmColors.textDim)),
        trailing: Text(
          e.total == null ? '-' : formatRupiah(e.total!),
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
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

/// Rincian cetakan satu bulan (dari ketuk bulan / batang grafik).
class PrintMonthDetailScreen extends StatelessWidget {
  final PrintMonthSummary month;
  const PrintMonthDetailScreen({super.key, required this.month});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenTitle(periodLabel(month.period)),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text(
                  '${month.sheets} lembar • ${formatRupiah(month.totalRupiah)}',
                  style: const TextStyle(color: TmColors.textDim),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: month.entries.length,
                  itemBuilder: (ctx, i) {
                    final e = month.entries[i];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        title: Text(e.customerName,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          '${formatUpdatedAt(e.printedAt)} • '
                          '${e.documentNumber}',
                          style: const TextStyle(color: TmColors.textDim),
                        ),
                        trailing: Text(
                          e.total == null ? '-' : formatRupiah(e.total!),
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600),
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
