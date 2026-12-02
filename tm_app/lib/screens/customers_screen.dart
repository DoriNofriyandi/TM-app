import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db.dart';
import '../models.dart';
import '../receipt.dart';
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

/// Detail Pelanggan — sama persis aplikasi lama (spesifikasi §7),
/// ditambah kelola tagihan di bawah Riwayat Dokumen (fungsi rebuild v1).
class CustomerDetailScreen extends StatefulWidget {
  final Customer customer;
  const CustomerDetailScreen({super.key, required this.customer});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  late Customer _customer;
  List<ReceiptDocument> _docs = [];
  List<Bill> _bills = [];

  @override
  void initState() {
    super.initState();
    _customer = widget.customer;
    _load();
  }

  Future<void> _load() async {
    final fresh = await AppDb.customerById(_customer.id!);
    final docs = await AppDb.documentsForCustomer(_customer.id!);
    final bills = await AppDb.billsForCustomer(_customer.id!);
    if (!mounted) return;
    setState(() {
      if (fresh != null) _customer = fresh;
      _docs = docs;
      _bills = bills;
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

  Future<void> _addBill() async {
    final periodCtrl = TextEditingController(text: currentPeriod());
    final amountCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Tagihan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: periodCtrl,
                decoration:
                    const InputDecoration(labelText: 'Periode (YYYY-MM)')),
            const SizedBox(height: 12),
            TextField(
                controller: amountCtrl,
                decoration:
                    const InputDecoration(labelText: 'Nominal tagihan (Rp)'),
                keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    final amount =
        int.tryParse(amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (amount <= 0) return;
    await AppDb.upsertBill(Bill(
      customerId: _customer.id!,
      period: periodCtrl.text.trim(),
      amount: amount,
      adminFee: 0,
    ));
    _load();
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
            const Text('Riwayat Dokumen',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
            const SizedBox(height: 8),
            if (_docs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Icon(Icons.description_outlined,
                        size: 40, color: TmColors.textDim),
                    SizedBox(height: 8),
                    Text('Belum ada dokumen.',
                        style: TextStyle(color: Colors.white)),
                    SizedBox(height: 4),
                    Text(
                      'Riwayat rincian tagihan tampil di sini setelah '
                      'dokumen disimpan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: TmColors.textDim),
                    ),
                  ],
                ),
              ),
            for (final doc in _docs)
              Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  leading: const Icon(Icons.description,
                      color: TmColors.accent),
                  title: Text(doc.number,
                      style: const TextStyle(
                          fontFamily: 'monospace', color: Colors.white)),
                  subtitle: Text(
                    '${periodLabel(doc.period)} • '
                    '${doc.total == null ? '-' : formatRupiah(doc.total!)}',
                    style: const TextStyle(color: TmColors.textDim),
                  ),
                  trailing:
                      const Icon(Icons.chevron_right, color: TmColors.textDim),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReceiptScreen(
                            customer: _customer, document: doc),
                      ),
                    );
                    _load();
                  },
                ),
              ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(
                  child: Text('Tagihan',
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                ),
                TextButton.icon(
                  onPressed: _addBill,
                  icon: const Icon(Icons.add, color: TmColors.accent),
                  label: const Text('Tambah Tagihan',
                      style: TextStyle(color: TmColors.accent)),
                ),
              ],
            ),
            if (_bills.isEmpty)
              const Text('Belum ada tagihan.',
                  style: TextStyle(color: TmColors.textDim)),
            for (final b in _bills)
              Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  title: Text(periodLabel(b.period),
                      style: const TextStyle(color: Colors.white)),
                  subtitle: Text(
                    '${formatRupiah(b.amount)} • ${b.isPaid ? 'LUNAS' : 'BELUM LUNAS'}',
                    style: const TextStyle(color: TmColors.textDim),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      await AppDb.setBillStatus(
                          b.id!, b.isPaid ? 'unpaid' : 'paid');
                      _load();
                    },
                    child: Text(b.isPaid ? 'Batalkan Lunas' : 'Tandai Lunas',
                        style: const TextStyle(color: TmColors.accent)),
                  ),
                ),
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
