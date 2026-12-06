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
  var createAlbumShouldThrow = false;
  late String listVaultResponse;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dn_galery_ms_test');
    docsDir = Directory(p.join(tmp.path, 'docs'));
    await docsDir.create(recursive: true);
    mediaCalls.clear();
    initShouldThrow = false;
    createAlbumShouldThrow = false;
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
          case 'listTrash':
            return '[]';
          case 'purgeExpiredTrash':
            return 0;
          case 'createAlbum':
            if (createAlbumShouldThrow) {
              throw PlatformException(
                code: 'GALERY_ERROR',
                message: 'Album tidak bisa dibuat di perangkat ini',
              );
            }
            return null;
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

  test('init tahan bila bridge gagal (simulasi .nomedia): album tetap dimuat',
      () async {
    initShouldThrow = true;
    final store = GalleryStore(makeBackend());
    await store.init();
    expect(store.albums.length, 1);
    expect(store.albums.first.name, 'Liburan');
    expect(store.albums.first.count, 1);
    expect(store.lastError, isNull);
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

  test('gagal buat album dilaporkan, bukan diam-diam sukses', () async {
    createAlbumShouldThrow = true;
    final store = GalleryStore(makeBackend());
    await store.init();
    expect(await store.createAlbum('Baru'), isFalse);
    expect(store.lastError, contains('Album tidak bisa dibuat'));
    expect(store.albumByName('Baru'), isNull);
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
