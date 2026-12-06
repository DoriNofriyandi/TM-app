// Setup SAF DN Galery: sembunyikan foto dari galeri sistem.
//
// Satu-satunya cara membuat file .nomedia di folder Pictures adalah
// Storage Access Framework — user memilih folder Pictures/DN Galery
// sekali saja (ACTION_OPEN_DOCUMENT_TREE). Izin persistable disimpan
// di `saf_state.json` (penyimpanan privat aplikasi) dan dikirim ke
// bridge saat init.
//
// Tanpa izin, aplikasi tetap jalan penuh — foto hanya mungkin
// terlihat di galeri sistem. Kartu setup tidak pernah memblokir
// aplikasi: user bisa menekan "Nanti saja", dan kartu bisa dibuka
// lagi dari menu ••• ("Sembunyikan dari galeri sistem").
//
// Uninstall mencabut izin SAF dari sistem — setelah install ulang,
// kartu setup muncul lagi dan foto kembali lewat discovery MediaStore.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import 'models.dart';

class SafSetup {
  static const MethodChannel _channel = MethodChannel('dn_galery/media');

  /// Folder dokumen aplikasi (path_provider). Bisa di-inject di test
  /// supaya tidak butuh JNI Android (lihat MediaStoreVaultBackend).
  final Future<Directory> Function() _documentsDir;

  SafSetup({required this._documentsDir});

  String? grantedUri;
  bool dismissed = false;
  String? lastError;

  bool get isGranted => grantedUri != null && grantedUri!.isNotEmpty;

  bool get isDismissed => dismissed;

  Future<File> _file() async {
    final docs = await _documentsDir();
    return File(p.join(docs.path, kSafStateFile));
  }

  /// Muat status tersimpan (dipanggil saat init).
  Future<void> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return;
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final uri = decoded['grantedUri'] as String?;
      if (uri != null && uri.isNotEmpty) grantedUri = uri;
      dismissed = decoded['dismissed'] as bool? ?? false;
    } catch (_) {
      // Status hilang/rusak = belum setup. Bukan error.
    }
  }

  Future<void> _save() async {
    final file = await _file();
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode({
      'grantedUri': grantedUri,
      'dismissed': dismissed,
    }));
  }

  /// Buka picker folder SAF. Mengembalikan true bila user memberi izin
  /// dan .nomedia berhasil dibuat di folder yang sudah ada.
  /// False bila user membatalkan atau memilih folder yang salah
  /// (lihat [lastError] untuk pesannya).
  Future<bool> requestGrant() async {
    lastError = null;
    String? uri;
    try {
      uri = await _channel.invokeMethod<String>('openSafTree');
    } on PlatformException catch (e) {
      lastError = e.code == 'SAF_WRONG_FOLDER'
          ? 'Pilih folder Pictures/DN Galery'
          : e.message;
      return false;
    } catch (e) {
      lastError = e.toString();
      return false;
    }
    if (uri == null || uri.isEmpty) return false; // User membatalkan.
    grantedUri = uri;
    dismissed = false;
    await _save();
    // Buat .nomedia di root vault + semua folder album yang ada.
    try {
      await _channel.invokeMethod<int>('applySafNomedia');
    } catch (_) {
      // .nomedia yang gagal tidak menggagalkan izin yang sudah diberi.
    }
    return true;
  }

  /// Periksa ke bridge apakah izin yang tersimpan masih berlaku
  /// (bisa dicabut user di pengaturan sistem). Bila tidak berlaku,
  /// simpanan dihapus supaya kartu setup muncul lagi.
  Future<void> syncWithBridge() async {
    if (!isGranted) return;
    bool valid = false;
    try {
      valid = await _channel.invokeMethod<bool>('hasSafGrant') ?? false;
    } catch (_) {}
    if (!valid) {
      grantedUri = null;
      await _save();
    }
  }

  /// User menekan "Nanti saja" — kartu disembunyikan sampai dibuka
  /// lagi dari menu •••.
  Future<void> dismiss() async {
    dismissed = true;
    await _save();
  }

  /// Tampilkan lagi kartu setup (dari menu •••).
  Future<void> reopen() async {
    dismissed = false;
    await _save();
  }
}
