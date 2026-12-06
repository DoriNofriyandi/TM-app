// Backend vault berbasis MediaStore Android.
//
// Android 11+ melarang tulis langsung (dart:io) ke folder publik, jadi
// semua operasi file vault di perangkat berjalan lewat channel native
// 'dn_galery/media' (MainActivity + GalleryBridge di Kotlin):
//  - folder vault = Pictures/DN Galery/ (folder publik, bukan
//    penyimpanan privat aplikasi — foto selamat dari uninstall)
//  - .nomedia di root vault & tiap album supaya galeri sistem tidak
//    menampilkan foto-foto ini (dibuat bridge lewat MediaStore.Images)
//  - manifest trash.json tinggal di penyimpanan privat aplikasi
//    (path_provider getApplicationDocumentsDirectory, dikirim ke
//    bridge saat init) — BUKAN di vault, karena MediaStore.Files
//    menolak RELATIVE_PATH Pictures
//  - hapus foto asli dari galeri lewat MediaStore.createDeleteRequest
//    (dialog persetujuan sistem Android)
//
// Init vault tidak boleh menggagalkan layar album: kalau .nomedia
// gagal dibuat di suatu perangkat, aplikasi tetap jalan (foto hanya
// mungkin terlihat di galeri sistem).
//
// Operasi ini HANYA bisa diverifikasi di HP asli, bukan di test.
// Test memakai [FileVaultBackend].
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'gallery_store.dart' show PlatformDeleteDeclined;
import 'models.dart';
import 'vault_backend.dart';

class MediaStoreVaultBackend implements VaultBackend {
  static const MethodChannel _channel = MethodChannel('dn_galery/media');

  /// Mengambil folder dokumen aplikasi (path_provider). Bisa di-inject
  /// di test supaya tidak butuh JNI Android.
  final Future<Directory> Function() _documentsDir;

  MediaStoreVaultBackend({Future<Directory> Function()? documentsDir})
      : _documentsDir = documentsDir ?? getApplicationDocumentsDirectory;

  @override
  Future<void> init() async {
    // Path manifest tong sampah (penyimpanan privat). Kalau gagal
    // dihitung, bridge jatuh ke context.filesDir sendiri.
    String? manifestPath;
    try {
      final docs = await _documentsDir();
      manifestPath = p.join(docs.path, kTrashManifestFile);
    } catch (_) {}
    final args = <String, Object>{};
    if (manifestPath != null) args['trashManifestPath'] = manifestPath;
    try {
      await _channel.invokeMethod<void>('init', args);
    } catch (_) {
      // Init vault tidak boleh menggagalkan layar album: .nomedia
      // yang gagal dibuat pun aplikasi tetap jalan.
    }
    try {
      await purgeExpiredTrash();
    } catch (_) {}
  }

  @override
  Future<List<Album>> loadAlbums() async {
    final raw = await _channel.invokeMethod<String>('listVault');
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final albums = (decoded['albums'] as List<dynamic>? ?? [])
        .map((a) => _albumFromJson(a as Map<String, dynamic>))
        .toList();
    albums.sort((a, b) => a.name.compareTo(b.name));
    return albums;
  }

  Album _albumFromJson(Map<String, dynamic> json) {
    // Sabuk pengaman: .nomedia tidak pernah dihitung sebagai foto,
    // walau bridge lama/kotor sempat mengirimkannya di daftar foto.
    final photos = (json['photos'] as List<dynamic>? ?? [])
        .map((p) => PhotoItem.fromJson(p as Map<String, dynamic>))
        .where((p) => p.name != '.nomedia')
        .toList();
    photos.sort((a, b) => b.modified.compareTo(a.modified));
    return Album(name: json['name'] as String, photos: photos);
  }

  @override
  Future<List<TrashItem>> loadTrash() async {
    final raw = await _channel.invokeMethod<String>('listTrash');
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    final items = decoded
        .map((e) => TrashItem.fromJson(e as Map<String, dynamic>))
        .toList();
    items.sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    return items;
  }

  @override
  Future<void> createAlbum(String name) async {
    await _channel.invokeMethod<void>('createAlbum', {'name': name});
  }

  @override
  Future<void> renameAlbum(String oldName, String newName) async {
    await _channel.invokeMethod<void>('renameAlbum', {
      'oldName': oldName,
      'newName': newName,
    });
  }

  @override
  Future<void> deleteAlbum(String name) async {
    await _channel.invokeMethod<void>('deleteAlbum', {'name': name});
  }

  @override
  Future<List<PickedPhoto>> pickPhotos() async {
    final raw = await _channel.invokeMethod<List<dynamic>>('pickImages');
    if (raw == null) return [];
    return raw.map((e) {
      final item = e as Map<dynamic, dynamic>;
      return PickedPhoto(
        sourceUri: item['uri'] as String?,
        displayName: (item['displayName'] as String?) ?? 'foto.jpg',
      );
    }).toList();
  }

  @override
  Future<List<PhotoItem>> addPhotos(
    String album,
    List<PickedPhoto> picked,
  ) async {
    final uris = picked
        .map((p) => p.sourceUri)
        .whereType<String>()
        .toList();
    if (uris.isEmpty) return [];
    final raw = await _channel.invokeMethod<String>('addPhotos', {
      'album': album,
      'uris': uris,
    });
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => PhotoItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> deleteOriginals(List<String> sourceUris) async {
    if (sourceUris.isEmpty) return;
    try {
      await _channel.invokeMethod<void>('deleteOriginals', {
        'uris': sourceUris,
      });
    } on PlatformException catch (e) {
      if (e.code == 'DELETE_DECLINED') {
        throw const PlatformDeleteDeclined();
      }
      rethrow;
    }
  }

  @override
  Future<void> movePhoto(
    String fromAlbum,
    String photoName,
    String toAlbum,
  ) async {
    await _channel.invokeMethod<void>('movePhoto', {
      'fromAlbum': fromAlbum,
      'photoName': photoName,
      'toAlbum': toAlbum,
    });
  }

  @override
  Future<void> deletePhoto(String album, String photoName) async {
    await _channel.invokeMethod<void>('deletePhoto', {
      'album': album,
      'photoName': photoName,
    });
  }

  @override
  Future<void> restoreTrash(String trashId) async {
    await _channel.invokeMethod<void>('restoreTrash', {'id': trashId});
  }

  @override
  Future<void> deleteTrashForever(String trashId) async {
    await _channel.invokeMethod<void>('deleteTrashForever', {'id': trashId});
  }

  @override
  Future<void> emptyTrash() async {
    await _channel.invokeMethod<void>('emptyTrash');
  }

  @override
  Future<int> purgeExpiredTrash() async {
    final purged =
        await _channel.invokeMethod<int>('purgeExpiredTrash') ?? 0;
    return purged;
  }

  @override
  Future<String> exportBackup({String? album}) async {
    final path = await _channel.invokeMethod<String>('exportBackup', {
      'album': album,
    });
    if (path == null || path.isEmpty) {
      throw StateError('Backup gagal dibuat');
    }
    return path;
  }

  @override
  Future<BackupRestoreResult> importBackup(String zipPath) async {
    final raw = await _channel.invokeMethod<String>('importBackup', {
      'zipPath': zipPath,
    });
    if (raw == null || raw.isEmpty) {
      return const BackupRestoreResult(albums: 0, photos: 0);
    }
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return BackupRestoreResult(
      albums: (decoded['albums'] as num?)?.toInt() ?? 0,
      photos: (decoded['photos'] as num?)?.toInt() ?? 0,
    );
  }
}
