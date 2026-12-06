// Test MediaStoreVaultBackend: path manifest tong sampah (penyimpanan
// privat) dikirim ke bridge saat init, dan init tahan terhadap
// kegagalan bridge (.nomedia) — store tetap memuat album.
//
// Channel 'dn_galery/media' di-mock; folder dokumen di-inject lewat
// konstruktor supaya test tidak butuh JNI Android (path_provider
// versi ini memanggil Android lewat JNI, bukan MethodChannel).
// Operasi Kotlin bridge sendiri HANYA bisa diverifikasi di HP asli.
import 'dart:convert';
import 'dart:io';

import 'package:dn_galery/album_registry.dart';
import 'package:dn_galery/gallery_store.dart';
import 'package:dn_galery/media_store_backend.dart';
import 'package:dn_galery/models.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  late Directory docsDir;
  final mediaCalls = <MethodCall>[];
  var initShouldThrow = false;
  var createAlbumFolderShouldThrow = false;
  var safAlbumNames = <String>[];
  late String listVaultResponse;
  Map<dynamic, dynamic>? lastExportBackupArgs;
  Map<dynamic, dynamic>? lastRestoreToGalleryArgs;
  String restoreToGalleryResponse = '{"moved": 3, "failed": 1}';
  String importBackupResponse = '';
  late List<Map<String, String>> pickImagesResponse;
  late String listGalleryAlbumsResponse;
  var listGalleryAlbumsShouldDeny = false;
  late String importGalleryAlbumResponse;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dn_galery_ms_test');
    docsDir = Directory(p.join(tmp.path, 'docs'));
    await docsDir.create(recursive: true);
    mediaCalls.clear();
    initShouldThrow = false;
    createAlbumFolderShouldThrow = false;
    safAlbumNames = [];
    lastExportBackupArgs = null;
    lastRestoreToGalleryArgs = null;
    restoreToGalleryResponse = '{"moved": 3, "failed": 1}';
    importBackupResponse = '';
    pickImagesResponse = [
      {
        'uri': 'content://media/external/images/media/1',
        'displayName': 'a.jpg',
      },
      {
        'uri': 'content://media/external/images/media/2',
        'displayName': 'b.jpg',
      },
      {
        'uri': 'content://media/external/images/media/3',
        'displayName': 'c.jpg',
      },
    ];
    listGalleryAlbumsResponse = jsonEncode({
      'albums': [
        {
          'id': '123',
          'name': 'Liburan',
          'count': 42,
          'coverUri': 'content://media/external/images/media/99',
          'coverPath': '/storage/emulated/0/DCIM/Liburan/cover.jpg',
        },
        {
          'id': '456',
          'name': 'Keluarga',
          'count': 7,
          'coverUri': 'content://media/external/images/media/50',
          'coverPath': '',
        },
      ],
    });
    listGalleryAlbumsShouldDeny = false;
    importGalleryAlbumResponse = jsonEncode({
      'added': [
        {
          'name': 'a.jpg',
          'path': '/Pictures/DN Galery/Liburan/a.jpg',
          'sizeBytes': 10,
          'modified': 1700000000000,
        },
      ],
      'failed': 2,
      'sources': ['content://media/external/images/media/1'],
    });
    listVaultResponse = jsonEncode({
      'albums': [
        {
          'name': 'Liburan',
          'photos': [
            {
              'name': 'a.jpg',
              'path': '/Pictures/DN Galery/Liburan/a.jpg',
              'sizeBytes': 10,
              'modified': 1700000000000,
            },
          ],
        },
      ],
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dn_galery/media'),
      (MethodCall call) async {
        mediaCalls.add(call);
        switch (call.method) {
          case 'init':
            if (initShouldThrow) {
              throw PlatformException(
                code: 'GALERY_ERROR',
                message: 'Primary directory Pictures not allowed',
              );
            }
            return null;
          case 'listVault':
            return listVaultResponse;
          case 'listSafAlbums':
            return safAlbumNames;
          case 'listGalleryAlbums':
            if (listGalleryAlbumsShouldDeny) {
              throw PlatformException(
                code: 'PERMISSION_DENIED',
                message: 'Izin galeri diperlukan untuk melihat album',
              );
            }
            return listGalleryAlbumsResponse;
          case 'importGalleryAlbum':
            return importGalleryAlbumResponse;
          case 'listTrash':
            return '[]';
          case 'pickImages':
            return pickImagesResponse;
          case 'purgeExpiredTrash':
            return 0;
          case 'hasSafGrant':
            return true;
          case 'createAlbumFolder':
            if (createAlbumFolderShouldThrow) {
              throw PlatformException(
                code: 'GALERY_ERROR',
                message: 'Gagal membuat folder album',
              );
            }
            return false;
          case 'exportBackup':
            lastExportBackupArgs = call.arguments as Map<dynamic, dynamic>;
            return '/Download/DN-Galery-Backup.zip';
          case 'restoreToGallery':
            lastRestoreToGalleryArgs =
                call.arguments as Map<dynamic, dynamic>;
            return restoreToGalleryResponse;
          case 'importBackup':
            return importBackupResponse;
          default:
            return null;
        }
      },
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('dn_galery/media'), null);
    try {
      await tmp.delete(recursive: true);
    } catch (_) {}
  });

  MediaStoreVaultBackend makeBackend() => MediaStoreVaultBackend(
        documentsDir: () async => docsDir,
      );

  test('init mengirim path trash.json privat ke bridge', () async {
    final backend = makeBackend();
    await backend.init();
    final initCall = mediaCalls.firstWhere((c) => c.method == 'init');
    final args = initCall.arguments as Map<dynamic, dynamic>;
    expect(args['trashManifestPath'], p.join(docsDir.path, 'trash.json'));
  });

  test('init tahan bila bridge gagal: album tetap dimuat', () async {
    initShouldThrow = true;
    final store = GalleryStore(makeBackend());
    await store.init();
    expect(store.albums.length, 1);
    expect(store.albums.first.name, 'Liburan');
    expect(store.albums.first.count, 1);
    expect(store.lastError, isNull);
  });

  test('buat album berhasil tanpa izin SAF dan tanpa .nomedia', () async {
    // Folder SAF gagal dibuat (tanpa izin) — album tetap tercatat di
    // registry dan muncul dengan 0 foto. Inilah perilaku baru setelah
    // trik .nomedia lewat Images terbukti gagal di HP user.
    createAlbumFolderShouldThrow = true;
    final store = GalleryStore(makeBackend());
    await store.init();
    expect(await store.createAlbum('Baru'), isTrue);
    expect(store.albumByName('Baru'), isNotNull);
    expect(store.albumByName('Baru')!.count, 0);
    expect(store.lastError, isNull);
    // Registry mencatat nama album.
    final registryFile = File(p.join(docsDir.path, kAlbumRegistryFile));
    expect(await registryFile.exists(), isTrue);
    final saved =
        jsonDecode(await registryFile.readAsString()) as Map<String, dynamic>;
    expect((saved['albums'] as List).cast<String>(), contains('Baru'));
  });

  test('daftar album menggabungkan registry + MediaStore + SAF, dedup',
      () async {
    // MediaStore menemukan Liburan (1 foto); SAF menemukan folder
    // "Keluarga" (belum ada foto, belum di registry); registry sudah
    // berisi "Liburan" + "Kosong".
    safAlbumNames = ['Keluarga'];
    final backend = makeBackend();
    await backend.init();
    final registry = AlbumRegistry(
      File(p.join(docsDir.path, kAlbumRegistryFile)),
    );
    await registry.add('Liburan');
    await registry.add('Kosong');
    final store = GalleryStore(backend);
    await store.init();
    expect(
      store.albums.map((a) => a.name).toList(),
      ['Keluarga', 'Kosong', 'Liburan'],
    );
    expect(store.albumByName('Liburan')!.count, 1);
    expect(store.albumByName('Keluarga')!.count, 0);
    expect(store.albumByName('Kosong')!.count, 0);
    // Nama dari discovery ikut tercatat di registry.
    expect(
      await registry.load(),
      containsAll(['Keluarga', 'Kosong', 'Liburan']),
    );
  });

  test('ganti nama & hapus album memperbarui registry', () async {
    final store = GalleryStore(makeBackend());
    await store.init();
    expect(await store.createAlbum('Lama'), isTrue);
    expect(await store.renameAlbum('Lama', 'Baru'), isTrue);
    expect(store.albumByName('Lama'), isNull);
    expect(store.albumByName('Baru'), isNotNull);
    await store.deleteAlbum('Baru');
    expect(store.albumByName('Baru'), isNull);
    final registry = AlbumRegistry(
      File(p.join(docsDir.path, kAlbumRegistryFile)),
    );
    expect(await registry.load(), isNot(contains('Lama')));
    expect(await registry.load(), isNot(contains('Baru')));
  });

  test('export semua album mengirim daftar gabungan ke bridge', () async {
    final backend = makeBackend();
    final store = GalleryStore(backend);
    await store.init();
    expect(await store.createAlbum('Kosong'), isTrue);
    await backend.exportBackup();
    expect(lastExportBackupArgs, isNotNull);
    final albums = (lastExportBackupArgs!['albums'] as List)
        .map((e) => e.toString())
        .toList();
    expect(albums, containsAll(['Kosong', 'Liburan']));
  });

  test('restore mencatat album yang kembali ke registry', () async {
    importBackupResponse = jsonEncode({
      'albums': 2,
      'photos': 3,
      'names': ['Liburan', 'Keluarga'],
    });
    final backend = makeBackend();
    final store = GalleryStore(backend);
    await store.init();
    final result = await backend.importBackup('/Download/backup.zip');
    expect(result.albums, 2);
    expect(result.photos, 3);
    final registry = AlbumRegistry(
      File(p.join(docsDir.path, kAlbumRegistryFile)),
    );
    expect(
      await registry.load(),
      containsAll(['Liburan', 'Keluarga']),
    );
  });

  test('restoreToGallery mengurai moved/failed + mengirim nama foto',
      () async {
    final backend = makeBackend();
    final result = await backend.restoreToGallery(
      'Liburan',
      photoNames: ['a.jpg'],
    );
    expect(result.moved, 3);
    expect(result.failed, 1);
    expect(lastRestoreToGalleryArgs?['album'], 'Liburan');
    expect(lastRestoreToGalleryArgs?['photoNames'], ['a.jpg']);
  });

  test('restore satu album penuh menghapus album dari registry', () async {
    restoreToGalleryResponse = '{"moved": 1, "failed": 0}';
    final backend = makeBackend();
    final store = GalleryStore(backend);
    await store.init();
    final registry = AlbumRegistry(
      File(p.join(docsDir.path, kAlbumRegistryFile)),
    );
    // Liburan tercatat di registry dari discovery saat init.
    expect(await registry.load(), contains('Liburan'));
    // Setelah restore, bridge tidak lagi menemukan album itu di
    // vault (fotonya sudah pindah) — mock ikut mencerminkannya
    // supaya refresh() tidak mencatatnya lagi ke registry.
    listVaultResponse = jsonEncode({'albums': []});
    await store.restoreAlbumToGallery('Liburan');
    expect(await registry.load(), isNot(contains('Liburan')));
  });

  test('restore sebagian tidak menghapus album dari registry', () async {
    restoreToGalleryResponse = '{"moved": 1, "failed": 0}';
    final backend = makeBackend();
    final store = GalleryStore(backend);
    await store.init();
    await store.restorePhotosToGallery('Liburan', ['a.jpg']);
    final registry = AlbumRegistry(
      File(p.join(docsDir.path, kAlbumRegistryFile)),
    );
    expect(await registry.load(), contains('Liburan'));
  });

  test('album kosong tetap muncul di daftar dengan 0 foto', () async {
    listVaultResponse = jsonEncode({
      'albums': [
        {'name': 'Kosong', 'photos': []},
        {
          'name': 'Liburan',
          'photos': [
            {
              'name': 'a.jpg',
              'path': '/Pictures/DN Galery/Liburan/a.jpg',
              'sizeBytes': 10,
              'modified': 1700000000000,
            },
          ],
        },
      ],
    });
    final store = GalleryStore(makeBackend());
    await store.init();
    expect(store.albums.length, 2);
    expect(store.albumByName('Kosong'), isNotNull);
    expect(store.albumByName('Kosong')!.count, 0);
    expect(store.albumByName('Liburan')!.count, 1);
  });

  test('.nomedia tidak pernah muncul sebagai foto', () async {
    listVaultResponse = jsonEncode({
      'albums': [
        {
          'name': 'Liburan',
          'photos': [
            {
              'name': '.nomedia',
              'path': '/Pictures/DN Galery/Liburan/.nomedia',
              'sizeBytes': 0,
              'modified': 1700000000000,
            },
            {
              'name': 'a.jpg',
              'path': '/Pictures/DN Galery/Liburan/a.jpg',
              'sizeBytes': 10,
              'modified': 1700000000000,
            },
          ],
        },
      ],
    });
    final store = GalleryStore(makeBackend());
    await store.init();
    final album = store.albumByName('Liburan')!;
    expect(album.count, 1);
    expect(album.photos.first.name, 'a.jpg');
  });

  // Catatan: perilaku lama "gagal buat album dilaporkan" sudah TIDAK
  // berlaku — sejak trik .nomedia lewat Images terbukti gagal di HP
  // user, createAlbum tidak pernah gagal karena folder/.nomedia
  // (lihat tes 'buat album berhasil tanpa izin SAF dan tanpa
  // .nomedia' di atas). Registry adalah sumber kebenarannya.

  test('listGalleryAlbums mengurai nama/jumlah/cover album galeri',
      () async {
    // Bridge mengembalikan bucket MediaStore (vault sudah dikecualikan
    // di sisi Kotlin); sisi Dart hanya mengurai JSON-nya.
    final backend = makeBackend();
    final albums = await backend.listGalleryAlbums();
    expect(albums.length, 2);
    expect(albums.first.id, '123');
    expect(albums.first.name, 'Liburan');
    expect(albums.first.count, 42);
    expect(
      albums.first.coverUri,
      'content://media/external/images/media/99',
    );
    expect(
      albums.first.coverPath,
      '/storage/emulated/0/DCIM/Liburan/cover.jpg',
    );
    expect(albums[1].name, 'Keluarga');
    expect(albums[1].count, 7);
    expect(albums[1].coverPath, '');
  });

  test('listGalleryAlbums kosong bila tidak ada album di galeri', () async {
    listGalleryAlbumsResponse = jsonEncode({'albums': []});
    final backend = makeBackend();
    expect(await backend.listGalleryAlbums(), isEmpty);
  });

  test('listGalleryAlbums meneruskan penolakan izin ke UI', () async {
    listGalleryAlbumsShouldDeny = true;
    final backend = makeBackend();
    expect(
      () => backend.listGalleryAlbums(),
      throwsA(
        isA<PlatformException>().having(
          (e) => e.code,
          'code',
          'PERMISSION_DENIED',
        ),
      ),
    );
  });

  test('importGalleryAlbum mengurai hasil salin + gagal + sumber', () async {
    final backend = makeBackend();
    final result = await backend.importGalleryAlbum('123', 'Liburan');
    expect(result.added.length, 1);
    expect(result.added.first.name, 'a.jpg');
    expect(result.failed, 2);
    // Hanya foto yang berhasil disalin yang boleh dihapus aslinya.
    expect(
      result.copiedSourceUris,
      ['content://media/external/images/media/1'],
    );
  });

  test('pickPhotos mengurai banyak foto sekaligus dari bridge', () async {
    // Kontrak channel pickImages -> [{uri, displayName}] tidak berubah
    // saat picker beralih ke Android Photo Picker; sisi Dart hanya
    // mengurai daftarnya. Launcher native sendiri tidak bisa dites di
    // VM (tanpa perangkat Android) — buktinya wajib di HP asli.
    final backend = makeBackend();
    final picked = await backend.pickPhotos();
    expect(picked.length, 3);
    expect(
      picked.map((p) => p.displayName).toList(),
      ['a.jpg', 'b.jpg', 'c.jpg'],
    );
    expect(
      picked.map((p) => p.sourceUri).toList(),
      [
        'content://media/external/images/media/1',
        'content://media/external/images/media/2',
        'content://media/external/images/media/3',
      ],
    );
  });

  test('pickPhotos kosong bila user membatalkan pemilihan', () async {
    pickImagesResponse = [];
    final backend = makeBackend();
    expect(await backend.pickPhotos(), isEmpty);
  });

  test('skema JSON manifest tong sampah round-trip di lokasi privat',
      () async {
    final file = File(p.join(docsDir.path, kTrashManifestFile));
    final items = [
      TrashItem(
        id: '1_x.jpg',
        name: 'x.jpg',
        originalAlbum: 'Liburan',
        path: '/Pictures/DN Galery/.trash/Liburan/x.jpg',
        sizeBytes: 123,
        deletedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      ),
    ];
    await file.writeAsString(
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
    final decoded = (jsonDecode(await file.readAsString()) as List)
        .map((e) => TrashItem.fromJson(e as Map<String, dynamic>))
        .toList();
    expect(decoded.length, 1);
    expect(decoded.first.id, '1_x.jpg');
    expect(decoded.first.originalAlbum, 'Liburan');
    expect(decoded.first.path, '/Pictures/DN Galery/.trash/Liburan/x.jpg');
    expect(decoded.first.sizeBytes, 123);
    expect(
      decoded.first.deletedAt.millisecondsSinceEpoch,
      1700000000000,
    );
  });
}
