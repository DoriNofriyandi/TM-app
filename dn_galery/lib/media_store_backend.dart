// Backend vault berbasis MediaStore Android.
//
// Android 11+ melarang tulis langsung (dart:io) ke folder publik, jadi
// semua operasi file vault di perangkat berjalan lewat channel native
// 'dn_galery/media' (MainActivity + GalleryBridge di Kotlin):
//  - folder vault = Pictures/DN Galery/ (folder publik, bukan
//    penyimpanan privat aplikasi — foto selamat dari uninstall)
//  - album kosong dicatat di registry `albums.json` (penyimpanan
//    privat, ditulis sisi Dart) — MediaStore tidak mengenal folder
//    sebelum ada foto di dalamnya. Daftar album = gabungan registry +
//    discovery MediaStore + daftar folder SAF.
//  - .nomedia supaya galeri sistem tidak menampilkan foto-foto ini
//    HANYA dibuat lewat SAF (Storage Access Framework): user memilih
//    folder Pictures/DN Galery sekali saja, lalu file .nomedia dibuat
//    sebagai file sungguhan lewat DocumentFile. Trik lama (insert
//    MediaStore.Images untuk .nomedia) TERBUKTI GAGAL di HP user
//    (2026-12-06, build 002330a) dan sudah dihapus total — jangan
//    pernah mengembalikannya. Tanpa izin SAF, aplikasi tetap jalan
//    penuh; foto hanya mungkin terlihat di galeri sistem.
//  - manifest trash.json tinggal di penyimpanan privat aplikasi
//    (path_provider getApplicationDocumentsDirectory, dikirim ke
//    bridge saat init) — BUKAN di vault, karena MediaStore.Files
//    menolak RELATIVE_PATH Pictures
//  - hapus foto asli dari galeri lewat MediaStore.createDeleteRequest
//    (dialog persetujuan sistem Android)
//
// Init vault tidak boleh menggagalkan layar album.
//
// Operasi ini HANYA bisa diverifikasi di HP asli, bukan di test.
// Test memakai [FileVaultBackend].
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'album_registry.dart';
import 'gallery_store.dart' show PlatformDeleteDeclined;
import 'models.dart';
import 'saf_setup.dart';
import 'vault_backend.dart';

class MediaStoreVaultBackend implements VaultBackend {
  static const MethodChannel _channel = MethodChannel('dn_galery/media');

  /// Mengambil folder dokumen aplikasi (path_provider). Bisa di-inject
  /// di test supaya tidak butuh JNI Android.
  final Future<Directory> Function() _documentsDir;

  MediaStoreVaultBackend({Future<Directory> Function()? documentsDir})
      : _documentsDir = documentsDir ?? getApplicationDocumentsDirectory;

  AlbumRegistry? _registry;
  SafSetup? _saf;

  @override
  SafSetup? get safSetup => _saf;

  Future<AlbumRegistry> _albumRegistry() async {
    if (_registry == null) {
      final docs = await _documentsDir();
      _registry = AlbumRegistry(File(p.join(docs.path, kAlbumRegistryFile)));
    }
    return _registry!;
  }

  @override
  Future<void> init() async {
    // Path manifest tong sampah (penyimpanan privat). Kalau gagal
    // dihitung, bridge jatuh ke context.filesDir sendiri.
    String? manifestPath;
    Directory? docs;
    try {
      docs = await _documentsDir();
      manifestPath = p.join(docs.path, kTrashManifestFile);
    } catch (_) {}
    if (docs != null) {
      _registry = AlbumRegistry(File(p.join(docs.path, kAlbumRegistryFile)));
      _saf = SafSetup(documentsDir: _documentsDir);
      await _saf!.load();
    }
    final args = <String, Object>{};
    if (manifestPath != null) args['trashManifestPath'] = manifestPath;
    if (_saf != null && _saf!.isGranted) {
      args['safGrantUri'] = _saf!.grantedUri!;
    }
    try {
      await _channel.invokeMethod<void>('init', args);
    } catch (_) {
      // Init vault tidak boleh menggagalkan layar album.
    }
    // Bila izin SAF tersimpan sudah dicabut di pengaturan sistem,
    // hapus simpanannya supaya kartu setup muncul lagi.
    try {
      await _saf?.syncWithBridge();
    } catch (_) {}
    try {
      await purgeExpiredTrash();
    } catch (_) {}
  }

  @override
  Future<List<Album>> loadAlbums() async {
    final raw = await _channel.invokeMethod<String>('listVault');
    final mediaAlbums = <Album>[];
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      mediaAlbums.addAll(
        (decoded['albums'] as List<dynamic>? ?? [])
            .map((a) => _albumFromJson(a as Map<String, dynamic>)),
      );
    }
    // (c) daftar folder SAF — folder yang ada fisiknya tapi belum
    // tercatat di registry maupun MediaStore.
    final safNames = <String>[];
    try {
      final rawSaf = await _channel.invokeMethod<List<dynamic>>(
        'listSafAlbums',
      );
      if (rawSaf != null) {
        safNames.addAll(rawSaf.map((e) => e.toString()));
      }
    } catch (_) {}
    // (a) registry album kosong.
    List<String> registryNames = [];
    AlbumRegistry? registry;
    try {
      registry = await _albumRegistry();
      registryNames = await registry.load();
    } catch (_) {}
    // Gabung (dedup per nama yang sudah dibersihkan), foto dari
    // MediaStore diutamakan; nama yang hanya ada di registry/SAF
    // muncul sebagai album kosong. Nama yang ditemukan MediaStore/SAF
    // dicatat ke registry supaya folder berisi foto selalu tercatat.
    final byName = <String, Album>{};
    for (final album in mediaAlbums) {
      byName[sanitizeAlbumName(album.name)] = album;
    }
    for (final name in [...registryNames, ...safNames]) {
      final clean = sanitizeAlbumName(name);
      byName.putIfAbsent(clean, () => Album(name: clean, photos: []));
    }
    final discovered = [
      ...mediaAlbums.map((a) => a.name),
      ...safNames,
    ];
    try {
      await registry?.merge(discovered);
    } catch (_) {}
    final albums = byName.values.toList();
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
    // Sumber kebenaran album kosong adalah registry (file lokal) —
    // TIDAK PERNAH gagal karena .nomedia. Folder fisik + .nomedia
    // dibuat bridge via SAF bila ada izin; tanpa izin, folder
    // terbentuk saat foto pertama ditambahkan.
    final clean = sanitizeAlbumName(name);
    try {
      await (await _albumRegistry()).add(clean);
    } catch (_) {}
    try {
      await _channel.invokeMethod<bool>('createAlbumFolder', {
        'name': clean,
      });
    } catch (_) {}
  }

  @override
  Future<void> renameAlbum(String oldName, String newName) async {
    await _channel.invokeMethod<void>('renameAlbum', {
      'oldName': oldName,
      'newName': newName,
    });
    try {
      await (await _albumRegistry()).rename(oldName, newName);
    } catch (_) {}
  }

  @override
  Future<void> deleteAlbum(String name) async {
    await _channel.invokeMethod<void>('deleteAlbum', {'name': name});
    try {
      await (await _albumRegistry()).remove(name);
    } catch (_) {}
  }

  @override
  Future<List<GalleryAlbum>> listGalleryAlbums() async {
    try {
      final raw = await _channel.invokeMethod<String>('listGalleryAlbums');
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return (decoded['albums'] as List<dynamic>? ?? [])
          .map((e) => GalleryAlbum.fromJson(e as Map<String, dynamic>))
          .toList();
    } on PlatformException catch (e) {
      // Izin ditolak harus sampai ke UI ("Izin galeri diperlukan...").
      if (e.code == 'PERMISSION_DENIED') rethrow;
      return [];
    } catch (_) {
      return [];
    }
  }

  @override
  Future<AlbumImportResult> importGalleryAlbum(
    String bucketId,
    String album,
  ) async {
    final raw = await _channel.invokeMethod<String>('importGalleryAlbum', {
      'bucketId': bucketId,
      'album': album,
    });
    if (raw == null || raw.isEmpty) {
      return const AlbumImportResult(
        added: [],
        failed: 0,
        copiedSourceUris: [],
      );
    }
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final added = (decoded['added'] as List<dynamic>? ?? [])
        .map((e) => PhotoItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final sources = (decoded['sources'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
    return AlbumImportResult(
      added: added,
      failed: (decoded['failed'] as num?)?.toInt() ?? 0,
      copiedSourceUris: sources,
    );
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
  Future<GalleryRestoreResult> restoreToGallery(
    String album, {
    List<String>? photoNames,
  }) async {
    final args = <String, Object>{'album': album};
    if (photoNames != null) args['photoNames'] = photoNames;
    final raw = await _channel.invokeMethod<String>(
      'restoreToGallery',
      args,
    );
    var moved = 0;
    var failed = 0;
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      moved = (decoded['moved'] as num?)?.toInt() ?? 0;
      failed = (decoded['failed'] as num?)?.toInt() ?? 0;
    }
    // Restore penuh yang berhasil semua: album hilang dari DN Galery
    // — keluarkan dari registry supaya tidak muncul lagi sebagai
    // album kosong.
    if (photoNames == null && failed == 0) {
      try {
        await (await _albumRegistry()).remove(album);
      } catch (_) {}
    }
    return GalleryRestoreResult(moved: moved, failed: failed);
  }

  @override
  Future<void> deletePhoto(String album, String photoName) async {
    await _channel.invokeMethod<void>('deletePhoto', {
      'album': album,
      'photoName': photoName,
    });
  }

  @override
  Future<PhotoItem> writePhoto(
    String album,
    String name,
    List<int> bytes,
  ) async {
    final raw = await _channel.invokeMethod<String>('writeEditedPhoto', {
      'album': album,
      'name': name,
      'bytes': Uint8List.fromList(bytes),
    });
    if (raw == null || raw.isEmpty) {
      throw StateError('Gagal menyimpan foto hasil edit');
    }
    return PhotoItem.fromJson(jsonDecode(raw) as Map<String, dynamic>);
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
    // Ekspor semua album: kirim daftar gabungan nama album supaya
    // album kosong (registry saja) ikut tercatat di manifest ZIP.
    final args = <String, Object>{};
    if (album != null) args['album'] = album;
    if (album == null) {
      final albums = await loadAlbums();
      args['albums'] = albums.map((a) => a.name).toList();
    }
    final path = await _channel.invokeMethod<String>('exportBackup', args);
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
    // Album yang kembali dicatat ke registry supaya album kosong pun
    // tetap muncul setelah restore.
    final names = decoded['names'] as List<dynamic>?;
    if (names != null && names.isNotEmpty) {
      try {
        await (await _albumRegistry()).addAll(
          names.map((e) => e.toString()),
        );
      } catch (_) {}
    }
    return BackupRestoreResult(
      albums: (decoded['albums'] as num?)?.toInt() ?? 0,
      photos: (decoded['photos'] as num?)?.toInt() ?? 0,
    );
  }
}
