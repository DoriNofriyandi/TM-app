// Store utama DN Galery: memegang daftar album + tong sampah dan
// mengoordinasikan alur pindah (pilih foto -> salin ke album -> hapus
// yang asli dari galeri).
//
// Semua operasi file didelegasikan ke [VaultBackend] sehingga logika
// yang sama jalan di test (FileVaultBackend) dan di perangkat
// (MediaStoreVaultBackend).
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'erase_engine.dart';
import 'erase_mask.dart';
import 'models.dart';
import 'photo_order.dart';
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
  final int failed;
  final int originalsDeleted;
  final bool originalsDeleteDeclined;

  const MoveResult({
    required this.added,
    this.failed = 0,
    required this.originalsDeleted,
    required this.originalsDeleteDeclined,
  });
}

class GalleryStore extends ChangeNotifier {
  final VaultBackend backend;

  /// Urutan foto per album (mode "Susun"). Null = tanpa urutan
  /// tersimpan (mis. desktop/test tanpa file order) — foto tampil
  /// menurut tanggal seperti biasa.
  final PhotoOrder? photoOrder;

  GalleryStore(this.backend, {this.photoOrder});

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
    await _applyPhotoOrders();
    notifyListeners();
  }

  /// Terapkan urutan tersimpan (mode Susun) ke daftar album yang baru
  /// dimuat; kunci basi (foto sudah tidak ada) dibersihkan dari file.
  Future<void> _applyPhotoOrders() async {
    final order = photoOrder;
    if (order == null) return;
    final all = await order.loadAll();
    if (all.isEmpty) return;
    var changed = false;
    final reordered = <Album>[];
    for (final album in albums) {
      final cleanName = sanitizeAlbumName(album.name);
      final keys = all[cleanName];
      if (keys == null || keys.isEmpty) {
        reordered.add(album);
        continue;
      }
      // Kunci basi dibersihkan dengan Set nama foto (linear) — BUKAN
      // album.photos.any di dalam loop per kunci (kuadratik; album
      // 400 foto terasa lambat).
      final liveNames = album.photos.map((p) => p.name).toSet();
      final live = keys.where(liveNames.contains).toList();
      if (live.length != keys.length) {
        changed = true;
        all[cleanName] = live;
      }
      reordered.add(
        Album(
          name: album.name,
          photos: PhotoOrder.apply(album.photos, keys),
        ),
      );
    }
    albums = reordered;
    if (changed) await order.saveAll(all);
  }

  /// Simpan urutan foto satu album (mode Susun) dan terapkan langsung
  /// ke daftar di memori supaya UI berubah tanpa menunggu refresh.
  /// Daftar yang disimpan adalah urutan tampil penuh saat ini — foto
  /// yang sebelumnya belum diatur ikut tercatat pada posisinya.
  Future<void> setPhotoOrder(
    String album,
    List<String> orderedNames,
  ) async {
    final order = photoOrder;
    if (order == null) return;
    await order.save(album, orderedNames);
    final index = albums.indexWhere((a) => a.name == album);
    if (index >= 0) {
      albums[index] = Album(
        name: album,
        photos: PhotoOrder.apply(albums[index].photos, orderedNames),
      );
    }
    notifyListeners();
  }

  /// Pindahkan satu foto ke ujung album (pertama / terakhir).
  Future<void> movePhotoToEdge(
    String album,
    String photoName, {
    required bool toStart,
  }) async {
    final current = albumByName(album);
    if (current == null) return;
    final names = current.photos.map((p) => p.name).toList();
    if (!names.remove(photoName)) return;
    if (toStart) {
      names.insert(0, photoName);
    } else {
      names.add(photoName);
    }
    await setPhotoOrder(album, names);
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
      // Urutan foto ikut ganti nama album (sebelum refresh supaya
      // urutan langsung diterapkan ke nama baru).
      await photoOrder?.rename(oldName, newName);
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
    await photoOrder?.removeAlbum(name);
    await refresh();
  }

  /// Hapus foto asli dari galeri (dialog persetujuan sistem Android).
  /// Mengembalikan jumlah yang terhapus + apakah user menolak dialog.
  Future<({int deleted, bool declined})> _tryDeleteOriginals(
    List<String> uris,
  ) async {
    if (uris.isEmpty) return (deleted: 0, declined: false);
    try {
      await backend.deleteOriginals(uris);
      return (deleted: uris.length, declined: false);
    } on PlatformDeleteDeclined {
      // User menolak dialog persetujuan sistem Android — foto sudah
      // tersalin ke album, yang asli tetap di galeri.
      return (deleted: 0, declined: true);
    } catch (_) {
      return (deleted: 0, declined: true);
    }
  }

  /// Alur pindah: foto sudah dipilih, salin ke album lalu hapus yang
  /// asli dari galeri. Dialog konfirmasi ditampilkan UI sebelum
  /// memanggil ini.
  Future<MoveResult> movePickedPhotos(
    String album,
    List<PickedPhoto> picked,
  ) async {
    final added = await backend.addPhotos(album, picked);
    final uris =
        picked.map((p) => p.sourceUri).whereType<String>().toList();
    final deleted = await _tryDeleteOriginals(uris);
    await refresh();
    return MoveResult(
      added: added.length,
      originalsDeleted: deleted.deleted,
      originalsDeleteDeclined: deleted.declined,
    );
  }

  /// Daftar album di galeri HP (untuk alur "Pilih 1 album galeri").
  Future<List<GalleryAlbum>> listGalleryAlbums() =>
      backend.listGalleryAlbums();

  /// Alur impor satu album galeri: salin SEMUA fotonya ke album, lalu
  /// hapus yang asli dari galeri (langkah hapus sama seperti
  /// [movePickedPhotos] — hanya foto yang berhasil disalin yang
  /// dihapus aslinya).
  Future<MoveResult> moveGalleryAlbum(String bucketId, String album) async {
    final imported = await backend.importGalleryAlbum(bucketId, album);
    final deleted = await _tryDeleteOriginals(imported.copiedSourceUris);
    await refresh();
    return MoveResult(
      added: imported.added.length,
      failed: imported.failed,
      originalsDeleted: deleted.deleted,
      originalsDeleteDeclined: deleted.declined,
    );
  }

  Future<void> movePhoto(
    String fromAlbum,
    String photoName,
    String toAlbum,
  ) async {
    await backend.movePhoto(fromAlbum, photoName, toAlbum);
    // Di album baru foto tampil belum diatur (di akhir menurut
    // tanggal) — keluarkan dari urutan album lama.
    await photoOrder?.removePhoto(fromAlbum, photoName);
    await refresh();
  }

  Future<void> deletePhoto(String album, String photoName) async {
    await backend.deletePhoto(album, photoName);
    await photoOrder?.removePhoto(album, photoName);
    await refresh();
  }

  /// Kembalikan SEMUA foto satu album ke galeri sistem
  /// (`Pictures/<album>`). Sesudahnya album hilang dari DN Galery
  /// (registry dibersihkan backend; urutan dibersihkan di sini).
  Future<GalleryRestoreResult> restoreAlbumToGallery(String album) async {
    final result = await backend.restoreToGallery(album);
    await photoOrder?.removeAlbum(album);
    await refresh();
    return result;
  }

  /// Kembalikan foto-foto terpilih ke galeri sistem. Hanya foto itu
  /// yang keluar dari album; sisanya tetap di DN Galery.
  Future<GalleryRestoreResult> restorePhotosToGallery(
    String album,
    List<String> names,
  ) async {
    final result = await backend.restoreToGallery(
      album,
      photoNames: names,
    );
    await photoOrder?.removePhotos(album, names);
    await refresh();
    return result;
  }

  // ------------------------------------------------------------------
  // Hapus Tulisan (magic eraser, gratis, offline)
  // ------------------------------------------------------------------

  /// Ganti foto asli dengan hasil edit: foto asli masuk tong sampah
  /// dulu (bisa dikembalikan 30 hari), lalu hasil edit ditulis.
  /// Urutan foto dipertahankan bila namanya tidak berubah; bila
  /// berubah (konversi format, mis. WebP -> JPG), foto lama
  /// dikeluarkan dari urutan.
  Future<void> _replaceWithErased(
    String album,
    PhotoItem photo,
    EraseResult result,
  ) async {
    await backend.deletePhoto(album, photo.name);
    await backend.writePhoto(album, result.fileName, result.bytes);
    if (result.fileName != photo.name) {
      await photoOrder?.removePhoto(album, photo.name);
    }
  }

  /// Simpan byte foto hasil "Hapus Tulisan" (sudah di-inpaint di
  /// layar coret). Dipakai mode satu foto — refresh sekali.
  Future<bool> saveErasedPhoto(
    String album,
    PhotoItem photo,
    EraseResult result,
  ) async {
    try {
      await _replaceWithErased(album, photo, result);
      await refresh();
      return true;
    } catch (e) {
      lastError = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Hapus watermark satu foto (baca -> inpaint di isolate -> simpan).
  /// TANPA refresh — dipakai mode batch; pemanggil refresh sekali di
  /// akhir. Gagal (mis. HEIC) tidak melempar: foto asli dibiarkan
  /// utuh dan dihitung gagal.
  Future<bool> _eraseOnePhoto(
    String album,
    PhotoItem photo,
    EraseMask mask,
  ) async {
    try {
      final bytes = await File(photo.path).readAsBytes();
      final result = await EraseEngine.eraseInIsolate(
        bytes,
        photo.name,
        mask,
      );
      await _replaceWithErased(album, photo, result);
      return true;
    } catch (e) {
      lastError = e.toString();
      return false;
    }
  }

  /// Hapus watermark SELURUH foto satu album dengan masker yang sama
  /// (stempel kamera selalu di tempat yang sama). Satu foto diproses
  /// dalam satu waktu; [onProgress] dipanggil tiap foto selesai;
  /// [isCancelled] dicek di antara foto. Refresh sekali di akhir.
  Future<EraseBatchResult> eraseAlbumWatermarks(
    String album,
    EraseMask mask, {
    void Function(int done, int total, String name)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final current = albumByName(album);
    if (current == null) {
      return const EraseBatchResult(succeeded: 0, failed: 0);
    }
    final photos = List<PhotoItem>.from(current.photos);
    var succeeded = 0;
    var failed = 0;
    for (var i = 0; i < photos.length; i++) {
      if (isCancelled?.call() == true) break;
      final photo = photos[i];
      if (await _eraseOnePhoto(album, photo, mask)) {
        succeeded++;
      } else {
        failed++;
      }
      onProgress?.call(i + 1, photos.length, photo.name);
    }
    await refresh();
    return EraseBatchResult(succeeded: succeeded, failed: failed);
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
