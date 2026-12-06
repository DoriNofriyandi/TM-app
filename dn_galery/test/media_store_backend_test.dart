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
  String importBackupResponse = '';

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dn_galery_ms_test');
    docsDir = Directory(p.join(tmp.path, 'docs'));
    await docsDir.create(recursive: true);
    mediaCalls.clear();
    initShouldThrow = false;
    createAlbumFolderShouldThrow = false;
    safAlbumNames = [];
    lastExportBackupArgs = null;
    importBackupResponse = '';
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
          case 'listTrash':
            return '[]';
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
