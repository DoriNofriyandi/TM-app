// Test AlbumRegistry: sumber kebenaran album kosong DN Galery.
// File albums.json di penyimpanan privat; file hilang/rusak = kosong.
import 'dart:io';

import 'package:dn_galery/album_registry.dart';
import 'package:dn_galery/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late File registryFile;
  late AlbumRegistry registry;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dn_galery_registry_test');
    registryFile = File(p.join(tmp.path, kAlbumRegistryFile));
    registry = AlbumRegistry(registryFile);
  });

  tearDown(() async {
    try {
      await tmp.delete(recursive: true);
    } catch (_) {}
  });

  test('file belum ada = daftar kosong', () async {
    expect(await registry.load(), isEmpty);
  });

  test('round-trip tambah + baca ulang', () async {
    await registry.add('Liburan');
    await registry.add('Keluarga');
    final fresh = AlbumRegistry(registryFile);
    expect(await fresh.load(), ['Keluarga', 'Liburan']);
  });

  test('nama dibersihkan dan tidak duplikat', () async {
    await registry.add('Liburan: Bali/2026');
    await registry.add('Liburan Bali 2026');
    expect(await registry.load(), ['Liburan Bali 2026']);
  });

  test('ganti nama', () async {
    await registry.add('Lama');
    await registry.rename('Lama', 'Baru');
    expect(await registry.load(), ['Baru']);
    await registry.rename('Tidak Ada', 'X');
    expect(await registry.load(), ['Baru']);
  });

  test('hapus nama', () async {
    await registry.add('A');
    await registry.add('B');
    await registry.remove('A');
    expect(await registry.load(), ['B']);
    await registry.remove('Tidak Ada');
    expect(await registry.load(), ['B']);
  });

  test('merge discovery: nama baru ditambah, yang lama dipertahankan',
      () async {
    await registry.add('Kosong');
    await registry.merge(['Liburan', 'Kosong']);
    expect(await registry.load(), ['Kosong', 'Liburan']);
  });

  test('file rusak = daftar kosong, bukan throw', () async {
    await registryFile.writeAsString('ini bukan json {{{');
    expect(await registry.load(), isEmpty);
    // Registry tetap bisa dipakai setelah file rusak.
    await registry.add('Pulih');
    expect(await registry.load(), ['Pulih']);
  });

  test('file kosong = daftar kosong', () async {
    await registryFile.writeAsString('');
    expect(await registry.load(), isEmpty);
  });
}
