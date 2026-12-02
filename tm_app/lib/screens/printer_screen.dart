import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../theme.dart';

/// Printer — sama persis aplikasi lama (spesifikasi §10).
class PrinterScreen extends StatefulWidget {
  const PrinterScreen({super.key});

  @override
  State<PrinterScreen> createState() => _PrinterScreenState();
}

class _PrinterScreenState extends State<PrinterScreen> {
  List<PrinterConfig> _printers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final printers = await AppDb.printers();
    if (!mounted) return;
    setState(() {
      _printers = printers;
      _loading = false;
    });
  }

  Future<void> _testPrint(PrinterConfig p) async {
    String msg;
    try {
      if (p.deviceId.isEmpty) {
        msg = 'ID perangkat kosong — isi alamat MAC printer dulu.';
      } else if (!await PrinterService.isEnabled()) {
        msg = 'Bluetooth tidak aktif. Nyalakan dulu, lalu coba lagi.';
      } else {
        final okConnect = await PrinterService.connect(p.deviceId);
        if (!okConnect) {
          msg = 'Gagal tersambung ke printer ${p.name}.';
        } else {
          final ok = await PrinterService.printText(
              'UJI CETAK TM\nPrinter: ${p.name}\nLebar: ${p.paperWidth} mm');
          msg = ok
              ? 'Perintah cetak uji dikirim ke ${p.name}.'
              : 'Gagal mengirim cetak uji.';
        }
      }
    } catch (e) {
      msg = 'Gagal mencetak: $e';
    }
    if (!mounted) return;
    showTmSnackBar(context, msg);
  }

  Future<void> _showForm([PrinterConfig? existing]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _PrinterFormDialog(existing: existing),
    );
    if (saved == true) _load();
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
              const ScreenTitle('Printer'),
              const InfoCard(
                'Integrasi Bluetooth — Pilih perangkat yang sudah '
                'dipasangkan atau pindai perangkat baru. Kompatibilitas '
                'ESC/POS tetap harus diuji pada printer fisik; aplikasi '
                'hanya menyatakan perintah cetak dikirim.',
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _printers.isEmpty
                        ? const EmptyState(
                            icon: Icons.print_outlined,
                            title: 'Belum ada printer',
                            message:
                                'Tambahkan konfigurasi printer untuk '
                                'menyiapkan lebar kertas dan pengujian '
                                'payload.',
                          )
                        : ListView.builder(
                            itemCount: _printers.length,
                            itemBuilder: (ctx, i) {
                              final p = _printers[i];
                              return Card(
                                margin:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: ListTile(
                                  leading: const Icon(Icons.print,
                                      color: TmColors.accent),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(p.name,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight:
                                                    FontWeight.w600)),
                                      ),
                                      if (p.isDefault)
                                        const Chip(
                                          label: Text('Default',
                                              style: TextStyle(
                                                  fontSize: 11)),
                                          visualDensity:
                                              VisualDensity.compact,
                                        ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    '${p.deviceId.isEmpty ? '-' : p.deviceId} • '
                                    '${p.connectionType} • ${p.paperWidth} mm',
                                    style: const TextStyle(
                                        color: TmColors.textDim),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                            Icons.receipt_long,
                                            color: TmColors.accent),
                                        tooltip: 'Cetak uji',
                                        onPressed: () => _testPrint(p),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                            Icons.delete_outline,
                                            color: TmColors.textDim),
                                        tooltip: 'Hapus printer',
                                        onPressed: () async {
                                          await AppDb.deletePrinter(p.id!);
                                          _load();
                                        },
                                      ),
                                    ],
                                  ),
                                  onTap: () => _showForm(p),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        backgroundColor: TmColors.accent,
        foregroundColor: TmColors.onAccent,
        icon: const Icon(Icons.add),
        label: const Text('Tambah printer'),
      ),
    );
  }
}

/// Dialog Tambah/Ubah printer (spesifikasi §10).
class _PrinterFormDialog extends StatefulWidget {
  final PrinterConfig? existing;
  const _PrinterFormDialog({this.existing});

  @override
  State<_PrinterFormDialog> createState() => _PrinterFormDialogState();
}

class _PrinterFormDialogState extends State<_PrinterFormDialog> {
  late final TextEditingController _name;
  late final TextEditingController _deviceId;
  String _connection = 'Bluetooth Classic';
  int _paper = 58;
  bool _isDefault = false;
  List<BluetoothInfo> _devices = [];
  bool _loadingDevices = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _deviceId = TextEditingController(text: e?.deviceId ?? '');
    _connection = e?.connectionType ?? 'Bluetooth Classic';
    _paper = e?.paperWidth ?? 58;
    _isDefault = e?.isDefault ?? false;
  }

  /// Revisi AC: kegagalan membaca perangkat TIDAK lagi ditelan
  /// diam-diam (dulu catch kosong membuat tombol ini tampak "tidak
  /// mau mencari"). Daftar kosong dan error kini sama-sama memberi
  /// pesan yang bisa ditindaklanjuti user.
  Future<void> _loadDevices() async {
    setState(() => _loadingDevices = true);
    String? note;
    try {
      _devices = await PrinterService.bondedDevices();
      if (_devices.isEmpty) {
        note = 'Tidak ada perangkat Bluetooth yang terpasang. '
            'Pasangkan printer di Pengaturan Bluetooth HP dulu, '
            'lalu coba lagi.';
      }
    } catch (e) {
      _devices = [];
      note = 'Gagal membaca perangkat Bluetooth: $e';
    }
    if (!mounted) return;
    setState(() => _loadingDevices = false);
    if (note != null) showTmSnackBar(context, note);
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    await AppDb.savePrinter(PrinterConfig(
      id: widget.existing?.id,
      name: _name.text.trim(),
      deviceId: _deviceId.text.trim(),
      connectionType: _connection,
      paperWidth: _paper,
      isDefault: _isDefault,
    ));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
          widget.existing == null ? 'Tambah printer' : 'Ubah printer'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Nama printer',
                helperText: 'Contoh: Printer kasir 58 mm.',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _deviceId,
              decoration: const InputDecoration(
                labelText: 'ID perangkat (opsional)',
                helperText:
                    'Alamat MAC atau identitas dari sistem Bluetooth.',
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _loadingDevices ? null : _loadDevices,
              icon: const Icon(Icons.bluetooth, color: TmColors.accent),
              label: const Text('Pilih perangkat Bluetooth',
                  style: TextStyle(color: TmColors.accent)),
            ),
            if (_loadingDevices)
              const Center(child: CircularProgressIndicator()),
            for (final d in _devices)
              ListTile(
                dense: true,
                title: Text(d.name,
                    style: const TextStyle(color: Colors.white)),
                subtitle: Text(d.macAdress,
                    style: const TextStyle(color: TmColors.textDim)),
                onTap: () => setState(() {
                  _deviceId.text = d.macAdress;
                  if (_name.text.trim().isEmpty) _name.text = d.name;
                }),
              ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _connection,
              decoration: const InputDecoration(
                labelText: 'Jenis koneksi',
                helperText:
                    'Jika printer terhubung tetapi tidak mencetak, coba '
                    'jenis koneksi lain.',
              ),
              dropdownColor: TmColors.card,
              items: const [
                DropdownMenuItem(
                    value: 'Bluetooth Classic',
                    child: Text('Bluetooth Classic')),
                DropdownMenuItem(
                    value: 'Bluetooth LE', child: Text('Bluetooth LE')),
              ],
              onChanged: (v) => setState(() => _connection = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _paper,
              decoration: const InputDecoration(labelText: 'Lebar kertas'),
              dropdownColor: TmColors.card,
              items: const [
                DropdownMenuItem(value: 58, child: Text('58 mm')),
                DropdownMenuItem(value: 80, child: Text('80 mm')),
              ],
              onChanged: (v) => setState(() => _paper = v!),
            ),
            SwitchListTile(
              title: const Text('Jadikan printer default',
                  style: TextStyle(color: Colors.white)),
              value: _isDefault,
              activeColor: TmColors.accent,
              contentPadding: EdgeInsets.zero,
              onChanged: (v) => setState(() => _isDefault = v),
            ),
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
