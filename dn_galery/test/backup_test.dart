// Test backup ZIP DN Galery: ekspor lalu restore harus kembali utuh
// (album + foto + isi file sama persis).
import 'dart:convert';
import 'dart:io';

import 'package:dn_galery/models.dart';
import 'package:dn_galery/vault_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

List<int> _photoBytes(int seed) => [..._pngBytes, seed * 7, seed * 7 + 1];

Future<FileVaultBackend> _makeBackend(Directory tmp) async {
  final root = Directory(p.join(tmp.path, 'Pictures', 'DN Galery'));
  final backend = FileVaultBackend(
    root,
    backupDir: Directory(p.join(tmp.path, 'backup')),
  );
  await backend.init();
  return backend;
}

void main() {
  group('backup ZIP round-trip', () {
    late Directory tmp;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('dn_galery_backup_test');
    });

    tearDown(() async {
      try {
        await tmp.delete(recursive: true);
      } catch (_) {}
    });

    test('ekspor semua album lalu restore ke vault kosong: utuh', () async {
      final src = await _makeBackend(tmp);
      await src.createAlbum('Liburan');
      await src.createAlbum('Keluarga');
      final liburanBytes = _photoBytes(1);
      final keluargaBytes = _photoBytes(2);
      await src.addPhotos('Liburan', [
        PickedPhoto(displayName: 'pantai.jpg', bytes: liburanBytes),
        PickedPhoto(displayName: 'senja.jpg', bytes: _photoBytes(3)),
      ]);
      await src.addPhotos('Keluarga', [
        PickedPhoto(displayName: 'foto.jpg', bytes: keluargaBytes),
      ]);

      final zipPath = await src.exportBackup();
      expect(await File(zipPath).exists(), isTrue);
      expect(zipPath.endsWith('.zip'), isTrue);

      // Vault tujuan kosong.
      final destTmp =
          await Directory.systemTemp.createTemp('dn_galery_restore_test');
      final dest = await _makeBackend(destTmp);
      final result = await dest.importBackup(zipPath);
      expect(result.albums, 2);
      expect(result.photos, 3);

      final albums = await dest.loadAlbums();
      expect(albums.map((a) => a.name).toSet(), {'Liburan', 'Keluarga'});
      final liburan =
          albums.firstWhere((a) => a.name == 'Liburan').photos;
      expect(liburan.map((e) => e.name).toSet(), {'pantai.jpg', 'senja.jpg'});
      final restoredBytes = await File(
        liburan.firstWhere((e) => e.name == 'pantai.jpg').path,
      ).readAsBytes();
      expect(restoredBytes, liburanBytes);
      final keluarga =
          albums.firstWhere((a) => a.name == 'Keluarga').photos;
      expect(
        await File(keluarga.first.path).readAsBytes(),
        keluargaBytes,
      );

      await destTmp.delete(recursive: true);
    });

    test('ekspor satu album saja: hanya album itu yang kembali', () async {
      final src = await _makeBackend(tmp);
      await src.createAlbum('Liburan');
      await src.createAlbum('Keluarga');
      await src.addPhotos('Liburan', [
        PickedPhoto(displayName: 'a.jpg', bytes: _photoBytes(1)),
      ]);
      await src.addPhotos('Keluarga', [
        PickedPhoto(displayName: 'b.jpg', bytes: _photoBytes(2)),
      ]);

      final zipPath = await src.exportBackup(album: 'Liburan');

      final destTmp =
          await Directory.systemTemp.createTemp('dn_galery_restore2_test');
      final dest = await _makeBackend(destTmp);
      final result = await dest.importBackup(zipPath);
      expect(result.albums, 1);
      expect(result.photos, 1);
      final albums = await dest.loadAlbums();
      expect(albums.map((a) => a.name).toList(), ['Liburan']);

      await destTmp.delete(recursive: true);
    });

    test('restore dua kali: foto tidak tertimpa (diberi nomor)', () async {
      final src = await _makeBackend(tmp);
      await src.createAlbum('Liburan');
      await src.addPhotos('Liburan', [
        PickedPhoto(displayName: 'a.jpg', bytes: _photoBytes(1)),
      ]);
      final zipPath = await src.exportBackup();

      final result1 = await src.importBackup(zipPath);
      expect(result1.photos, 1);
      final albums = await src.loadAlbums();
      final names = albums
          .firstWhere((a) => a.name == 'Liburan')
          .photos
          .map((e) => e.name)
          .toList();
      expect(names, contains('a.jpg'));
      expect(names, contains('a (2).jpg'));
    });
  });
}
