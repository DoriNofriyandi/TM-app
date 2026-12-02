import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../db.dart';
import '../models.dart';
import '../receipt.dart';

class ReceiptScreen extends StatefulWidget {
  final Customer customer;
  final Bill? bill;
  const ReceiptScreen({super.key, required this.customer, required this.bill});

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  String _text = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _render();
  }

  Future<void> _render() async {
    final template =
        await AppDb.getSetting('receipt_template') ?? kDefaultTemplate;
    if (!mounted) return;
    setState(() {
      _text = renderReceipt(
        template: template,
        customer: widget.customer,
        bill: widget.bill,
      );
    });
  }

  Future<void> _print() async {
    setState(() => _busy = true);
    String msg;
    try {
      if (!await PrinterService.isEnabled()) {
        msg = 'Bluetooth tidak aktif. Nyalakan dulu, lalu coba lagi.';
      } else {
        final devices = await PrinterService.bondedDevices();
        if (!mounted) return;
        if (devices.isEmpty) {
          msg = 'Tidak ada printer terpasang. Pasangkan printer di '
              'pengaturan Bluetooth HP dulu.';
        } else {
          final chosen = await showDialog<BluetoothInfo>(
            context: context,
            builder: (ctx) => SimpleDialog(
              title: const Text('Pilih printer'),
              children: devices
                  .map((d) => SimpleDialogOption(
                        onPressed: () => Navigator.pop(ctx, d),
                        child: Text('${d.name} (${d.macAdress})'),
                      ))
                  .toList(),
            ),
          );
          if (chosen == null) {
            msg = 'Cetak dibatalkan.';
          } else {
            final okConnect = await PrinterService.connect(chosen.macAdress);
            if (!okConnect) {
              msg = 'Gagal tersambung ke printer ${chosen.name}.';
            } else {
              final okPrint = await PrinterService.printText(_text);
              msg = okPrint
                  ? 'Struk terkirim ke printer.'
                  : 'Gagal mengirim ke printer.';
            }
          }
        }
      }
    } catch (e) {
      msg = 'Gagal mencetak: $e';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Struk')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.bill == null)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Pelanggan ini belum punya tagihan bulan ini — struk dibuat '
                  'dari data pelanggan dengan nominal kosong.',
                  style: TextStyle(color: Colors.orange),
                ),
              ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _text,
                    style: const TextStyle(
                        fontFamily: 'monospace', fontSize: 13, height: 1.5),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy ? null : _print,
              icon: const Icon(Icons.print),
              label: const Text('Cetak Struk'),
            ),
          ],
        ),
      ),
    );
  }
}
