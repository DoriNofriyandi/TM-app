import 'package:flutter/material.dart';

import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../theme.dart';
import 'receipt_screen.dart';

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

/// Cari Dokumen — cari dokumen rincian tagihan yang sudah dibuat
/// (dari Menu bottom sheet, spesifikasi §4).
class DocumentSearchScreen extends StatefulWidget {
  const DocumentSearchScreen({super.key});

  @override
  State<DocumentSearchScreen> createState() => _DocumentSearchScreenState();
}

class _DocumentSearchScreenState extends State<DocumentSearchScreen> {
  List<ReceiptDocument> _docs = [];
  List<VisitRecord> _records = [];
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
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

  Future<void> _load() async {
    final docs = await AppDb.searchDocuments(_query);
    final records = await AppDb.visitStatuses();
    if (!mounted) return;
    setState(() {
      _docs = docs;
      _records = records;
      _loading = false;
    });
  }

  Future<void> _open(ReceiptDocument doc) async {
    final customer = await AppDb.customerById(doc.customerId) ??
        Customer(idpel: '', name: doc.customerName);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReceiptScreen(customer: customer, document: doc),
      ),
    );
    _load();
  }

  /// Hapus satu dokumen setelah geseran dikonfirmasi user (Revisi
  /// AB): keluarkan baris dari daftar lebih dulu (syarat Dismissible),
  /// lalu hapus baris documents-nya dan muat ulang. HANYA dokumen itu
  /// — data pelanggan, tagihan, dan Riwayat Cetak tidak disentuh.
  Future<void> _deleteDoc(ReceiptDocument doc) async {
    setState(() => _docs.removeWhere((e) => e.id == doc.id));
    if (doc.id != null) await AppDb.deleteDocument(doc.id!);
    _load();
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

  /// Tombol "Hapus semua" (Revisi AB): konfirmasi dulu, lalu hapus
  /// dokumen yang SEDANG TAMPIL — seluruh dokumen bila pencarian
  /// kosong, atau hanya hasil pencarian yang aktif — dan muat ulang.
  /// Data pelanggan, tagihan, dan Riwayat Cetak tidak terpengaruh.
  Future<void> _deleteAll() async {
    final ids = _docs.map((d) => d.id).whereType<int>().toList();
    if (ids.isEmpty) return;
    final ok = await confirmDeleteAllDocumentsDialog(
      context,
      ids.length,
      filtered: _query.trim().isNotEmpty,
    );
    if (!ok || !mounted) return;
    await AppDb.deleteDocuments(ids);
    _load();
  }

  /// Kepala seksi di daftar gabungan Cari Dokumen (Revisi AK).
  Widget _sectionHeader(String text) => Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 2),
        child: Text(
          text,
          style: TextStyle(
              color: TmColors.textFaint,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1),
        ),
      );

  /// Satu kartu catatan status kunjungan/pembayaran (Revisi
  /// AK): geser ke kiri = hapus, pola sama dengan dokumen.
  Widget _recordTile(VisitRecord rec) {
    return Dismissible(
      key: ValueKey('visit-${rec.id}'),
      direction: DismissDirection.endToStart,
      background: const _DocumentDeleteBackground(),
      confirmDismiss: (_) => confirmDeleteVisitRecordDialog(context, rec),
      onDismissed: (_) => _deleteRecord(rec),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: ListTile(
          leading: NeonAvatar(name: rec.customerName, size: 40),
          title: Text(
            rec.customerName,
            style: TextStyle(
                color: TmColors.text,
                fontWeight: FontWeight.w600,
                fontSize: 15),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                rec.label,
                style: TextStyle(
                    color: rec.isPaid ? TmColors.green : TmColors.dangerText,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600),
              ),
              Text(
                'ID: ${rec.customerKey} • '
                'Dicatat ${formatUpdatedAt(rec.createdAt)}',
                style: TextStyle(color: TmColors.textFaint, fontSize: 11.5),
              ),
            ],
          ),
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
              Row(
                children: [
                  const Expanded(child: ScreenTitle('Cari Dokumen')),
                  // Revisi AB: tombol hapus semua, hanya tampil bila
                  // daftar tidak kosong.
                  if (!_loading && _docs.isNotEmpty)
                    TextButton.icon(
                      onPressed: _deleteAll,
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Hapus semua'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                      ),
                    ),
                ],
              ),
              TextField(
                decoration: InputDecoration(
                  prefixIcon:
                      Icon(Icons.search, color: TmColors.textDim),
                  hintText: 'Cari nomor dokumen atau nama pelanggan',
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
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _docs.isEmpty && _filteredRecords.isEmpty
                        ? const EmptyState(
                            icon: Icons.description_outlined,
                            title: 'Belum ada dokumen',
                            message:
                                'Dokumen rincian tagihan dan catatan '
                                'status kunjungan yang sudah dibuat '
                                'tampil di sini.',
                          )
                        : ListView(
                            children: [
                              // Seksi catatan status (Revisi AK):
                              // hasil geser-kanan kartu pelanggan,
                              // terbaru dulu, bisa digeser-hapus.
                              if (_filteredRecords.isNotEmpty) ...[
                                _sectionHeader(
                                    'STATUS KUNJUNGAN & PEMBAYARAN'),
                                for (final rec in _filteredRecords)
                                  _recordTile(rec),
                              ],
                              if (_filteredRecords.isNotEmpty &&
                                  _docs.isNotEmpty)
                                _sectionHeader('DOKUMEN RINCIAN TAGIHAN'),
                              // Revisi AB: geser ke kiri = hapus
                              // dokumen, pola sama dengan daftar
                              // Pelanggan dan Riwayat Import — dialog
                              // konfirmasi (confirmDismiss) menentukan
                              // jadi/tidak; Batal mengembalikan baris
                              // ke posisi semula.
                              for (final doc in _docs)
                                Dismissible(
                                  key: ValueKey('document-${doc.id}'),
                                  direction: DismissDirection.endToStart,
                                  background:
                                      const _DocumentDeleteBackground(),
                                  confirmDismiss: (_) =>
                                      confirmDeleteDocumentDialog(
                                          context, doc),
                                  onDismissed: (_) => _deleteDoc(doc),
                                  child: Card(
                                    margin: const EdgeInsets.symmetric(
                                        vertical: 4),
                                    child: ListTile(
                                      leading: Icon(Icons.description,
                                          color: TmColors.accent),
                                      title: Text(doc.number,
                                          style: TextStyle(
                                              fontFamily: 'monospace',
                                              color: TmColors.text)),
                                      subtitle: Text(
                                        '${doc.customerName} • '
                                        '${periodLabel(doc.period)} • '
                                        '${doc.total == null ? '-' : formatRupiah(doc.total!)}',
                                        style: TextStyle(
                                            color: TmColors.textDim),
                                      ),
                                      trailing: Icon(Icons.chevron_right,
                                          color: TmColors.textDim),
                                      onTap: () => _open(doc),
                                    ),
                                  ),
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
}
