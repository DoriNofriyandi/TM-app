import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'activation.dart';
import 'db.dart';
import 'models.dart';
import 'screens/import_screen.dart' show decodeExcelGrids;

/// Fitur Kirim Excel — sisi TM (penerima). TM Admin mengirim
/// berkas + pemetaan kolom lewat server; TM mengambil kiriman
/// yang menunggu (RPC tm_fetch_pending_imports, gerbang token
/// perangkat — pola yang sama dengan heartbeat), mengimpornya
/// dengan pipeline yang sama seperti impor lokal (Revisi AX/AW:
/// baca di isolate latar + satu transaksi), mencatatnya di
/// Riwayat Import, lalu melapor balik (tm_ack_import) dengan
/// status delivered/failed + ringkasan. Pemetaan TIDAK pernah
/// ditebak di sini — selalu dari admin; bulan tagihan dari
/// admin (atau bulan berjalan bila kosong).

/// Hasil uraian satu kiriman admin.
class AdminImportParse {
  final List<ImportBatchRow> rows;
  final int totalRows;
  final String sheetName;
  const AdminImportParse(this.rows, this.totalRows, this.sheetName);
}

String _normHeader(String s) =>
    s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

int _parseAmount(String s) {
  final digits = s.replaceAll(RegExp(r'[^0-9]'), '');
  return int.tryParse(digits) ?? 0;
}

String _at(List<String> row, int? idx) =>
    idx == null || idx >= row.length ? '' : row[idx];

/// Ubah kisi Excel + pemetaan admin menjadi baris impor.
/// Semantik baris meniru _parseRows layar impor persis:
/// nama+idpel wajib, tarif/daya pecah pada '/', jumlah =
/// digit saja, periode dari admin (bukan dari Excel).
AdminImportParse buildAdminImportRows(
  Map<String, List<List<String>>> grids,
  Map<String, dynamic> mapping,
  String period,
) {
  if (grids.isEmpty) throw const FormatException('Berkas kosong.');
  var sheetName = mapping['sheet']?.toString();
  if (sheetName == null || !grids.containsKey(sheetName)) {
    sheetName = grids.keys.first;
  }
  final grid = grids[sheetName]!;
  final rawFields = mapping['fields'];
  if (rawFields is! Map) {
    throw const FormatException('Pemetaan kolom tidak ada.');
  }
  final fields = <String, int?>{};
  rawFields.forEach((k, v) {
    fields[k.toString()] = v is num ? v.toInt() : null;
  });
  final idpelIdx = fields['idpel'];
  final nameIdx = fields['name'];
  if (idpelIdx == null || nameIdx == null) {
    throw const FormatException('Pemetaan IDPEL/Nama tidak lengkap.');
  }
  var headerRow = (mapping['headerRow'] as num?)?.toInt() ?? 0;
  bool headerOk(int r) {
    if (r >= grid.length) return false;
    final n = _normHeader(_at(grid[r], idpelIdx));
    return n == 'IDPEL' || n == 'IDPELANGGAN' || n == 'ID';
  }

  if (!headerOk(headerRow)) {
    for (var i = 0; i < grid.length && i < 10; i++) {
      if (headerOk(i)) {
        headerRow = i;
        break;
      }
    }
  }
  final rows = <ImportBatchRow>[];
  var total = 0;
  for (var i = headerRow + 1; i < grid.length; i++) {
    final row = grid[i];
    if (row.join().isEmpty) continue;
    total++;
    final name = _at(row, nameIdx);
    final idpel = _at(row, idpelIdx);
    if (name.isEmpty || idpel.isEmpty) continue;
    final tariffRaw = _at(row, fields['tariff']);
    var tariff = tariffRaw;
    var power = _parseAmount(_at(row, fields['power']));
    if (power == 0 && tariffRaw.contains('/')) {
      final parts = tariffRaw.split('/');
      tariff = parts.first.trim();
      if (parts.length > 1) power = _parseAmount(parts[1]);
    }
    rows.add(ImportBatchRow(
      name: name,
      idpel: idpel,
      kddk: _at(row, fields['kddk']),
      tariff: tariff,
      powerVa: power,
      meterNo: _at(row, fields['meter']),
      address: _at(row, fields['address']),
      phone: _at(row, fields['phone']),
      note: _at(row, fields['note']),
      amount: _parseAmount(_at(row, fields['amount'])),
      period: period,
    ));
  }
  return AdminImportParse(rows, total, sheetName);
}

/// Pengambil + pemroses kiriman. Dipanggil saat aplikasi
/// dibuka dan pada setiap detak heartbeat; diam total bila
/// tidak ada kiriman atau terjadi gangguan jaringan.
class AdminImportProcessor {
  static const noticeSettingKey = 'admin_import_notice';
  static bool _running = false;

  static Future<void> checkAndProcess(ActivationService act) async {
    if (_running) return;
    _running = true;
    try {
      final items = await act.fetchPendingImports();
      for (final item in items) {
        await _processOne(act, item);
      }
    } catch (_) {
      // Fitur tambahan — jangan pernah mengganggu pemakaian TM.
    } finally {
      _running = false;
    }
  }

  static Future<void> _processOne(
      ActivationService act, Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final fileName = item['file_name']?.toString() ?? 'kiriman-admin.xlsx';
    try {
      final bytes = base64Decode(item['file_b64']?.toString() ?? '');
      final mappingRaw = item['mapping'];
      final mapping = mappingRaw is Map
          ? Map<String, dynamic>.from(mappingRaw)
          : <String, dynamic>{};
      final period = item['period']?.toString() ?? currentPeriod();
      final grids = await compute(decodeExcelGrids, bytes);
      final parsed = buildAdminImportRows(grids, mapping, period);
      // Revisi BC: simpan cadangan berkas + pemetaan di
      // perangkat SEBELUM impor — dari cadangan inilah kelompok
      // berkas bisa dipulihkan lewat Riwayat Import walau
      // terhapus dari sheet Pilih File.
      var payloadPath = '';
      try {
        final dir = await getApplicationDocumentsDirectory();
        final folder = Directory('${dir.path}/admin_imports');
        await folder.create(recursive: true);
        final f = File('${folder.path}/$id.xlsx');
        await f.writeAsBytes(bytes, flush: true);
        payloadPath = f.path;
      } catch (_) {
        payloadPath = '';
      }
      final res = await AppDb.importBatch(
        parsed.rows,
        updateDuplicates: true,
        sourceFile: fileName,
      );
      await AppDb.insertImportRecord(ImportRecord(
        fileName: fileName,
        sheetName: parsed.sheetName,
        total: parsed.totalRows,
        added: res.added,
        updated: res.updated,
        skipped: res.skipped,
        failed: parsed.totalRows - parsed.rows.length,
        createdAt: DateTime.now().toIso8601String(),
        origin: 'admin',
        payloadPath: payloadPath,
        mappingJson: jsonEncode(mapping),
        period: period,
      ));
      await AppDb.setSetting(
        noticeSettingKey,
        'Data baru dari admin: $fileName — ${res.added} pelanggan '
        'baru, ${res.updated} diperbarui.',
      );
      await act.ackImport(
        id,
        'delivered',
        '${res.added} pelanggan baru, ${res.updated} diperbarui, '
        '${res.skipped} dilewati.',
      );
    } catch (e) {
      try {
        await act.ackImport(id, 'failed', 'Gagal impor di TM: $e');
      } catch (_) {}
    }
  }
}

/// Pulihkan kelompok berkas kiriman admin dari cadangannya
/// (Revisi BC — tombol "Tambahkan ke daftar file" di Riwayat
/// Import): berkas cadangan dibaca ulang dengan pemetaan +
/// periode aslinya, lalu diimpor dengan kebijakan perbarui
/// duplikat. Kelompok berkas tampil lagi di Pilih File beserta
/// data pelanggannya.
Future<ImportBatchResult> restoreAdminImport(
    ImportRecord record, List<int> bytes) async {
  final mapping = record.mappingJson.isEmpty
      ? <String, dynamic>{}
      : Map<String, dynamic>.from(jsonDecode(record.mappingJson) as Map);
  final period = record.period.isEmpty ? currentPeriod() : record.period;
  final grids = await compute(decodeExcelGrids, bytes);
  final parsed = buildAdminImportRows(grids, mapping, period);
  return AppDb.importBatch(
    parsed.rows,
    updateDuplicates: true,
    sourceFile: record.fileName,
  );
}

/// Hapus berkas cadangan sebuah catatan kiriman admin
/// (dipanggil saat catatannya SENGAJA dihapus dari Riwayat
/// Import — geser kiri / hapus semua). Gagal diam-diam.
Future<void> deleteAdminImportPayload(ImportRecord record) async {
  if (record.payloadPath.isEmpty) return;
  try {
    final f = File(record.payloadPath);
    if (await f.exists()) await f.delete();
  } catch (_) {}
}
