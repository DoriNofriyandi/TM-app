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
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final docs = await AppDb.searchDocuments(_query);
    if (!mounted) return;
    setState(() {
      _docs = docs;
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
                      const Icon(Icons.search, color: TmColors.textDim),
                  hintText: 'Cari nomor dokumen atau nama pelanggan',
                  hintStyle: const TextStyle(color: TmColors.textDim),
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
                    borderSide: const BorderSide(color: TmColors.accent),
                  ),
                ),
                style: const TextStyle(color: Colors.white),
                onChanged: (v) {
                  _query = v;
                  _load();
                },
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _docs.isEmpty
                        ? const EmptyState(
                            icon: Icons.description_outlined,
                            title: 'Belum ada dokumen',
                            message:
                                'Dokumen rincian tagihan yang sudah dibuat '
                                'tampil di sini.',
                          )
                        : ListView.builder(
                            itemCount: _docs.length,
                            itemBuilder: (ctx, i) {
                              final doc = _docs[i];
                              // Revisi AB: geser ke kiri = hapus dokumen,
                              // pola sama dengan daftar Pelanggan dan
                              // Riwayat Import — dialog konfirmasi
                              // (confirmDismiss) menentukan jadi/tidak;
                              // Batal mengembalikan baris ke posisi
                              // semula.
                              return Dismissible(
                                key: ValueKey('document-${doc.id}'),
                                direction: DismissDirection.endToStart,
                                background: const _DocumentDeleteBackground(),
                                confirmDismiss: (_) =>
                                    confirmDeleteDocumentDialog(context, doc),
                                onDismissed: (_) => _deleteDoc(doc),
                                child: Card(
                                  margin:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: ListTile(
                                    leading: const Icon(Icons.description,
                                        color: TmColors.accent),
                                    title: Text(doc.number,
                                        style: const TextStyle(
                                            fontFamily: 'monospace',
                                            color: Colors.white)),
                                    subtitle: Text(
                                      '${doc.customerName} • '
                                      '${periodLabel(doc.period)} • '
                                      '${doc.total == null ? '-' : formatRupiah(doc.total!)}',
                                      style: const TextStyle(
                                          color: TmColors.textDim),
                                    ),
                                    trailing: const Icon(Icons.chevron_right,
                                        color: TmColors.textDim),
                                    onTap: () => _open(doc),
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
