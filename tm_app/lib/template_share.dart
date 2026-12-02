/// Bagikan & impor template struk (Revisi T).
///
/// Template yang sudah dibuat bisa diekspor menjadi satu berkas JSON
/// kecil, dibagikan lewat share sheet Android, lalu diimpor di
/// perangkat/install lain — tidak perlu menyusun ulang dari nol.
///
/// Format berkas (JSON):
/// ```json
/// {
///   "app": "TM",
///   "kind": "receipt-template",
///   "version": 1,
///   "name": "Nama Template",
///   "content": "isi template..."
/// }
/// ```
/// Sebagai ketahanan tambahan, berkas `.txt` polos juga diterima saat
/// impor: isinya menjadi isi template dan namanya diambil dari nama
/// berkas.
library;

import 'dart:convert';

import 'models.dart';

/// Penanda aplikasi pada berkas template hasil Bagikan.
const kTemplateShareApp = 'TM';

/// Penanda jenis berkas pada berkas template hasil Bagikan.
const kTemplateShareKind = 'receipt-template';

/// Versi format berkas yang didukung aplikasi ini.
const kTemplateShareVersion = 1;

/// Serialkan [t] menjadi teks JSON berkas bagikan.
String encodeTemplateShare(ReceiptTemplate t) =>
    const JsonEncoder.withIndent('  ').convert({
      'app': kTemplateShareApp,
      'kind': kTemplateShareKind,
      'version': kTemplateShareVersion,
      'name': t.name,
      'content': t.content,
    });

/// Nama berkas aman untuk template bernama [name]:
/// `template-tm-<slug>.json` (huruf kecil, hanya a-z 0-9 dan strip).
String templateShareFileName(String name) {
  var slug = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  slug = slug.replaceAll(RegExp(r'^-+|-+$'), '');
  if (slug.length > 40) slug = slug.substring(0, 40);
  slug = slug.replaceAll(RegExp(r'-+$'), '');
  if (slug.isEmpty) slug = 'template';
  return 'template-tm-$slug.json';
}

/// Baca & validasi berkas template dari teks [text] bernama [fileName].
///
/// Menerima berkas JSON hasil Bagikan (divalidasi penanda, versi,
/// nama, dan isi) atau berkas `.txt` polos. Melempar [FormatException]
/// berpesan Bahasa Indonesia bila berkas tidak dapat diterima.
ReceiptTemplate decodeTemplateFile({
  required String fileName,
  required String text,
}) {
  final isTxt = fileName.toLowerCase().endsWith('.txt');
  final trimmed = text.trim();

  if (trimmed.startsWith('{')) {
    Map<String, Object?>? map;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map) map = decoded.cast<String, Object?>();
    } on FormatException {
      map = null;
    }
    if (map != null &&
        map['app'] == kTemplateShareApp &&
        map['kind'] == kTemplateShareKind) {
      final version = map['version'];
      if (version is! int || version < 1) {
        throw const FormatException('Versi format template tidak dikenal.');
      }
      if (version > kTemplateShareVersion) {
        throw const FormatException(
            'Template dibuat oleh versi aplikasi yang lebih baru.');
      }
      final name = (map['name'] ?? '').toString().trim();
      final content = (map['content'] ?? '').toString();
      if (name.isEmpty) {
        throw const FormatException('Nama template pada berkas kosong.');
      }
      if (content.trim().isEmpty) {
        throw const FormatException('Isi template pada berkas kosong.');
      }
      return ReceiptTemplate(name: name, content: content);
    }
    if (!isTxt) {
      throw FormatException(map == null
          ? 'Berkas template rusak (JSON tidak valid).'
          : 'Berkas ini bukan template struk TM.');
    }
    // Berkas .txt yang isinya mirip JSON tetapi bukan template TM:
    // jatuh ke perlakuan teks polos di bawah.
  }

  if (isTxt) {
    if (trimmed.isEmpty) {
      throw const FormatException('Berkas teks kosong.');
    }
    var base = fileName.split(RegExp(r'[\\/]')).last;
    base = base.substring(0, base.length - '.txt'.length).trim();
    return ReceiptTemplate(
      name: base.isEmpty ? 'Template Impor' : base,
      content: text,
    );
  }

  throw const FormatException(
      'Format berkas tidak didukung. Pilih berkas .json hasil Bagikan '
      'atau berkas .txt.');
}

/// Nama unik untuk template impor: [desired] apa adanya bila belum
/// dipakai, atau diberi akhiran " (2)", " (3)", ... (perbandingan
/// tidak peka huruf besar/kecil).
String uniqueTemplateName(String desired, Iterable<String> existing) {
  final taken = existing.map((e) => e.trim().toLowerCase()).toSet();
  final name = desired.trim().isEmpty ? 'Template Impor' : desired.trim();
  if (!taken.contains(name.toLowerCase())) return name;
  var i = 2;
  while (taken.contains('$name ($i)'.toLowerCase())) {
    i++;
  }
  return '$name ($i)';
}
