// Model data DN Galery: album, foto, dan item tong sampah.
//
// Penyimpanan: folder publik Pictures/DN Galery/<Nama Album>/ + file
// .nomedia — foto selamat walau aplikasi di-uninstall.

/// Satu foto di dalam album.
class PhotoItem {
  final String name;
  final String path;
  final int sizeBytes;
  final DateTime modified;

  const PhotoItem({
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.modified,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'path': path,
        'sizeBytes': sizeBytes,
        'modified': modified.millisecondsSinceEpoch,
      };

  factory PhotoItem.fromJson(Map<String, dynamic> json) => PhotoItem(
        name: json['name'] as String,
        path: json['path'] as String,
        sizeBytes: (json['sizeBytes'] as num).toInt(),
        modified: DateTime.fromMillisecondsSinceEpoch(
          (json['modified'] as num).toInt(),
        ),
      );
}

/// Satu album = satu folder di Pictures/DN Galery/.
class Album {
  final String name;
  final List<PhotoItem> photos;

  const Album({required this.name, required this.photos});

  int get count => photos.length;

  int get totalBytes => photos.fold(0, (sum, p) => sum + p.sizeBytes);

  PhotoItem? get cover => photos.isEmpty ? null : photos.first;
}

/// Satu foto yang sudah dihapus — disimpan 30 hari di tong sampah
/// aplikasi sebelum dihapus permanen.
class TrashItem {
  final String id;
  final String name;
  final String originalAlbum;
  final String path;
  final int sizeBytes;
  final DateTime deletedAt;

  const TrashItem({
    required this.id,
    required this.name,
    required this.originalAlbum,
    required this.path,
    required this.sizeBytes,
    required this.deletedAt,
  });

  /// Sisa hari sebelum dihapus permanen (0 bila sudah lewat).
  int get daysLeft {
    final left = 30 - DateTime.now().difference(deletedAt).inDays;
    return left < 0 ? 0 : left;
  }

  bool get isExpired => DateTime.now().difference(deletedAt).inDays >= 30;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'originalAlbum': originalAlbum,
        'path': path,
        'sizeBytes': sizeBytes,
        'deletedAt': deletedAt.millisecondsSinceEpoch,
      };

  factory TrashItem.fromJson(Map<String, dynamic> json) => TrashItem(
        id: json['id'] as String,
        name: json['name'] as String,
        originalAlbum: json['originalAlbum'] as String,
        path: json['path'] as String,
        sizeBytes: (json['sizeBytes'] as num).toInt(),
        deletedAt: DateTime.fromMillisecondsSinceEpoch(
          (json['deletedAt'] as num).toInt(),
        ),
      );
}

/// Foto yang dipilih dari galeri untuk dipindahkan.
/// Di perangkat: [sourceUri] adalah content:// URI dari photo picker.
/// Di test: [bytes] diisi langsung.
class PickedPhoto {
  final String? sourceUri;
  final String displayName;
  final List<int>? bytes;

  const PickedPhoto({this.sourceUri, required this.displayName, this.bytes});
}

/// Hasil restore dari file ZIP.
class BackupRestoreResult {
  final int albums;
  final int photos;

  const BackupRestoreResult({required this.albums, required this.photos});
}

/// Satu album di galeri HP (hasil query MediaStore bucket).
/// [id] = BUCKET_ID (unik walau dua folder beda jalur bernama sama),
/// [coverUri] = content URI foto terbaru di album itu,
/// [coverPath] = path file (kolom DATA) foto terbaru, bisa kosong.
class GalleryAlbum {
  final String id;
  final String name;
  final int count;
  final String coverUri;
  final String coverPath;

  const GalleryAlbum({
    required this.id,
    required this.name,
    required this.count,
    required this.coverUri,
    this.coverPath = '',
  });

  factory GalleryAlbum.fromJson(Map<String, dynamic> json) => GalleryAlbum(
        id: (json['id'] as Object?)?.toString() ?? '',
        name: (json['name'] as String?) ?? 'Album',
        count: (json['count'] as num?)?.toInt() ?? 0,
        coverUri: (json['coverUri'] as String?) ?? '',
        coverPath: (json['coverPath'] as String?) ?? '',
      );
}

/// Hasil impor satu album galeri: foto yang berhasil disalin,
/// jumlah yang gagal, dan URI sumber foto yang berhasil disalin
/// (dipakai untuk langkah hapus yang asli dari galeri).
class AlbumImportResult {
  final List<PhotoItem> added;
  final int failed;
  final List<String> copiedSourceUris;

  const AlbumImportResult({
    required this.added,
    required this.failed,
    required this.copiedSourceUris,
  });
}

/// Hasil "Tampilkan ke Galeri Sistem": foto yang berhasil dipindah
/// ke `Pictures/<album>` dan yang gagal (tetap di DN Galery).
class GalleryRestoreResult {
  final int moved;
  final int failed;

  const GalleryRestoreResult({required this.moved, required this.failed});
}

/// Hasil "Hapus Watermark Album": foto yang berhasil dihapus
/// watermark-nya dan yang gagal (foto asli tetap di album).
class EraseBatchResult {
  final int succeeded;
  final int failed;

  const EraseBatchResult({required this.succeeded, required this.failed});
}

/// Nama file manifest tong sampah di root vault.
const String kTrashManifestFile = 'trash.json';

/// Nama file registry album di penyimpanan privat aplikasi.
/// Sumber kebenaran album kosong: folder album tidak ada di MediaStore
/// sebelum ada foto di dalamnya, jadi nama album dicatat di sini.
/// Format: {"albums": ["Liburan", "Keluarga"]}.
const String kAlbumRegistryFile = 'albums.json';

/// Nama file urutan foto per album (mode "Susun") di penyimpanan
/// privat aplikasi. Format: {"Album A": ["foto1.jpg", "foto2.jpg"]}.
const String kPhotoOrderFile = 'photo_order.json';

/// Nama file status setup SAF di penyimpanan privat aplikasi.
/// Format: {"grantedUri": "content://...", "dismissed": false}.
const String kSafStateFile = 'saf_state.json';

/// Nama file manifest album di dalam ZIP backup.
const String kBackupManifestFile = 'albums.json';

/// Masa simpan tong sampah aplikasi (hari).
const int kTrashRetentionDays = 30;
