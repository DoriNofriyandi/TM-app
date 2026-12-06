// Test album store DN Galery: buat/ganti nama/hapus album, pindah foto
// antar album, tong sampah (pulih + purge 30 hari), dan path folder.
import 'dart:convert';
import 'dart:io';

import 'package:dn_galery/gallery_store.dart';
import 'package:dn_galery/models.dart';
import 'package:dn_galery/vault_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// PNG 1x1 transparan (bytes foto palsu untuk test).
final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

List<int> _photoBytes(int seed) =>
    [..._pngBytes, seed, seed + 1, seed + 2];

Future<(Directory, FileVaultBackend, GalleryStore)> _makeStore() async {
  final tmp = await Directory.systemTemp.createTemp('dn_galery_test');
  final root = Directory(p.join(tmp.path, 'Pictures', 'DN Galery'));
  final backend = FileVaultBackend(root, backupDir: Directory(p.join(tmp.path, 'backup')));
  final store = GalleryStore(backend);
  await store.init();
  return (tmp, backend, store);
}

void main() {
  group('sanitizeAlbumName', () {
    test('karakter terlarang diganti spasi', () {
      expect(sanitizeAlbumName('Liburan: Bali/2026'), 'Liburan Bali 2026');
      expect(sanitizeAlbumName('  Keluarga  '), 'Keluarga');
      expect(sanitizeAlbumName(''), 'Album');
      expect(sanitizeAlbumName('.trash'), 'Album');
    });
  });

  group('album store', () {
    late Directory tmp;
    late FileVaultBackend backend;
    late GalleryStore store;

    setUp(() async {
      (tmp, backend, store) = await _makeStore();
    });

    tearDown(() async {
      try {
        await tmp.delete(recursive: true);
      } catch (_) {}
    });

    test('path folder album + .nomedia dibuat saat init', () async {
      expect(await backend.root.exists(), isTrue);
      expect(await File(p.join(backend.root.path, '.nomedia')).exists(), isTrue);
      expect(await backend.trashDir.exists(), isTrue);
    });

    test('buat album: folder muncul di Pictures/DN Galery/<Nama>', () async {
      expect(await store.createAlbum('Liburan'), isTrue);
      final dir = Directory(p.join(backend.root.path, 'Liburan'));
      expect(await dir.exists(), isTrue);
      expect(await File(p.join(dir.path, '.nomedia')).exists(), isTrue);
      expect(store.albums.map((a) => a.name), contains('Liburan'));
    });

    test('buat album duplikat ditolak', () async {
      expect(await store.createAlbum('Liburan'), isTrue);
      expect(await store.createAlbum('Liburan'), isFalse);
    });

    test('album kosong tetap muncul di daftar dengan 0 foto', () async {
      expect(await store.createAlbum('Liburan'), isTrue);
      await store.refresh();
      final album = store.albumByName('Liburan');
      expect(album, isNotNull);
      expect(album!.count, 0);
      expect(album.totalBytes, 0);
    });

    test('ganti nama album: folder ikut pindah', () async {
      await store.createAlbum('Lama');
      await backend.addPhotos('Lama', [
        PickedPhoto(displayName: 'a.jpg', bytes: _photoBytes(1)),
      ]);
      expect(await store.renameAlbum('Lama', 'Baru'), isTrue);
      expect(
        await Directory(p.join(backend.root.path, 'Baru')).exists(),
        isTrue,
      );
      expect(
        await Directory(p.join(backend.root.path, 'Lama')).exists(),
        isFalse,
      );
      expect(store.albums.first.photos.length, 1);
    });

    test('ganti nama ke nama yang sudah ada ditolak', () async {
      await store.createAlbum('A');
      await store.createAlbum('B');
      expect(await store.renameAlbum('A', 'B'), isFalse);
    });

    test('tambah foto lalu pindah antar album', () async {
      await store.createAlbum('A');
      await store.createAlbum('B');
      final added = await backend.addPhotos('A', [
        PickedPhoto(displayName: 'foto1.jpg', bytes: _photoBytes(10)),
        PickedPhoto(displayName: 'foto2.jpg', bytes: _photoBytes(20)),
      ]);
      expect(added.length, 2);
      await store.refresh();
      expect(store.albumByName('A')!.count, 2);

      await store.movePhoto('A', 'foto1.jpg', 'B');
      expect(store.albumByName('A')!.count, 1);
      expect(store.albumByName('B')!.count, 1);
      expect(
        await File(p.join(backend.root.path, 'B', 'foto1.jpg')).exists(),
        isTrue,
      );
    });

    test('.nomedia dan file non-foto tidak muncul sebagai foto', () async {
      await store.createAlbum('A');
      await backend.addPhotos('A', [
        PickedPhoto(displayName: 'a.jpg', bytes: _photoBytes(1)),
      ]);
      // File .nomedia sudah dibuat otomatis di folder album; tambah
      // juga file non-foto. Keduanya harus tetap tidak terhitung.
      expect(
        await File(p.join(backend.root.path, 'A', '.nomedia')).exists(),
        isTrue,
      );
      await File(p.join(backend.root.path, 'A', 'catatan.txt'))
          .writeAsString('bukan foto');
      await store.refresh();
      expect(store.albumByName('A')!.count, 1);
      expect(store.albumByName('A')!.photos.first.name, 'a.jpg');
    });

    test('nama file duplikat di album yang sama diberi nomor', () async {
      await store.createAlbum('A');
      await backend.addPhotos('A', [
        PickedPhoto(displayName: 'foto.jpg', bytes: _photoBytes(1)),
        PickedPhoto(displayName: 'foto.jpg', bytes: _photoBytes(2)),
      ]);
      await store.refresh();
      final names =
          store.albumByName('A')!.photos.map((e) => e.name).toList();
      expect(names, contains('foto.jpg'));
      expect(names, contains('foto (2).jpg'));
    });

    test('hapus album: foto masuk tong sampah, bisa dipulihkan', () async {
      await store.createAlbum('Liburan');
      await backend.addPhotos('Liburan', [
        PickedPhoto(displayName: 'pantai.jpg', bytes: _photoBytes(5)),
      ]);
      await store.refresh();
      await store.deleteAlbum('Liburan');
      expect(store.albums, isEmpty);
      expect(store.trash.length, 1);
      expect(store.trash.first.originalAlbum, 'Liburan');

      await store.restoreTrash(store.trash.first.id);
      expect(store.albums.length, 1);
      expect(store.albumByName('Liburan')!.count, 1);
      expect(store.trash, isEmpty);
    });

    test('hapus foto ke tong sampah lalu hapus permanen', () async {
      await store.createAlbum('A');
      await backend.addPhotos('A', [
        PickedPhoto(displayName: 'x.jpg', bytes: _photoBytes(7)),
      ]);
      await store.refresh();
      await store.deletePhoto('A', 'x.jpg');
      expect(store.albumByName('A')!.count, 0);
      expect(store.trash.length, 1);
      final id = store.trash.first.id;
      await store.deleteTrashForever(id);
      expect(store.trash, isEmpty);
      expect(
        await File(p.join(backend.trashDir.path, 'A', 'x.jpg')).exists(),
        isFalse,
      );
    });

    test('ganti nama album ikut mengubah originalAlbum di tong sampah',
        () async {
      await store.createAlbum('Lama');
      await backend.addPhotos('Lama', [
        PickedPhoto(displayName: 'x.jpg', bytes: _photoBytes(7)),
      ]);
      await store.refresh();
      await store.deletePhoto('Lama', 'x.jpg');
      await store.renameAlbum('Lama', 'Baru');
      await store.refresh();
      expect(store.trash.first.originalAlbum, 'Baru');
      await store.restoreTrash(store.trash.first.id);
      expect(store.albumByName('Baru')!.count, 1);
    });

    test('purge: item tong sampah >30 hari dibersihkan otomatis', () async {
      await store.createAlbum('A');
      await backend.addPhotos('A', [
        PickedPhoto(displayName: 'tua.jpg', bytes: _photoBytes(9)),
        PickedPhoto(displayName: 'baru.jpg', bytes: _photoBytes(10)),
      ]);
      await store.refresh();
      await store.deletePhoto('A', 'tua.jpg');
      await store.deletePhoto('A', 'baru.jpg');
      expect(store.trash.length, 2);

      // Mundurkan deletedAt item pertama jadi 31 hari lalu.
      final manifestFile = backend.trashManifestFile;
      final items = (jsonDecode(await manifestFile.readAsString()) as List)
          .map((e) => TrashItem.fromJson(e as Map<String, dynamic>))
          .toList();
      final old = items.first;
      final edited = [
        TrashItem(
          id: old.id,
          name: old.name,
          originalAlbum: old.originalAlbum,
          path: old.path,
          sizeBytes: old.sizeBytes,
          deletedAt: DateTime.now().subtract(const Duration(days: 31)),
        ),
        items[1],
      ];
      await manifestFile.writeAsString(
        jsonEncode(edited.map((e) => e.toJson()).toList()),
      );

      final purged = await backend.purgeExpiredTrash();
      expect(purged, 1);
      await store.refresh();
      expect(store.trash.length, 1);
      expect(
        await File(p.join(backend.trashDir.path, 'A', 'tua.jpg')).exists(),
        isFalse,
      );
      expect(
        await File(p.join(backend.trashDir.path, 'A', 'baru.jpg')).exists(),
        isTrue,
      );
    });

    test('info album: jumlah foto + total ukuran', () async {
      await store.createAlbum('A');
      final bytes1 = _photoBytes(1);
      final bytes2 = _photoBytes(2);
      await backend.addPhotos('A', [
        PickedPhoto(displayName: 'a.jpg', bytes: bytes1),
        PickedPhoto(displayName: 'b.jpg', bytes: bytes2),
      ]);
      await store.refresh();
      final album = store.albumByName('A')!;
      expect(album.count, 2);
      expect(album.totalBytes, bytes1.length + bytes2.length);
      expect(formatSize(1536), '2 KB');
      expect(formatSize(2 * 1024 * 1024), '2,0 MB');
    });
  });
}
