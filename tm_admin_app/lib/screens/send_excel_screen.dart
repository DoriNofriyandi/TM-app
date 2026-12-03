import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../excel_import.dart';
import '../models.dart';
import '../theme.dart';

/// Fitur Kirim Excel — layar kirim (TM Admin): admin memilih
/// berkas .xlsx, memeriksa/mengatur pemetaan kolom (otomatis
/// untuk kepala standar PLN RBM, dapat diubah), memilih bulan
/// tagihan, lalu mengirim. Pemetaan ikut terkirim; TM tujuan
/// mengimpor otomatis dengan pemetaan ini.
class SendExcelScreen extends StatefulWidget {
  final AdminBackend backend;
  final AdminDevice device;
  const SendExcelScreen({super.key, required this.backend, required this.device});

  @override
  State<SendExcelScreen> createState() => _SendExcelScreenState();
}

const _kMonthNames = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String _periodLabel(String period) {
  final p = period.split('-');
  if (p.length != 2) return period;
  final m = int.tryParse(p[1]) ?? 0;
  if (m < 1 || m > 12) return period;
  return '${_kMonthNames[m - 1]} ${p[0]}';
}

class _SendExcelScreenState extends State<SendExcelScreen> {
  static const _maxBytes = 2 * 1024 * 1024;

  List<int>? _bytes;
  String? _fileName;
  String? _sheetName;
  int _headerRow = 0;
  List<String> _headers = [];
  int _dataRows = 0;
  Map<String, int?> _mapping = {};
  String _period = '';
  bool _busy = false;
  String? _error;

  List<String> get _periodOptions {
    final now = DateTime.now();
    return [
      for (var off = -1; off <= 6; off++)
        () {
          final d = DateTime(now.year, now.month + off);
          return '${d.year}-${d.month.toString().padLeft(2, '0')}';
        }(),
    ];
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _period = '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  Future<void> _pick() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );
    if (picked.isEmpty) return;
    final f = picked.first;
    final List<int> bytes;
    try {
      bytes = await f.readAsBytes();
    } catch (_) {
      setState(() => _error = 'Berkas tidak dapat dibaca dari perangkat.');
      return;
    }
    if (bytes.length > _maxBytes) {
      setState(() => _error =
          'Berkas terlalu besar (${(bytes.length / 1024 / 1024).toStringAsFixed(1)} MB). Batas kirim 2 MB.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final grids = await compute(decodeExcelGrids, bytes);
      // Pilih sheet pertama yang punya baris kepala IDPEL.
      String? sheet;
      var headerRow = -1;
      for (final e in grids.entries) {
        final hr = findImportHeaderRow(e.value);
        if (hr >= 0) {
          sheet = e.key;
          headerRow = hr;
          break;
        }
      }
      if (sheet == null) {
        if (grids.isEmpty) throw 'Berkas kosong / bukan Excel yang valid.';
        sheet = grids.keys.first;
        headerRow = 0;
      }
      final grid = grids[sheet]!;
      final headers = headerRow < grid.length ? grid[headerRow] : <String>[];
      setState(() {
        _bytes = bytes;
        _fileName = f.name;
        _sheetName = sheet;
        _headerRow = headerRow;
        _headers = headers;
        _dataRows = grid.length - headerRow - 1;
        _mapping = autoImportMapping(headers);
      });
    } catch (e) {
      setState(() => _error = 'Gagal membaca berkas: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _canSend =>
      _bytes != null &&
      _mapping['idpel'] != null &&
      _mapping['name'] != null &&
      !_busy;

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final mapping = <String, dynamic>{
        'sheet': _sheetName,
        'headerRow': _headerRow,
        'fields': {
          for (final e in _mapping.entries)
            if (e.value != null) e.key: e.value,
        },
      };
      await widget.backend.sendImport(
        deviceId: widget.device.deviceId,
        fileName: _fileName!,
        fileBase64: base64Encode(_bytes!),
        mapping: mapping,
        period: _period,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Excel terkirim ke ${widget.device.displayName}. Menunggu diterima TM tujuan.'),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kirim Excel')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text('Tujuan: ${widget.device.displayName}',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(widget.device.deviceId,
              style: TextStyle(fontSize: 12, color: AdminColors.textFaint)),
          const SizedBox(height: 16),
          if (_bytes == null)
            OutlinedButton.icon(
              onPressed: _busy ? null : _pick,
              icon: const Icon(Icons.upload_file),
              label: const Text('Pilih berkas Excel (.xlsx)'),
            )
          else ...[
            Card(
              child: ListTile(
                leading: Icon(Icons.table_view, color: AdminColors.accent),
                title: Text(_fileName ?? ''),
                subtitle: Text(
                    'Sheet $_sheetName • ±$_dataRows baris data • '
                    '${(_bytes!.length / 1024).toStringAsFixed(0)} KB'),
                trailing: TextButton(
                  onPressed: _busy ? null : _pick,
                  child: const Text('Ganti'),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Bulan tagihan',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _period,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                for (final p in _periodOptions)
                  DropdownMenuItem(value: p, child: Text(_periodLabel(p))),
              ],
              onChanged: _busy
                  ? null
                  : (v) => setState(() => _period = v ?? _period),
            ),
            const SizedBox(height: 16),
            const Text('Pemetaan kolom',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              'Otomatis untuk kepala standar PLN. Periksa sebelum '
              'mengirim — TM tujuan memakai pemetaan ini persis.',
              style: TextStyle(fontSize: 12, color: AdminColors.textFaint),
            ),
            const SizedBox(height: 8),
            for (final field in kImportFieldLabels.keys)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DropdownButtonFormField<int?>(
                  initialValue: _mapping[field],
                  decoration: InputDecoration(
                    labelText: kImportFieldLabels[field],
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('— Tidak dipakai —'),
                    ),
                    for (var i = 0; i < _headers.length; i++)
                      if (_headers[i].isNotEmpty)
                        DropdownMenuItem<int?>(
                          value: i,
                          child: Text('${_headers[i]} (kolom ${i + 1})'),
                        ),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _mapping[field] = v),
                ),
              ),
            if (_mapping['idpel'] == null || _mapping['name'] == null)
              Text(
                'Kolom IDPEL dan Nama wajib dipetakan.',
                style: TextStyle(color: AdminColors.dangerText),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _canSend ? _send : null,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: const Text('Kirim ke perangkat'),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: AdminColors.dangerText)),
          ],
        ],
      ),
    );
  }
}
