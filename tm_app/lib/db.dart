import 'dart:math';

import 'package:sqflite/sqflite.dart';

import 'models.dart';

class AppDb {
  static Database? _db;

  static Future<Database> get db async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      '$dir/tm.db',
      version: 9,
      onCreate: (d, v) async {
        await _createCustomers(d);
        await _createBills(d);
        await _createSettings(d);
        await _createDocuments(d);
        await _createImportHistory(d);
        await _createTemplates(d);
        await _createPrinters(d);
        await _createPrintLog(d);
        await _createNotes(d);
        await _createVisitStatus(d);
      },
      onUpgrade: (d, oldV, newV) async {
        if (oldV < 2) {
          await d.execute(
            "ALTER TABLE customers ADD COLUMN kddk TEXT DEFAULT ''",
          );
          await d.execute(
            "ALTER TABLE customers ADD COLUMN meter_no TEXT DEFAULT ''",
          );
          await d.execute(
            "ALTER TABLE customers ADD COLUMN note TEXT DEFAULT ''",
          );
          await d.execute(
            "ALTER TABLE customers ADD COLUMN updated_at TEXT DEFAULT ''",
          );
          await _createDocuments(d);
          await _createImportHistory(d);
          await _createTemplates(d);
          await _createPrinters(d);
        }
        if (oldV < 3) {
          // Revisi C: penanda berkas Excel asal import per pelanggan.
          await d.execute(
            "ALTER TABLE customers ADD COLUMN source_file TEXT DEFAULT ''",
          );
        }
        if (oldV < 4) {
          // Riwayat Cetak: catatan kejadian cetak struk.
          await _createPrintLog(d);
        }
        if (oldV < 5) {
          // Revisi AG: menu Catatan.
          await _createNotes(d);
        }
        if (oldV < 6) {
          // Revisi AK: catatan status kunjungan/pembayaran.
          await _createVisitStatus(d);
        }
        if (oldV < 7) {
          // Revisi AM: potret nama berkas Excel asal pelanggan
          // pada catatan status.
          await d.execute(
            "ALTER TABLE visit_status ADD COLUMN source_file TEXT DEFAULT ''",
          );
        }
        if (oldV < 8) {
          // Revisi AM: jam janji bayar pada catatan status.
          await d.execute(
            "ALTER TABLE visit_status ADD COLUMN promise_time TEXT DEFAULT ''",
          );
        }
        if (oldV < 9) {
          // Revisi BC: asal catatan Riwayat Import ('local' /
          // 'admin') + cadangan berkas kiriman admin agar bisa
          // dipulihkan walau kelompok berkasnya terhapus.
          await d.execute(
            "ALTER TABLE import_history ADD COLUMN origin TEXT DEFAULT 'local'",
          );
          await d.execute(
            "ALTER TABLE import_history ADD COLUMN payload_path TEXT DEFAULT ''",
          );
          await d.execute(
            "ALTER TABLE import_history ADD COLUMN mapping_json TEXT DEFAULT ''",
          );
          await d.execute(
            "ALTER TABLE import_history ADD COLUMN period TEXT DEFAULT ''",
          );
        }
      },
    );
    return _db!;
  }

  static Future<void> _createCustomers(Database d) => d.execute('''
    CREATE TABLE IF NOT EXISTS customers(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      idpel TEXT UNIQUE NOT NULL,
      name TEXT NOT NULL,
      address TEXT DEFAULT '',
      tariff TEXT DEFAULT '',
      power_va INTEGER DEFAULT 0,
      phone TEXT DEFAULT '',
      kddk TEXT DEFAULT '',
      meter_no TEXT DEFAULT '',
      note TEXT DEFAULT '',
      archived INTEGER DEFAULT 0,
      created_at TEXT DEFAULT '',
      updated_at TEXT DEFAULT '',
      source_file TEXT DEFAULT ''
    )''');

  static Future<void> _createBills(Database d) => d.execute('''
    CREATE TABLE IF NOT EXISTS bills(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      customer_id INTEGER NOT NULL,
      period TEXT NOT NULL,
      amount INTEGER NOT NULL DEFAULT 0,
      admin_fee INTEGER NOT NULL DEFAULT 0,
      status TEXT NOT NULL DEFAULT 'unpaid',
      UNIQUE(customer_id, period)
    )''');

  static Future<void> _createSettings(Database d) => d.execute('''
    CREATE TABLE IF NOT EXISTS settings(
      key TEXT PRIMARY KEY,
      value TEXT DEFAULT ''
    )''');

  static Future<void> _createDocuments(Database d) => d.execute('''
    CREATE TABLE IF NOT EXISTS documents(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      number TEXT UNIQUE NOT NULL,
      customer_id INTEGER NOT NULL,
      customer_name TEXT DEFAULT '',
      period TEXT DEFAULT '',
      amount INTEGER,
      admin_fee INTEGER NOT NULL DEFAULT 0,
      rendered_text TEXT DEFAULT '',
      created_at TEXT DEFAULT ''
    )''');

  static Future<void> _createImportHistory(Database d) => d.execute('''
    CREATE TABLE IF NOT EXISTS import_history(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      file_name TEXT DEFAULT '',
      sheet_name TEXT DEFAULT '',
      total INTEGER DEFAULT 0,
      added INTEGER DEFAULT 0,
      updated INTEGER DEFAULT 0,
      skipped INTEGER DEFAULT 0,
      failed INTEGER DEFAULT 0,
      detail TEXT DEFAULT '',
      created_at TEXT DEFAULT '',
      origin TEXT DEFAULT 'local',
      payload_path TEXT DEFAULT '',
      mapping_json TEXT DEFAULT '',
      period TEXT DEFAULT ''
    )''');

  static Future<void> _createTemplates(Database d) => d.execute('''
    CREATE TABLE IF NOT EXISTS templates(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      content TEXT DEFAULT '',
      is_default INTEGER DEFAULT 0
    )''');

  static Future<void> _createPrinters(Database d) => d.execute('''
    CREATE TABLE IF NOT EXISTS printers(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      device_id TEXT DEFAULT '',
      connection_type TEXT DEFAULT 'Bluetooth Classic',
      paper_width INTEGER DEFAULT 58,
      is_default INTEGER DEFAULT 0
    )''');

  /// Riwayat Cetak: satu baris per lembar struk yang terkirim ke printer
  /// dari tombol "Cetak Struk" (cetak uji TIDAK dicatat). total boleh
  /// NULL bila dokumen dicetak tanpa nominal.
  static Future<void> _createPrintLog(Database d) => d.execute('''
    CREATE TABLE IF NOT EXISTS print_log(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      printed_at TEXT DEFAULT '',
      document_number TEXT DEFAULT '',
      customer_name TEXT DEFAULT '',
      total INTEGER
    )''');

  /// Menu Catatan (Revisi AG): catatan teks bebas milik user.
  static Future<void> _createNotes(Database d) => d.execute('''
    CREATE TABLE IF NOT EXISTS notes(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT DEFAULT '',
      body TEXT DEFAULT '',
      updated_at TEXT DEFAULT ''
    )''');

  /// Catatan status kunjungan/pembayaran pelanggan (Revisi AK):
  /// satu baris per pemilihan status dari geser-kanan kartu
  /// pelanggan; status berlaku = baris terbaru per customer_key
  /// (idpel). customer_name disimpan sebagai potret agar riwayat
  /// tetap terbaca walau pelanggan diimpor ulang.
  static Future<void> _createVisitStatus(Database d) => d.execute('''
    CREATE TABLE IF NOT EXISTS visit_status(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      customer_key TEXT NOT NULL,
      customer_name TEXT DEFAULT '',
      status TEXT NOT NULL,
      promise_date TEXT DEFAULT '',
      promise_time TEXT DEFAULT '',
      created_at TEXT DEFAULT '',
      source_file TEXT DEFAULT ''
    )''');

  // ---------- settings ----------
  static Future<String?> getSetting(String key) async {
    final d = await db;
    final rows = await d.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value']?.toString();
  }

  static Future<void> setSetting(String key, String value) async {
    final d = await db;
    await d.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<int> globalAdminFee() async {
    final v = await getSetting('global_admin_fee');
    return int.tryParse((v ?? '').replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  }

  // ---------- customers ----------
  static Future<List<Customer>> customers({
    String query = '',
    bool archived = false,
  }) async {
    final d = await db;
    final where = StringBuffer('archived = ?');
    final args = <Object?>[archived ? 1 : 0];
    if (query.isNotEmpty) {
      where.write(
        ' AND (name LIKE ? OR idpel LIKE ? OR address LIKE ? OR kddk LIKE ?)',
      );
      final q = '%$query%';
      args.addAll([q, q, q, q]);
    }
    final rows = await d.query(
      'customers',
      where: where.toString(),
      whereArgs: args,
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(Customer.fromMap).toList();
  }

  static Future<Customer?> customerById(int id) async {
    final d = await db;
    final rows = await d.query(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Customer.fromMap(rows.first);
  }

  static Future<Customer?> customerByIdpel(String idpel) async {
    final d = await db;
    final rows = await d.query(
      'customers',
      where: 'idpel = ?',
      whereArgs: [idpel],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Customer.fromMap(rows.first);
  }

  static Future<int> insertCustomer(Customer c) async {
    final d = await db;
    final map = c.toMap()..remove('id');
    map['updated_at'] = DateTime.now().toIso8601String();
    return d.insert('customers', map);
  }

  static Future<void> updateCustomer(Customer c) async {
    final d = await db;
    final map = c.toMap()..remove('id');
    map['updated_at'] = DateTime.now().toIso8601String();
    await d.update('customers', map, where: 'id = ?', whereArgs: [c.id]);
  }

  static Future<int> upsertCustomer(Customer c) async {
    final existing = await customerByIdpel(c.idpel);
    if (existing == null) return insertCustomer(c);
    final d = await db;
    final map = c.toMap()..remove('id');
    map['updated_at'] = DateTime.now().toIso8601String();
    await d.update('customers', map, where: 'id = ?', whereArgs: [existing.id]);
    return existing.id!;
  }

  static Future<void> setArchived(int id, bool archived) async {
    final d = await db;
    await d.update(
      'customers',
      {'archived': archived ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<void> archiveCustomer(int id) => setArchived(id, true);

  /// Hapus SATU pelanggan beserta seluruh tagihannya (geser kiri di
  /// daftar Pelanggan — keputusan user 2026-12-02). Dokumen struk dan
  /// print_log TIDAK ikut dihapus: keduanya catatan historis berbentuk
  /// snapshot teks (nama pelanggan, nomor dokumen, dan total tersimpan
  /// sebagai teks), jadi riwayat tetap utuh walau pelanggannya hilang.
  static Future<void> deleteCustomer(int id) async {
    final d = await db;
    await d.transaction((txn) async {
      await txn.delete('bills', where: 'customer_id = ?', whereArgs: [id]);
      await txn.delete('customers', where: 'id = ?', whereArgs: [id]);
    });
  }

  /// Jumlah pelanggan; bila [sourceFile] diisi, hanya pelanggan dari
  /// berkas Excel itu yang dihitung (dipakai statistik kepala layar
  /// Pelanggan — Revisi N).
  static Future<int> customerCount({
    bool archived = false,
    String? sourceFile,
  }) async {
    final d = await db;
    final where = StringBuffer('archived = ?');
    final args = <Object?>[archived ? 1 : 0];
    if (sourceFile != null) {
      where.write(' AND source_file = ?');
      args.add(sourceFile);
    }
    final r = await d.rawQuery(
      'SELECT COUNT(*) AS c FROM customers WHERE $where',
      args,
    );
    return (r.first['c'] as num).toInt();
  }

  /// Nilai source_file yang ada pada pelanggan (Revisi C), terbaru dulu
  /// (diurutkan menurut id pelanggan terbesar per sumber).
  static Future<List<String>> customerSources({bool archived = false}) async {
    final d = await db;
    final rows = await d.rawQuery(
      'SELECT source_file AS s, MAX(id) AS m FROM customers '
      'WHERE archived = ? GROUP BY source_file ORDER BY m DESC',
      [archived ? 1 : 0],
    );
    return rows.map((r) => (r['s'] ?? '').toString()).toList();
  }

  /// Ganti nama kelompok sumber (Revisi P): SEMUA pelanggan dengan
  /// source_file = [oldRaw] diubah menjadi [newName], satu transaksi.
  /// Kelompok '' ("Import awal") dan [kSourceManual] ("Input manual")
  /// diperlakukan sama seperti nama berkas biasa. Bila [newName] sudah
  /// dipakai kelompok lain, kedua kelompok bergabung (diterima apa
  /// adanya — keputusan user 2026-12-02).
  static Future<void> renameSourceGroup(String oldRaw, String newName) async {
    final d = await db;
    await d.transaction((txn) async {
      await txn.update(
        'customers',
        {'source_file': newName},
        where: 'source_file = ?',
        whereArgs: [oldRaw],
      );
    });
  }

  /// Hapus SATU kelompok sumber berkas (Revisi X — keputusan user
  /// 2026-12-03: salah import satu berkas harus bisa dihapus sendiri,
  /// tanpa menghapus semua data dari Pengaturan): SEMUA pelanggan
  /// dengan source_file = [raw] (aktif maupun arsip) beserta seluruh
  /// tagihan mereka, satu transaksi. Konsisten dengan aturan geser-
  /// hapus Revisi K: dokumen struk tersimpan dan print_log TIDAK ikut
  /// dihapus — keduanya snapshot historis. Entri Riwayat Import LOKAL
  /// yang nama berkasnya sama dengan kelompok itu ikut dihapus agar
  /// konsisten (untuk kelompok berkas biasa nama berkas = [raw] =
  /// label tampilnya; kelompok '' dan [kSourceManual] tidak punya
  /// entri riwayat yang cocok). Entri kiriman ADMIN dikecualikan
  /// sejak Revisi BC (lihat di bawah).
  static Future<void> deleteSourceGroup(String raw) async {
    final d = await db;
    final label = sourceFileLabel(raw);
    await d.transaction((txn) async {
      await txn.delete(
        'bills',
        where:
            'customer_id IN (SELECT id FROM customers WHERE source_file = ?)',
        whereArgs: [raw],
      );
      await txn.delete('customers', where: 'source_file = ?', whereArgs: [raw]);
      // Revisi BC: catatan kiriman ADMIN tidak ikut dihapus —
      // catatan itu (beserta cadangan berkasnya) adalah jalan
      // memulihkan kelompok ini dari Riwayat Import. Catatan
      // lokal tetap dihapus seperti sebelumnya (Revisi X).
      await txn.delete(
        'import_history',
        where: "(file_name = ? OR file_name = ?) AND "
            "(origin IS NULL OR origin <> 'admin')",
        whereArgs: [raw, label],
      );
    });
  }

  static Future<void> deleteAllData() async {
    final d = await db;
    await d.delete('customers');
    await d.delete('bills');
    await d.delete('documents');
    await d.delete('import_history');
    await d.delete('print_log');
    await d.delete('notes');
    await d.delete('visit_status');
  }

  // ---------- bills ----------
  static Future<Bill?> billFor(int customerId, String period) async {
    final d = await db;
    final rows = await d.query(
      'bills',
      where: 'customer_id = ? AND period = ?',
      whereArgs: [customerId, period],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Bill.fromMap(rows.first);
  }

  static Future<Bill?> latestBill(int customerId) async {
    final d = await db;
    final rows = await d.query(
      'bills',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      orderBy: 'period DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Bill.fromMap(rows.first);
  }

  static Future<List<Bill>> billsForCustomer(int customerId) async {
    final d = await db;
    final rows = await d.query(
      'bills',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      orderBy: 'period DESC',
    );
    return rows.map(Bill.fromMap).toList();
  }

  static Future<void> upsertBill(Bill b) async {
    final d = await db;
    await d.insert(
      'bills',
      b.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<void> setBillStatus(int billId, String status) async {
    final d = await db;
    await d.update(
      'bills',
      {'status': status},
      where: 'id = ?',
      whereArgs: [billId],
    );
  }

  static Future<Map<String, int>> periodStats(String period) async {
    final d = await db;
    final r = await d.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN status = 'unpaid' THEN 1 ELSE 0 END), 0) AS unpaid_count,
        COALESCE(SUM(CASE WHEN status = 'unpaid' THEN amount + admin_fee ELSE 0 END), 0) AS unpaid_total,
        COALESCE(SUM(CASE WHEN status = 'paid' THEN 1 ELSE 0 END), 0) AS paid_count
      FROM bills WHERE period = ?
    ''',
      [period],
    );
    final m = r.first;
    return {
      'unpaid_count': (m['unpaid_count'] as num).toInt(),
      'unpaid_total': (m['unpaid_total'] as num).toInt(),
      'paid_count': (m['paid_count'] as num).toInt(),
    };
  }

  // ---------- documents ----------
  static Future<String> newDocumentNumber() async {
    final d = await db;
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final prefix = 'DOK-${now.year}${two(now.month)}${two(now.day)}-';
    final rnd = Random();
    for (var i = 0; i < 50; i++) {
      final candidate = '$prefix${(1000 + rnd.nextInt(9000)).toString()}';
      final rows = await d.query(
        'documents',
        where: 'number = ?',
        whereArgs: [candidate],
        limit: 1,
      );
      if (rows.isEmpty) return candidate;
    }
    return '$prefix${now.millisecondsSinceEpoch % 10000}';
  }

  static Future<int> insertDocument(ReceiptDocument doc) async {
    final d = await db;
    final map = doc.toMap()..remove('id');
    return d.insert('documents', map);
  }

  static Future<void> updateDocument(ReceiptDocument doc) async {
    final d = await db;
    final map = doc.toMap()..remove('id');
    await d.update('documents', map, where: 'id = ?', whereArgs: [doc.id]);
  }

  static Future<List<ReceiptDocument>> documentsForCustomer(
    int customerId,
  ) async {
    final d = await db;
    final rows = await d.query(
      'documents',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(ReceiptDocument.fromMap).toList();
  }

  /// Cari dokumen dari nomornya (Revisi AS: baris Riwayat
  /// Cetak diketuk → buka dokumen rincian tagihannya).
  static Future<ReceiptDocument?> documentByNumber(String number) async {
    final d = await db;
    final rows = await d.query(
      'documents',
      where: 'number = ?',
      whereArgs: [number],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ReceiptDocument.fromMap(rows.first);
  }

  static Future<List<ReceiptDocument>> searchDocuments(String query) async {
    final d = await db;
    final rows = query.isEmpty
        ? await d.query('documents', orderBy: 'created_at DESC, id DESC')
        : await d.query(
            'documents',
            where: 'number LIKE ? OR customer_name LIKE ?',
            whereArgs: ['%$query%', '%$query%'],
            orderBy: 'created_at DESC, id DESC',
          );
    return rows.map(ReceiptDocument.fromMap).toList();
  }

  /// Revisi AB: hapus SATU dokumen rincian tagihan (geser kiri di
  /// layar Cari Dokumen). Hanya baris documents itu yang dihapus —
  /// data pelanggan, tagihannya, dan catatan Riwayat Cetak
  /// (print_log) TIDAK disentuh.
  static Future<void> deleteDocument(int id) async {
    final d = await db;
    await d.delete('documents', where: 'id = ?', whereArgs: [id]);
  }

  /// Revisi AB: hapus SEKELOMPOK dokumen berdasarkan id (tombol
  /// "Hapus semua" di layar Cari Dokumen menghapus dokumen yang
  /// sedang tampil — seluruhnya bila pencarian kosong, atau hanya
  /// hasil pencarian yang aktif). Sama seperti [deleteDocument]:
  /// pelanggan, tagihan, dan print_log tidak disentuh.
  static Future<void> deleteDocuments(Iterable<int> ids) async {
    final list = ids.toList();
    if (list.isEmpty) return;
    final d = await db;
    await d.transaction((txn) async {
      // Potong per 500 id agar tidak menabrak batas variabel SQLite.
      for (var i = 0; i < list.length; i += 500) {
        final chunk = list.sublist(i, min(i + 500, list.length));
        final marks = List.filled(chunk.length, '?').join(',');
        await txn.delete(
          'documents',
          where: 'id IN ($marks)',
          whereArgs: chunk,
        );
      }
    });
  }

  // ---------- import batch (Revisi AW) ----------
  /// Tulis baris-baris import SATU berkas dalam SATU transaksi
  /// basis data (Revisi AW — data Excel besar): cara lama
  /// menulis per baris dengan transaksi terpisah (±3 panggilan
  /// DB per baris) — untuk 1.268 baris itu ribuan transaksi
  /// kecil yang lambat di HP bersimpanan lambat, dan kegagalan
  /// di tengah jalan tidak tertangani (kasus FC import di HP
  /// teman user, 2026-12-03). Satu transaksi: jauh lebih
  /// cepat, dan satu berkas berhasil utuh atau tidak sama
  /// sekali. Semantik per baris sama seperti sebelumnya:
  /// duplikat dilewati atau diperbarui mengikuti kebijakan;
  /// pada perbarui, kolom kosong pada berkas TIDAK menghapus
  /// data lama; RPTAG > 0 membentuk/memperbarui tagihan bulan
  /// baris itu; penanda sumber mengikuti berkas ini.
  static Future<ImportBatchResult> importBatch(
    List<ImportBatchRow> rows, {
    required bool updateDuplicates,
    required String sourceFile,
  }) async {
    final d = await db;
    var added = 0, updated = 0, skipped = 0;
    final nowIso = DateTime.now().toIso8601String();
    await d.transaction((txn) async {
      for (final r in rows) {
        final found = await txn.query(
          'customers',
          where: 'idpel = ?',
          whereArgs: [r.idpel],
          limit: 1,
        );
        final existing =
            found.isEmpty ? null : Customer.fromMap(found.first);
        if (existing != null && !updateDuplicates) {
          skipped++;
          continue;
        }
        if (existing != null) {
          final merged = Customer(
            id: existing.id,
            idpel: existing.idpel,
            name: r.name.isNotEmpty ? r.name : existing.name,
            address: r.address.isNotEmpty ? r.address : existing.address,
            tariff: r.tariff.isNotEmpty ? r.tariff : existing.tariff,
            powerVa: r.powerVa > 0 ? r.powerVa : existing.powerVa,
            phone: r.phone.isNotEmpty ? r.phone : existing.phone,
            kddk: r.kddk.isNotEmpty ? r.kddk : existing.kddk,
            meterNo: r.meterNo.isNotEmpty ? r.meterNo : existing.meterNo,
            note: r.note.isNotEmpty ? r.note : existing.note,
            archived: existing.archived,
            sourceFile: sourceFile,
          );
          final map = merged.toMap()..remove('id');
          map['updated_at'] = nowIso;
          await txn.update('customers', map,
              where: 'id = ?', whereArgs: [existing.id]);
          updated++;
          if (r.amount > 0) {
            await txn.insert(
              'bills',
              Bill(
                customerId: existing.id!,
                period: r.period,
                amount: r.amount,
                adminFee: 0,
              ).toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        } else {
          final c = Customer(
            idpel: r.idpel,
            name: r.name,
            address: r.address,
            tariff: r.tariff,
            powerVa: r.powerVa,
            phone: r.phone,
            kddk: r.kddk,
            meterNo: r.meterNo,
            note: r.note,
            sourceFile: sourceFile,
          );
          final map = c.toMap()..remove('id');
          map['updated_at'] = nowIso;
          final id = await txn.insert('customers', map);
          added++;
          if (r.amount > 0) {
            await txn.insert(
              'bills',
              Bill(
                customerId: id,
                period: r.period,
                amount: r.amount,
                adminFee: 0,
              ).toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      }
    });
    return ImportBatchResult(
        added: added, updated: updated, skipped: skipped);
  }

  // ---------- import history ----------
  static Future<int> insertImportRecord(ImportRecord r) async {
    final d = await db;
    final map = r.toMap()..remove('id');
    return d.insert('import_history', map);
  }

  static Future<List<ImportRecord>> importHistory() async {
    final d = await db;
    final rows = await d.query(
      'import_history',
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(ImportRecord.fromMap).toList();
  }

  /// Revisi Z: hapus SATU catatan Riwayat Import (geser kiri di layar
  /// Riwayat Import). Hanya baris import_history itu yang dihapus —
  /// data pelanggan hasil import TIDAK disentuh (penghapusan data per
  /// berkas adalah jalur Revisi X di sheet Pilih File).
  static Future<void> deleteImportRecord(int id) async {
    final d = await db;
    await d.delete('import_history', where: 'id = ?', whereArgs: [id]);
  }

  /// Revisi Z: hapus SELURUH catatan Riwayat Import (tombol "Hapus
  /// semua"). Sama seperti [deleteImportRecord]: hanya catatan
  /// riwayat — data pelanggan hasil import TIDAK disentuh.
  static Future<void> deleteAllImportHistory() async {
    final d = await db;
    await d.delete('import_history');
  }

  // ---------- templates ----------
  static Future<List<ReceiptTemplate>> templates() async {
    final d = await db;
    final rows = await d.query(
      'templates',
      orderBy: 'is_default DESC, name ASC',
    );
    return rows.map(ReceiptTemplate.fromMap).toList();
  }

  static Future<ReceiptTemplate?> defaultTemplate() async {
    final d = await db;
    var rows = await d.query('templates', where: 'is_default = 1', limit: 1);
    if (rows.isEmpty) rows = await d.query('templates', limit: 1);
    if (rows.isEmpty) return null;
    return ReceiptTemplate.fromMap(rows.first);
  }

  static Future<int> saveTemplate(ReceiptTemplate t) async {
    final d = await db;
    if (t.isDefault) {
      await d.update('templates', {'is_default': 0});
    }
    final map = t.toMap()..remove('id');
    if (t.id == null) return d.insert('templates', map);
    await d.update('templates', map, where: 'id = ?', whereArgs: [t.id]);
    return t.id!;
  }

  static Future<void> deleteTemplate(int id) async {
    final d = await db;
    await d.delete('templates', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- printers ----------
  static Future<List<PrinterConfig>> printers() async {
    final d = await db;
    final rows = await d.query(
      'printers',
      orderBy: 'is_default DESC, name ASC',
    );
    return rows.map(PrinterConfig.fromMap).toList();
  }

  static Future<PrinterConfig?> defaultPrinter() async {
    final d = await db;
    var rows = await d.query('printers', where: 'is_default = 1', limit: 1);
    if (rows.isEmpty) rows = await d.query('printers', limit: 1);
    if (rows.isEmpty) return null;
    return PrinterConfig.fromMap(rows.first);
  }

  static Future<int> savePrinter(PrinterConfig p) async {
    final d = await db;
    if (p.isDefault) {
      await d.update('printers', {'is_default': 0});
    }
    final map = p.toMap()..remove('id');
    if (p.id == null) return d.insert('printers', map);
    await d.update('printers', map, where: 'id = ?', whereArgs: [p.id]);
    return p.id!;
  }

  static Future<void> deletePrinter(int id) async {
    final d = await db;
    await d.delete('printers', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- print log (Riwayat Cetak) ----------
  static Future<int> insertPrintLog(PrintLogEntry e) async {
    final d = await db;
    final map = e.toMap()..remove('id');
    return d.insert('print_log', map);
  }

  /// Seluruh catatan cetak, urut terbaru dulu. Agregasi hari ini /
  /// per bulan dihitung dengan helper murni di models.dart.
  static Future<List<PrintLogEntry>> printLog() async {
    final d = await db;
    final rows = await d.query(
      'print_log',
      orderBy: 'printed_at DESC, id DESC',
    );
    return rows.map(PrintLogEntry.fromMap).toList();
  }

  /// Revisi AF: hapus SATU catatan cetak (geser kiri di rincian
  /// Riwayat Cetak) — untuk cetakan percobaan/tester yang tidak
  /// boleh ikut terhitung. Karena semua total rupiah dan jumlah
  /// lembar dihitung dari tabel ini, baris yang terhapus otomatis
  /// keluar dari penjumlahan hari ini maupun rekap bulanan. Hanya
  /// baris print_log itu yang dihapus; dokumen dan data pelanggan
  /// TIDAK disentuh.
  static Future<void> deletePrintLogEntry(int id) async {
    final d = await db;
    await d.delete('print_log', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- catatan (menu Catatan, Revisi AG) ----------
  static Future<int> insertNote(NoteEntry n) async {
    final d = await db;
    final map = n.toMap()..remove('id');
    return d.insert('notes', map);
  }

  static Future<void> updateNote(NoteEntry n) async {
    final d = await db;
    await d.update('notes', n.toMap(), where: 'id = ?', whereArgs: [n.id]);
  }

  /// Seluruh catatan, urut terakhir diubah dulu.
  static Future<List<NoteEntry>> notes() async {
    final d = await db;
    final rows = await d.query('notes', orderBy: 'updated_at DESC, id DESC');
    return rows.map(NoteEntry.fromMap).toList();
  }

  // ---------- status kunjungan/pembayaran (Revisi AK) ----------
  static Future<int> insertVisitStatus(VisitRecord r) async {
    final d = await db;
    return d.insert('visit_status', r.toMap());
  }

  /// Semua catatan status, terbaru dulu — untuk daftar di
  /// Cari Dokumen (Revisi AK).
  static Future<List<VisitRecord>> visitStatuses() async {
    final d = await db;
    final rows = await d.query('visit_status', orderBy: 'id DESC');
    return rows.map(VisitRecord.fromMap).toList();
  }

  /// Status yang berlaku per pelanggan = catatan TERBARU per
  /// idpel (Revisi AK): menggerakkan warna kartu Pelanggan.
  static Future<Map<String, VisitRecord>> latestVisitStatusByCustomer() async {
    final out = <String, VisitRecord>{};
    for (final r in await visitStatuses()) {
      out.putIfAbsent(r.customerKey, () => r);
    }
    return out;
  }

  static Future<void> deleteVisitStatus(int id) async {
    final d = await db;
    await d.delete('visit_status', where: 'id = ?', whereArgs: [id]);
  }

  /// Peta idpel -> nama berkas Excel asal pelanggan (Revisi
  /// AM): melengkapi keterangan sumber pada catatan status
  /// lama yang belum menyimpan potret sumbernya.
  static Future<Map<String, String>> customerSourceByIdpel() async {
    final d = await db;
    final rows =
        await d.query('customers', columns: ['idpel', 'source_file']);
    return {
      for (final r in rows)
        (r['idpel'] ?? '').toString(): (r['source_file'] ?? '').toString(),
    };
  }

  static Future<void> deleteNote(int id) async {
    final d = await db;
    await d.delete('notes', where: 'id = ?', whereArgs: [id]);
  }
}
