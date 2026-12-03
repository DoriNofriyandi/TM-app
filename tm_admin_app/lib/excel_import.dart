import 'package:excel/excel.dart';

/// Util Excel bersama untuk fitur Kirim Excel (TM Admin):
/// penguraian berkas menjadi kisi teks + pemetaan kolom.
/// Semantiknya MENIRU pipeline impor TM persis (decodeExcelGrids
/// + gridCellText + _matchesField aplikasi TM) agar indeks
/// kolom yang diatur admin di sini berlaku sama di TM tujuan.

/// Teks satu sel Excel: teks dipangkas, bilangan bulat tanpa
/// desimal (sama seperti TM).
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

/// Baca berkas .xlsx menjadi kisi teks per sheet (sama seperti
/// decodeExcelGrids TM).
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

/// Medan impor (tanpa 'period' — bulan tagihan dipilih admin
/// terpisah; TM tidak pernah mengambil bulan dari Excel).
const Map<String, String> kImportFieldLabels = {
  'name': 'Nama pelanggan*',
  'idpel': 'ID pelanggan/IDPEL*',
  'kddk': 'KDDK',
  'tariff': 'Tarif',
  'power': 'Daya (VA)',
  'meter': 'Nomor meter',
  'address': 'Alamat',
  'phone': 'Nomor telepon',
  'note': 'Keterangan',
  'amount': 'Rupiah tagihan (RP TAG/RPTAG)',
};

String normImportHeader(String s) =>
    s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// Pencocokan kepala kolom → medan (meniru _matchesField TM).
bool importHeaderMatches(String field, String norm) {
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
  }
  return false;
}

/// Cari baris kepala: baris pertama (dari 10 baris teratas)
/// yang memuat sel cocok dengan medan idpel. -1 bila tidak ada.
int findImportHeaderRow(List<List<String>> grid) {
  for (var i = 0; i < grid.length && i < 10; i++) {
    for (final cell in grid[i]) {
      if (importHeaderMatches('idpel', normImportHeader(cell))) return i;
    }
  }
  return -1;
}

/// Pemetaan otomatis medan → indeks kolom dari baris kepala.
Map<String, int?> autoImportMapping(List<String> headerRow) {
  final mapping = <String, int?>{for (final f in kImportFieldLabels.keys) f: null};
  for (final field in kImportFieldLabels.keys) {
    for (var i = 0; i < headerRow.length; i++) {
      if (headerRow[i].isNotEmpty &&
          importHeaderMatches(field, normImportHeader(headerRow[i]))) {
        mapping[field] = i;
        break;
      }
    }
  }
  return mapping;
}
