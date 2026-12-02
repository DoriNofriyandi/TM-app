import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db.dart';
import '../models.dart';
import '../theme.dart';
import 'receipt_screen.dart';

/// Detail Pelanggan — disederhanakan total atas keputusan user
/// (Revisi Q, 2026-12-02; menyimpang dari spesifikasi video §7 yang
/// punya status pelanggan, tombol arsip, dan baris data terpisah):
///
/// - Seluruh isi adalah SATU KOLOM dalam SATU KARTU: avatar neon +
///   nama di bagian atas kartu (tanpa ikon apa pun di sisi kanan),
///   lalu baris data di bawahnya di dalam kartu yang sama — ID
///   pelanggan (ikon salin tetap ada), KDDK, Tarif, Daya, Alamat.
/// - Tulisan status "Pelanggan aktif" DIHAPUS; baris "Terakhir
///   diperbarui" DIHAPUS.
/// - Fungsi ARSIP dihilangkan dari UI: tidak ada lagi ikon/aksi
///   arsip maupun batal-arsip di mana pun (kolom archived di database
///   tetap ada secara pasif; keadaan arsip tidak lagi bisa dicapai
///   dari UI).
/// - Tombol pensil "Ubah data pelanggan" DIHAPUS — tidak ada lagi
///   pintu menyunting pelanggan dari aplikasi; data dianggap final
///   dari Excel. Form sunting (CustomerFormDialog) yang menjadi yatim
///   sudah dibersihkan sebagai kode mati.
///
/// Di bawah kartu tetap ada tombol "Cetak Struk Tagihan" + catatannya.
/// Seksi "Riwayat Dokumen" dan "Tagihan" sudah lebih dulu dihilangkan
/// (Revisi L). Data tagihan di database TIDAK berubah perilakunya —
/// tetap terbentuk dari import dan nominal struk tetap dari tagihan
/// terbaru; dokumen tetap tersimpan dan bisa dicari lewat Cari Dokumen.
class CustomerDetailScreen extends StatefulWidget {
  final Customer customer;
  const CustomerDetailScreen({super.key, required this.customer});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  late Customer _customer;

  @override
  void initState() {
    super.initState();
    _customer = widget.customer;
    _load();
  }

  Future<void> _load() async {
    final fresh = await AppDb.customerById(_customer.id!);
    if (!mounted) return;
    setState(() {
      if (fresh != null) _customer = fresh;
    });
  }

  Future<void> _copyId() async {
    await Clipboard.setData(ClipboardData(text: _customer.idpel));
    if (!mounted) return;
    showTmSnackBar(context, 'ID pelanggan disalin.');
  }

  @override
  Widget build(BuildContext context) {
    final c = _customer;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            const ScreenTitle('Detail Pelanggan'),
            // Satu kartu: kepala (avatar + nama) lalu baris data.
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: TmColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: TmColors.edge),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      NeonAvatar(name: c.name, size: 54),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(c.name,
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _dataRow('ID pelanggan', c.idpel,
                      trailing: IconButton(
                        icon: const Icon(Icons.copy,
                            color: TmColors.accent, size: 20),
                        onPressed: _copyId,
                      )),
                  _dataRow('KDDK', c.kddk.isEmpty ? '-' : c.kddk),
                  _dataRow('Tarif', c.tariff.isEmpty ? '-' : c.tariff),
                  _dataRow('Daya', c.powerVa == 0 ? '-' : '${c.powerVa} VA'),
                  _dataRow('Alamat', c.address.isEmpty ? '-' : c.address),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Revisi 1: selalu bisa ditekan, walau belum ada tagihan.
            PillButton(
              label: 'Cetak Struk Tagihan',
              icon: Icons.print,
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReceiptScreen(customer: _customer),
                  ),
                );
                _load();
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'Rincian dibuat dari data tagihan terbaru.',
              textAlign: TextAlign.center,
              style: TextStyle(color: TmColors.textDim, fontSize: 12),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _dataRow(String label, String value, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: TmColors.textDim, fontSize: 12)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }
}
