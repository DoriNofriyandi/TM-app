import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db.dart';
import '../models.dart';
import '../theme.dart';
import 'receipt_screen.dart';

/// Form UBAH pelanggan (dialog gelap ala aplikasi lama).
///
/// Pembuatan pelanggan baru secara manual DIHAPUS atas keputusan user
/// (2026-12-02): data pelanggan hanya berasal dari import Excel. Form
/// ini kini hanya mode sunting — dibuka dari Detail Pelanggan untuk
/// mengubah data hasil import.
class CustomerFormDialog extends StatefulWidget {
  final Customer existing;
  const CustomerFormDialog({super.key, required this.existing});

  @override
  State<CustomerFormDialog> createState() => _CustomerFormDialogState();
}

class _CustomerFormDialogState extends State<CustomerFormDialog> {
  late final TextEditingController _idpel;
  late final TextEditingController _name;
  late final TextEditingController _kddk;
  late final TextEditingController _tariff;
  late final TextEditingController _power;
  late final TextEditingController _meter;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _idpel = TextEditingController(text: e.idpel);
    _name = TextEditingController(text: e.name);
    _kddk = TextEditingController(text: e.kddk);
    _tariff = TextEditingController(text: e.tariff);
    _power =
        TextEditingController(text: e.powerVa == 0 ? '' : '${e.powerVa}');
    _meter = TextEditingController(text: e.meterNo);
    _address = TextEditingController(text: e.address);
    _phone = TextEditingController(text: e.phone);
    _note = TextEditingController(text: e.note);
  }

  Future<void> _save() async {
    if (_idpel.text.trim().isEmpty || _name.text.trim().isEmpty) return;
    // Hanya mode sunting: id, status arsip, dan penanda sumber
    // (Revisi C) dipertahankan apa adanya dari pelanggan yang diubah.
    await AppDb.upsertCustomer(Customer(
      id: widget.existing.id,
      idpel: _idpel.text.trim(),
      name: _name.text.trim(),
      kddk: _kddk.text.trim(),
      tariff: _tariff.text.trim(),
      powerVa: int.tryParse(_power.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
      meterNo: _meter.text.trim(),
      address: _address.text.trim(),
      phone: _phone.text.trim(),
      note: _note.text.trim(),
      archived: widget.existing.archived,
      sourceFile: widget.existing.sourceFile,
    ));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Pelanggan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: _idpel,
                decoration: const InputDecoration(labelText: 'ID pelanggan *')),
            const SizedBox(height: 12),
            TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nama pelanggan *')),
            const SizedBox(height: 12),
            TextField(
                controller: _kddk,
                decoration: const InputDecoration(labelText: 'KDDK')),
            const SizedBox(height: 12),
            TextField(
                controller: _tariff,
                decoration: const InputDecoration(labelText: 'Tarif')),
            const SizedBox(height: 12),
            TextField(
                controller: _power,
                decoration: const InputDecoration(labelText: 'Daya (VA)'),
                keyboardType: TextInputType.number),
            const SizedBox(height: 12),
            TextField(
                controller: _meter,
                decoration: const InputDecoration(labelText: 'Nomor meter')),
            const SizedBox(height: 12),
            TextField(
                controller: _address,
                decoration: const InputDecoration(labelText: 'Alamat')),
            const SizedBox(height: 12),
            TextField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'Nomor telepon'),
                keyboardType: TextInputType.phone),
            const SizedBox(height: 12),
            TextField(
                controller: _note,
                decoration: const InputDecoration(labelText: 'Keterangan')),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal')),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}

/// Detail Pelanggan — sama persis aplikasi lama (spesifikasi §7).
///
/// Seksi "Riwayat Dokumen" dan seksi "Tagihan" (kelola tagihan warisan
/// rebuild v1, termasuk tombol Tambah Tagihan dan Tandai Lunas)
/// DIHILANGKAN dari tampilan atas keputusan user (Revisi L, 2026-12-02):
/// layar ini kini hanya data pelanggan + tombol Cetak Struk Tagihan.
/// Data tagihan di database TIDAK berubah perilakunya — tetap terbentuk
/// dari import dan nominal struk tetap dari tagihan terbaru; dokumen
/// tetap tersimpan dan bisa dicari lewat Cari Dokumen.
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

  Future<void> _toggleArchive() async {
    await AppDb.setArchived(_customer.id!, !_customer.archived);
    _load();
  }

  Future<void> _editCustomer() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => CustomerFormDialog(existing: _customer),
    );
    if (saved == true) _load();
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
            // Kartu kepala.
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: TmColors.card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: const BoxDecoration(
                      color: TmColors.teal,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person,
                        color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name,
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                        const SizedBox(height: 2),
                        Text(
                          c.archived ? 'Pelanggan arsip' : 'Pelanggan aktif',
                          style: TextStyle(
                              color: c.archived
                                  ? TmColors.textDim
                                  : TmColors.green),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: TmColors.accent),
                        tooltip: 'Ubah data pelanggan',
                        onPressed: _editCustomer,
                      ),
                      IconButton(
                        icon: Icon(
                            c.archived
                                ? Icons.unarchive
                                : Icons.archive_outlined,
                            color: TmColors.accent),
                        tooltip:
                            c.archived ? 'Keluarkan dari arsip' : 'Arsipkan',
                        onPressed: _toggleArchive,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _dataRow('ID pelanggan', c.idpel, trailing: IconButton(
              icon: const Icon(Icons.copy, color: TmColors.accent, size: 20),
              onPressed: _copyId,
            )),
            _dataRow('KDDK', c.kddk.isEmpty ? '-' : c.kddk),
            _dataRow('Tarif', c.tariff.isEmpty ? '-' : c.tariff),
            _dataRow('Daya', c.powerVa == 0 ? '-' : '${c.powerVa} VA'),
            _dataRow('Alamat', c.address.isEmpty ? '-' : c.address),
            _dataRow('Terakhir diperbarui', formatUpdatedAt(c.updatedAt)),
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
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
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
