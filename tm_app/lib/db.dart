import 'package:sqflite/sqflite.dart';

import 'models.dart';

class AppDb {
  static Database? _db;

  static Future<Database> get db async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      '$dir/tm.db',
      version: 1,
      onCreate: (d, v) async {
        await d.execute('''
          CREATE TABLE customers(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            idpel TEXT UNIQUE NOT NULL,
            name TEXT NOT NULL,
            address TEXT DEFAULT '',
            tariff TEXT DEFAULT '',
            power_va INTEGER DEFAULT 0,
            phone TEXT DEFAULT '',
            archived INTEGER DEFAULT 0,
            created_at TEXT DEFAULT ''
          )''');
        await d.execute('''
          CREATE TABLE bills(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            customer_id INTEGER NOT NULL,
            period TEXT NOT NULL,
            amount INTEGER NOT NULL DEFAULT 0,
            admin_fee INTEGER NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'unpaid',
            UNIQUE(customer_id, period)
          )''');
        await d.execute('''
          CREATE TABLE settings(
            key TEXT PRIMARY KEY,
            value TEXT DEFAULT ''
          )''');
      },
    );
    return _db!;
  }

  // ---------- settings ----------
  static Future<String?> getSetting(String key) async {
    final d = await db;
    final rows =
        await d.query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value']?.toString();
  }

  static Future<void> setSetting(String key, String value) async {
    final d = await db;
    await d.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------- customers ----------
  static Future<List<Customer>> customers({String query = ''}) async {
    final d = await db;
    final rows = query.isEmpty
        ? await d.query('customers',
            where: 'archived = 0', orderBy: 'name COLLATE NOCASE ASC')
        : await d.query('customers',
            where: 'archived = 0 AND (name LIKE ? OR idpel LIKE ?)',
            whereArgs: ['%$query%', '%$query%'],
            orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(Customer.fromMap).toList();
  }

  static Future<int> upsertCustomer(Customer c) async {
    final d = await db;
    final existing = await d.query('customers',
        where: 'idpel = ?', whereArgs: [c.idpel], limit: 1);
    if (existing.isEmpty) {
      return d.insert('customers', c.toMap());
    }
    final id = existing.first['id'] as int;
    final map = c.toMap()..remove('id');
    await d.update('customers', map, where: 'id = ?', whereArgs: [id]);
    return id;
  }

  static Future<void> archiveCustomer(int id) async {
    final d = await db;
    await d
        .update('customers', {'archived': 1}, where: 'id = ?', whereArgs: [id]);
  }

  static Future<int> customerCount() async {
    final d = await db;
    final r = await d.rawQuery(
        'SELECT COUNT(*) AS c FROM customers WHERE archived = 0');
    return (r.first['c'] as num).toInt();
  }

  // ---------- bills ----------
  static Future<Bill?> billFor(int customerId, String period) async {
    final d = await db;
    final rows = await d.query('bills',
        where: 'customer_id = ? AND period = ?',
        whereArgs: [customerId, period],
        limit: 1);
    if (rows.isEmpty) return null;
    return Bill.fromMap(rows.first);
  }

  static Future<List<Bill>> billsForCustomer(int customerId) async {
    final d = await db;
    final rows = await d.query('bills',
        where: 'customer_id = ?', whereArgs: [customerId], orderBy: 'period DESC');
    return rows.map(Bill.fromMap).toList();
  }

  static Future<void> upsertBill(Bill b) async {
    final d = await db;
    await d.insert('bills', b.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> setBillStatus(int billId, String status) async {
    final d = await db;
    await d.update('bills', {'status': status},
        where: 'id = ?', whereArgs: [billId]);
  }

  static Future<Map<String, int>> periodStats(String period) async {
    final d = await db;
    final r = await d.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN status = 'unpaid' THEN 1 ELSE 0 END), 0) AS unpaid_count,
        COALESCE(SUM(CASE WHEN status = 'unpaid' THEN amount + admin_fee ELSE 0 END), 0) AS unpaid_total,
        COALESCE(SUM(CASE WHEN status = 'paid' THEN 1 ELSE 0 END), 0) AS paid_count
      FROM bills WHERE period = ?
    ''', [period]);
    final m = r.first;
    return {
      'unpaid_count': (m['unpaid_count'] as num).toInt(),
      'unpaid_total': (m['unpaid_total'] as num).toInt(),
      'paid_count': (m['paid_count'] as num).toInt(),
    };
  }
}
