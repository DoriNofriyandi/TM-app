import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Password administrator LOKAL aplikasi (seperti aplikasi lama):
/// hanya tersimpan di perangkat (hash SHA-256 di secure storage),
/// dipakai untuk membuka menu administrator. "Keluar" mengunci sesi;
/// setiap aplikasi dibuka dingin, password diminta lagi.
class AdminAuth {
  static const _kHash = 'tm.admin.password_hash';

  final _store = const FlutterSecureStorage();

  /// Status sesi berjalan (memori saja; reset saat aplikasi ditutup).
  static bool sessionUnlocked = false;

  String _hash(String password) =>
      sha256.convert(utf8.encode('tm-admin::$password')).toString();

  Future<bool> hasPassword() async {
    final h = await _store.read(key: _kHash);
    return h != null && h.isNotEmpty;
  }

  Future<void> createPassword(String password) async {
    await _store.write(key: _kHash, value: _hash(password));
    sessionUnlocked = true;
  }

  Future<bool> verify(String password) async {
    final h = await _store.read(key: _kHash);
    if (h == null) return false;
    final ok = h == _hash(password);
    if (ok) sessionUnlocked = true;
    return ok;
  }

  Future<bool> changePassword(String current, String next) async {
    final h = await _store.read(key: _kHash);
    if (h == null || h != _hash(current)) return false;
    await _store.write(key: _kHash, value: _hash(next));
    return true;
  }

  static void lockSession() {
    sessionUnlocked = false;
  }
}
