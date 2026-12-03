import 'dart:io';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../activation.dart';
import '../admin_import.dart';
import '../db.dart';
import '../models.dart';
import '../theme.dart';

/// Satu kolom asli pada baris header.
class _Column {
  final int index;
  final String letter;
  final String name;
  const _Column(this.index, this.letter, this.name);
}

/// Satu baris data hasil uraian berkas — dipakai untuk hitungan pada
/// dialog konfirmasi dan untuk proses import itu sendiri. (Pratinjau
/// baris di layar sudah dihapus — Revisi E.)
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
    required this.valid,
    required this.duplicate,
  });
}

/// Pekerjaan import untuk SATU berkas (revisi 2: banyak berkas sekaligus,
/// masing-masing dikonfigurasi dengan UX aplikasi lama).
class _ImportJob {
  final String name;

  /// Kisi teks per sheet hasil pembacaan berkas di isolate
  /// latar (Revisi AX): nama sheet → baris-baris → teks sel.
  /// Null selama berkas masih dibaca.
  Map<String, List<List<String>>>? grids;
  bool loading = true;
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
  final TextEditingController periodCtrl = TextEditingController(
    text: currentPeriod(),
  );

  _ImportJob(this.name);
}

/// Teks satu sel Excel (dipakai di dalam isolate pembaca —
/// Revisi AX): teks dipangkas, bilangan bulat tanpa desimal.
String gridCellText(Data? cell) {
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

/// Baca berkas .xlsx menjadi kisi teks per sheet. Dijalankan
/// di isolate latar lewat compute (Revisi AX): penguraian XML
/// Excel adalah pekerjaan CPU terberat di aplikasi — dulu
/// berjalan di isolate utama sehingga pada berkas besar
/// (ribuan baris) aplikasi membeku dan ditutup paksa Android
/// di HP lemah (kasus FC import user Yogi, 2026-12-03: berkas
/// kecil lancar, berkas 1.268 baris FC tepat setelah memilih
/// berkas). Hasilnya hanya string (ringan, bisa dikirim antar
/// isolate); objek workbook-nya sendiri tidak dipertahankan.
Map<String, List<List<String>>> decodeExcelGrids(List<int> bytes) {
  final ex = Excel.decodeBytes(bytes);
  return {
    for (final e in ex.tables.entries)
      e.key: [
        for (final row in e.value.rows)
          [for (final c in row) gridCellText(c)],
      ],
  };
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
      // Revisi AX: kartu berkas tampil lebih dulu dengan
      // keadaan "Membaca berkas…", lalu penguraian Excel
      // berjalan di isolate latar (compute) — aplikasi TIDAK
      // membeku selama berkas besar dibaca, jadi Android
      // tidak menutupnya paksa di HP lemah. Berkas diproses
      // satu per satu agar memori tetap rendah.
      final job = _ImportJob(f.name);
      _jobs.add(job);
      if (mounted) setState(() {});
      try {
        final bytes = await f.readAsBytes();
        job.grids = await compute(decodeExcelGrids, bytes);
        _prepare(job);
      } catch (e) {
        job.error = 'Gagal membaca berkas: $e';
      }
      job.loading = false;
      if (mounted) setState(() {});
    }
  }

  void _prepare(_ImportJob job) {
    final grids = job.grids;
    if (grids == null) return;
    if (grids.isEmpty) {
      job.error = 'Tidak ada sheet pada berkas.';
      return;
    }
    job.sheets = grids.keys.toList();
    job.sheet = job.sheets.first;
    _detectHeader(job);
    _analyze(job);
  }

  /// Kisi teks sheet terpilih pada satu pekerjaan import.
  List<List<String>>? _sheetOf(_ImportJob job) =>
      job.sheet == null ? null : job.grids?[job.sheet!];

  void _detectHeader(_ImportJob job) {
    final sheet = _sheetOf(job);
    if (sheet == null || sheet.isEmpty) return;
    var bestRow = 0;
    var bestScore = -1;
    final limit = sheet.length < 10 ? sheet.length : 10;
    for (var r = 0; r < limit; r++) {
      var score = 0;
      for (final cell in sheet[r]) {
        final norm = _normHeader(cell);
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
    if (sheet == null || sheet.isEmpty) return;
    final header = sheet[job.headerRow];
    job.columns = [];
    for (var i = 0; i < header.length; i++) {
      final name = header[i];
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
            'Pilih kolom yang benar secara manual.',
          );
        }
      } else if (candidates.length > 1) {
        job.warnings.add(
          'Beberapa kolom mirip untuk: ${_kFieldLabels[field]}. '
          'Pilih kolom yang benar secara manual.',
        );
      }
      if (candidates.isNotEmpty) job.mapping[field] = candidates.first.index;
    }
    _parseRows(job);
  }

  String _at(List<String> row, int? idx) =>
      idx == null || idx >= row.length ? '' : row[idx];

  void _parseRows(_ImportJob job) {
    final sheet = _sheetOf(job);
    if (sheet == null) return;
    job.rows = [];
    final seen = <String>{};
    for (var i = job.headerRow + 1; i < sheet.length; i++) {
      final row = sheet[i];
      final joined = row.join();
      if (joined.isEmpty) continue;
      final name = _at(row, job.mapping['name']);
      final idpel = _at(row, job.mapping['idpel']);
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
      final duplicate =
          idpel.isNotEmpty &&
          (_existingIdpels.contains(idpel) || seen.contains(idpel));
      if (idpel.isNotEmpty) seen.add(idpel);
      job.rows.add(
        _PreviewRow(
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
          valid: name.isNotEmpty && idpel.isNotEmpty,
          duplicate: duplicate,
        ),
      );
    }
  }

  int get _totalRows => _jobs.fold(0, (s, j) => s + j.rows.length);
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
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    final records = <ImportRecord>[];
    // Revisi AW: penulisan per berkas kini SATU transaksi basis
    // data (AppDb.importBatch) — jauh lebih cepat dan ringan
    // untuk data besar daripada ribuan transaksi kecil per
    // baris, dan seluruh proses dibungkus penanganan error:
    // kegagalan tampil sebagai pesan jelas (dengan anjuran
    // melanjutkan lewat kebijakan lewati duplikat), BUKAN
    // aplikasi tertutup paksa / putar-putar selamanya.
    try {
      for (final job in _jobs) {
        if (job.error != null) continue;
        final valid = job.rows.where((r) => r.valid).toList();
        final failed = job.rows.length - valid.length;
        final res = await AppDb.importBatch(
          [
            for (final r in valid)
              ImportBatchRow(
                name: r.name,
                idpel: r.idpel,
                kddk: r.kddk,
                tariff: r.tariff,
                powerVa: r.power,
                meterNo: r.meter,
                address: r.address,
                phone: r.phone,
                note: r.note,
                amount: r.amount,
                period: r.period,
              ),
          ],
          updateDuplicates: _policy != 'skip',
          sourceFile: job.name,
        );
        final record = ImportRecord(
          fileName: job.name,
          sheetName: job.sheet ?? '',
          total: job.rows.length,
          added: res.added,
          updated: res.updated,
          skipped: res.skipped,
          failed: failed,
          createdAt: DateTime.now().toIso8601String(),
        );
        final id = await AppDb.insertImportRecord(record);
        records.add(
          ImportRecord(
            id: id,
            fileName: record.fileName,
            sheetName: record.sheetName,
            total: record.total,
            added: record.added,
            updated: record.updated,
            skipped: record.skipped,
            failed: record.failed,
            createdAt: record.createdAt,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showTmSnackBar(
        context,
        'Import gagal di tengah jalan: $e. Sebagian berkas '
        'mungkin sudah masuk — jalankan lagi dengan kebijakan '
        '"Lewati duplikat" untuk melanjutkan sisanya.',
      );
      return;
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                children: [
                  const ScreenTitle('Import Pelanggan'),
                  Text(
                    '1. Pilih file',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: TmColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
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
                    Text(
                      'Belum ada berkas dipilih.',
                      style: TextStyle(color: TmColors.textDim),
                    ),
                  for (var i = 0; i < _jobs.length; i++) _fileCard(i),
                  for (final job in _jobs)
                    if (job.error == null && !job.loading)
                      _jobConfig(job),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            if (_jobs.any((j) => j.error == null))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Revisi E: kebijakan duplikat dipindah ke sini —
                    // tepat di atas tombol Import — karena langkah
                    // pratinjau dihapus.
                    Text(
                      'Kebijakan duplikat',
                      style: TextStyle(color: TmColors.text),
                    ),
                    const SizedBox(height: 8),
                    _policySelector(),
                    const SizedBox(height: 12),
                    PillButton(
                      label: 'Import $_totalRows baris',
                      icon: Icons.upload_file,
                      busy: _busy,
                      // Revisi AX: selama masih ada berkas yang
                      // dibaca di latar, tombol import menunggu
                      // dulu agar tidak ada berkas yang terlewat.
                      onPressed: _totalRows == 0 ||
                              _jobs.any((j) => j.loading)
                          ? null
                          : _runImport,
                    ),
                  ],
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
        leading: job.loading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(Icons.description_outlined, color: TmColors.accent),
        title: Text(job.name, style: TextStyle(color: TmColors.text)),
        subtitle: Text(
          job.loading
              ? 'Membaca berkas…'
              : job.error ??
                  job.sheets
                      .map(
                        (s) => s == job.sheet
                            ? '$s: ${job.rows.length} baris'
                            : s,
                      )
                      .join('\n'),
          style: TextStyle(color: TmColors.textDim),
        ),
        trailing: IconButton(
          icon: Icon(Icons.delete_outline, color: TmColors.textDim),
          onPressed: () => setState(() => _jobs.removeAt(i)),
        ),
      ),
    );
  }

  Widget _jobConfig(_ImportJob job) {
    final sheet = _sheetOf(job);
    final headerOptions = <int>[];
    if (sheet != null) {
      final limit = sheet.length < 10 ? sheet.length : 10;
      for (var i = 0; i < limit; i++) {
        headerOptions.add(i);
      }
    }
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(),
          Text(
            job.name,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: TmColors.text,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '2. Pilih sheet dan baris header',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: TmColors.text,
            ),
          ),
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
                    'Baris ${r + 1}: ${sheet![r].where((t) => t.isNotEmpty).take(3).join(' | ')}',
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
            style: TextStyle(color: TmColors.green),
          ),
          const SizedBox(height: 8),
          Text(
            job.columns.map((c) => '${c.letter} = ${c.name}').join(', '),
            style: TextStyle(color: TmColors.textDim, fontSize: 12),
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
            style: TextStyle(color: TmColors.textDim),
          ),
          const SizedBox(height: 20),
          Text(
            '3. Pemetaan kolom',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: TmColors.text,
            ),
          ),
          const SizedBox(height: 10),
          // Revisi D: pemetaan ringkas — 11 baris ramping dalam satu
          // kartu gelap (label kiri + dropdown kanan), bukan 11 field
          // bertumpuk tinggi, agar minim gulir.
          Container(
            decoration: BoxDecoration(
              color: TmColors.card,
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: [
                for (var i = 0; i < _kFieldLabels.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: _mappingRow(job, _kFieldLabels.keys.elementAt(i)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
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
              helperText:
                  'Bawaan bulan berjalan; bulan dari file tidak '
                  'dipakai.',
              isDense: true,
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
          // Revisi E: langkah "4. Pratinjau dan import" DIHAPUS — chip
          // statistik dan daftar contoh baris tidak lagi ditampilkan
          // karena isinya tergantung pemetaan. Kebijakan duplikat kini
          // berada tepat di atas tombol Import (lihat build()).
        ],
      ),
    );
  }

  /// Revisi D: satu baris pemetaan ramping — label field di kiri,
  /// dropdown kolom terpilih di kanan (cyan bila terpetakan, redup bila
  /// tidak). Mengubah pilihan langsung menguraikan ulang baris.
  Widget _mappingRow(_ImportJob job, String field) {
    final mapped = job.mapping[field] != null;
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: Text(
            _kFieldLabels[field]!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: TmColors.text, fontSize: 13),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: DropdownButton<int>(
            value: job.mapping[field],
            isExpanded: true,
            isDense: true,
            underline: const SizedBox.shrink(),
            dropdownColor: TmColors.card,
            icon: Icon(
              Icons.arrow_drop_down,
              color: TmColors.textDim,
              size: 20,
            ),
            style: TextStyle(
              fontSize: 13,
              color: mapped ? TmColors.accent : TmColors.textDim,
            ),
            items: [
              const DropdownMenuItem<int>(
                value: null,
                child: Text('Tidak dipetakan'),
              ),
              for (final c in job.columns)
                DropdownMenuItem<int>(
                  value: c.index,
                  child: Text(
                    '${c.letter} — ${c.name}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) {
              setState(() {
                job.mapping[field] = v;
                _parseRows(job);
              });
            },
          ),
        ),
      ],
    );
  }

  /// Pilihan kebijakan duplikat (Lewati/Perbarui) — kini di atas tombol
  /// Import pada build(), bukan lagi di langkah pratinjau (Revisi E).
  Widget _policySelector() {
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'skip', label: Text('Lewati')),
        ButtonSegment(value: 'update', label: Text('Perbarui')),
      ],
      selected: {_policy},
      onSelectionChanged: (s) => setState(() => _policy = s.first),
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: TmColors.accent,
        selectedForegroundColor: TmColors.onAccent,
        foregroundColor: TmColors.text,
        side: BorderSide(color: TmColors.fieldEdge),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: TmColors.accent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check,
                size: 44,
                color: TmColors.onAccent,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Import selesai',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: TmColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${r.fileName} • ${r.sheetName}',
            textAlign: TextAlign.center,
            style: TextStyle(color: TmColors.textDim),
          ),
          const SizedBox(height: 16),
          _statRow('Total baris', r.total),
          _statRow('Ditambahkan', r.added),
          _statRow('Diperbarui', r.updated),
          _statRow('Dilewati', r.skipped),
          _statRow('Gagal', r.failed),
          // Revisi U: daftar "Pelanggan berhasil diimport" DIHAPUS —
          // layar hasil cukup ringkasan angka ini saja supaya ringan
          // untuk import ribuan baris.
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
            child: Text(label, style: TextStyle(color: TmColors.textDim)),
          ),
          Text('$value', style: TextStyle(color: TmColors.text)),
        ],
      ),
    );
  }
}

/// Dialog konfirmasi hapus SATU catatan Riwayat Import (Revisi Z —
/// keputusan user 2026-12-03: Riwayat Import diberi akses hapus
/// geser kiri seperti daftar pelanggan). Menyebut nama berkas dan
/// menegaskan bahwa yang dihapus HANYA catatan riwayatnya — data
/// pelanggan hasil import TIDAK ikut terhapus (penghapusan data per
/// berkas adalah jalur Revisi X di sheet Pilih File, bukan di sini).
/// Pola sama dengan dialog hapus pelanggan: Batal berupa tombol
/// teks, Hapus merah. Mengembalikan true HANYA bila user menekan
/// Hapus; Batal / tutup dialog mengembalikan false sehingga baris
/// kembali ke tempatnya.
Future<bool> confirmDeleteImportRecordDialog(
  BuildContext context,
  ImportRecord r,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus riwayat import ini?'),
      content: Text(
        "Catatan riwayat import '${r.fileName}' akan dihapus. "
        'Hanya catatan riwayatnya yang dihapus. Data pelanggan hasil '
        'import ini TIDAK ikut terhapus.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Dialog konfirmasi hapus SEMUA catatan Riwayat Import (Revisi Z —
/// tombol "Hapus semua" di layar Riwayat Import). Penegasan sama
/// dengan [confirmDeleteImportRecordDialog]: hanya catatan riwayat,
/// data pelanggan hasil import TIDAK terpengaruh.
Future<bool> confirmDeleteAllImportHistoryDialog(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus semua riwayat import?'),
      content: const Text(
        'Seluruh catatan Riwayat Import akan dihapus. '
        'Hanya catatan riwayatnya yang dihapus. Data pelanggan hasil '
        'import TIDAK ikut terhapus.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Latar yang tersingkap saat kartu Riwayat Import digeser ke kiri
/// (Revisi Z): merah, ikon tempat sampah di kanan — pola yang sama
/// dengan latar geser-hapus daftar Pelanggan.
class _ImportDeleteBackground extends StatelessWidget {
  const _ImportDeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.redAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 22),
      child: const Icon(Icons.delete, color: Colors.white),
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
  bool _checking = false;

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

  /// Revisi BC: tombol "Periksa kiriman" — tarik kiriman admin
  /// SEKARANG (tanpa menunggu detak pemeriksaan berkala), lalu
  /// muat ulang daftar dan beri tahu hasilnya.
  Future<void> _checkNow() async {
    if (_checking) return;
    setState(() => _checking = true);
    final before = _records.length;
    await AdminImportProcessor.checkAndProcess(ActivationService());
    await _load();
    if (!mounted) return;
    setState(() => _checking = false);
    final arrived = _records.length > before;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(arrived
            ? 'Kiriman baru dari admin sudah diimpor.'
            : 'Tidak ada kiriman baru dari admin.'),
      ),
    );
  }

  /// Revisi BC: pulihkan kelompok berkas kiriman admin dari
  /// cadangannya — data pelanggan berkas ini diimpor ulang
  /// sehingga kelompoknya tampil lagi di Pilih File.
  Future<void> _restore(ImportRecord r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambahkan ke daftar file?'),
        content: Text(
          'Data berkas "${r.fileName}" dari admin akan diimpor '
          'ulang dari cadangan di perangkat ini, sehingga '
          'kelompok berkasnya tampil lagi di Pilih File. '
          'Pelanggan yang sudah ada akan diperbarui.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tambahkan'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final f = File(r.payloadPath);
      if (!await f.exists()) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Berkas cadangan tidak ditemukan di perangkat.')),
        );
        return;
      }
      final res = await restoreAdminImport(r, await f.readAsBytes());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Berkas ditambahkan kembali: ${res.added} baru, '
              '${res.updated} diperbarui.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memulihkan berkas: $e')),
      );
    }
  }

  /// Hapus satu catatan setelah geseran dikonfirmasi user (Revisi Z):
  /// keluarkan baris dari daftar lebih dulu (syarat Dismissible), lalu
  /// hapus baris import_history-nya dan muat ulang. HANYA catatan
  /// riwayat — data pelanggan hasil import tidak disentuh.
  Future<void> _deleteRecord(ImportRecord r) async {
    setState(() => _records.removeWhere((e) => e.id == r.id));
    // Revisi BC: penghapusan SENGAJA catatan kiriman admin
    // ikut menghapus berkas cadangannya.
    if (r.isAdmin) await deleteAdminImportPayload(r);
    if (r.id != null) await AppDb.deleteImportRecord(r.id!);
    _load();
  }

  /// Tombol "Hapus semua" (Revisi Z): konfirmasi dulu, lalu kosongkan
  /// seluruh catatan Riwayat Import dan muat ulang (daftar kosong
  /// menampilkan keadaan kosong yang sudah ada). Data pelanggan hasil
  /// import tidak terpengaruh.
  Future<void> _deleteAll() async {
    final ok = await confirmDeleteAllImportHistoryDialog(context);
    if (!ok || !mounted) return;
    // Revisi BC: cadangan kiriman admin ikut dibersihkan.
    for (final r in _records) {
      if (r.isAdmin) await deleteAdminImportPayload(r);
    }
    await AppDb.deleteAllImportHistory();
    _load();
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
              Row(
                children: [
                  const Expanded(child: ScreenTitle('Riwayat Import')),
                  // Revisi BC: periksa kiriman admin sekarang.
                  IconButton(
                    onPressed: _checking ? null : _checkNow,
                    icon: _checking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_download_outlined),
                    tooltip: 'Periksa kiriman dari admin',
                  ),
                  // Revisi Z: tombol hapus semua, hanya tampil bila
                  // daftar tidak kosong.
                  if (!_loading && _records.isNotEmpty)
                    TextButton.icon(
                      onPressed: _deleteAll,
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Hapus semua'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                      ),
                    ),
                ],
              ),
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
                          // Revisi Z: geser ke kiri = hapus catatan,
                          // pola sama dengan daftar Pelanggan —
                          // dialog konfirmasi (confirmDismiss)
                          // menentukan jadi/tidak; Batal
                          // mengembalikan baris ke posisi semula.
                          return Dismissible(
                            key: ValueKey('import-history-${r.id}'),
                            direction: DismissDirection.endToStart,
                            background: const _ImportDeleteBackground(),
                            confirmDismiss: (_) =>
                                confirmDeleteImportRecordDialog(context, r),
                            onDismissed: (_) => _deleteRecord(r),
                            child: Card(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              child: ListTile(
                                leading: Icon(
                                  Icons.description_outlined,
                                  color: TmColors.accent,
                                ),
                                title: Text(
                                  r.fileName,
                                  style: TextStyle(color: TmColors.text),
                                ),
                                subtitle: Text(
                                  '${r.isAdmin ? 'Dari admin • ' : ''}'
                                  '${r.sheetName} • '
                                  'Total ${r.total} • Ditambahkan ${r.added} • '
                                  'Diperbarui ${r.updated} • Dilewati ${r.skipped} • '
                                  'Gagal ${r.failed}',
                                  style: TextStyle(
                                    color: TmColors.textDim,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Revisi BC: pulihkan kelompok
                                    // berkas kiriman admin ke daftar
                                    // file dari cadangannya.
                                    if (r.isAdmin && r.payloadPath.isNotEmpty)
                                      IconButton(
                                        icon: Icon(
                                          Icons.restore_outlined,
                                          color: TmColors.accent,
                                        ),
                                        tooltip:
                                            'Tambahkan ke daftar file',
                                        onPressed: () => _restore(r),
                                      ),
                                    Icon(
                                      Icons.chevron_right,
                                      color: TmColors.textDim,
                                    ),
                                  ],
                                ),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ImportResultScreen(records: [r]),
                                  ),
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
