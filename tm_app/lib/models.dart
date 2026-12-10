class Customer {
  final int? id;
  final String idpel;
  final String name;
  final String address;
  final String tariff;
  final int powerVa;
  final String phone;
  final String kddk;
  final String meterNo;
  final String note;
  final bool archived;
  final String updatedAt;

  /// Penanda sumber (Revisi C): nama berkas Excel asal import; '' untuk
  /// pelanggan lama tanpa penanda ("Import awal"); [kSourceManual] untuk
  /// input manual.
  final String sourceFile;

  const Customer({
    this.id,
    required this.idpel,
    required this.name,
    this.address = '',
    this.tariff = '',
    this.powerVa = 0,
    this.phone = '',
    this.kddk = '',
    this.meterNo = '',
    this.note = '',
    this.archived = false,
    this.updatedAt = '',
    this.sourceFile = '',
  });

  factory Customer.fromMap(Map<String, Object?> m) => Customer(
        id: m['id'] as int?,
        idpel: (m['idpel'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        address: (m['address'] ?? '').toString(),
        tariff: (m['tariff'] ?? '').toString(),
        powerVa: (m['power_va'] as num?)?.toInt() ?? 0,
        phone: (m['phone'] ?? '').toString(),
        kddk: (m['kddk'] ?? '').toString(),
        meterNo: (m['meter_no'] ?? '').toString(),
        note: (m['note'] ?? '').toString(),
        archived: (m['archived'] as num?)?.toInt() == 1,
        updatedAt: (m['updated_at'] ?? '').toString(),
        sourceFile: (m['source_file'] ?? '').toString(),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'idpel': idpel,
        'name': name,
        'address': address,
        'tariff': tariff,
        'power_va': powerVa,
        'phone': phone,
        'kddk': kddk,
        'meter_no': meterNo,
        'note': note,
        'archived': archived ? 1 : 0,
        'updated_at': updatedAt,
        'source_file': sourceFile,
      };

  Customer copyWith({
    String? idpel,
    String? name,
    String? address,
    String? tariff,
    int? powerVa,
    String? phone,
    String? kddk,
    String? meterNo,
    String? note,
    bool? archived,
    String? updatedAt,
    String? sourceFile,
  }) =>
      Customer(
        id: id,
        idpel: idpel ?? this.idpel,
        name: name ?? this.name,
        address: address ?? this.address,
        tariff: tariff ?? this.tariff,
        powerVa: powerVa ?? this.powerVa,
        phone: phone ?? this.phone,
        kddk: kddk ?? this.kddk,
        meterNo: meterNo ?? this.meterNo,
        note: note ?? this.note,
        archived: archived ?? this.archived,
        updatedAt: updatedAt ?? this.updatedAt,
        sourceFile: sourceFile ?? this.sourceFile,
      );
}

class Bill {
  final int? id;
  final int customerId;
  final String period; // YYYY-MM
  final int amount;
  final int adminFee;
  final String status; // 'unpaid' | 'paid'

  const Bill({
    this.id,
    required this.customerId,
    required this.period,
    required this.amount,
    this.adminFee = 0,
    this.status = 'unpaid',
  });

  int get total => amount + adminFee;
  bool get isPaid => status == 'paid';

  factory Bill.fromMap(Map<String, Object?> m) => Bill(
        id: m['id'] as int?,
        customerId: (m['customer_id'] as num).toInt(),
        period: (m['period'] ?? '').toString(),
        amount: (m['amount'] as num?)?.toInt() ?? 0,
        adminFee: (m['admin_fee'] as num?)?.toInt() ?? 0,
        status: (m['status'] ?? 'unpaid').toString(),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'customer_id': customerId,
        'period': period,
        'amount': amount,
        'admin_fee': adminFee,
        'status': status,
      };
}

/// Dokumen rincian tagihan tersimpan (nomor DOK-YYYYMMDD-XXXX).
/// Menyimpan snapshot: periode, nominal, admin, dan teks hasil render,
/// supaya dokumen lama tidak berubah walau data sumber berubah.
class ReceiptDocument {
  final int? id;
  final String number;
  final int customerId;
  final String customerName;
  final String period; // YYYY-MM
  final int? amount; // null = belum ada nominal (tampil "-")
  final int adminFee;
  final String renderedText;
  final String createdAt; // ISO

  const ReceiptDocument({
    this.id,
    required this.number,
    required this.customerId,
    required this.customerName,
    required this.period,
    required this.amount,
    required this.adminFee,
    required this.renderedText,
    required this.createdAt,
  });

  int? get total => amount == null ? null : amount! + adminFee;

  factory ReceiptDocument.fromMap(Map<String, Object?> m) => ReceiptDocument(
        id: m['id'] as int?,
        number: (m['number'] ?? '').toString(),
        customerId: (m['customer_id'] as num).toInt(),
        customerName: (m['customer_name'] ?? '').toString(),
        period: (m['period'] ?? '').toString(),
        amount: (m['amount'] as num?)?.toInt(),
        adminFee: (m['admin_fee'] as num?)?.toInt() ?? 0,
        renderedText: (m['rendered_text'] ?? '').toString(),
        createdAt: (m['created_at'] ?? '').toString(),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'number': number,
        'customer_id': customerId,
        'customer_name': customerName,
        'period': period,
        'amount': amount,
        'admin_fee': adminFee,
        'rendered_text': renderedText,
        'created_at': createdAt,
      };

  ReceiptDocument copyWith({
    String? number,
    String? period,
    int? amount,
    bool clearAmount = false,
    int? adminFee,
    String? renderedText,
  }) =>
      ReceiptDocument(
        id: id,
        number: number ?? this.number,
        customerId: customerId,
        customerName: customerName,
        period: period ?? this.period,
        amount: clearAmount ? null : (amount ?? this.amount),
        adminFee: adminFee ?? this.adminFee,
        renderedText: renderedText ?? this.renderedText,
        createdAt: createdAt,
      );
}

/// Dokumen Rincian Tagihan BARU (Revisi R): nominal SELALU mulai kosong
/// (null) — TIDAK PERNAH disalin dari tagihan terbaru pelanggan/data
/// Excel. Nominal hanya terisi bila user memasukkannya lewat edit
/// "Rupiah tagihan" pada menu TM di layar Rincian Tagihan. Bulan selalu
/// bulan berjalan (Revisi B); admin global diambil dari pengaturan.
ReceiptDocument blankReceiptDocument({
  required String number,
  required Customer customer,
  required int adminFee,
  DateTime? now,
}) {
  final n = now ?? DateTime.now();
  return ReceiptDocument(
    number: number,
    customerId: customer.id ?? 0,
    customerName: customer.name,
    period: '${n.year}-${n.month.toString().padLeft(2, '0')}',
    amount: null,
    adminFee: adminFee,
    renderedText: '',
    createdAt: n.toIso8601String(),
  );
}

/// Catatan satu kali import Excel (Riwayat Import). Hanya ringkasan
/// angka yang disimpan — daftar pelanggan hasil import TIDAK lagi
/// dikumpulkan/ditampilkan (Revisi U: layar Hasil Import cukup
/// ringkasan supaya ringan untuk import ribuan baris).
class ImportRecord {
  final int? id;
  final String fileName;
  final String sheetName;
  final int total;
  final int added;
  final int updated;
  final int skipped;
  final int failed;
  final String createdAt;

  /// Revisi BC: asal catatan — 'local' (impor sendiri) atau
  /// 'admin' (kiriman TM Admin). Catatan admin membawa cadangan
  /// berkas + pemetaan agar kelompoknya bisa dipulihkan dari
  /// Riwayat Import walau terhapus dari sheet Pilih File.
  final String origin;
  final String payloadPath;
  final String mappingJson;
  final String period;

  const ImportRecord({
    this.id,
    required this.fileName,
    required this.sheetName,
    required this.total,
    required this.added,
    required this.updated,
    required this.skipped,
    required this.failed,
    required this.createdAt,
    this.origin = 'local',
    this.payloadPath = '',
    this.mappingJson = '',
    this.period = '',
  });

  bool get isAdmin => origin == 'admin';

  factory ImportRecord.fromMap(Map<String, Object?> m) => ImportRecord(
        id: m['id'] as int?,
        fileName: (m['file_name'] ?? '').toString(),
        sheetName: (m['sheet_name'] ?? '').toString(),
        total: (m['total'] as num?)?.toInt() ?? 0,
        added: (m['added'] as num?)?.toInt() ?? 0,
        updated: (m['updated'] as num?)?.toInt() ?? 0,
        skipped: (m['skipped'] as num?)?.toInt() ?? 0,
        failed: (m['failed'] as num?)?.toInt() ?? 0,
        createdAt: (m['created_at'] ?? '').toString(),
        origin: (m['origin'] ?? 'local').toString(),
        payloadPath: (m['payload_path'] ?? '').toString(),
        mappingJson: (m['mapping_json'] ?? '').toString(),
        period: (m['period'] ?? '').toString(),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'file_name': fileName,
        'sheet_name': sheetName,
        'total': total,
        'added': added,
        'updated': updated,
        'skipped': skipped,
        'failed': failed,
        'created_at': createdAt,
        'origin': origin,
        'payload_path': payloadPath,
        'mapping_json': mappingJson,
        'period': period,
      };
}

/// Satu baris import yang sudah divalidasi layar Import, siap
/// ditulis berkelompok oleh AppDb.importBatch (Revisi AW —
/// import data besar: penulisan satu transaksi per berkas,
/// bukan ribuan transaksi kecil per baris).
class ImportBatchRow {
  final String name;
  final String idpel;
  final String kddk;
  final String tariff;
  final int powerVa;
  final String meterNo;
  final String address;
  final String phone;
  final String note;
  final int amount;
  final String period;

  const ImportBatchRow({
    required this.name,
    required this.idpel,
    required this.kddk,
    required this.tariff,
    required this.powerVa,
    required this.meterNo,
    required this.address,
    required this.phone,
    required this.note,
    required this.amount,
    required this.period,
  });
}

/// Hasil penulisan berkelompok satu berkas (Revisi AW).
class ImportBatchResult {
  final int added;
  final int updated;
  final int skipped;
  const ImportBatchResult({
    required this.added,
    required this.updated,
    required this.skipped,
  });
}

/// Template struk bernama; satu template menjadi default.
class ReceiptTemplate {
  final int? id;
  final String name;
  final String content;
  final bool isDefault;

  const ReceiptTemplate({
    this.id,
    required this.name,
    required this.content,
    this.isDefault = false,
  });

  factory ReceiptTemplate.fromMap(Map<String, Object?> m) => ReceiptTemplate(
        id: m['id'] as int?,
        name: (m['name'] ?? '').toString(),
        content: (m['content'] ?? '').toString(),
        isDefault: (m['is_default'] as num?)?.toInt() == 1,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'content': content,
        'is_default': isDefault ? 1 : 0,
      };
}

/// Konfigurasi printer thermal (layar Printer).
class PrinterConfig {
  final int? id;
  final String name;
  final String deviceId; // alamat MAC / identitas perangkat
  final String connectionType;
  final int paperWidth; // 58 | 80
  final bool isDefault;

  const PrinterConfig({
    this.id,
    required this.name,
    this.deviceId = '',
    this.connectionType = 'Bluetooth Classic',
    this.paperWidth = 58,
    this.isDefault = false,
  });

  factory PrinterConfig.fromMap(Map<String, Object?> m) => PrinterConfig(
        id: m['id'] as int?,
        name: (m['name'] ?? '').toString(),
        deviceId: (m['device_id'] ?? '').toString(),
        connectionType:
            (m['connection_type'] ?? 'Bluetooth Classic').toString(),
        paperWidth: (m['paper_width'] as num?)?.toInt() ?? 58,
        isDefault: (m['is_default'] as num?)?.toInt() == 1,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'device_id': deviceId,
        'connection_type': connectionType,
        'paper_width': paperWidth,
        'is_default': isDefault ? 1 : 0,
      };
}

/// Satu kejadian cetak struk (Riwayat Cetak, keputusan user 2026-12-02):
/// dicatat setiap kali tombol "Cetak Struk" di Rincian Tagihan berhasil
/// mengirim cetakan ke printer. Satu penekanan cetak = satu lembar;
/// cetak ulang tercatat sebagai lembar baru. "Cetak uji" di layar
/// Printer TIDAK dicatat di sini.
class PrintLogEntry {
  final int? id;
  final String printedAt; // ISO waktu cetak
  final String documentNumber;
  final String customerName;
  final int? total; // total bayar dokumen saat dicetak (null = tanpa nominal)

  const PrintLogEntry({
    this.id,
    required this.printedAt,
    required this.documentNumber,
    required this.customerName,
    required this.total,
  });

  DateTime? get printedDate => DateTime.tryParse(printedAt);

  factory PrintLogEntry.fromMap(Map<String, Object?> m) => PrintLogEntry(
        id: m['id'] as int?,
        printedAt: (m['printed_at'] ?? '').toString(),
        documentNumber: (m['document_number'] ?? '').toString(),
        customerName: (m['customer_name'] ?? '').toString(),
        total: (m['total'] as num?)?.toInt(),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'printed_at': printedAt,
        'document_number': documentNumber,
        'customer_name': customerName,
        'total': total,
      };
}

/// Ringkasan agregasi cetakan: jumlah lembar + total rupiah
/// (entri tanpa nominal tetap dihitung lembarnya, rupiahnya 0).
class PrintPeriodSummary {
  final int sheets;
  final int totalRupiah;
  const PrintPeriodSummary({required this.sheets, required this.totalRupiah});
}

PrintPeriodSummary summarizePrintEntries(List<PrintLogEntry> entries) =>
    PrintPeriodSummary(
      sheets: entries.length,
      totalRupiah: entries.fold(0, (s, e) => s + (e.total ?? 0)),
    );

/// Entri cetak pada satu hari kalender, urut terbaru dulu.
List<PrintLogEntry> printEntriesForDay(
    List<PrintLogEntry> entries, DateTime day) {
  final list = entries.where((e) {
    final d = e.printedDate;
    return d != null &&
        d.year == day.year &&
        d.month == day.month &&
        d.day == day.day;
  }).toList();
  list.sort((a, b) => b.printedAt.compareTo(a.printedAt));
  return list;
}

/// Rekap satu bulan pada Riwayat Cetak.
class PrintMonthSummary {
  final String period; // YYYY-MM
  final int sheets;
  final int totalRupiah;
  final List<PrintLogEntry> entries; // terbaru dulu
  const PrintMonthSummary({
    required this.period,
    required this.sheets,
    required this.totalRupiah,
    required this.entries,
  });
}

/// Agregasi per bulan, urut bulan terbaru dulu.
List<PrintMonthSummary> summarizePrintMonths(List<PrintLogEntry> entries) {
  final byPeriod = <String, List<PrintLogEntry>>{};
  for (final e in entries) {
    final d = e.printedDate;
    if (d == null) continue;
    final p = '${d.year}-${d.month.toString().padLeft(2, '0')}';
    byPeriod.putIfAbsent(p, () => []).add(e);
  }
  final periods = byPeriod.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final p in periods)
      PrintMonthSummary(
        period: p,
        sheets: summarizePrintEntries(byPeriod[p]!).sheets,
        totalRupiah: summarizePrintEntries(byPeriod[p]!).totalRupiah,
        entries: byPeriod[p]!
          ..sort((a, b) => b.printedAt.compareTo(a.printedAt)),
      ),
  ];
}

/// Rekap satu hari pada Riwayat Cetak (Revisi AS: grafik bar
/// per hari).
class PrintDaySummary {
  final DateTime day;
  final int sheets;
  final int totalRupiah;
  const PrintDaySummary({
    required this.day,
    required this.sheets,
    required this.totalRupiah,
  });
}

/// Agregasi per hari untuk satu bulan kalender (Revisi AS):
/// satu ringkasan per tanggal (1..jumlah hari bulan itu),
/// termasuk hari tanpa cetakan (bar kosong pada grafik).
List<PrintDaySummary> summarizePrintDays(
    List<PrintLogEntry> entries, int year, int month) {
  final daysInMonth = DateTime(year, month + 1, 0).day;
  final byDay = <int, List<PrintLogEntry>>{};
  for (final e in entries) {
    final d = e.printedDate;
    if (d == null || d.year != year || d.month != month) continue;
    byDay.putIfAbsent(d.day, () => []).add(e);
  }
  return [
    for (var day = 1; day <= daysInMonth; day++)
      PrintDaySummary(
        day: DateTime(year, month, day),
        sheets: (byDay[day] ?? const <PrintLogEntry>[]).length,
        totalRupiah:
            summarizePrintEntries(byDay[day] ?? const <PrintLogEntry>[])
                .totalRupiah,
      ),
  ];
}

/// '19:05' dari string ISO waktu cetak; '-' bila tak terurai.
String printClockLabel(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return '-';
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.hour)}:${two(d.minute)}';
}

String currentPeriod() {
  final n = DateTime.now();
  return '${n.year}-${n.month.toString().padLeft(2, '0')}';
}

/// Nilai source_file untuk pelanggan yang ditambahkan manual (Revisi C).
const String kSourceManual = '__manual__';

/// Label tampil penanda sumber pelanggan (Revisi C): nilai mentah
/// source_file -> teks pada pemilih berkas di layar Pelanggan.
String sourceFileLabel(String raw) {
  if (raw.isEmpty) return 'Import awal';
  if (raw == kSourceManual) return 'Input manual';
  return raw;
}

/// Normalisasi nama kelompok sumber hasil ketikan user pada dialog
/// ganti nama (Revisi P): spasi pinggir dipangkas; nama kosong TIDAK
/// diterima (hasil null).
String? normalizedSourceName(String input) {
  final t = input.trim();
  return t.isEmpty ? null : t;
}

const List<String> kMonthNamesId = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

/// '2026-12' -> 'Desember 2026'. Mengembalikan input bila tak terurai.
String periodLabel(String period) {
  final m = RegExp(r'^(\d{4})-(\d{1,2})$').firstMatch(period.trim());
  if (m == null) return period;
  final month = int.parse(m.group(2)!);
  if (month < 1 || month > 12) return period;
  return '${kMonthNamesId[month - 1]} ${m.group(1)}';
}

/// '2026-12' -> 'Des 26' (label pendek di bawah batang grafik
/// Riwayat Cetak). Mengembalikan input bila tak terurai.
String periodShortLabel(String period) {
  final m = RegExp(r'^(\d{4})-(\d{1,2})$').firstMatch(period.trim());
  if (m == null) return period;
  final month = int.parse(m.group(2)!);
  if (month < 1 || month > 12) return period;
  final name = kMonthNamesId[month - 1];
  final short = name.length <= 3 ? name : name.substring(0, 3);
  return "$short ${m.group(1)!.substring(2)}";
}

/// Mengurai teks bulan dari Excel: '2026-12', '12/2026', 'Desember 2026',
/// 'Des 2026', '202612'. Null bila tidak dikenal.
String? parsePeriodText(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  var m = RegExp(r'^(\d{4})-(\d{1,2})$').firstMatch(s);
  if (m != null) {
    final mo = int.parse(m.group(2)!);
    if (mo >= 1 && mo <= 12) {
      return '${m.group(1)}-${mo.toString().padLeft(2, '0')}';
    }
    return null;
  }
  m = RegExp(r'^(\d{1,2})[/-](\d{4})$').firstMatch(s);
  if (m != null) {
    final mo = int.parse(m.group(1)!);
    if (mo >= 1 && mo <= 12) {
      return '${m.group(2)}-${mo.toString().padLeft(2, '0')}';
    }
    return null;
  }
  m = RegExp(r'^(\d{4})(\d{2})$').firstMatch(s);
  if (m != null) {
    final mo = int.parse(m.group(2)!);
    if (mo >= 1 && mo <= 12) return '${m.group(1)}-${m.group(2)}';
    return null;
  }
  final lower = s.toLowerCase();
  final yearMatch = RegExp(r'(20\d{2})').firstMatch(lower);
  if (yearMatch != null) {
    for (var i = 0; i < 12; i++) {
      final full = kMonthNamesId[i].toLowerCase();
      if (lower.contains(full) || lower.contains(full.substring(0, 3))) {
        return '${yearMatch.group(1)}-${(i + 1).toString().padLeft(2, '0')}';
      }
    }
  }
  return null;
}

/// RBM diturunkan dari KDDK — aturan ASLI (dijelaskan user 2026-12-02 dan
/// terverifikasi terhadap berkas Buku__26.xlsx, 25 baris, cocok sempurna):
/// RBM adalah huruf TERAKHIR dari rangkaian huruf sebelum angka di ujung
/// KDDK. Format KDDK: awalan huruf + satu huruf A–E + angka urut.
/// Contoh: TDCCCHA12700 -> A, TDCCCHB08000 -> B, TDCCCHC01100 -> C,
/// TDCCCHD24600 -> D, TDCCCHE05200 -> E.
/// KDDK kosong / tidak berakhiran huruf+angka / hurufnya di luar A–E
/// menghasilkan '' (tidak masuk RBM mana pun).
String rbmFromKddk(String kddk) {
  final s = kddk.trim().toUpperCase();
  final m = RegExp(r'([A-Z])(\d+)$').firstMatch(s);
  if (m == null) return '';
  final letter = m.group(1)!;
  return 'ABCDE'.contains(letter) ? letter : '';
}

/// Nomor urut pelanggan di dalam RBM-nya = angka di ujung KDDK
/// (makin kecil makin awal). null bila KDDK tidak berakhiran angka.
int? kddkSeqNo(String kddk) {
  final s = kddk.trim().toUpperCase();
  final m = RegExp(r'(\d+)$').firstMatch(s);
  if (m == null) return null;
  return int.tryParse(m.group(1)!);
}

/// '02/12/2026 20:05' dari string ISO; '-' bila kosong.
String formatUpdatedAt(String iso) {
  if (iso.isEmpty) return '-';
  final d = DateTime.tryParse(iso);
  if (d == null) return '-';
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

/// Catatan kecil dari menu Catatan (Revisi AG — keputusan user
/// 2026-12-03): teks bebas untuk pengingat, tersimpan lokal di
/// tabel notes. Bisa dihapus, dan bisa disimpan sebagai berkas
/// .txt di HP lewat tombol bagikan di editornya.
class NoteEntry {
  final int? id;
  final String title;
  final String body;
  final String updatedAt; // ISO waktu terakhir diubah

  const NoteEntry({
    this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  DateTime? get updatedDate => DateTime.tryParse(updatedAt);

  /// Judul untuk daftar: judul isian; bila kosong, baris pertama
  /// isi; bila dua-duanya kosong, penanda catatan kosong.
  /// Penanda ceklis dibuang dari tampilan (Revisi AJ).
  String get displayTitle {
    final t = title.trim();
    if (t.isNotEmpty) return t;
    for (final line in body.split('\n')) {
      final l = noteLineDisplayText(line);
      if (l.isNotEmpty) return l;
    }
    return '(Catatan kosong)';
  }

  /// Cuplikan isi satu baris untuk daftar ('' bila tidak ada).
  /// Bila judul tampil berasal dari baris pertama isi, cuplikan
  /// mulai dari baris berikutnya agar tidak mengulang. Penanda
  /// ceklis dibuang dari tampilan (Revisi AJ).
  String get preview {
    final lines = body
        .split('\n')
        .map(noteLineDisplayText)
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) return '';
    if (title.trim().isEmpty) {
      return lines.length > 1 ? lines[1] : '';
    }
    return lines.first;
  }

  factory NoteEntry.fromMap(Map<String, Object?> m) => NoteEntry(
        id: m['id'] as int?,
        title: (m['title'] ?? '').toString(),
        body: (m['body'] ?? '').toString(),
        updatedAt: (m['updated_at'] ?? '').toString(),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'body': body,
        'updated_at': updatedAt,
      };
}

/// Nama berkas .txt saat catatan disimpan ke HP (Revisi AG):
/// dari judul tampil, dibersihkan ke karakter aman, maks 40
/// karakter; 'catatan' bila hasil bersihnya kosong.
String noteExportFileName(NoteEntry n) {
  var base = n.displayTitle
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  if (base.length > 40) {
    base = base.substring(0, 40).replaceAll(RegExp(r'-+$'), '');
  }
  if (base.isEmpty) base = 'catatan';
  return '$base.txt';
}

/// Isi berkas .txt catatan (Revisi AG): judul lalu isi, apa
/// adanya; bagian yang kosong dilewati.
String noteExportText(NoteEntry n) {
  final t = n.title.trim();
  final b = n.body.trim();
  if (t.isEmpty) return b;
  if (b.isEmpty) return t;
  return '$t\n\n$b';
}

/// Jenis baris isi catatan (Revisi AJ — permintaan user
/// 2026-12-03): teks biasa, ceklis (bisa dicentang; yang
/// tercentang tampil DICORET), atau daftar bernomor (nomor
/// urut otomatis di sampingnya).
enum NoteLineType { text, check, number }

/// Satu baris isi catatan hasil urai (Revisi AJ).
class NoteLineData {
  final NoteLineType type;
  final bool done; // hanya bermakna untuk type check
  final String text;
  const NoteLineData(this.type, this.text, {this.done = false});
}

/// Urai isi catatan tersimpan menjadi baris-baris (Revisi AJ).
/// Penanda di teks tersimpan: "[ ] " = ceklis belum dicentang,
/// "[x] " = ceklis sudah (tampil dicoret), "N. " = daftar
/// bernomor; selain itu teks biasa. Tanpa migrasi basis data —
/// isi tetap satu kolom teks.
List<NoteLineData> parseNoteBody(String body) {
  final lines = <NoteLineData>[];
  for (final raw in body.split('\n')) {
    final line = raw.trimRight();
    if (line.startsWith('[ ] ')) {
      lines.add(NoteLineData(NoteLineType.check, line.substring(4)));
    } else if (line.startsWith('[x] ') || line.startsWith('[X] ')) {
      lines.add(
          NoteLineData(NoteLineType.check, line.substring(4), done: true));
    } else {
      final m = RegExp(r'^\d+\.\s+(.*)$').firstMatch(line);
      if (m != null) {
        lines.add(NoteLineData(NoteLineType.number, m.group(1)!));
      } else {
        lines.add(NoteLineData(NoteLineType.text, line));
      }
    }
  }
  return lines;
}

/// Rangkai baris-baris menjadi teks tersimpan (Revisi AJ):
/// ceklis memakai penanda [ ]/[x]; daftar bernomor ditulis
/// ulang nomor urutnya (1, 2, 3, ...) per kelompok berurutan —
/// nomor selalu rapi walau baris disisip/dihapus di tengah.
String serializeNoteBody(List<NoteLineData> lines) {
  final out = <String>[];
  var counter = 0;
  for (final l in lines) {
    switch (l.type) {
      case NoteLineType.check:
        counter = 0;
        out.add('${l.done ? '[x]' : '[ ]'} ${l.text}');
      case NoteLineType.number:
        counter++;
        out.add('$counter. ${l.text}');
      case NoteLineType.text:
        counter = 0;
        out.add(l.text);
    }
  }
  return out.join('\n');
}

/// Teks tampilan satu baris tersimpan (Revisi AJ): penanda
/// ceklis dibuang agar daftar catatan bersih; nomor urut
/// daftar bernomor dipertahankan.
String noteLineDisplayText(String line) {
  final l = line.trim();
  if (l.startsWith('[ ] ') || l.startsWith('[x] ') || l.startsWith('[X] ')) {
    return l.substring(4).trim();
  }
  return l;
}

/// Status kunjungan/pembayaran pelanggan (Revisi AK — fitur
/// user 2026-12-03): nilai yang disimpan di tabel visit_status.
const String kVisitVisited = 'dikunjungi';
const String kVisitPromise = 'janji';
const String kVisitPaid = 'lunas';

/// 'yyyy-MM-dd' -> 'd Bulan yyyy' (Indonesia). Mengembalikan
/// input bila tak terurai (Revisi AK).
String formatDateId(String iso) {
  final m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(iso.trim());
  if (m == null) return iso;
  final month = int.parse(m.group(2)!);
  if (month < 1 || month > 12) return iso;
  return '${int.parse(m.group(3)!)} ${kMonthNamesId[month - 1]} ${m.group(1)}';
}

/// Label status kunjungan (Revisi AK): janji bayar menyertakan
/// tanggal janjinya — dan jamnya bila ada (Revisi AM).
String visitStatusLabel(String status, String promiseDate,
    {String promiseTime = ''}) {
  switch (status) {
    case kVisitPaid:
      return 'Lunas';
    case kVisitPromise:
      if (promiseDate.isEmpty) return 'Janji bayar';
      final time = promiseTime.isEmpty
          ? ''
          : ', ${promiseTime.replaceAll(':', '.')}';
      return 'Janji bayar: ${formatDateId(promiseDate)}$time';
    case kVisitVisited:
      return 'Sudah dikunjungi';
    default:
      return status;
  }
}

/// Satu catatan status kunjungan/pembayaran (Revisi AK):
/// dibuat saat user menggeser kartu pelanggan ke kanan dan
/// memilih status. Semua catatan tampil di Cari Dokumen;
/// status pelanggan yang berlaku = catatan TERBARU untuk
/// idpel itu (menghapus yang terbaru mengembalikan status ke
/// catatan sebelumnya).
class VisitRecord {
  final int? id;
  final String customerKey; // idpel pelanggan
  final String customerName; // potret nama saat dicatat
  final String status; // kVisitVisited | kVisitPromise | kVisitPaid
  final String promiseDate; // 'yyyy-MM-dd'; '' bila bukan janji
  final String promiseTime; // 'HH:mm'; '' bila tanpa jam (Revisi AM)
  final String createdAt; // ISO waktu dicatat
  final String sourceFile; // potret nama berkas Excel asal pelanggan (Revisi AM)

  const VisitRecord({
    this.id,
    required this.customerKey,
    required this.customerName,
    required this.status,
    this.promiseDate = '',
    this.promiseTime = '',
    required this.createdAt,
    this.sourceFile = '',
  });

  bool get isPaid => status == kVisitPaid;
  String get label =>
      visitStatusLabel(status, promiseDate, promiseTime: promiseTime);

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'customer_key': customerKey,
        'customer_name': customerName,
        'status': status,
        'promise_date': promiseDate,
        'promise_time': promiseTime,
        'created_at': createdAt,
        'source_file': sourceFile,
      };

  factory VisitRecord.fromMap(Map<String, Object?> m) => VisitRecord(
        id: m['id'] as int?,
        customerKey: (m['customer_key'] ?? '').toString(),
        customerName: (m['customer_name'] ?? '').toString(),
        status: (m['status'] ?? '').toString(),
        promiseDate: (m['promise_date'] ?? '').toString(),
        promiseTime: (m['promise_time'] ?? '').toString(),
        createdAt: (m['created_at'] ?? '').toString(),
        sourceFile: (m['source_file'] ?? '').toString(),
      );
}

const List<String> kWeekdayNamesId = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
];

/// Label hari untuk pengelompokan catatan status per hari
/// (Revisi AM): 'Kamis, 3 Desember 2026', diawali 'Hari ini • '
/// bila tanggalnya hari ini dan 'Kemarin • ' bila kemarin.
String visitDayLabel(String dateIso, DateTime now) {
  final d = DateTime.tryParse(dateIso);
  if (d == null) return dateIso;
  final label =
      '${kWeekdayNamesId[d.weekday - 1]}, ${formatDateId(dateIso)}';
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  if (day == today) return 'Hari ini • $label';
  if (day == today.subtract(const Duration(days: 1))) {
    return 'Kemarin • $label';
  }
  return label;
}

/// Judul kelompok kirim ID untuk satu catatan (Revisi BD):
/// nama status + tanggalnya. Janji bayar memakai TANGGAL
/// JANJI-nya (yang bermakna bagi penerima pesan); status lain
/// memakai tanggal catatan dibuat. Ejaan judul mengikuti contoh
/// user 2026-12-10: 'Janji Bayar 11 Desember 2026',
/// 'Lunas 10 Desember 2026'.
String visitShareGroupTitle(VisitRecord r) {
  switch (r.status) {
    case kVisitPromise:
      return r.promiseDate.isEmpty
          ? 'Janji Bayar'
          : 'Janji Bayar ${formatDateId(r.promiseDate)}';
    case kVisitPaid:
      final day = _visitRecordDayText(r);
      return day.isEmpty ? 'Lunas' : 'Lunas $day';
    case kVisitVisited:
      final day = _visitRecordDayText(r);
      return day.isEmpty ? 'Sudah Dikunjungi' : 'Sudah Dikunjungi $day';
    default:
      return r.status;
  }
}

/// Tanggal catatan dibuat sebagai 'd Bulan yyyy'; '' bila
/// waktu catatannya tidak terurai.
String _visitRecordDayText(VisitRecord r) {
  final t = DateTime.tryParse(r.createdAt);
  if (t == null) return '';
  String two(int v) => v.toString().padLeft(2, '0');
  return formatDateId('${t.year}-${two(t.month)}-${two(t.day)}');
}

/// Susun teks kirim ID pelanggan per kelompok status (Revisi
/// BD — permintaan user 2026-12-10): teks biasa, satu kelompok
/// per status+tanggal — baris judul kelompok lalu satu ID
/// pelanggan per baris di bawahnya, kelompok dipisah satu baris
/// kosong. Urutan kelompok mengikuti kemunculan pertama pada
/// daftar yang diberikan (daftar yang sedang tampil di layar);
/// ID yang sama dalam satu kelompok hanya ditulis sekali.
/// Daftar kosong menghasilkan teks kosong.
///
/// Contoh hasil:
/// ```
/// Janji Bayar 11 Desember 2026
/// 534680754925
/// 534680755196
///
/// Lunas 10 Desember 2026
/// 534685714145
/// ```
String visitIdShareText(List<VisitRecord> records) {
  final order = <String>[];
  final groups = <String, List<String>>{};
  for (final r in records) {
    final id = r.customerKey.trim();
    if (id.isEmpty) continue;
    final title = visitShareGroupTitle(r);
    final ids = groups.putIfAbsent(title, () {
      order.add(title);
      return <String>[];
    });
    if (!ids.contains(id)) ids.add(id);
  }
  return [
    for (final title in order) '$title\n${groups[title]!.join('\n')}',
  ].join('\n\n');
}

/// Satu kelompok catatan status pada satu hari (Revisi AM).
class VisitDayGroup {
  final String date; // 'yyyy-MM-dd'
  final List<VisitRecord> records;
  const VisitDayGroup(this.date, this.records);
}

/// Kelompokkan catatan status per hari (Revisi AM): urutan
/// mengikuti daftar masuk (terbaru dulu); catatan pada hari
/// yang sama dan berurutan menjadi satu kelompok.
List<VisitDayGroup> groupVisitRecordsByDay(List<VisitRecord> records) {
  final groups = <VisitDayGroup>[];
  for (final r in records) {
    final date =
        r.createdAt.length >= 10 ? r.createdAt.substring(0, 10) : r.createdAt;
    if (groups.isNotEmpty && groups.last.date == date) {
      groups.last.records.add(r);
    } else {
      groups.add(VisitDayGroup(date, [r]));
    }
  }
  return groups;
}
