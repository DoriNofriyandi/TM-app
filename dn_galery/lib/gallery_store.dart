// Store utama DN Galery: memegang daftar album + tong sampah dan
// mengoordinasikan alur pindah (pilih foto -> salin ke album -> hapus
// yang asli dari galeri).
//
// Semua operasi file didelegasikan ke [VaultBackend] sehingga logika
// yang sama jalan di test (FileVaultBackend) dan di perangkat
// (MediaStoreVaultBackend).
import 'package:flutter/foundation.dart';

import 'models.dart';
import 'saf_setup.dart';
import 'vault_backend.dart';

/// Format ukuran file gaya iOS ("1,2 MB", "850 KB").
String formatSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  final mb = bytes / (1024 * 1024);
  final text = mb >= 10
      ? mb.toStringAsFixed(0)
      : mb.toStringAsFixed(1).replaceAll('.', ',');
  return '$text MB';
}

/// Hasil alur pindah foto dari galeri ke album.
class MoveResult {
  final int added;
  final int originalsDeleted;
  final bool originalsDeleteDeclined;

  const MoveResult({
    required this.added,
    required this.originalsDeleted,
    required this.originalsDeleteDeclined,
  });
}

class GalleryStore extends ChangeNotifier {
  final VaultBackend backend;

  GalleryStore(this.backend);

  List<Album> albums = [];
  List<TrashItem> trash = [];
  bool isLoading = false;
  String? lastError;

  int get totalPhotos => albums.fold(0, (sum, a) => sum + a.count);

  int get totalBytes => albums.fold(0, (sum, a) => sum + a.totalBytes);

  /// Setup SAF (sembunyikan foto dari galeri sistem). Null di backend
  /// yang tidak mendukung SAF (mis. FileVaultBackend di test/desktop).
  SafSetup? get safSetup => backend.safSetup;

  /// Kartu setup SAF tampil bila belum ada izin dan user belum menekan
  /// "Nanti saja". Kartu tidak pernah memblokir aplikasi.
  bool get safCardVisible =>
      safSetup != null && !safSetup!.isGranted && !safSetup!.isDismissed;

  /// Buka picker folder SAF. True bila user memberi izin.
  Future<bool> requestSafGrant() async {
    final setup = safSetup;
    if (setup == null) return false;
    final granted = await setup.requestGrant();
    if (granted) await refresh();
    notifyListeners();
    return granted;
  }

  /// Sembunyikan kartu setup ("Nanti saja").
  Future<void> dismissSafSetup() async {
    await safSetup?.dismiss();
    notifyListeners();
  }

  /// Tampilkan lagi kartu setup (dari menu •••).
  Future<void> reopenSafSetup() async {
    await safSetup?.reopen();
    notifyListeners();
  }

  Album? albumByName(String name) {
    for (final a in albums) {
      if (a.name == name) return a;
    }
    return null;
  }

  Future<void> init() async {
    isLoading = true;
    notifyListeners();
    try {
      await backend.init();
      await refresh();
    } catch (e) {
      lastError = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    albums = await backend.loadAlbums();
    trash = await backend.loadTrash();
    notifyListeners();
  }

  Future<bool> createAlbum(String rawName) async {
    final name = sanitizeAlbumName(rawName);
    if (albumByName(name) != null) {
      lastError = 'Album "$name" sudah ada';
      notifyListeners();
      return false;
    }
    try {
      await backend.createAlbum(name);
      await refresh();
      return true;
    } catch (e) {
      lastError = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> renameAlbum(String oldName, String rawNewName) async {
    final newName = sanitizeAlbumName(rawNewName);
    if (newName == oldName) return true;
    if (albumByName(newName) != null) {
      lastError = 'Album "$newName" sudah ada';
      notifyListeners();
      return false;
    }
    try {
      await backend.renameAlbum(oldName, newName);
      await refresh();
      return true;
    } catch (e) {
      lastError = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteAlbum(String name) async {
    await backend.deleteAlbum(name);
    await refresh();
  }

  /// Alur pindah: foto sudah dipilih, salin ke album lalu hapus yang
  /// asli dari galeri. Dialog konfirmasi ditampilkan UI sebelum
  /// memanggil ini.
  Future<MoveResult> movePickedPhotos(
    String album,
    List<PickedPhoto> picked,
  ) async {
    final added = await backend.addPhotos(album, picked);
    var declined = false;
    var deleted = 0;
    final uris =
        picked.map((p) => p.sourceUri).whereType<String>().toList();
    if (uris.isNotEmpty) {
      try {
        await backend.deleteOriginals(uris);
        deleted = uris.length;
      } on PlatformDeleteDeclined {
        // User menolak dialog persetujuan sistem Android — foto sudah
        // tersalin ke album, yang asli tetap di galeri.
        declined = true;
      } catch (_) {
        declined = true;
      }
    }
    await refresh();
    return MoveResult(
      added: added.length,
      originalsDeleted: deleted,
      originalsDeleteDeclined: declined,
    );
  }

  Future<void> movePhoto(
    String fromAlbum,
    String photoName,
    String toAlbum,
  ) async {
    await backend.movePhoto(fromAlbum, photoName, toAlbum);
    await refresh();
  }

  Future<void> deletePhoto(String album, String photoName) async {
    await backend.deletePhoto(album, photoName);
    await refresh();
  }

  Future<void> restoreTrash(String trashId) async {
    await backend.restoreTrash(trashId);
    await refresh();
  }

  Future<void> deleteTrashForever(String trashId) async {
    await backend.deleteTrashForever(trashId);
    await refresh();
  }

  Future<void> emptyTrash() async {
    await backend.emptyTrash();
    await refresh();
  }

  Future<String> exportBackup({String? album}) async {
    final path = await backend.exportBackup(album: album);
    return path;
  }

  Future<BackupRestoreResult> importBackup(String zipPath) async {
    final result = await backend.importBackup(zipPath);
    await refresh();
    return result;
  }
}

/// Dilempar backend perangkat bila user menolak dialog persetujuan
/// hapus sistem Android (MediaStore.createDeleteRequest).
class PlatformDeleteDeclined implements Exception {
  final String message;
  const PlatformDeleteDeclined([this.message = 'Penghapusan ditolak']);

  @override
  String toString() => message;
}
