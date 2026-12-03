import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'models.dart';

/// Galat backend dengan pesan Bahasa Indonesia yang siap
/// ditampilkan (pesan RPC server memang berbahasa Indonesia).
class AdminApiException implements Exception {
  final String message;
  const AdminApiException(this.message);
  @override
  String toString() => message;
}

class AdminSession {
  final String accessToken;
  final String refreshToken;
  final String userId;
  final String email;
  const AdminSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.email,
  });
}

/// Kontrak backend admin: implementasi Supabase sungguhan dan
/// mode demo berbagi antarmuka ini.
abstract class AdminBackend {
  /// Label server untuk kepala layar (host saja).
  String get serverLabel;
  bool get isDemo;

  Future<AdminSession> signIn(String email, String password);
  Future<List<AdminDevice>> devices();
  Future<List<ActivationCode>> codes();
  Future<CreatedCode> createCode(String deviceId, int expiresHours);
  Future<void> renameDevice(String deviceId, String name);
  Future<void> lockDevice(String deviceId);
  Future<void> deleteDevice(String deviceId);

  /// Fitur Kirim Excel: kirim satu berkas ke perangkat tujuan
  /// (isi berkas sebagai base64 + pemetaan kolom + bulan).
  Future<void> sendImport({
    required String deviceId,
    required String fileName,
    required String fileBase64,
    required Map<String, dynamic> mapping,
    String? period,
  });
  Future<List<AdminImport>> listImports();
  Future<void> signOut();
}

/// Backend Supabase lewat REST/Auth API (http polos, pola yang
/// sama dengan sisi TM): login email+kata sandi, gerbang admin
/// diperiksa lewat tabel tm_admins (RLS: admin hanya bisa
/// membaca barisnya sendiri — baris ada = terdaftar admin),
/// baca tabel lewat PostgREST, tulis lewat RPC admin_*.
class SupabaseAdminApi implements AdminBackend {
  final String baseUrl;
  final String anonKey;
  final _store = const FlutterSecureStorage();
  AdminSession? _session;

  SupabaseAdminApi({required this.baseUrl, required this.anonKey});

  @override
  bool get isDemo => false;

  @override
  String get serverLabel {
    final u = Uri.tryParse(baseUrl);
    return u?.host ?? baseUrl;
  }

  AdminSession? get session => _session;

  /// Bungkus panggilan http: galat jaringan (DNS, soket,
  /// tidak ada internet) menjadi pesan ramah — bukan teks
  /// ClientException mentah (Revisi Admin-AA; laporan user
  /// 2026-12-03: pesan error panjang membingungkan).
  /// Batas tunggu tiap panggilan server (Revisi Admin-AB):
  /// tanpa ini, jaringan yang menggantung membuat tombol
  /// Masuk berputar selamanya (laporan user 2026-12-03 17:41).
  static const _timeout = Duration(seconds: 20);

  Future<http.Response> _post(Uri uri,
      {Map<String, String>? headers, Object? body}) async {
    try {
      return await http
          .post(uri, headers: headers, body: body)
          .timeout(_timeout);
    } on http.ClientException {
      throw const AdminApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi '
          'internet lalu coba lagi.');
    } on TimeoutException {
      throw const AdminApiException(
          'Server terlalu lama menjawab. Periksa koneksi '
          'internet lalu coba lagi.');
    }
  }

  Future<http.Response> _get(Uri uri, {Map<String, String>? headers}) async {
    try {
      return await http.get(uri, headers: headers).timeout(_timeout);
    } on http.ClientException {
      throw const AdminApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi '
          'internet lalu coba lagi.');
    } on TimeoutException {
      throw const AdminApiException(
          'Server terlalu lama menjawab. Periksa koneksi '
          'internet lalu coba lagi.');
    }
  }

  Map<String, String> _headers({bool auth = true}) => {
        'apikey': anonKey,
        'Content-Type': 'application/json',
        if (auth && _session != null)
          'Authorization': 'Bearer ${_session!.accessToken}',
      };

  Never _fail(http.Response r) {
    String msg = 'Server menjawab ${r.statusCode}.';
    try {
      final j = jsonDecode(r.body);
      if (j is Map) {
        msg = (j['message'] ?? j['error_description'] ?? j['msg'] ?? msg)
            .toString();
      }
    } catch (_) {
      // Biarkan pesan bawaan.
    }
    throw AdminApiException(msg);
  }

  Future<AdminSession> _authGrant(Map<String, String> query,
      Map<String, dynamic> body) async {
    final uri = Uri.parse('$baseUrl/auth/v1/token').replace(
      queryParameters: query,
    );
    final r = await _post(uri,
        headers: _headers(auth: false), body: jsonEncode(body));
    if (r.statusCode != 200) {
      String msg = 'Email atau kata sandi salah.';
      try {
        final j = jsonDecode(r.body);
        if (j is Map) {
          final d = (j['error_description'] ?? j['msg'] ?? '').toString();
          if (d.toLowerCase().contains('not confirmed') ||
              d.toLowerCase().contains('confirm')) {
            msg = 'Email admin belum dikonfirmasi.';
          }
        }
      } catch (_) {}
      throw AdminApiException(msg);
    }
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    final user = (j['user'] as Map?) ?? {};
    return AdminSession(
      accessToken: j['access_token'].toString(),
      refreshToken: j['refresh_token'].toString(),
      userId: user['id']?.toString() ?? '',
      email: user['email']?.toString() ?? '',
    );
  }

  @override
  Future<AdminSession> signIn(String email, String password) async {
    final s = await _authGrant(
      {'grant_type': 'password'},
      {'email': email.trim(), 'password': password},
    );
    _session = s;
    // Gerbang admin: baris tm_admins milik sendiri harus ada.
    final rows = await _getList(
        '/rest/v1/tm_admins?select=user_id&user_id=eq.${s.userId}');
    if (rows.isEmpty) {
      _session = null;
      throw const AdminApiException(
          'Akun ini tidak terdaftar sebagai admin.');
    }
    return s;
  }

  /// Pulihkan sesi dari secure storage (untuk "Ingat saya"):
  /// tukar refresh token menjadi sesi baru. Null bila tidak
  /// ada sesi tersimpan atau sudah tidak berlaku.
  Future<AdminSession?> restoreSession() async {
    final rt = await _store.read(key: AdminConfig.kRefreshToken);
    if (rt == null || rt.isEmpty) return null;
    try {
      final s = await _authGrant(
        {'grant_type': 'refresh_token'},
        {'refresh_token': rt},
      );
      _session = s;
      await persistSession(s);
      return s;
    } catch (_) {
      return null;
    }
  }

  Future<void> persistSession(AdminSession s) async {
    await _store.write(key: AdminConfig.kAccessToken, value: s.accessToken);
    await _store.write(key: AdminConfig.kRefreshToken, value: s.refreshToken);
    await _store.write(key: AdminConfig.kSessionEmail, value: s.email);
  }

  Future<void> clearPersistedSession() async {
    await _store.delete(key: AdminConfig.kAccessToken);
    await _store.delete(key: AdminConfig.kRefreshToken);
    await _store.delete(key: AdminConfig.kSessionEmail);
  }

  Future<List<dynamic>> _getList(String path) async {
    final r = await _get(Uri.parse('$baseUrl$path'), headers: _headers());
    if (r.statusCode != 200) _fail(r);
    final j = jsonDecode(r.body);
    return j is List ? j : const [];
  }

  Future<dynamic> _rpc(String fn, Map<String, dynamic> params) async {
    final r = await _post(
      Uri.parse('$baseUrl/rest/v1/rpc/$fn'),
      headers: _headers(),
      body: jsonEncode(params),
    );
    if (r.statusCode != 200) _fail(r);
    return r.body.isEmpty ? null : jsonDecode(r.body);
  }

  @override
  Future<List<AdminDevice>> devices() async {
    final rows = await _getList(
        '/rest/v1/tm_devices?select=*&order=last_seen_at.desc.nullslast');
    return rows
        .map((e) => AdminDevice.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<ActivationCode>> codes() async {
    final rows = await _getList(
        '/rest/v1/tm_activation_codes?select=*&order=created_at.desc&limit=100');
    return rows
        .map((e) => ActivationCode.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<CreatedCode> createCode(String deviceId, int expiresHours) async {
    final j = await _rpc('admin_create_activation_code', {
      'p_device_id': deviceId.trim(),
      'p_expires_hours': expiresHours,
    });
    final m = j as Map<String, dynamic>;
    return CreatedCode(
      code: m['code']?.toString() ?? '',
      deviceId: m['device_id']?.toString() ?? deviceId.trim(),
      expiresAt: _parseCreatedExpiry(m['expires_at']),
    );
  }

  DateTime? _parseCreatedExpiry(dynamic v) =>
      v == null ? null : DateTime.tryParse(v.toString());

  @override
  Future<void> renameDevice(String deviceId, String name) async {
    await _rpc('admin_rename_device', {
      'p_device_id': deviceId,
      'p_device_name': name.trim(),
    });
  }

  @override
  Future<void> lockDevice(String deviceId) async {
    await _rpc('admin_lock_device', {'p_device_id': deviceId});
  }

  /// Hapus perangkat permanen di server (Revisi Admin-AC):
  /// RPC admin_delete_device — gerbang admin, menghapus baris
  /// perangkat beserta riwayat kodenya.
  @override
  Future<void> deleteDevice(String deviceId) async {
    await _rpc('admin_delete_device', {'p_device_id': deviceId});
  }

  @override
  Future<void> sendImport({
    required String deviceId,
    required String fileName,
    required String fileBase64,
    required Map<String, dynamic> mapping,
    String? period,
  }) async {
    final r = await _post(
      Uri.parse('$baseUrl/rest/v1/tm_imports'),
      headers: {..._headers(), 'Prefer': 'return=minimal'},
      body: jsonEncode({
        'device_id': deviceId,
        'file_name': fileName,
        'file_b64': fileBase64,
        'mapping': mapping,
        'period': period,
      }),
    );
    if (r.statusCode < 200 || r.statusCode >= 300) {
      var msg = 'Gagal mengirim (kode ${r.statusCode}).';
      try {
        final j = jsonDecode(r.body);
        if (j is Map && j['message'] != null) msg = j['message'].toString();
      } catch (_) {}
      throw AdminApiException(msg);
    }
  }

  @override
  Future<List<AdminImport>> listImports() async {
    final rows = await _getList(
        '/rest/v1/tm_imports?select=*&order=created_at.desc&limit=100');
    return [
      for (final r in rows)
        AdminImport.fromJson(Map<String, dynamic>.from(r as Map)),
    ];
  }

  @override
  Future<void> signOut() async {
    try {
      if (_session != null) {
        await http.post(Uri.parse('$baseUrl/auth/v1/logout'),
            headers: _headers());
      }
    } catch (_) {
      // Keluar lokal tetap berlaku.
    }
    _session = null;
    await clearPersistedSession();
  }
}

/// Mode demo (seperti aplikasi lama): data contoh di memori,
/// akun admin@tm.local / admin123. Tidak menyentuh server.
class DemoAdminApi implements AdminBackend {
  final List<AdminDevice> _devices;
  final List<ActivationCode> _codes;
  final List<AdminImport> _imports = [];
  var _importSeq = 0;

  DemoAdminApi()
      : _devices = [
          AdminDevice(
            deviceId: 'demo-a1b2c3d4e5f6a7b8',
            deviceModel: 'Perangkat Android',
            appVersion: '1.0.0',
            status: 'active',
            lastSeenAt: DateTime.now().subtract(const Duration(minutes: 2)),
            lastLat: -6.28305,
            lastLng: 107.45755,
            locationUpdatedAt:
                DateTime.now().subtract(const Duration(minutes: 2)),
            createdAt: DateTime.now().subtract(const Duration(days: 3)),
          ),
          AdminDevice(
            deviceId: 'demo-1122334455667788',
            deviceName: 'Perangkat Budi',
            deviceModel: 'Perangkat Android',
            appVersion: '1.0.0',
            status: 'active',
            lastSeenAt: DateTime.now().subtract(const Duration(hours: 5)),
            createdAt: DateTime.now().subtract(const Duration(days: 9)),
          ),
          AdminDevice(
            deviceId: 'demo-99aabbccddeeff00',
            deviceModel: 'Perangkat Android',
            appVersion: '1.0.0',
            status: 'revoked',
            lastSeenAt: DateTime.now().subtract(const Duration(days: 2)),
            createdAt: DateTime.now().subtract(const Duration(days: 20)),
          ),
        ],
        _codes = [];

  @override
  bool get isDemo => true;

  @override
  String get serverLabel => 'Mode demo';

  @override
  Future<AdminSession> signIn(String email, String password) async {
    if (email.trim().toLowerCase() == 'admin@tm.local' &&
        password == 'admin123') {
      return const AdminSession(
        accessToken: 'demo',
        refreshToken: 'demo',
        userId: 'demo',
        email: 'admin@tm.local',
      );
    }
    throw const AdminApiException('Email atau kata sandi salah.');
  }

  @override
  Future<List<AdminDevice>> devices() async => List.of(_devices);

  @override
  Future<List<ActivationCode>> codes() async => List.of(_codes);

  @override
  Future<CreatedCode> createCode(String deviceId, int expiresHours) async {
    final id = deviceId.trim();
    final idx = _devices.indexWhere((d) => d.deviceId == id);
    if (idx < 0) throw const AdminApiException('Device tidak ditemukan');
    if (_devices[idx].status == 'active' && _devices[idx].isOnline()) {
      throw const AdminApiException('Device sudah aktif');
    }
    final rnd = Random();
    final code =
        'DEMO${rnd.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    final exp = DateTime.now().add(Duration(hours: expiresHours));
    _codes.insert(
      0,
      ActivationCode(
        id: 'demo-code-${code.toLowerCase()}',
        deviceId: id,
        createdAt: DateTime.now(),
        expiresAt: exp,
      ),
    );
    return CreatedCode(code: code, deviceId: id, expiresAt: exp);
  }

  @override
  Future<void> renameDevice(String deviceId, String name) async {
    final i = _devices.indexWhere((d) => d.deviceId == deviceId);
    if (i >= 0) _devices[i] = _devices[i].copyWith(deviceName: name.trim());
  }

  @override
  Future<void> lockDevice(String deviceId) async {
    final i = _devices.indexWhere((d) => d.deviceId == deviceId);
    if (i >= 0) _devices[i] = _devices[i].copyWith(status: 'revoked');
  }

  @override
  Future<void> deleteDevice(String deviceId) async {
    final i = _devices.indexWhere((d) => d.deviceId == deviceId);
    if (i < 0) throw const AdminApiException('Perangkat tidak ditemukan');
    _devices.removeAt(i);
    _codes.removeWhere((c) => c.deviceId == deviceId);
  }

  @override
  Future<void> sendImport({
    required String deviceId,
    required String fileName,
    required String fileBase64,
    required Map<String, dynamic> mapping,
    String? period,
  }) async {
    if (!_devices.any((d) => d.deviceId == deviceId)) {
      throw const AdminApiException('Perangkat tidak ditemukan');
    }
    _importSeq++;
    _imports.insert(
      0,
      AdminImport(
        id: 'demo-import-$_importSeq',
        deviceId: deviceId,
        fileName: fileName,
        status: 'pending',
        period: period,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<List<AdminImport>> listImports() async => List.of(_imports);

  @override
  Future<void> signOut() async {}
}
