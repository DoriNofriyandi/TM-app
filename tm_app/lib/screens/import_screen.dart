import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../db.dart';
import '../models.dart';

class _ImportFile {
  final String name;
  final List<int> bytes;
  final List<String> sheetInfos = [];
  int dataRows = 0;
  String? error;
  _ImportFile(this.name, this.bytes);
}

class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  final List<_ImportFile> _files = [];
  // Revisi 3: periode bawaan SELALU bulan berjalan; nilai dari Excel
  // tidak menimpanya. Tetap bisa diubah manual oleh pengguna.
  final TextEditingController _period =
      TextEditingController(text: currentPeriod());
  final TextEditingController _fee = TextEditingController(text: '0');
  bool _busy = false;

  String _cellText(Data? cell) {
    final v = cell?.value;
    if (v == null) return '';
    if (v is TextCellValue) {
      final t = v.value.text;
      return (t ?? '').trim();
    }
    if (v is IntCellValue) return '${v.value}';
    if (v is DoubleCellValue) {
      final d = v.value;
      return d == d.roundToDouble() ? '${d.toInt()}' : '$d';
    }
    return v.toString().trim();
  }

  int _parseAmount(String s) {
    final digits = s.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  Future<void> _pick() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );
    if (picked.isEmpty) return;
    for (final f in picked) {
      try {
        final bytes = await f.readAsBytes();
        final item = _ImportFile(f.name, bytes);
        _inspect(item);
        _files.add(item);
      } catch (e) {
        final item = _ImportFile(f.name, const []);
        item.error = 'Gagal membaca berkas: $e';
        _files.add(item);
      }
    }
    if (mounted) setState(() {});
  }

  void _inspect(_ImportFile item) {
    try {
      final excel = Excel.decodeBytes(item.bytes);
      var total = 0;
      for (final sheetName in excel.tables.keys) {
        final sheet = excel.tables[sheetName]!;
        var count = 0;
        var emptyRun = 0;
        for (var i = 1; i < sheet.rows.length; i++) {
          final row = sheet.rows[i];
          final joined = row.map(_cellText).join();
          if (joined.isEmpty) {
            if (++emptyRun > 100) break;
            continue;
          }
          emptyRun = 0;
          count++;
        }
        item.sheetInfos.add('$sheetName: $count baris');
        total += count;
      }
      item.dataRows = total;
    } catch (e) {
      item.error = 'Gagal membaca berkas: $e';
    }
  }

  Map<String, int> _mapColumns(List<Data?> header) {
    final map = <String, int>{};
    for (var i = 0; i < header.length; i++) {
      final h = _cellText(header[i]).toUpperCase().replaceAll(' ', '');
      if (h == 'IDPEL' || h == 'IDPELANGGAN' || h == 'IDPEL/PELANGGAN') {
        map['idpel'] = i;
      } else if (h == 'NAMA' || h == 'NAMAPELANGGAN') {
        map['name'] = i;
      } else if (h == 'ALAMAT') {
        map['address'] = i;
      } else if (h == 'TARIF' || h == 'TARIF/DAYA' || h == 'GOLONGAN') {
        map['tariff'] = i;
      } else if (h == 'DAYA' || h == 'VA') {
        map['power'] = i;
      } else if (h == 'RPTAG' || h == 'TAGIHAN' || h == 'NOMINAL') {
        map['amount'] = i;
      } else if (h == 'TELP' || h == 'HP' || h == 'NOHP' || h == 'TELEPON') {
        map['phone'] = i;
      }
    }
    return map;
  }

  String _at(List<Data?> row, int? idx) =>
      idx == null || idx >= row.length ? '' : _cellText(row[idx]);

  Future<void> _runImport() async {
    setState(() => _busy = true);
    final period = _period.text.trim();
    final fee = _parseAmount(_fee.text);
    var customers = 0;
    var bills = 0;
    final problems = <String>[];
    for (final item in _files) {
      if (item.error != null) {
        problems.add('${item.name}: ${item.error}');
        continue;
      }
      try {
        final excel = Excel.decodeBytes(item.bytes);
        for (final sheetName in excel.tables.keys) {
          final sheet = excel.tables[sheetName]!;
          if (sheet.rows.isEmpty) continue;
          final col = _mapColumns(sheet.rows.first);
          if (!col.containsKey('idpel') || !col.containsKey('name')) {
            problems.add(
                '${item.name} / $sheetName: kolom IDPEL atau NAMA tidak ditemukan.');
            continue;
          }
          var emptyRun = 0;
          for (var i = 1; i < sheet.rows.length; i++) {
            final row = sheet.rows[i];
            final idpel = _at(row, col['idpel']);
            final name = _at(row, col['name']);
            if (idpel.isEmpty && name.isEmpty) {
              if (++emptyRun > 100) break;
              continue;
            }
            emptyRun = 0;
            if (idpel.isEmpty || name.isEmpty) continue;
            final tariffRaw = _at(row, col['tariff']);
            var tariff = tariffRaw;
            var power = _parseAmount(_at(row, col['power']));
            // Kolom gabungan "R1/900": pisahkan tarif dan daya.
            if (power == 0 && tariffRaw.contains('/')) {
              final parts = tariffRaw.split('/');
              tariff = parts.first.trim();
              if (parts.length > 1) power = _parseAmount(parts[1]);
            }
            final cid = await AppDb.upsertCustomer(Customer(
              idpel: idpel,
              name: name,
              address: _at(row, col['address']),
              tariff: tariff,
              powerVa: power,
              phone: _at(row, col['phone']),
            ));
            customers++;
            // Kolom RPTAG mengisi nominal SEKALIGUS membentuk tagihan bulan.
            // Tanpa RPTAG: pelanggan tetap masuk, tagihan tidak dibentuk.
            final amount = _parseAmount(_at(row, col['amount']));
            if (amount > 0) {
              await AppDb.upsertBill(Bill(
                customerId: cid,
                period: period,
                amount: amount,
                adminFee: fee,
              ));
              bills++;
            }
          }
        }
      } catch (e) {
        problems.add('${item.name}: $e');
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Impor selesai'),
        content: Text(
          'Pelanggan diproses: $customers\n'
          'Tagihan dibentuk: $bills\n'
          'Periode: $period'
          '${problems.isEmpty ? '' : '\n\nCatatan:\n${problems.join('\n')}'}',
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Impor Excel')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _period,
            decoration: const InputDecoration(
              labelText: 'Periode tagihan (YYYY-MM)',
              helperText:
                  'Bawaan: bulan berjalan. Nilai dari Excel tidak mengubah ini.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _fee,
            decoration: const InputDecoration(
              labelText: 'Biaya admin bawaan (Rp)',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pick,
            icon: const Icon(Icons.attach_file),
            label: const Text('Pilih Berkas Excel (.xlsx) — bisa banyak'),
          ),
          const SizedBox(height: 12),
          // Revisi 2: daftar berkas yang dipilih selalu terlihat, lengkap
          // dengan sheet + jumlah baris + tombol hapus per berkas.
          if (_files.isEmpty)
            const Text('Belum ada berkas dipilih.',
                style: TextStyle(color: Colors.grey)),
          for (var i = 0; i < _files.length; i++)
            Card(
              child: ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(_files[i].name),
                subtitle: Text(
                  _files[i].error ??
                      '${_files[i].sheetInfos.join('\n')}\nTotal: ${_files[i].dataRows} baris data',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => setState(() => _files.removeAt(i)),
                ),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy || _files.isEmpty ? null : _runImport,
            icon: _busy
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_file),
            label: const Text('Impor Sekarang'),
          ),
        ],
      ),
    );
  }
}
