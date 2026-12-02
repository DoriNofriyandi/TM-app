import 'package:flutter/material.dart';

import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../theme.dart';
import 'receipt_screen.dart';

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
                              return Card(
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
