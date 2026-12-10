import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../theme.dart';

/// Dialog konfirmasi hapus SATU dokumen (Revisi AB — keputusan user
/// 2026-12-03: Cari Dokumen diberi akses hapus geser kiri seperti
/// daftar pelanggan dan Riwayat Import). Menyebut nomor dokumen dan
/// nama pelanggan, dan menegaskan bahwa yang dihapus HANYA dokumennya
/// — data pelanggan dan tagihannya TIDAK ikut terhapus, catatan
/// Riwayat Cetak juga tetap tersimpan. Pola sama dengan dialog hapus
/// Riwayat Import: Batal berupa tombol teks, Hapus merah.
/// Mengembalikan true HANYA bila user menekan Hapus; Batal / tutup
/// dialog mengembalikan false sehingga baris kembali ke tempatnya.
Future<bool> confirmDeleteDocumentDialog(
  BuildContext context,
  ReceiptDocument doc,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus dokumen ini?'),
      content: Text(
        "Dokumen '${doc.number}' untuk ${doc.customerName} akan "
        'dihapus. Hanya dokumennya yang dihapus. Data pelanggan dan '
        'tagihannya TIDAK ikut terhapus.',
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

/// Dialog konfirmasi hapus SEMUA dokumen yang sedang tampil (Revisi
/// AB — tombol "Hapus semua" di layar Cari Dokumen). [filtered]
/// menandai pencarian sedang aktif: yang dihapus hanya hasil
/// pencarian yang tampil, bukan seluruh dokumen. Penegasan sama
/// dengan [confirmDeleteDocumentDialog]: hanya dokumennya, data
/// pelanggan dan tagihannya TIDAK terpengaruh.
Future<bool> confirmDeleteAllDocumentsDialog(
  BuildContext context,
  int count, {
  required bool filtered,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus semua dokumen?'),
      content: Text(
        filtered
            ? '${formatRupiahPlain(count)} dokumen hasil pencarian ini '
                'akan dihapus. Hanya dokumennya yang dihapus. Data '
                'pelanggan dan tagihannya TIDAK ikut terhapus.'
            : 'Seluruh ${formatRupiahPlain(count)} dokumen akan '
                'dihapus. Hanya dokumennya yang dihapus. Data '
                'pelanggan dan tagihannya TIDAK ikut terhapus.',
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

/// Dialog konfirmasi hapus SATU catatan status kunjungan/
/// pembayaran (Revisi AK): catatan tampil di Cari Dokumen dan
/// bisa dihapus dengan geser kiri, seperti dokumen. Teks
/// menegaskan akibatnya ke warna kartu pelanggan: status
/// pelanggan mengikuti catatan sebelumnya, atau hilang bila
/// ini satu-satunya catatan.
Future<bool> confirmDeleteVisitRecordDialog(
  BuildContext context,
  VisitRecord rec,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus catatan status ini?'),
      content: Text(
        "Catatan '${rec.label}' untuk ${rec.customerName} akan "
        'dihapus. Status pelanggan akan mengikuti catatan '
        'sebelumnya, atau hilang bila tidak ada catatan lain.',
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

/// Latar yang tersingkap saat kartu dokumen digeser ke kiri (Revisi
/// AB): merah, ikon tempat sampah di kanan — pola yang sama dengan
/// latar geser-hapus daftar Pelanggan dan Riwayat Import.
class _DocumentDeleteBackground extends StatelessWidget {
  const _DocumentDeleteBackground();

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

/// Cari Dokumen — catatan status kunjungan & pembayaran per
/// tanggal (tab Status Kunjungan) dan rekap hariannya (tab
/// Detail, Revisi AR). Nama layarnya tetap "Cari Dokumen"
/// seperti menu asalnya; daftar dokumen rincian tagihan tidak
/// lagi ditampilkan di sini sejak Revisi AR (dokumen dibuka
/// kembali lewat Riwayat Cetak — Revisi AS). Dialog-dialog
/// hapus dokumen Revisi AB di atas dipertahankan sebagai
/// pembantu (masih diuji unit), walau daftarnya sudah pindah.
class DocumentSearchScreen extends StatefulWidget {
  const DocumentSearchScreen({super.key});

  @override
  State<DocumentSearchScreen> createState() => _DocumentSearchScreenState();
}

class _DocumentSearchScreenState extends State<DocumentSearchScreen> {
  List<VisitRecord> _records = [];
  Map<String, String> _sourceByKey = {};
  String? _statusFilter; // Revisi AM: null = semua status
  String _query = '';
  bool _loading = true;

  /// Revisi AO: layar dipisah dua tab — Status Kunjungan dan
  /// Dokumen — agar dokumen rincian tagihan TIDAK lagi menumpuk
  /// di bawah daftar kunjungan.
  /// Revisi AR: tab kedua diganti Detail (rekap kunjungan per
  /// tanggal); daftar dokumen tidak lagi ditampilkan di layar
  /// ini (dokumen tetap dibuat dari Rincian Tagihan dan dibuka
  /// kembali lewat Riwayat Cetak — Revisi AS).
  int _tab = 0; // 0 = Status Kunjungan, 1 = Detail

  /// Revisi AO: tanggal kunjungan yang sedang ditampilkan,
  /// dipilih seperti kalender (hari ini secara bawaan).
  DateTime _selectedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDay = DateTime(now.year, now.month, now.day);
    _load();
  }

  /// Catatan status yang cocok dengan pencarian berjalan
  /// (Revisi AK): disaring menurut nama pelanggan / idpel.
  List<VisitRecord> get _filteredRecords {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _records;
    return _records
        .where((r) =>
            r.customerName.toLowerCase().contains(q) ||
            r.customerKey.toLowerCase().contains(q))
        .toList();
  }

  /// Catatan status setelah saringan tombol status (Revisi AM).
  List<VisitRecord> get _visibleRecords {
    final f = _statusFilter;
    if (f == null) return _filteredRecords;
    return _filteredRecords.where((r) => r.status == f).toList();
  }

  /// Catatan pada tanggal terpilih saja (Revisi AO): hasilnya
  /// dipilih per hari lewat kalender, bukan menumpuk semua
  /// hari ke bawah.
  List<VisitRecord> get _recordsForDay =>
      _visibleRecords.where(_isOnSelectedDay).toList();

  /// SEMUA catatan pada tanggal terpilih (Revisi AR): untuk
  /// rekap tab Detail — tanpa saringan pencarian/status.
  List<VisitRecord> get _allRecordsForDay =>
      _records.where(_isOnSelectedDay).toList();

  bool _isOnSelectedDay(VisitRecord r) {
    final t = DateTime.tryParse(r.createdAt);
    return t != null &&
        t.year == _selectedDay.year &&
        t.month == _selectedDay.month &&
        t.day == _selectedDay.day;
  }

  bool get _isToday {
    final now = DateTime.now();
    return _selectedDay.year == now.year &&
        _selectedDay.month == now.month &&
        _selectedDay.day == now.day;
  }

  String get _selectedDayIso {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${_selectedDay.year}-${two(_selectedDay.month)}-'
        '${two(_selectedDay.day)}';
  }

  /// Geser tanggal terpilih (Revisi AO): panah kiri/kanan di
  /// samping baris kalender.
  void _shiftDay(int days) {
    setState(() {
      _selectedDay = _selectedDay.add(Duration(days: days));
    });
  }

  /// Pilih tanggal dari kalender (Revisi AO): tanggal sekarang
  /// dan tanggal-tanggal sebelumnya bisa dilihat hasilnya.
  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: 'Tanggal kunjungan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDay = DateTime(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _load() async {
    final records = await AppDb.visitStatuses();
    final sources = await AppDb.customerSourceByIdpel();
    if (!mounted) return;
    setState(() {
      _records = records;
      _sourceByKey = sources;
      _loading = false;
    });
  }

  /// Salin ID pelanggan satu catatan (Revisi BD — permintaan
  /// user 2026-12-10): ketuk nama pelanggan pada kartu status
  /// menyalin idpel orang itu ke clipboard, siap ditempel ke
  /// aplikasi PPOB. Pesan konfirmasi mengikuti gaya salin ID
  /// yang sudah ada di Detail Pelanggan.
  Future<void> _copyCustomerId(VisitRecord rec) async {
    await Clipboard.setData(ClipboardData(text: rec.customerKey));
    if (!mounted) return;
    showTmSnackBar(context, 'ID pelanggan disalin.');
  }

  /// Kirim ID pelanggan per kelompok status sebagai teks biasa
  /// (Revisi BD): disusun dari daftar yang SEDANG TAMPIL —
  /// tanggal terpilih + saringan pencarian/status yang aktif —
  /// lalu dibagikan lewat lembar berbagi Android (WhatsApp
  /// dsb.). Format teksnya di [visitIdShareText].
  Future<void> _shareIds(List<VisitRecord> records) async {
    final text = visitIdShareText(records);
    if (text.isEmpty) {
      showTmSnackBar(context, 'Tidak ada ID untuk dikirim.');
      return;
    }
    await SharePlus.instance
        .share(ShareParams(text: text, subject: 'ID Pelanggan'));
  }

  /// Hapus satu catatan status setelah geseran dikonfirmasi
  /// (Revisi AK): pola sama dengan hapus dokumen — warna kartu
  /// pelanggan menyesuaikan catatan terbarunya yang tersisa
  /// saat daftar Pelanggan dimuat ulang.
  Future<void> _deleteRecord(VisitRecord rec) async {
    setState(() => _records.removeWhere((e) => e.id == rec.id));
    if (rec.id != null) await AppDb.deleteVisitStatus(rec.id!);
    _load();
  }

  /// Satu kartu catatan status kunjungan/pembayaran (Revisi
  /// AK): geser ke kiri = hapus, pola sama dengan dokumen.
  /// Revisi AM: kartu menyertakan keterangan berkas Excel asal
  /// pelanggannya — potret saat dicatat; catatan lama tanpa
  /// potret dilengkapi dari data pelanggan berjalan.
  /// Revisi AO: kartu dibuat RINGKAS (avatar lebih kecil, info
  /// digabung sebaris) agar daftar tidak menyusun panjang ke
  /// bawah.
  Widget _recordTile(VisitRecord rec) {
    final source = rec.sourceFile.isNotEmpty
        ? rec.sourceFile
        : (_sourceByKey[rec.customerKey] ?? '');
    final t = DateTime.tryParse(rec.createdAt);
    String two(int v) => v.toString().padLeft(2, '0');
    final jam = t == null ? '' : '${two(t.hour)}:${two(t.minute)}';
    return Dismissible(
      key: ValueKey('visit-${rec.id}'),
      direction: DismissDirection.endToStart,
      background: const _DocumentDeleteBackground(),
      confirmDismiss: (_) => confirmDeleteVisitRecordDialog(context, rec),
      onDismissed: (_) => _deleteRecord(rec),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 3),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              NeonAvatar(name: rec.customerName, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Revisi BD: ketuk nama menyalin ID
                        // pelanggan catatan ini ke clipboard
                        // (lihat _copyCustomerId).
                        Expanded(
                          child: InkWell(
                            onTap: () => _copyCustomerId(rec),
                            child: Text(
                              rec.customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: TmColors.text,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14.5),
                            ),
                          ),
                        ),
                        Text(
                          jam,
                          style: TextStyle(
                              color: TmColors.textFaint, fontSize: 11.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1),
                    Row(
                      children: [
                        Text(
                          rec.label,
                          style: TextStyle(
                              color: rec.isPaid
                                  ? TmColors.green
                                  : TmColors.dangerText,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600),
                        ),
                        Expanded(
                          child: Text(
                            ' • ID: ${rec.customerKey} • '
                            '${source.isEmpty ? 'Import awal' : source}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: TmColors.textFaint, fontSize: 11.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Baris pemilih tanggal kunjungan (Revisi AO): ketuk tanggal
  /// untuk membuka kalender; panah kiri/kanan berpindah hari.
  /// Kanan nonaktif pada hari ini (tidak ada kunjungan masa
  /// depan).
  Widget _dateSelector(int count) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          color: TmColors.textDim,
          tooltip: 'Hari sebelumnya',
          onPressed: () => _shiftDay(-1),
        ),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: _pickDay,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.calendar_month_outlined,
                      size: 17, color: TmColors.accent),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '${visitDayLabel(_selectedDayIso, DateTime.now())}'
                      ' • $count kunjungan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: TmColors.textDim,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          color: TmColors.textDim,
          tooltip: 'Hari berikutnya',
          onPressed: _isToday ? null : () => _shiftDay(1),
        ),
      ],
    );
  }

  /// Baris tombol saring status (Revisi AM): Semua / Sudah
  /// dikunjungi / Janji bayar / Lunas — menyaring seksi catatan
  /// status saja, dokumen tidak ikut tersaring.
  Widget _statusFilterChips() {
    Widget chip(String label, String? value) => Padding(
          padding: const EdgeInsets.only(right: 6),
          child: ChoiceChip(
            label: Text(label),
            selected: _statusFilter == value,
            onSelected: (_) => setState(() => _statusFilter = value),
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 2),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            chip('Semua', null),
            chip('Sudah dikunjungi', kVisitVisited),
            chip('Janji bayar', kVisitPromise),
            chip('Lunas', kVisitPaid),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScreenTitle('Cari Dokumen'),
              TextField(
                decoration: InputDecoration(
                  prefixIcon:
                      Icon(Icons.search, color: TmColors.textDim),
                  hintText: 'Cari nama pelanggan atau ID pelanggan',
                  hintStyle: TextStyle(color: TmColors.textDim),
                  filled: true,
                  fillColor: TmColors.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide(color: TmColors.accent),
                  ),
                ),
                style: TextStyle(color: TmColors.text),
                onChanged: (v) {
                  _query = v;
                  _load();
                },
              ),
              const SizedBox(height: 12),
              // Revisi AO: dua tab terpisah. Revisi AR: tab
              // kedua menjadi Detail (rekap kunjungan) — daftar
              // dokumen tidak lagi ditampilkan di layar ini.
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(
                    value: 0,
                    icon: Icon(Icons.directions_walk, size: 17),
                    label: Text('Status Kunjungan'),
                  ),
                  ButtonSegment(
                    value: 1,
                    icon: Icon(Icons.summarize_outlined, size: 17),
                    label: Text('Detail'),
                  ),
                ],
                selected: {_tab},
                onSelectionChanged: (s) =>
                    setState(() => _tab = s.first),
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  textStyle: const TextStyle(fontSize: 13),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _tab == 0
                        ? _statusTab()
                        : _detailTab(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tab Status Kunjungan (Revisi AO): saringan status +
  /// pemilih tanggal kalender + kartu ringkas hari terpilih.
  Widget _statusTab() {
    if (_records.isEmpty && _query.trim().isEmpty) {
      return const EmptyState(
        icon: Icons.directions_walk,
        title: 'Belum ada catatan status',
        message: 'Geser kartu pelanggan ke kanan di daftar '
            'Pelanggan untuk mencatat kunjungan, janji bayar, '
            'atau lunas — hasilnya tampil di sini per tanggal.',
      );
    }
    final dayRecords = _recordsForDay;
    return ListView(
      children: [
        _statusFilterChips(),
        _dateSelector(dayRecords.length),
        // Revisi BD: kirim ID pelanggan daftar yang sedang
        // tampil (tanggal + saringan aktif) sebagai teks per
        // kelompok status lewat lembar berbagi.
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed:
                dayRecords.isEmpty ? null : () => _shareIds(dayRecords),
            icon: const Icon(Icons.share, size: 16),
            label: const Text('Kirim ID'),
            style: TextButton.styleFrom(
              foregroundColor: TmColors.accent,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ),
        if (dayRecords.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              _statusFilter != null
                  ? 'Tidak ada kunjungan dengan status ini pada '
                      'tanggal ini.'
                  : 'Tidak ada kunjungan pada tanggal ini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: TmColors.textDim, fontSize: 12.5),
            ),
          ),
        for (final rec in dayRecords) _recordTile(rec),
      ],
    );
  }

  /// Tab Detail (Revisi AR — menggantikan tab Dokumen):
  /// rekap kunjungan pada tanggal terpilih — total kunjungan
  /// + rincian per status (sudah dikunjungi / janji bayar /
  /// lunas) sebagai kartu angka, dengan pilihan tanggal yang
  /// sama seperti tab Status (tanggal terpilih dipakai
  /// bersama).
  Widget _detailTab() {
    final dayRecords = _allRecordsForDay;
    int count(String s) => dayRecords.where((r) => r.status == s).length;
    final visited = count(kVisitVisited);
    final promise = count(kVisitPromise);
    final paid = count(kVisitPaid);
    final total = dayRecords.length;
    return ListView(
      children: [
        _dateSelector(total),
        const SizedBox(height: 6),
        // Kartu total kunjungan tanggal terpilih.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: TmColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: TmColors.edge),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: TmColors.accent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.directions_walk,
                    color: TmColors.accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total Kunjungan',
                        style: TextStyle(
                            color: TmColors.text,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    Text(
                      formatDateId(_selectedDayIso),
                      style: TextStyle(
                          color: TmColors.textDim, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                '$total',
                style: TextStyle(
                    color: TmColors.accent,
                    fontSize: 30,
                    fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _statCard(
                icon: Icons.directions_walk,
                label: 'Sudah dikunjungi',
                count: visited,
                color: TmColors.dangerText,
                bg: TmColors.dangerBg,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                icon: Icons.schedule,
                label: 'Janji bayar',
                count: promise,
                color: TmColors.warningText,
                bg: TmColors.money.withValues(alpha: 0.14),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                icon: Icons.check_circle,
                label: 'Lunas',
                count: paid,
                color: TmColors.green,
                bg: TmColors.statusPaidBg,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (total > 0)
          // Batang proporsi: bagian tiap status pada hari itu.
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Row(
              children: [
                if (visited > 0)
                  Expanded(
                      flex: visited,
                      child: Container(height: 8, color: TmColors.dangerText)),
                if (promise > 0)
                  Expanded(
                      flex: promise,
                      child: Container(height: 8, color: TmColors.money)),
                if (paid > 0)
                  Expanded(
                      flex: paid,
                      child: Container(height: 8, color: TmColors.green)),
              ],
            ),
          )
        else
          Text(
            'Belum ada kunjungan pada tanggal ini.',
            textAlign: TextAlign.center,
            style: TextStyle(color: TmColors.textDim, fontSize: 12.5),
          ),
      ],
    );
  }

  /// Satu kartu angka rekap per status (Revisi AR).
  Widget _statCard({
    required IconData icon,
    required String label,
    required int count,
    required Color color,
    required Color bg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: TmColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TmColors.edge),
      ),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(height: 8),
          Text(
            '$count',
            style: TextStyle(
                color: color, fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: TmColors.textDim, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
