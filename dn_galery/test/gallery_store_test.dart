// Test album store DN Galery: buat/ganti nama/hapus album, pindah foto
// antar album, tong sampah (pulih + purge 30 hari), dan path folder.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dn_galery/erase_engine.dart';
import 'package:dn_galery/erase_mask.dart';
import 'package:dn_galery/gallery_store.dart';
import 'package:dn_galery/models.dart';
import 'package:dn_galery/photo_order.dart';
import 'package:dn_galery/vault_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

/// PNG 1x1 transparan (bytes foto palsu untuk test).
final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

List<int> _photoBytes(int seed) =>
    [..._pngBytes, seed, seed + 1, seed + 2];

Future<(Directory, FileVaultBackend, GalleryStore, PhotoOrder)>
    _makeStore() async {
  final tmp = await Directory.systemTemp.createTemp('dn_galery_test');
  final root = Directory(p.join(tmp.path, 'Pictures', 'DN Galery'));
  final backend = FileVaultBackend(root, backupDir: Directory(p.join(tmp.path, 'backup')));
  final order = PhotoOrder(File(p.join(tmp.path, kPhotoOrderFile)));
  final store = GalleryStore(backend, photoOrder: order);
  await store.init();
  return (tmp, backend, store, order);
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
      (tmp, backend, store, _) = await _makeStore();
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

    test('impor album galeri: fallback file tidak ada album galeri',
        () async {
      // FileVaultBackend (test/desktop) tidak punya galeri HP: daftar
      // kosong dan impor mengembalikan 0 tanpa throw. Alur asli
      // (MediaStore) hanya bisa dites di HP asli.
      expect(await store.listGalleryAlbums(), isEmpty);
      await store.createAlbum('Liburan');
      final result = await store.moveGalleryAlbum('123', 'Liburan');
      expect(result.added, 0);
      expect(result.failed, 0);
      expect(result.originalsDeleted, 0);
      expect(result.originalsDeleteDeclined, isFalse);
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

  group('urutan foto (mode Susun)', () {
    late Directory tmp;
    late GalleryStore store;
    late PhotoOrder order;

    setUp(() async {
      (tmp, _, store, order) = await _makeStore();
    });

    tearDown(() async {
      try {
        await tmp.delete(recursive: true);
      } catch (_) {}
    });

    Future<List<String>> addThree(String album) async {
      await store.createAlbum(album);
      await store.movePickedPhotos(album, [
        PickedPhoto(displayName: 'a.jpg', bytes: _photoBytes(1)),
        PickedPhoto(displayName: 'b.jpg', bytes: _photoBytes(2)),
        PickedPhoto(displayName: 'c.jpg', bytes: _photoBytes(3)),
      ]);
      return store
          .albumByName(album)!
          .photos
          .map((p) => p.name)
          .toList();
    }

    test('setPhotoOrder bertahan setelah refresh', () async {
      final names = await addThree('A');
      final reversed = names.reversed.toList();
      await store.setPhotoOrder('A', reversed);
      await store.refresh();
      expect(
        store.albumByName('A')!.photos.map((p) => p.name).toList(),
        reversed,
      );
      expect(await order.load('A'), reversed);
    });

    test('movePhotoToEdge: ke awal dan ke akhir', () async {
      final names = await addThree('A');
      final middle = names[1];
      await store.movePhotoToEdge('A', middle, toStart: true);
      expect(store.albumByName('A')!.photos.first.name, middle);
      await store.movePhotoToEdge('A', middle, toStart: false);
      expect(store.albumByName('A')!.photos.last.name, middle);
      await store.refresh();
      expect(store.albumByName('A')!.photos.last.name, middle);
    });

    test('foto baru tampil di akhir (belum diatur) sampai disusun',
        () async {
      final names = await addThree('A');
      final reversed = names.reversed.toList();
      await store.setPhotoOrder('A', reversed);
      await store.movePickedPhotos('A', [
        PickedPhoto(displayName: 'baru.jpg', bytes: _photoBytes(9)),
      ]);
      await store.refresh();
      final shown =
          store.albumByName('A')!.photos.map((p) => p.name).toList();
      expect(shown.sublist(0, 3), reversed);
      expect(shown.last, 'baru.jpg');
    });

    test('renameAlbum membawa urutan', () async {
      final names = await addThree('A');
      final reversed = names.reversed.toList();
      await store.setPhotoOrder('A', reversed);
      await store.renameAlbum('A', 'B');
      expect(
        store.albumByName('B')!.photos.map((p) => p.name).toList(),
        reversed,
      );
      expect(await order.load('B'), reversed);
      expect(await order.load('A'), isEmpty);
    });

    test('movePhoto menghapus dari urutan album lama', () async {
      final names = await addThree('A');
      await store.createAlbum('B');
      final reversed = names.reversed.toList();
      await store.setPhotoOrder('A', reversed);
      final moved = reversed.first;
      await store.movePhoto('A', moved, 'B');
      expect(await order.load('A'), isNot(contains(moved)));
      expect(
        store.albumByName('B')!.photos.map((p) => p.name).toList(),
        [moved],
      );
    });

    test('deletePhoto menghapus dari urutan', () async {
      final names = await addThree('A');
      final reversed = names.reversed.toList();
      await store.setPhotoOrder('A', reversed);
      await store.deletePhoto('A', reversed.first);
      expect(await order.load('A'), reversed.sublist(1));
    });

    test('kunci basi dibersihkan saat refresh', () async {
      final names = await addThree('A');
      await order.save('A', [...names, 'sudah-hilang.jpg']);
      await store.refresh();
      expect(await order.load('A'), names);
      expect(
        store.albumByName('A')!.photos.map((p) => p.name).toList(),
        names,
      );
    });
  });

  group('tampilkan ke galeri sistem (restore)', () {
    late Directory tmp;
    late GalleryStore store;
    late PhotoOrder order;

    setUp(() async {
      (tmp, _, store, order) = await _makeStore();
    });

    tearDown(() async {
      try {
        await tmp.delete(recursive: true);
      } catch (_) {}
    });

    Future<List<String>> addPhotos(String album, int count) async {
      await store.createAlbum(album);
      await store.movePickedPhotos(
        album,
        List.generate(
          count,
          (i) => PickedPhoto(
            displayName: 'foto${i.toString().padLeft(3, '0')}.jpg',
            bytes: _photoBytes(i + 1),
          ),
        ),
      );
      return store
          .albumByName(album)!
          .photos
          .map((p) => p.name)
          .toList();
    }

    test('restore foto terpilih: hanya foto itu yang keluar', () async {
      final names = await addPhotos('RPP A', 3);
      await store.setPhotoOrder('RPP A', names.reversed.toList());
      final picked = names.sublist(0, 2);
      final result =
          await store.restorePhotosToGallery('RPP A', picked);
      expect(result.moved, 2);
      expect(result.failed, 0);
      // Album tetap ada, tinggal 1 foto; urutan ter-prune.
      final album = store.albumByName('RPP A')!;
      expect(album.count, 1);
      expect(album.photos.first.name, names[2]);
      expect(await order.load('RPP A'), [names[2]]);
      // Foto yang dipindah ada di Pictures/<album> (fallback file).
      for (final name in picked) {
        expect(
          await File(p.join(tmp.path, 'Pictures', 'RPP A', name)).exists(),
          isTrue,
        );
      }
    });

    test('restore satu album penuh: album hilang dari DN Galery',
        () async {
      final names = await addPhotos('RPP A', 3);
      await store.setPhotoOrder('RPP A', names);
      final result = await store.restoreAlbumToGallery('RPP A');
      expect(result.moved, 3);
      expect(result.failed, 0);
      expect(store.albumByName('RPP A'), isNull);
      expect(await order.load('RPP A'), isEmpty);
      for (final name in names) {
        expect(
          await File(p.join(tmp.path, 'Pictures', 'RPP A', name)).exists(),
          isTrue,
        );
      }
    });

    test('tabrakan nama di tujuan: foto kedua diberi "(2)"', () async {
      final names = await addPhotos('RPP A', 2);
      // Tujuan sudah berisi foto dengan nama yang sama.
      final destDir = Directory(p.join(tmp.path, 'Pictures', 'RPP A'));
      await destDir.create(recursive: true);
      await File(p.join(destDir.path, names[0]))
          .writeAsBytes(_photoBytes(99));
      final result = await store.restorePhotosToGallery(
        'RPP A',
        [names[0]],
      );
      expect(result.moved, 1);
      expect(result.failed, 0);
      final stem = names[0].replaceFirst('.jpg', '');
      expect(
        await File(p.join(destDir.path, '$stem (2).jpg')).exists(),
        isTrue,
      );
      // Foto asli di tujuan tidak tertimpa.
      expect(
        await File(p.join(destDir.path, names[0])).readAsBytes(),
        _photoBytes(99),
      );
    });

    test('restore 400 foto sekaligus selesai cepat', () async {
      final names = await addPhotos('RPP A', 400);
      final sw = Stopwatch()..start();
      final result = await store.restoreAlbumToGallery('RPP A');
      sw.stop();
      expect(result.moved, 400);
      expect(result.failed, 0);
      expect(store.albumByName('RPP A'), isNull);
      expect(names.length, 400);
      expect(sw.elapsedMilliseconds, lessThan(10000));
    });
  });

  group('hapus tulisan (magic eraser)', () {
    late Directory tmp;
    late FileVaultBackend backend;
    late GalleryStore store;

    setUp(() async {
      (tmp, backend, store, _) = await _makeStore();
    });

    tearDown(() async {
      try {
        await tmp.delete(recursive: true);
      } catch (_) {}
    });

    /// JPEG asli kecil: latar hijau + blok teks putih di bawah.
    Uint8List jpegWithStamp(int seed) {
      final photo = img.Image(width: 200, height: 150);
      for (var y = 0; y < 150; y++) {
        for (var x = 0; x < 200; x++) {
          photo.setPixelRgb(x, y, 40, 120 + seed, 40);
        }
      }
      for (var y = 120; y < 140; y++) {
        for (var x = 100; x < 195; x++) {
          photo.setPixelRgb(x, y, 245, 245, 245);
        }
      }
      return Uint8List.fromList(img.encodeJpg(photo, quality: 92));
    }

    const stampMask = EraseMask([
      EraseStroke([0.5, 0.80, 0.975, 0.80], 0.03),
      EraseStroke([0.5, 0.87, 0.975, 0.87], 0.03),
      EraseStroke([0.5, 0.93, 0.975, 0.93], 0.03),
    ]);

    Future<List<String>> addJpegs(String album, int n) async {
      final names = <String>[];
      for (var i = 0; i < n; i++) {
        final added = await backend.addPhotos(album, [
          PickedPhoto(
            displayName: 'foto$i.jpg',
            bytes: jpegWithStamp(i),
          ),
        ]);
        names.addAll(added.map((e) => e.name));
      }
      await store.refresh();
      return names;
    }

    test('simpan hasil edit: asli ke tong sampah, hasil ganti nama sama',
        () async {
      await store.createAlbum('RPP A');
      final names = await addJpegs('RPP A', 1);
      final photo = store.albumByName('RPP A')!.photos.first;
      final result = await EraseEngine.eraseInIsolate(
        jpegWithStamp(0),
        photo.name,
        stampMask,
      );
      expect(await store.saveErasedPhoto('RPP A', photo, result), isTrue);
      final album = store.albumByName('RPP A')!;
      expect(album.count, 1);
      expect(album.photos.first.name, names.first);
      // Foto asli ada di tong sampah (bisa dikembalikan 30 hari).
      expect(store.trash.length, 1);
      expect(store.trash.first.originalAlbum, 'RPP A');
      // Hasil edit bukan lagi foto ber-stempel: tidak ada piksel
      // putih di area teks.
      final edited =
          img.decodeImage(await File(album.photos.first.path).readAsBytes())!;
      var whitest = 0;
      for (var y = 120; y < 140; y++) {
        for (var x = 110; x < 190; x++) {
          final px = edited.getPixel(x, y);
          final lum = (px.r.toInt() + px.g.toInt() + px.b.toInt()) ~/ 3;
          if (lum > whitest) whitest = lum;
        }
      }
      expect(whitest, lessThan(200));
    });

    test('batch: semua foto berhasil, asli masuk tong sampah', () async {
      await store.createAlbum('RPP A');
      await addJpegs('RPP A', 3);
      final seen = <String>[];
      final result = await store.eraseAlbumWatermarks(
        'RPP A',
        stampMask,
        onProgress: (done, total, name) {
          seen.add('$done/$total');
        },
      );
      expect(result.succeeded, 3);
      expect(result.failed, 0);
      expect(seen, ['1/3', '2/3', '3/3']);
      expect(store.albumByName('RPP A')!.count, 3);
      expect(store.trash.length, 3);
    });

    test('batch: foto rusak dihitung gagal, aslinya tetap di album',
        () async {
      await store.createAlbum('RPP A');
      await addJpegs('RPP A', 2);
      // Foto "rusak": byte bukan gambar.
      await backend.addPhotos('RPP A', [
        const PickedPhoto(displayName: 'rusak.jpg', bytes: [1, 2, 3]),
      ]);
      await store.refresh();
      expect(store.albumByName('RPP A')!.count, 3);
      final result = await store.eraseAlbumWatermarks('RPP A', stampMask);
      expect(result.succeeded, 2);
      expect(result.failed, 1);
      expect(
        store.albumByName('RPP A')!.photos.map((e) => e.name),
        contains('rusak.jpg'),
      );
      expect(store.trash.length, 2);
    });

    test('batch dibatalkan: berhenti di antara foto', () async {
      await store.createAlbum('RPP A');
      await addJpegs('RPP A', 5);
      var calls = 0;
      final result = await store.eraseAlbumWatermarks(
        'RPP A',
        stampMask,
        isCancelled: () => calls >= 2,
        onProgress: (done, total, name) {
          calls = done;
        },
      );
      expect(result.succeeded, 2);
      expect(result.failed, 0);
      expect(store.albumByName('RPP A')!.count, 5);
    });
  });
}
