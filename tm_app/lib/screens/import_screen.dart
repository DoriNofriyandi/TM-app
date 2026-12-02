import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../theme.dart';

/// Satu kolom asli pada baris header.
class _Column {
  final int index;
  final String letter;
  final String name;
  const _Column(this.index, this.letter, this.name);
}

/// Satu baris data hasil uraian pratinjau.
class _PreviewRow {
  final int rowNumber;
  final String name;
  final String idpel;
  final String kddk;
  final String tariff;
  final int power;
  final String meter;
  final String address;
  final String phone;
  final String note;
  final int amount;
  final String period;
  final bool idNumeric;
  final bool valid;
  final bool duplicate;
  const _PreviewRow({
    required this.rowNumber,
    required this.name,
    required this.idpel,
    required this.kddk,
    required this.tariff,
    required this.power,
    required this.meter,
    required this.address,
    required this.phone,
    required this.note,
    required this.amount,
    required this.period,
    required this.idNumeric,
    required this.valid,
    required this.duplicate,
  });
}

/// Pekerjaan import untuk SATU berkas (revisi 2: banyak berkas sekaligus,
/// masing-masing dikonfigurasi dengan UX aplikasi lama).
class _ImportJob {
  final String name;
  final List<int> bytes;
  Excel? excel;
  String? error;
  List<String> sheets = [];
  String? sheet;
  int headerRow = 0;
  int detectedHeaderRow = 0;
  List<_Column> columns = [];
  Map<String, int?> mapping = {};
  List<String> warnings = [];
  List<_PreviewRow> rows = [];

  /// Revisi B: periode tagihan untuk seluruh baris berkas ini. Bawaan
  /// bulan berjalan; hanya boleh diganti lewat field manual "Bulan
  /// tagihan" — nilai bulan dari file Excel tidak pernah dipakai.
  String period = currentPeriod();
  final TextEditingController periodCtrl =
      TextEditingController(text: currentPeriod());

  _ImportJob(this.name, this.bytes);
}

const Map<String, String> _kFieldLabels = {
  'name': 'Nama pelanggan*',
  'idpel': 'ID pelanggan/IDPEL',
  'kddk': 'KDDK',
  'tariff': 'Tarif',
  'power': 'Daya (VA)',
  'meter': 'Nomor meter',
  'address': 'Alamat',
  'phone': 'Nomor telepon',
  'note': 'Keterangan',
  'amount': 'Rupiah tagihan (RP TAG/RPTAG)',
  'period': 'Bulan tagihan',
};

class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  final List<_ImportJob> _jobs = [];
  final Set<String> _existingIdpels = {};
  String _policy = 'skip'; // 'skip' = Lewati, 'update' = Perbarui
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final active = await AppDb.customers();
    final archived = await AppDb.customers(archived: true);
    _existingIdpels
      ..clear()
      ..addAll(active.map((c) => c.idpel))
      ..addAll(archived.map((c) => c.idpel));
  }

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

  String _normHeader(String s) =>
      s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  bool _matchesField(String field, String norm) {
    switch (field) {
      case 'name':
        return norm == 'NAMA' || norm == 'NAMAPELANGGAN';
      case 'idpel':
        return norm == 'IDPEL' || norm == 'IDPELANGGAN' || norm == 'ID';
      case 'kddk':
        return norm == 'KDDK';
      case 'tariff':
        return norm == 'TARIF' || norm == 'GOLONGAN' || norm == 'TARIFDAYA';
      case 'power':
        return norm == 'DAYA' || norm == 'VA' || norm == 'DAYAVA';
      case 'meter':
        return norm == 'NOMORMETER' ||
            norm == 'NOMETER' ||
            norm == 'METER' ||
            norm == 'NOMET';
      case 'address':
        return norm == 'ALAMAT';
      case 'phone':
        return norm == 'TELP' ||
            norm == 'HP' ||
            norm == 'NOHP' ||
            norm == 'TELEPON' ||
            norm == 'NOMORTELEPON' ||
            norm == 'NOTELP';
      case 'note':
        return norm == 'KETERANGAN' || norm == 'KET' || norm == 'CATATAN';
      case 'amount':
        return norm == 'RPTAG' ||
            norm == 'TAGIHAN' ||
            norm == 'NOMINAL' ||
            norm == 'RPTAGIHAN';
      case 'period':
        return norm == 'BULAN' || norm == 'PERIODE' || norm == 'BULANTAGIHAN';
    }
    return false;
  }

  bool _isAmountCandidate(String norm) =>
      norm.contains('RPTAG') || norm == 'TAGIHAN' || norm.startsWith('RP');

  Future<void> _pick() async {
    // Revisi 2: multi-berkas — hasil pickFiles dapat berisi banyak berkas.
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );
    if (picked.isEmpty) return;
    for (final f in picked) {
      try {
        final bytes = await f.readAsBytes();
        final job = _ImportJob(f.name, bytes);
        _prepare(job);
        _jobs.add(job);
      } catch (e) {
        final job = _ImportJob(f.name, const []);
        job.error = 'Gagal membaca berkas: $e';
        _jobs.add(job);
      }
    }
    if (mounted) setState(() {});
  }

  void _prepare(_ImportJob job) {
    try {
      job.excel = Excel.decodeBytes(job.bytes);
      job.sheets = job.excel!.tables.keys.toList();
      if (job.sheets.isEmpty) {
        job.error = 'Tidak ada sheet pada berkas.';
        return;
      }
      job.sheet = job.sheets.first;
      _detectHeader(job);
      _analyze(job);
    } catch (e) {
      job.error = 'Gagal membaca berkas: $e';
    }
  }

  Sheet? _sheetOf(_ImportJob job) =>
      job.sheet == null ? null : job.excel?.tables[job.sheet!];

  void _detectHeader(_ImportJob job) {
    final sheet = _sheetOf(job);
    if (sheet == null || sheet.rows.isEmpty) return;
    var bestRow = 0;
    var bestScore = -1;
    final limit = sheet.rows.length < 10 ? sheet.rows.length : 10;
    for (var r = 0; r < limit; r++) {
      var score = 0;
      for (final cell in sheet.rows[r]) {
        final norm = _normHeader(_cellText(cell));
        if (norm.isEmpty) continue;
        for (final field in _kFieldLabels.keys) {
          if (_matchesField(field, norm)) {
            score++;
            break;
          }
        }
      }
      if (score > bestScore) {
        bestScore = score;
        bestRow = r;
      }
    }
    job.detectedHeaderRow = bestRow;
    job.headerRow = bestRow;
  }

  String _letter(int index) {
    var n = index + 1;
    var s = '';
    while (n > 0) {
      final rem = (n - 1) % 26;
      s = String.fromCharCode(65 + rem) + s;
      n = (n - 1) ~/ 26;
    }
    return s;
  }

  void _analyze(_ImportJob job) {
    final sheet = _sheetOf(job);
    if (sheet == null || sheet.rows.isEmpty) return;
    final header = sheet.rows[job.headerRow];
    job.columns = [];
    for (var i = 0; i < header.length; i++) {
      final name = _cellText(header[i]);
      if (name.isNotEmpty) job.columns.add(_Column(i, _letter(i), name));
    }
    // Pemetaan otomatis + peringatan kolom mirip.
    job.mapping = {for (final f in _kFieldLabels.keys) f: null};
    job.warnings = [];
    for (final field in _kFieldLabels.keys) {
      final candidates = job.columns
          .where((c) => _matchesField(field, _normHeader(c.name)))
          .toList();
      if (field == 'amount') {
        final similar = job.columns
            .where((c) => _isAmountCandidate(_normHeader(c.name)))
            .toList();
        if (similar.length > 1) {
          job.warnings.add(
              'Beberapa kolom mirip untuk: Rupiah tagihan (RP TAG/RPTAG). '
              'Pilih kolom yang benar secara manual.');
        }
      } else if (candidates.length > 1) {
        job.warnings.add(
            'Beberapa kolom mirip untuk: ${_kFieldLabels[field]}. '
            'Pilih kolom yang benar secara manual.');
      }
      if (candidates.isNotEmpty) job.mapping[field] = candidates.first.index;
    }
    _parseRows(job);
  }

  String _at(List<Data?> row, int? idx) =>
      idx == null || idx >= row.length ? '' : _cellText(row[idx]);

  void _parseRows(_ImportJob job) {
    final sheet = _sheetOf(job);
    if (sheet == null) return;
    job.rows = [];
    final seen = <String>{};
    for (var i = job.headerRow + 1; i < sheet.rows.length; i++) {
      final row = sheet.rows[i];
      final joined = row.map(_cellText).join();
      if (joined.isEmpty) continue;
      final name = _at(row, job.mapping['name']);
      final idpel = _at(row, job.mapping['idpel']);
      final idIdx = job.mapping['idpel'];
      var idNumeric = false;
      if (idIdx != null && idIdx < row.length) {
        final v = row[idIdx]?.value;
        idNumeric = v is IntCellValue || v is DoubleCellValue;
      }
      final tariffRaw = _at(row, job.mapping['tariff']);
      var tariff = tariffRaw;
      var power = _parseAmount(_at(row, job.mapping['power']));
      if (power == 0 && tariffRaw.contains('/')) {
        final parts = tariffRaw.split('/');
        tariff = parts.first.trim();
        if (parts.length > 1) power = _parseAmount(parts[1]);
      }
      // Revisi B: periode tagihan SELALU bulan berjalan (job.period),
      // atau nilai manual pada field "Bulan tagihan". Kolom bulan dari
      // Excel tidak pernah dipakai, walau berisi bulan sebelumnya.
      final period = job.period;
      final duplicate = idpel.isNotEmpty &&
          (_existingIdpels.contains(idpel) || seen.contains(idpel));
      if (idpel.isNotEmpty) seen.add(idpel);
      job.rows.add(_PreviewRow(
        rowNumber: i + 1,
        name: name,
        idpel: idpel,
        kddk: _at(row, job.mapping['kddk']),
        tariff: tariff,
        power: power,
        meter: _at(row, job.mapping['meter']),
        address: _at(row, job.mapping['address']),
        phone: _at(row, job.mapping['phone']),
        note: _at(row, job.mapping['note']),
        amount: _parseAmount(_at(row, job.mapping['amount'])),
        period: period,
        idNumeric: idNumeric,
        valid: name.isNotEmpty && idpel.isNotEmpty,
        duplicate: duplicate,
      ));
    }
  }

  int get _totalRows =>
      _jobs.fold(0, (s, j) => s + j.rows.length);
  int get _totalValid =>
      _jobs.fold(0, (s, j) => s + j.rows.where((r) => r.valid).length);
  int get _totalProblem =>
      _jobs.fold(0, (s, j) => s + j.rows.where((r) => !r.valid).length);

  Future<void> _runImport() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Jalankan import?'),
        content: Text(
          '$_totalRows baris akan diproses. $_totalValid baris valid, '
          '$_totalProblem baris bermasalah. Duplikat: '
          '${_policy == 'skip' ? 'lewati duplikat' : 'perbarui duplikat'}.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Import')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    final records = <ImportRecord>[];
    for (final job in _jobs) {
      if (job.error != null) continue;
      var added = 0, updated = 0, skipped = 0, failed = 0;
      final imported = <Map<String, Object?>>[];
      for (final r in job.rows) {
        if (!r.valid) {
          failed++;
          continue;
        }
        final existing = await AppDb.customerByIdpel(r.idpel);
        if (existing != null && _policy == 'skip') {
          skipped++;
          continue;
        }
        final Customer c;
        if (existing != null) {
          // Mode perbarui: field kosong pada file tidak menghapus data lama.
          c = Customer(
            id: existing.id,
            idpel: existing.idpel,
            name: r.name.isNotEmpty ? r.name : existing.name,
            address: r.address.isNotEmpty ? r.address : existing.address,
            tariff: r.tariff.isNotEmpty ? r.tariff : existing.tariff,
            powerVa: r.power > 0 ? r.power : existing.powerVa,
            phone: r.phone.isNotEmpty ? r.phone : existing.phone,
            kddk: r.kddk.isNotEmpty ? r.kddk : existing.kddk,
            meterNo: r.meter.isNotEmpty ? r.meter : existing.meterNo,
            note: r.note.isNotEmpty ? r.note : existing.note,
            archived: existing.archived,
            // Revisi C: penanda sumber mengikuti berkas terakhir yang
            // mengimport pelanggan ini.
            sourceFile: job.name,
          );
          await AppDb.updateCustomer(c);
          updated++;
        } else {
          c = Customer(
            idpel: r.idpel,
            name: r.name,
            address: r.address,
            tariff: r.tariff,
            powerVa: r.power,
            phone: r.phone,
            kddk: r.kddk,
            meterNo: r.meter,
            note: r.note,
            // Revisi C: penanda berkas asal import.
            sourceFile: job.name,
          );
          final id = await AppDb.insertCustomer(c);
          added++;
          if (r.amount > 0) {
            await AppDb.upsertBill(Bill(
              customerId: id,
              period: r.period,
              amount: r.amount,
              adminFee: 0,
            ));
          }
          imported.add({
            'name': r.name,
            'amount': r.amount,
            'period': r.period,
          });
          continue;
        }
        // Pelanggan lama yang diperbarui: RPTAG tetap membentuk tagihan.
        if (r.amount > 0) {
          await AppDb.upsertBill(Bill(
            customerId: c.id!,
            period: r.period,
            amount: r.amount,
            adminFee: 0,
          ));
        }
        imported.add({'name': r.name, 'amount': r.amount, 'period': r.period});
      }
      final record = ImportRecord(
        fileName: job.name,
        sheetName: job.sheet ?? '',
        total: job.rows.length,
        added: added,
        updated: updated,
        skipped: skipped,
        failed: failed,
        detail: jsonEncode(imported),
        createdAt: DateTime.now().toIso8601String(),
      );
      final id = await AppDb.insertImportRecord(record);
      records.add(ImportRecord(
        id: id,
        fileName: record.fileName,
        sheetName: record.sheetName,
        total: record.total,
        added: record.added,
        updated: record.updated,
        skipped: record.skipped,
        failed: record.failed,
        detail: record.detail,
        createdAt: record.createdAt,
      ));
    }
    await _loadExisting();
    if (!mounted) return;
    setState(() => _busy = false);
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ImportResultScreen(records: records)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  const ScreenTitle('Import Pelanggan'),
                  const Text('1. Pilih file',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                  const SizedBox(height: 6),
                  const Text(
                    'Format .xlsx didukung. File .xls lama harus disimpan '
                    'ulang sebagai .xlsx terlebih dahulu.',
                    style: TextStyle(color: TmColors.textDim),
                  ),
                  const SizedBox(height: 12),
                  OutlinePillButton(
                    label: 'Pilih file Excel (.xlsx)',
                    icon: Icons.attach_file,
                    onPressed: _busy ? null : _pick,
                  ),
                  const SizedBox(height: 12),
                  // Revisi 2: daftar berkas selalu terlihat + tombol hapus.
                  if (_jobs.isEmpty)
                    const Text('Belum ada berkas dipilih.',
                        style: TextStyle(color: TmColors.textDim)),
                  for (var i = 0; i < _jobs.length; i++) _fileCard(i),
                  for (final job in _jobs)
                    if (job.error == null) _jobConfig(job),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            if (_jobs.any((j) => j.error == null))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: PillButton(
                  label: 'Import $_totalRows baris',
                  icon: Icons.upload_file,
                  busy: _busy,
                  onPressed: _totalRows == 0 ? null : _runImport,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _fileCard(int i) {
    final job = _jobs[i];
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: const Icon(Icons.description_outlined,
            color: TmColors.accent),
        title: Text(job.name, style: const TextStyle(color: Colors.white)),
        subtitle: Text(
          job.error ??
              job.sheets
                  .map((s) => s == job.sheet
                      ? '$s: ${job.rows.length} baris'
                      : s)
                  .join('\n'),
          style: const TextStyle(color: TmColors.textDim),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: TmColors.textDim),
          onPressed: () => setState(() => _jobs.removeAt(i)),
        ),
      ),
    );
  }

  Widget _jobConfig(_ImportJob job) {
    final sheet = _sheetOf(job);
    final headerOptions = <int>[];
    if (sheet != null) {
      final limit = sheet.rows.length < 10 ? sheet.rows.length : 10;
      for (var i = 0; i < limit; i++) {
        headerOptions.add(i);
      }
    }
    final valid = job.rows.where((r) => r.valid).length;
    final dup = job.rows.where((r) => r.duplicate).length;
    final problem = job.rows.where((r) => !r.valid).length;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(),
          Text(job.name,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 12),
          const Text('2. Pilih sheet dan baris header',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: job.sheet,
            decoration: const InputDecoration(labelText: 'Sheet'),
            dropdownColor: TmColors.card,
            items: [
              for (final s in job.sheets)
                DropdownMenuItem(value: s, child: Text(s)),
            ],
            onChanged: (v) {
              setState(() {
                job.sheet = v;
                _detectHeader(job);
                _analyze(job);
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            value: job.headerRow,
            decoration: const InputDecoration(labelText: 'Baris header'),
            dropdownColor: TmColors.card,
            items: [
              for (final r in headerOptions)
                DropdownMenuItem(
                  value: r,
                  child: Text(
                    'Baris ${r + 1}: ${sheet!.rows[r].map(_cellText).where((t) => t.isNotEmpty).take(3).join(' | ')}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) {
              if (v == null) return;
              setState(() {
                job.headerRow = v;
                _analyze(job);
              });
            },
          ),
          const SizedBox(height: 8),
          Text(
            'Header terdeteksi pada baris ${job.detectedHeaderRow + 1}.',
            style: const TextStyle(color: TmColors.green),
          ),
          const SizedBox(height: 8),
          Text(
            job.columns.map((c) => '${c.letter} = ${c.name}').join(', '),
            style: const TextStyle(color: TmColors.textDim, fontSize: 12),
          ),
          for (final w in job.warnings) ...[
            const SizedBox(height: 8),
            Text(w, style: const TextStyle(color: Colors.redAccent)),
          ],
          const SizedBox(height: 8),
          Text(
            'RP TAG/RPTAG adalah kolom yang mengisi nominal Rupiah tagihan '
            'dan membentuk tagihan bulanan pelanggan. Tagihan selalu '
            'dibentuk untuk bulan berjalan '
            '(${periodLabel(currentPeriod())}); bulan pada file tidak '
            'dipakai. Bulan dapat diganti manual lewat field "Bulan '
            'tagihan" di bawah.',
            style: const TextStyle(color: TmColors.textDim),
          ),
          const SizedBox(height: 20),
          const Text('3. Pemetaan kolom',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white)),
          const SizedBox(height: 6),
          for (final field in _kFieldLabels.keys) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              value: job.mapping[field],
              decoration: InputDecoration(labelText: _kFieldLabels[field]),
              dropdownColor: TmColors.card,
              items: [
                const DropdownMenuItem<int>(
                  value: null,
                  child: Text('Tidak dipetakan'),
                ),
                for (final c in job.columns)
                  DropdownMenuItem<int>(
                    value: c.index,
                    child: Text('${c.letter} — ${c.name}'),
                  ),
              ],
              onChanged: (v) {
                setState(() {
                  job.mapping[field] = v;
                  _parseRows(job);
                });
              },
            ),
          ],
          const SizedBox(height: 8),
          const Text(
            'Field kosong pada file tidak menghapus data lama saat mode '
            'perbarui dipakai.',
            style: TextStyle(color: TmColors.textDim, fontSize: 12),
          ),
          const SizedBox(height: 12),
          // Revisi B: satu-satunya jalan mengganti bulan berjalan.
          TextField(
            controller: job.periodCtrl,
            decoration: const InputDecoration(
              labelText: 'Bulan tagihan (YYYY-MM)',
              helperText: 'Bawaan bulan berjalan; bulan dari file tidak '
                  'dipakai.',
            ),
            onChanged: (v) {
              final p = parsePeriodText(v);
              if (p != null && p != job.period) {
                setState(() {
                  job.period = p;
                  _parseRows(job);
                });
              }
            },
          ),
          const SizedBox(height: 20),
          const Text('4. Pratinjau dan import',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white)),
          const SizedBox(height: 10),
          Row(
            children: [
              _statChip('Total', job.rows.length),
              _statChip('Valid', valid),
              _statChip('Duplikat', dup),
              _statChip('Bermasalah', problem),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Kebijakan duplikat',
              style: TextStyle(color: Colors.white)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'skip', label: Text('Lewati')),
              ButtonSegment(value: 'update', label: Text('Perbarui')),
            ],
            selected: {_policy},
            onSelectionChanged: (s) => setState(() => _policy = s.first),
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: TmColors.accent,
              selectedForegroundColor: const Color(0xFF06222B),
              foregroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFF3A4A44)),
            ),
          ),
          const SizedBox(height: 14),
          const Text('Contoh 20 baris pertama',
              style: TextStyle(color: Colors.white)),
          const SizedBox(height: 8),
          for (final r in job.rows.take(20)) _previewRowCard(r),
          if (job.rows.length > 20)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text('…dan ${job.rows.length - 20} baris lainnya.',
                  style: const TextStyle(color: TmColors.textDim)),
            ),
        ],
      ),
    );
  }

  Widget _statChip(String label, int value) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: TmColors.card,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text('$value',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16)),
            Text(label,
                style:
                    const TextStyle(color: TmColors.textDim, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _previewRowCard(_PreviewRow r) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (r.idNumeric || !r.valid)
                  const Icon(Icons.warning_amber,
                      color: TmColors.warningText, size: 18),
                if (r.idNumeric || !r.valid) const SizedBox(width: 6),
                Expanded(
                  child: Text('Baris ${r.rowNumber} • ${r.name}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('ID: ${r.idpel} • Daya: ${r.power} VA',
                style: const TextStyle(color: TmColors.textDim)),
            Text(
              'Tagihan: ${r.amount == 0 ? '-' : formatRupiah(r.amount)} • '
              '${periodLabel(r.period)}',
              style: const TextStyle(color: TmColors.textDim),
            ),
            if (r.idNumeric) ...[
              const SizedBox(height: 4),
              const Text(
                'ID pelanggan terbaca sebagai angka. Periksa apakah angka '
                'nol di depan sudah hilang; aplikasi tidak menebak panjang '
                'ID.',
                style: TextStyle(color: TmColors.textDim, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Hasil Import (spesifikasi §6) — juga dipakai membuka Riwayat Import.
class ImportResultScreen extends StatelessWidget {
  final List<ImportRecord> records;
  const ImportResultScreen({super.key, required this.records});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  const ScreenTitle('Hasil Import'),
                  for (final r in records) _recordBlock(r),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: PillButton(
                label: 'Selesai',
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recordBlock(ImportRecord r) {
    var imported = <dynamic>[];
    try {
      imported = jsonDecode(r.detail) as List<dynamic>;
    } catch (_) {}
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: TmColors.accent,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check,
                  size: 44, color: Color(0xFF06222B)),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Import selesai',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: Colors.white)),
          const SizedBox(height: 4),
          Text('${r.fileName} • ${r.sheetName}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: TmColors.textDim)),
          const SizedBox(height: 16),
          _statRow('Total baris', r.total),
          _statRow('Ditambahkan', r.added),
          _statRow('Diperbarui', r.updated),
          _statRow('Dilewati', r.skipped),
          _statRow('Gagal', r.failed),
          const SizedBox(height: 16),
          const Text('Pelanggan berhasil diimport',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white)),
          const SizedBox(height: 8),
          if (imported.isEmpty)
            const Text('Tidak ada pelanggan yang diimport.',
                style: TextStyle(color: TmColors.textDim)),
          for (final e in imported)
            Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                title: Text((e as Map)['name']?.toString() ?? '',
                    style: const TextStyle(color: Colors.white)),
                subtitle: Text(
                  'Tagihan: ${(e['amount'] as num?)?.toInt() == 0 || e['amount'] == null ? '-' : formatRupiah((e['amount'] as num).toInt())} • '
                  '${periodLabel(e['period']?.toString() ?? '')}',
                  style: const TextStyle(color: TmColors.textDim),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statRow(String label, int value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(color: TmColors.textDim)),
          ),
          Text('$value', style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }
}

/// Riwayat Import (dari Menu bottom sheet).
class ImportHistoryScreen extends StatefulWidget {
  const ImportHistoryScreen({super.key});

  @override
  State<ImportHistoryScreen> createState() => _ImportHistoryScreenState();
}

class _ImportHistoryScreenState extends State<ImportHistoryScreen> {
  List<ImportRecord> _records = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final records = await AppDb.importHistory();
    if (!mounted) return;
    setState(() {
      _records = records;
      _loading = false;
    });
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
              const ScreenTitle('Riwayat Import'),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _records.isEmpty
                        ? const EmptyState(
                            icon: Icons.history,
                            title: 'Belum ada riwayat import',
                            message:
                                'Hasil import Excel sebelumnya tampil di '
                                'sini.',
                          )
                        : ListView.builder(
                            itemCount: _records.length,
                            itemBuilder: (ctx, i) {
                              final r = _records[i];
                              return Card(
                                margin:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: ListTile(
                                  leading: const Icon(
                                      Icons.description_outlined,
                                      color: TmColors.accent),
                                  title: Text(r.fileName,
                                      style: const TextStyle(
                                          color: Colors.white)),
                                  subtitle: Text(
                                    '${r.sheetName} • '
                                    'Total ${r.total} • Ditambahkan ${r.added} • '
                                    'Diperbarui ${r.updated} • Dilewati ${r.skipped} • '
                                    'Gagal ${r.failed}',
                                    style: const TextStyle(
                                        color: TmColors.textDim),
                                  ),
                                  trailing: const Icon(Icons.chevron_right,
                                      color: TmColors.textDim),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ImportResultScreen(records: [r]),
                                    ),
                                  ),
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
