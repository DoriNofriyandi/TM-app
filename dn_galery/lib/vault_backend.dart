// Backend vault DN Galery: semua operasi file album, foto, tong sampah,
// backup ZIP dan restore.
//
// Dua implementasi:
//  - [FileVaultBackend]: dart:io biasa — dipakai di test dan di platform
//    non-Android. Root vault = folder yang diberikan (di test: temp dir).
//  - [MediaStoreVaultBackend] (media_store_backend.dart): operasi yang
//    sama lewat MediaStore Android — dipakai di perangkat, karena
//    Android 11+ melarang tulis langsung ke folder publik via File API.
//
// Format ZIP backup (dipakai kedua backend, jadi saling tukar):
//   <Nama Album>/<nama file foto...>   (satu entri per foto)
//   albums.json                        ({"albums": ["A", "B"], ...})
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

import 'models.dart';
import 'saf_setup.dart';

/// Ekstensi file yang dianggap foto.
const _imageExtensions = <String>{
  'jpg',
  'jpeg',
  'png',
  'webp',
  'gif',
  'heic',
  'heif',
  'bmp',
};

/// Bersihkan nama album supaya aman dipakai sebagai nama folder.
String sanitizeAlbumName(String raw) {
  var name = raw.trim();
  name = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').trim();
  name = name.replaceAll(RegExp(r'\s+'), ' ');
  if (name.isEmpty || name == '.trash') return 'Album';
  if (name.startsWith('.')) name = 'Album $name';
  if (name.length > 60) name = name.substring(0, 60).trim();
  return name;
}

/// Bersihkan nama file foto (tanpa mengubah ekstensinya).
String sanitizeFileName(String raw) {
  var name = raw.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  if (name.isEmpty) return 'foto.jpg';
  return name;
}

abstract class VaultBackend {
  /// Setup SAF (sembunyikan foto dari galeri sistem). Null di backend
  /// yang tidak mendukung SAF (mis. FileVaultBackend di test/desktop).
  SafSetup? get safSetup => null;

  Future<void> init();

  Future<List<Album>> loadAlbums();

  Future<List<TrashItem>> loadTrash();

  Future<void> createAlbum(String name);

  Future<void> renameAlbum(String oldName, String newName);

  /// Hapus album: semua fotonya masuk tong sampah aplikasi.
  Future<void> deleteAlbum(String name);

  /// Buka photo picker sistem. Hanya di perangkat (MediaStore backend).
  Future<List<PickedPhoto>> pickPhotos();

  /// Daftar album di galeri HP (MediaStore bucket, lengkap dengan
  /// jumlah foto + cover). Hanya di perangkat (MediaStore backend);
  /// butuh izin baca galeri — bila izin ditolak, lempar
  /// PlatformException code PERMISSION_DENIED.
  Future<List<GalleryAlbum>> listGalleryAlbums();

  /// Salin SEMUA foto dari satu album galeri (BUCKET_ID) ke album
  /// tujuan. Hanya di perangkat (MediaStore backend).
  Future<AlbumImportResult> importGalleryAlbum(
    String bucketId,
    String album,
  );

  /// Salin foto-foto pilihan ke album tujuan. Mengembalikan foto yang
  /// berhasil ditambahkan.
  Future<List<PhotoItem>> addPhotos(
    String album,
    List<PickedPhoto> picked,
  );

  /// Hapus foto asli dari galeri (MediaStore). Hanya di perangkat.
  Future<void> deleteOriginals(List<String> sourceUris);

  Future<void> movePhoto(String fromAlbum, String photoName, String toAlbum);

  /// Kembalikan foto ke galeri sistem ("Tampilkan ke Galeri
  /// Sistem"): pindahkan foto dari album vault ke `Pictures/<album>`
  /// sehingga muncul lagi di galeri HP. [photoNames] = null berarti
  /// SEMUA foto di album; bila diisi, hanya foto-foto itu yang
  /// dipindah. Foto yang gagal tetap di DN Galery.
  Future<GalleryRestoreResult> restoreToGallery(
    String album, {
    List<String>? photoNames,
  });

  /// Hapus foto ke tong sampah aplikasi (bisa dikembalikan 30 hari).
  Future<void> deletePhoto(String album, String photoName);

  /// Tulis foto hasil edit ("Hapus Tulisan") ke album dengan nama
  /// yang diminta. Dipakai SETELAH foto asli masuk tong sampah
  /// ([deletePhoto]) — nama jadi kosong, jadi tidak ada tabrakan.
  /// Mengembalikan foto yang berhasil ditulis.
  Future<PhotoItem> writePhoto(
    String album,
    String name,
    List<int> bytes,
  );

  Future<void> restoreTrash(String trashId);

  Future<void> deleteTrashForever(String trashId);

  Future<void> emptyTrash();

  /// Hapus item tong sampah yang sudah lewat 30 hari.
  /// Mengembalikan jumlah item yang dibersihkan.
  Future<int> purgeExpiredTrash();

  /// Ekspor semua album (atau satu album) jadi satu file ZIP.
  /// Mengembalikan path file ZIP yang dihasilkan.
  Future<String> exportBackup({String? album});

  /// Restore dari file ZIP backup. Mengembalikan jumlah album & foto
  /// yang kembali.
  Future<BackupRestoreResult> importBackup(String zipPath);
}

/// Implementasi vault berbasis dart:io — dipakai di test dan platform
/// non-Android. Di perangkat Android, gantinya adalah
/// [MediaStoreVaultBackend] yang menulis lewat MediaStore.
class FileVaultBackend implements VaultBackend {
  final Directory root;

  /// Folder tujuan file ZIP backup (bawaan: folder induk vault).
  final Directory backupDir;

  FileVaultBackend(this.root, {Directory? backupDir})
      : backupDir = backupDir ?? root.parent;

  @override
  SafSetup? get safSetup => null; // Desktop/test: tanpa SAF.

  Directory get trashDir => Directory(p.join(root.path, '.trash'));

  File get trashManifestFile => File(p.join(root.path, kTrashManifestFile));

  Directory albumDir(String name) =>
      Directory(p.join(root.path, sanitizeAlbumName(name)));

  @override
  Future<void> init() async {
    await root.create(recursive: true);
    await _ensureNomedia(root);
    await trashDir.create(recursive: true);
    await _ensureNomedia(trashDir);
    await purgeExpiredTrash();
  }

  Future<void> _ensureNomedia(Directory dir) async {
    final nomedia = File(p.join(dir.path, '.nomedia'));
    if (!await nomedia.exists()) {
      await nomedia.writeAsString('');
    }
  }

  List<String> _listAlbumNames() {
    if (!root.existsSync()) return [];
    final names = <String>[];
    for (final entry in root.listSync()) {
      if (entry is Directory) {
        final name = p.basename(entry.path);
        if (name == '.trash') continue;
        if (name.startsWith('.')) continue;
        names.add(name);
      }
    }
    names.sort();
    return names;
  }

  String _uniqueDirName(String base) {
    var candidate = base;
    var n = 2;
    while (Directory(p.join(root.path, candidate)).existsSync()) {
      candidate = '$base ($n)';
      n++;
    }
    return candidate;
  }

  String _uniqueFileName(Directory dir, String base) {
    final ext = p.extension(base);
    final stem = p.basenameWithoutExtension(base);
    var candidate = base;
    var n = 2;
    while (File(p.join(dir.path, candidate)).existsSync()) {
      candidate = '$stem ($n)$ext';
      n++;
    }
    return candidate;
  }

  static bool isImageFile(String path) {
    final ext = p.extension(path).replaceFirst('.', '').toLowerCase();
    return _imageExtensions.contains(ext);
  }

  List<PhotoItem> _readPhotos(Directory dir) {
    if (!dir.existsSync()) return [];
    final photos = <PhotoItem>[];
    for (final entry in dir.listSync()) {
      if (entry is! File) continue;
      if (!isImageFile(entry.path)) continue;
      final stat = entry.statSync();
      photos.add(PhotoItem(
        name: p.basename(entry.path),
        path: entry.path,
        sizeBytes: stat.size,
        modified: stat.modified,
      ));
    }
    photos.sort((a, b) => b.modified.compareTo(a.modified));
    return photos;
  }

  @override
  Future<List<Album>> loadAlbums() async {
    final albums = <Album>[];
    for (final name in _listAlbumNames()) {
      albums.add(Album(name: name, photos: _readPhotos(albumDir(name))));
    }
    return albums;
  }

  // ------------------------------------------------------------------
  // Tong sampah (manifest trash.json di root vault)
  // ------------------------------------------------------------------

  Future<List<TrashItem>> _readTrashManifest() async {
    final file = trashManifestFile;
    if (!await file.exists()) return [];
    try {
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => TrashItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeTrashManifest(List<TrashItem> items) async {
    final raw = jsonEncode(items.map((e) => e.toJson()).toList());
    await trashManifestFile.writeAsString(raw);
  }

  Future<TrashItem> _moveToTrash({
    required String name,
    required String originalAlbum,
    required File file,
    required int sizeBytes,
    required DateTime modified,
  }) async {
    final deletedAt = DateTime.now();
    final destDir =
        Directory(p.join(trashDir.path, sanitizeAlbumName(originalAlbum)));
    await destDir.create(recursive: true);
    final destName = _uniqueFileName(destDir, sanitizeFileName(name));
    final destPath = p.join(destDir.path, destName);
    await file.rename(destPath);
    final items = await _readTrashManifest();
    var id = '${deletedAt.millisecondsSinceEpoch}_$destName';
    var n = 2;
    while (items.any((e) => e.id == id)) {
      id = '${deletedAt.millisecondsSinceEpoch}_${n}_$destName';
      n++;
    }
    final item = TrashItem(
      id: id,
      name: destName,
      originalAlbum: originalAlbum,
      path: destPath,
      sizeBytes: sizeBytes,
      deletedAt: deletedAt,
    );
    items.add(item);
    await _writeTrashManifest(items);
    return item;
  }

  @override
  Future<List<TrashItem>> loadTrash() async {
    final items = await _readTrashManifest();
    final alive = <TrashItem>[];
    var changed = false;
    for (final item in items) {
      if (await File(item.path).exists()) {
        alive.add(item);
      } else {
        changed = true;
      }
    }
    if (changed) await _writeTrashManifest(alive);
    alive.sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    return alive;
  }

  @override
  Future<int> purgeExpiredTrash() async {
    final items = await _readTrashManifest();
    final kept = <TrashItem>[];
    var purged = 0;
    for (final item in items) {
      if (item.isExpired) {
        try {
          await File(item.path).delete();
        } catch (_) {}
        purged++;
      } else {
        kept.add(item);
      }
    }
    if (purged > 0) await _writeTrashManifest(kept);
    return purged;
  }

  // ------------------------------------------------------------------
  // Album
  // ------------------------------------------------------------------

  @override
  Future<void> createAlbum(String name) async {
    final clean = _uniqueDirName(sanitizeAlbumName(name));
    final dir = Directory(p.join(root.path, clean));
    await dir.create(recursive: true);
    await _ensureNomedia(dir);
  }

  @override
  Future<void> renameAlbum(String oldName, String newName) async {
    final oldDir = albumDir(oldName);
    if (!await oldDir.exists()) {
      throw StateError('Album tidak ditemukan: $oldName');
    }
    final clean = sanitizeAlbumName(newName);
    if (clean == oldName) return;
    var target = clean;
    var n = 2;
    while (Directory(p.join(root.path, target)).existsSync() &&
        target != oldName) {
      target = '$clean ($n)';
      n++;
    }
    await oldDir.rename(p.join(root.path, target));
    // Entri tong sampah yang berasal dari album lama ikut ganti nama
    // supaya restore kembali ke album yang sudah diganti namanya.
    final items = await _readTrashManifest();
    var changed = false;
    final updated = items.map((e) {
      if (e.originalAlbum == oldName) {
        changed = true;
        return TrashItem(
          id: e.id,
          name: e.name,
          originalAlbum: target,
          path: e.path,
          sizeBytes: e.sizeBytes,
          deletedAt: e.deletedAt,
        );
      }
      return e;
    }).toList();
    if (changed) await _writeTrashManifest(updated);
  }

  @override
  Future<void> deleteAlbum(String name) async {
    final dir = albumDir(name);
    if (!await dir.exists()) return;
    final photos = _readPhotos(dir);
    for (final photo in photos) {
      await _moveToTrash(
        name: photo.name,
        originalAlbum: name,
        file: File(photo.path),
        sizeBytes: photo.sizeBytes,
        modified: photo.modified,
      );
    }
    await dir.delete(recursive: true);
  }

  // ------------------------------------------------------------------
  // Foto
  // ------------------------------------------------------------------

  @override
  Future<List<PickedPhoto>> pickPhotos() {
    throw UnsupportedError('pickPhotos hanya tersedia di perangkat Android');
  }

  @override
  Future<List<GalleryAlbum>> listGalleryAlbums() async => [];

  @override
  Future<AlbumImportResult> importGalleryAlbum(
    String bucketId,
    String album,
  ) async =>
      const AlbumImportResult(added: [], failed: 0, copiedSourceUris: []);

  @override
  Future<List<PhotoItem>> addPhotos(
    String album,
    List<PickedPhoto> picked,
  ) async {
    final dir = albumDir(album);
    await dir.create(recursive: true);
    await _ensureNomedia(dir);
    final added = <PhotoItem>[];
    for (final item in picked) {
      final bytes = item.bytes;
      if (bytes == null) continue;
      final name = _uniqueFileName(dir, sanitizeFileName(item.displayName));
      final file = File(p.join(dir.path, name));
      await file.writeAsBytes(bytes);
      final stat = await file.stat();
      added.add(PhotoItem(
        name: name,
        path: file.path,
        sizeBytes: stat.size,
        modified: stat.modified,
      ));
    }
    return added;
  }

  @override
  Future<void> deleteOriginals(List<String> sourceUris) async {
    // Backend file tidak punya "galeri asli" untuk dihapus.
  }

  @override
  Future<void> movePhoto(
    String fromAlbum,
    String photoName,
    String toAlbum,
  ) async {
    final src = File(p.join(albumDir(fromAlbum).path, photoName));
    if (!await src.exists()) {
      throw StateError('Foto tidak ditemukan: $photoName');
    }
    final destDir = albumDir(toAlbum);
    await destDir.create(recursive: true);
    await _ensureNomedia(destDir);
    final destName = _uniqueFileName(destDir, photoName);
    await src.rename(p.join(destDir.path, destName));
  }

  @override
  Future<GalleryRestoreResult> restoreToGallery(
    String album, {
    List<String>? photoNames,
  }) async {
    // Fallback file (test/desktop): tidak ada "galeri sistem", jadi
    // foto dipindah ke folder Pictures/<album> di sebelah vault —
    // cerminan persis perilaku perangkat (`Pictures/<album>`).
    final clean = sanitizeAlbumName(album);
    final srcDir = albumDir(clean);
    final destDir = Directory(p.join(root.parent.path, clean));
    final wanted = photoNames?.toSet();
    final photos = _readPhotos(srcDir)
        .where((p) => wanted == null || wanted.contains(p.name))
        .toList();
    var moved = 0;
    var failed = 0;
    for (final photo in photos) {
      try {
        await destDir.create(recursive: true);
        final destName = _uniqueFileName(destDir, photo.name);
        await File(photo.path).rename(p.join(destDir.path, destName));
        moved++;
      } catch (_) {
        failed++;
      }
    }
    // Restore penuh yang berhasil semua: folder album yang kosong
    // ikut dihapus supaya album hilang dari daftar (sama seperti
    // perangkat: bridge menghapus folder SAF-nya). Isi yang tersisa
    // hanya .nomedia — hapus rekursif.
    if (wanted == null && failed == 0) {
      try {
        if (await srcDir.exists()) {
          await srcDir.delete(recursive: true);
        }
      } catch (_) {}
    }
    return GalleryRestoreResult(moved: moved, failed: failed);
  }

  @override
  Future<void> deletePhoto(String album, String photoName) async {
    final file = File(p.join(albumDir(album).path, photoName));
    if (!await file.exists()) return;
    final stat = await file.stat();
    await _moveToTrash(
      name: photoName,
      originalAlbum: album,
      file: file,
      sizeBytes: stat.size,
      modified: stat.modified,
    );
  }

  @override
  Future<PhotoItem> writePhoto(
    String album,
    String name,
    List<int> bytes,
  ) async {
    final dir = albumDir(album);
    await dir.create(recursive: true);
    await _ensureNomedia(dir);
    final clean = sanitizeFileName(name);
    final file = File(p.join(dir.path, clean));
    await file.writeAsBytes(bytes);
    final stat = await file.stat();
    return PhotoItem(
      name: clean,
      path: file.path,
      sizeBytes: stat.size,
      modified: stat.modified,
    );
  }

  @override
  Future<void> restoreTrash(String trashId) async {
    final items = await _readTrashManifest();
    final item = items.where((e) => e.id == trashId).firstOrNull;
    if (item == null) throw StateError('Item tong sampah tidak ditemukan');
    final file = File(item.path);
    if (!await file.exists()) {
      throw StateError('File tong sampah sudah tidak ada');
    }
    final destDir = albumDir(item.originalAlbum);
    await destDir.create(recursive: true);
    await _ensureNomedia(destDir);
    final destName = _uniqueFileName(destDir, item.name);
    await file.rename(p.join(destDir.path, destName));
    items.removeWhere((e) => e.id == trashId);
    await _writeTrashManifest(items);
  }

  @override
  Future<void> deleteTrashForever(String trashId) async {
    final items = await _readTrashManifest();
    final item = items.where((e) => e.id == trashId).firstOrNull;
    if (item != null) {
      try {
        await File(item.path).delete();
      } catch (_) {}
      items.removeWhere((e) => e.id == trashId);
      await _writeTrashManifest(items);
    }
  }

  @override
  Future<void> emptyTrash() async {
    final items = await _readTrashManifest();
    for (final item in items) {
      try {
        await File(item.path).delete();
      } catch (_) {}
    }
    await _writeTrashManifest([]);
    // Bersihkan subfolder album yang sudah kosong di .trash.
    if (await trashDir.exists()) {
      for (final entry in trashDir.listSync()) {
        if (entry is Directory) {
          try {
            if (entry.listSync().isEmpty) await entry.delete();
          } catch (_) {}
        }
      }
    }
  }

  // ------------------------------------------------------------------
  // Backup ZIP / restore
  // ------------------------------------------------------------------

  String _backupFileName(String? album) {
    final now = DateTime.now();
    final stamp = '${now.year}${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}-'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}';
    final suffix = album == null ? '' : '-${sanitizeAlbumName(album)}';
    return 'DN-Galery-Backup-$stamp$suffix.zip';
  }

  /// Bangun arsip ZIP (bytes) dari album-album yang diminta.
  Future<Uint8List> buildBackupArchive({String? album}) async {
    final albums = await loadAlbums();
    final selected = album == null
        ? albums
        : albums.where((a) => a.name == album).toList();
    final archive = Archive();
    for (final a in selected) {
      for (final photo in a.photos) {
        final bytes = await File(photo.path).readAsBytes();
        archive.addFile(ArchiveFile(
          '${a.name}/${photo.name}',
          bytes.length,
          bytes,
        ));
      }
    }
    final manifest = jsonEncode({
      'app': 'DN Galery',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'albums': selected.map((a) => a.name).toList(),
    });
    final manifestBytes = utf8.encode(manifest);
    archive.addFile(ArchiveFile(
      kBackupManifestFile,
      manifestBytes.length,
      manifestBytes,
    ));
    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  @override
  Future<String> exportBackup({String? album}) async {
    final bytes = await buildBackupArchive(album: album);
    await backupDir.create(recursive: true);
    final file = File(p.join(backupDir.path, _backupFileName(album)));
    await file.writeAsBytes(bytes);
    return file.path;
  }

  @override
  Future<BackupRestoreResult> importBackup(String zipPath) async {
    final bytes = await File(zipPath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    var albumsRestored = 0;
    var photosRestored = 0;
    final seenAlbums = <String>{};
    // Manifest dulu supaya album kosong pun ikut kembali.
    for (final file in archive.files) {
      if (file.name == kBackupManifestFile && file.isFile) {
        try {
          final manifest =
              jsonDecode(utf8.decode(file.content as List<int>))
                  as Map<String, dynamic>;
          final names = (manifest['albums'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [];
          for (final name in names) {
            final dir = albumDir(name);
            if (!await dir.exists()) {
              await dir.create(recursive: true);
              albumsRestored++;
            }
            seenAlbums.add(sanitizeAlbumName(name));
          }
        } catch (_) {}
      }
    }
    for (final file in archive.files) {
      if (!file.isFile) continue;
      if (file.name == kBackupManifestFile) continue;
      final parts = file.name.split('/');
      if (parts.length < 2) continue;
      final albumName = sanitizeAlbumName(parts[0]);
      final fileName = sanitizeFileName(parts.sublist(1).join('_'));
      if (!isImageFile(fileName)) continue;
      final dir = albumDir(albumName);
      await dir.create(recursive: true);
      await _ensureNomedia(dir);
      final destName = _uniqueFileName(dir, fileName);
      await File(p.join(dir.path, destName))
          .writeAsBytes(file.content as List<int>);
      photosRestored++;
      if (seenAlbums.add(albumName)) albumsRestored++;
    }
    return BackupRestoreResult(
      albums: albumsRestored,
      photos: photosRestored,
    );
  }
}
