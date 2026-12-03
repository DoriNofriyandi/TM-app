import 'dart:convert';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import 'config.dart';

/// Label model perangkat untuk ditampilkan admin, mis.
/// "OPPO CPH2631" / "Samsung SM-A155F" (Revisi BB): merek
/// apa adanya dari sistem (huruf pertama dikapitalkan bila
/// seluruhnya huruf kecil), spasi, lalu model.
String buildDeviceModelLabel(String brand, String model) {
  var b = brand.trim();
  final m = model.trim();
  if (b.isNotEmpty && b == b.toLowerCase()) {
    b = b[0].toUpperCase() + b.substring(1);
  }
  return [b, m].where((s) => s.isNotEmpty).join(' ');
}

/// Aktivasi perangkat yang kompatibel dengan backend Supabase + TM Admin lama.
///
/// Kontrak (dipulihkan dari APK lama, terverifikasi 2026-12-01):
/// - RPC tm_activate_device(p_device_id, p_code)
/// - RPC tm_heartbeat(p_accuracy, p_app_version, p_device_id, p_lat, p_lng, p_token)
/// - Kunci secure storage: plncm.activation.*
class ActivationService {
  static const kDeviceId = 'plncm.activation.device_id';
  static const kToken = 'plncm.activation.token';
  static const kLastVerified = 'plncm.activation.last_verified_at';
  static const kGraceDays = 'plncm.activation.grace_days';

  final _store = const FlutterSecureStorage();

  Future<String> deviceId() async {
    var id = await _store.read(key: kDeviceId);
    if (id == null || id.isEmpty) {
      id = const Uuid().v4();
      await _store.write(key: kDeviceId, value: id);
    }
    return id;
  }

  Future<String?> token() => _store.read(key: kToken);

  Future<Map<String, dynamic>> _rpc(
      String fn, Map<String, dynamic> body) async {
    try {
      final res = await http
          .post(
            Uri.parse('${AppConfig.supabaseUrl}/rest/v1/rpc/$fn'),
            headers: {
              'apikey': AppConfig.supabaseAnonKey,
              'Authorization': 'Bearer ${AppConfig.supabaseAnonKey}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
      dynamic data;
      if (res.body.isNotEmpty) {
        try {
          data = jsonDecode(res.body);
        } catch (_) {
          data = res.body;
        }
      }
      final ok = res.statusCode >= 200 && res.statusCode < 300;
      return {'ok': ok, 'status': res.statusCode, 'data': data};
    } catch (e) {
      return {'ok': false, 'status': 0, 'data': e.toString()};
    }
  }

  Future<void> _markVerified() => _store.write(
      key: kLastVerified, value: DateTime.now().toIso8601String());

  /// Mengembalikan null bila sukses, atau pesan kesalahan bila gagal.
  Future<String?> activate(String code) async {
    final id = await deviceId();
    final r = await _rpc('tm_activate_device', {
      'p_device_id': id,
      'p_code': code.trim(),
    });
    if (!(r['ok'] as bool)) {
      return 'Aktivasi gagal (kode ${r['status']}): ${r['data']}';
    }
    final data = r['data'];
    var token = '';
    var grace = 7;
    if (data is Map) {
      if (data['success'] == false) {
        return (data['message'] ?? 'Kode aktivasi ditolak server.').toString();
      }
      token = (data['token'] ?? data['activation_token'] ?? '').toString();
      final g = data['grace_days'];
      if (g is num) grace = g.toInt();
    } else if (data is String) {
      token = data;
    }
    // Server menerima tetapi tidak mengembalikan token eksplisit:
    // simpan penanda agar heartbeat tetap dicoba.
    if (token.isEmpty) token = 'ok';
    await _store.write(key: kToken, value: token);
    await _store.write(key: kGraceDays, value: '$grace');
    await _markVerified();
    return null;
  }

  /// Akses diberikan bila ada token dan verifikasi terakhir masih dalam
  /// masa tenggang. Jam mundur > 1 jam memaksa verifikasi daring.
  Future<bool> hasAccess() async {
    final t = await token();
    if (t == null || t.isEmpty) return false;
    final lastStr = await _store.read(key: kLastVerified);
    if (lastStr == null) return false;
    final last = DateTime.tryParse(lastStr);
    if (last == null) return false;
    final grace = int.tryParse(await _store.read(key: kGraceDays) ?? '') ?? 7;
    final now = DateTime.now();
    if (now.isBefore(last.subtract(const Duration(hours: 1)))) return false;
    return now.difference(last) <= Duration(days: grace);
  }

  Future<void> heartbeat() async {
    final t = await token();
    if (t == null || t.isEmpty) return;
    double? lat, lng, acc;
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse) {
        final pos = await Geolocator.getCurrentPosition();
        lat = pos.latitude;
        lng = pos.longitude;
        acc = pos.accuracy;
      }
    } catch (_) {
      // Lokasi bersifat tambahan; abaikan bila gagal.
    }
    final r = await _rpc('tm_heartbeat', {
      'p_accuracy': acc,
      'p_app_version': AppConfig.appVersion,
      'p_device_id': await deviceId(),
      'p_lat': lat,
      'p_lng': lng,
      'p_token': t,
    });
    if (r['ok'] as bool) {
      await _markVerified();
      await _reportModelIfChanged();
    }
  }

  static const kModelSent = 'plncm.activation.model_sent';
  String? _modelCache;

  /// Model Android perangkat ini (mis. "OPPO CPH2631"),
  /// dibaca sekali lalu disimpan di ingatan (Revisi BB).
  Future<String?> deviceModelLabel() async {
    if (_modelCache != null) {
      return _modelCache!.isEmpty ? null : _modelCache;
    }
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      _modelCache = buildDeviceModelLabel(info.brand, info.model);
    } catch (_) {
      _modelCache = '';
    }
    return _modelCache!.isEmpty ? null : _modelCache;
  }

  /// Laporkan model perangkat ke server (RPC tm_set_device_model)
  /// HANYA bila belum pernah terkirim / berubah — agar baris
  /// perangkat di TM Admin tampil model aslinya (bukan sekadar
  /// "Perangkat Android") dan admin tidak salah kirim (BB).
  Future<void> _reportModelIfChanged() async {
    try {
      final model = await deviceModelLabel();
      if (model == null) return;
      final sent = await _store.read(key: kModelSent);
      if (sent == model) return;
      final t = await token();
      if (t == null || t.isEmpty) return;
      final r = await _rpc('tm_set_device_model', {
        'p_device_id': await deviceId(),
        'p_token': t,
        'p_device_model': model,
      });
      if (r['ok'] as bool) {
        await _store.write(key: kModelSent, value: model);
      }
    } catch (_) {
      // Tambahan kosmetik — abaikan kegagalan.
    }
  }

  /// Fitur Kirim Excel: ambil kiriman yang menunggu untuk
  /// perangkat ini (RPC tm_fetch_pending_imports — autentikasi
  /// token sama seperti heartbeat). Daftar kosong bila tidak
  /// ada kiriman / jaringan terganggu / token tidak ada.
  Future<List<Map<String, dynamic>>> fetchPendingImports() async {
    final t = await token();
    if (t == null || t.isEmpty) return [];
    final r = await _rpc('tm_fetch_pending_imports', {
      'p_device_id': await deviceId(),
      'p_token': t,
    });
    if (!(r['ok'] as bool)) return [];
    final data = r['data'];
    if (data is List) {
      return [
        for (final e in data)
          if (e is Map) Map<String, dynamic>.from(e),
      ];
    }
    return [];
  }

  /// Fitur Kirim Excel: lapor balik hasil satu kiriman
  /// (RPC tm_ack_import): 'delivered' + ringkasan, atau
  /// 'failed' + alasan.
  Future<void> ackImport(String id, String status, String result) async {
    final t = await token();
    if (t == null || t.isEmpty) return;
    await _rpc('tm_ack_import', {
      'p_device_id': await deviceId(),
      'p_token': t,
      'p_import_id': id,
      'p_status': status,
      'p_result': result,
    });
  }

  Future<void> clear() async {
    await _store.delete(key: kToken);
    await _store.delete(key: kLastVerified);
  }
}
