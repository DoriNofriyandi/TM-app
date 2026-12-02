import 'package:flutter/material.dart';

import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import 'receipt_screen.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  List<Customer> _items = [];
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await AppDb.customers(query: _query);
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _addOrEdit([Customer? existing]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => CustomerFormDialog(existing: existing),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pelanggan')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Cari nama atau IDPEL...',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) {
                _query = v;
                _load();
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? const Center(child: Text('Belum ada pelanggan.'))
                    : ListView.builder(
                        itemCount: _items.length,
                        itemBuilder: (ctx, i) {
                          final c = _items[i];
                          return ListTile(
                            title: Text(c.name),
                            subtitle: Text(
                                '${c.idpel}${c.tariff.isEmpty ? '' : ' • ${c.tariff}'}${c.powerVa == 0 ? '' : ' • ${c.powerVa} VA'}'),
                            trailing:
                                const Icon(Icons.chevron_right, size: 18),
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      CustomerDetailScreen(customer: c),
                                ),
                              );
                              _load();
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addOrEdit(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class CustomerFormDialog extends StatefulWidget {
  final Customer? existing;
  const CustomerFormDialog({super.key, this.existing});

  @override
  State<CustomerFormDialog> createState() => _CustomerFormDialogState();
}

class _CustomerFormDialogState extends State<CustomerFormDialog> {
  late final TextEditingController _idpel;
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _tariff;
  late final TextEditingController _power;
  late final TextEditingController _phone;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _idpel = TextEditingController(text: e?.idpel ?? '');
    _name = TextEditingController(text: e?.name ?? '');
    _address = TextEditingController(text: e?.address ?? '');
    _tariff = TextEditingController(text: e?.tariff ?? '');
    _power =
        TextEditingController(text: e == null || e.powerVa == 0 ? '' : '${e.powerVa}');
    _phone = TextEditingController(text: e?.phone ?? '');
  }

  Future<void> _save() async {
    if (_idpel.text.trim().isEmpty || _name.text.trim().isEmpty) return;
    await AppDb.upsertCustomer(Customer(
      id: widget.existing?.id,
      idpel: _idpel.text.trim(),
      name: _name.text.trim(),
      address: _address.text.trim(),
      tariff: _tariff.text.trim(),
      powerVa: int.tryParse(_power.text.trim()) ?? 0,
      phone: _phone.text.trim(),
      archived: widget.existing?.archived ?? false,
    ));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Tambah Pelanggan' : 'Ubah Pelanggan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _idpel, decoration: const InputDecoration(labelText: 'IDPEL *')),
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nama *')),
            TextField(controller: _address, decoration: const InputDecoration(labelText: 'Alamat')),
            TextField(controller: _tariff, decoration: const InputDecoration(labelText: 'Tarif (mis. R1)')),
            TextField(controller: _power, decoration: const InputDecoration(labelText: 'Daya (VA)'), keyboardType: TextInputType.number),
            TextField(controller: _phone, decoration: const InputDecoration(labelText: 'No. HP'), keyboardType: TextInputType.phone),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}

class CustomerDetailScreen extends StatefulWidget {
  final Customer customer;
  const CustomerDetailScreen({super.key, required this.customer});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  List<Bill> _bills = [];
  Bill? _thisMonth;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final bills = await AppDb.billsForCustomer(widget.customer.id!);
    if (!mounted) return;
    setState(() {
      _bills = bills;
      _thisMonth = null;
      for (final b in bills) {
        if (b.period == currentPeriod()) _thisMonth = b;
      }
    });
  }

  Future<void> _addBill() async {
    final periodCtrl = TextEditingController(text: currentPeriod());
    final amountCtrl = TextEditingController();
    final feeCtrl = TextEditingController(text: '0');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Tagihan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: periodCtrl, decoration: const InputDecoration(labelText: 'Periode (YYYY-MM)')),
            TextField(controller: amountCtrl, decoration: const InputDecoration(labelText: 'Nominal tagihan (Rp)'), keyboardType: TextInputType.number),
            TextField(controller: feeCtrl, decoration: const InputDecoration(labelText: 'Biaya admin (Rp)'), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    final amount = int.tryParse(amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (amount <= 0) return;
    await AppDb.upsertBill(Bill(
      customerId: widget.customer.id!,
      period: periodCtrl.text.trim(),
      amount: amount,
      adminFee: int.tryParse(feeCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
    ));
    _load();
  }

  void _openReceipt() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ReceiptScreen(customer: widget.customer, bill: _thisMonth),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.customer;
    return Scaffold(
      appBar: AppBar(title: Text(c.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _row('IDPEL', c.idpel),
          _row('Alamat', c.address.isEmpty ? '-' : c.address),
          _row('Tarif', c.tariff.isEmpty ? '-' : c.tariff),
          _row('Daya', c.powerVa == 0 ? '-' : '${c.powerVa} VA'),
          _row('No. HP', c.phone.isEmpty ? '-' : c.phone),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _addBill,
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('Tambah Tagihan'),
                ),
              ),
              const SizedBox(width: 12),
              // Revisi 1: tombol Cetak Struk SELALU aktif, termasuk saat
              // pelanggan belum punya tagihan bulan ini.
              Expanded(
                child: FilledButton.icon(
                  onPressed: _openReceipt,
                  icon: const Icon(Icons.print),
                  label: const Text('Cetak Struk'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text('Riwayat Tagihan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          if (_bills.isEmpty) const Text('Belum ada tagihan.'),
          for (final b in _bills)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Periode ${b.period}'),
              subtitle: Text(
                  '${formatRupiah(b.total)} • ${b.isPaid ? 'LUNAS' : 'BELUM LUNAS'}'),
              trailing: b.isPaid
                  ? TextButton(
                      onPressed: () async {
                        await AppDb.setBillStatus(b.id!, 'unpaid');
                        _load();
                      },
                      child: const Text('Batalkan Lunas'),
                    )
                  : FilledButton(
                      onPressed: () async {
                        await AppDb.setBillStatus(b.id!, 'paid');
                        _load();
                      },
                      child: const Text('Tandai Lunas'),
                    ),
            ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                width: 80,
                child: Text(label,
                    style: const TextStyle(fontWeight: FontWeight.bold))),
            Expanded(child: Text(value)),
          ],
        ),
      );
}
