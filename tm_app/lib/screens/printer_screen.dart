import 'dart:async';

import 'package:flutter/material.dart';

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
      } else {
        // Revisi BD: ensureConnected — cetak uji memakai
        // koneksi yang masih hidup bila ada, menyambung ulang
        // hanya bila sudah putus.
        final okConnect = await PrinterService.ensureConnected(p.deviceId);
        if (!okConnect) {
          msg = 'Gagal tersambung ke printer ${p.name}. Pastikan '
              'Bluetooth aktif, printer menyala, dan tidak sedang '
              'tersambung ke aplikasi lain.';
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
                                  leading: Icon(Icons.print,
                                      color: TmColors.accent),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(p.name,
                                            style: TextStyle(
                                                color: TmColors.text,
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
                                    style: TextStyle(
                                        color: TmColors.textDim),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: Icon(
                                            Icons.receipt_long,
                                            color: TmColors.accent),
                                        tooltip: 'Cetak uji',
                                        onPressed: () => _testPrint(p),
                                      ),
                                      IconButton(
                                        icon: Icon(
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

/// Baris satu perangkat Bluetooth terpasang di form printer
/// (Revisi AD): kotak kecil rapi sejajar gaya kolom isian (radius
/// 10, tepian #26355A seperti border kolom isian tema). Perangkat
/// yang sedang terpilih (MAC sama dengan isi kolom ID perangkat)
/// tampil menonjol — latar cardSoft, tepian cyan, ikon centang —
/// supaya user bisa membedakan mana yang sudah diklik, termasuk
/// bila ada dua perangkat bernama sama (mis. dua entri RPP02N
/// dengan MAC berbeda).
class BondedDeviceTile extends StatelessWidget {
  final PrinterDevice device;
  final bool selected;
  final VoidCallback onTap;

  const BondedDeviceTile({
    super.key,
    required this.device,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? TmColors.cardSoft : TmColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? TmColors.accent : TmColors.fieldEdge,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      style: TextStyle(
                        color: TmColors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      device.address,
                      style: TextStyle(
                        color: TmColors.textDim,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle,
                  color: TmColors.accent,
                  size: 20,
                ),
            ],
          ),
        ),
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
  List<PrinterDevice> _devices = [];
  bool _loadingDevices = false;
  bool _scanning = false;
  StreamSubscription<PrinterDevice>? _scanSub;
  Timer? _scanTimer;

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

  @override
  void dispose() {
    _scanSub?.cancel();
    _scanTimer?.cancel();
    PrinterService.stopScan();
    _name.dispose();
    _deviceId.dispose();
    super.dispose();
  }

  /// Gabung perangkat ke daftar tanpa menggandakan alamat yang
  /// sama (daftar terpasang dan hasil pemindaian bisa tumpang
  /// tindih).
  void _mergeDevices(Iterable<PrinterDevice> incoming) {
    for (final d in incoming) {
      final exists = _devices.any(
        (e) => e.address.toUpperCase() == d.address.toUpperCase(),
      );
      if (!exists) _devices.add(d);
    }
  }

  /// Revisi AC: kegagalan membaca perangkat TIDAK lagi ditelan
  /// diam-diam (dulu catch kosong membuat tombol ini tampak "tidak
  /// mau mencari"). Daftar kosong dan error kini sama-sama memberi
  /// pesan yang bisa ditindaklanjuti user.
  /// Revisi AE: setelah daftar terpasang tampil, pemindaian
  /// perangkat baru berjalan (seperti aplikasi lama) dan
  /// temuannya mengalir masuk ke daftar yang sama.
  Future<void> _loadDevices() async {
    setState(() => _loadingDevices = true);
    String? note;
    try {
      _mergeDevices(await PrinterService.bondedDevices());
      if (_devices.isEmpty) {
        note = 'Tidak ada perangkat Bluetooth yang terpasang. '
            'Pasangkan printer di Pengaturan Bluetooth HP dulu, '
            'atau tunggu hasil pemindaian.';
      }
    } catch (e) {
      note = 'Gagal membaca perangkat Bluetooth: $e';
    }
    if (!mounted) return;
    setState(() => _loadingDevices = false);
    if (note != null) showTmSnackBar(context, note);
    _startScan();
  }

  /// Revisi AY: pemindaian TIDAK lagi menahan tampilan —
  /// keadaan "memindai" menyala seketika, daftar perangkat
  /// terpasang yang sudah tampil tetap bisa dipilih selama
  /// pemindaian berjalan, dan pemindaian berhenti sendiri
  /// setelah 15 detik. Dulu indikator memuat pada tombol ikut
  /// berputar selama pemindaian (bisa belasan detik) sehingga
  /// terasa "loading lama" walau daftarnya sudah tampil.
  Future<void> _startScan() async {
    _scanSub ??= PrinterService.deviceDiscoveries.listen((d) {
      if (!mounted) return;
      setState(() => _mergeDevices([d]));
    });
    if (_scanning) return;
    setState(() => _scanning = true);
    _scanTimer?.cancel();
    _scanTimer = Timer(const Duration(seconds: 15), () {
      PrinterService.stopScan();
      if (mounted) setState(() => _scanning = false);
    });
    final ok = await PrinterService.startScan();
    if (!ok) {
      _scanTimer?.cancel();
      if (mounted) setState(() => _scanning = false);
    }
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
            // Revisi AD: "Pilih perangkat Bluetooth" kini berkotak
            // seperti kolom isian lain (dulu tombol teks polos), dan
            // hasil pilihnya berupa kotak kecil rapi (BondedDeviceTile)
            // dengan penanda terpilih yang jelas.
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: _loadingDevices ? null : _loadDevices,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: TmColors.fieldEdge),
                ),
                child: Row(
                  children: [
                    Icon(Icons.bluetooth,
                        color: TmColors.accent, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pilih perangkat Bluetooth',
                        style:
                            TextStyle(color: TmColors.accent, fontSize: 14),
                      ),
                    ),
                    // Revisi AY: indikator memuat HANYA selama
                    // daftar terpasang dibaca (biasanya sekejap);
                    // pemindaian berjalan di latar tanpa membuat
                    // tombol tampak sibuk.
                    if (_loadingDevices)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Icon(Icons.expand_more,
                          color: TmColors.textDim, size: 20),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            for (final d in _devices)
              BondedDeviceTile(
                device: d,
                selected: _deviceId.text == d.address,
                onTap: () => setState(() {
                  _deviceId.text = d.address;
                  if (_name.text.trim().isEmpty) _name.text = d.name;
                }),
              ),
            // Revisi AY: keterangan kecil selama pemindaian
            // berjalan — daftar di atas sudah bisa dipilih,
            // ini hanya memberi tahu ada pencarian latar.
            if (_scanning)
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 2),
                child: Text(
                  'Memindai perangkat baru di sekitar…',
                  style: TextStyle(color: TmColors.textDim, fontSize: 12),
                ),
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
              title: Text('Jadikan printer default',
                  style: TextStyle(color: TmColors.text)),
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
