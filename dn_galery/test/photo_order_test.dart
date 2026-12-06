// Test PhotoOrder: urutan foto per album (mode Susun) DN Galery.
// File photo_order.json di penyimpanan privat; file hilang/rusak =
// tidak ada urutan tersimpan.
import 'dart:io';

import 'package:dn_galery/models.dart';
import 'package:dn_galery/photo_order.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

PhotoItem _photo(String name, int modifiedMs) => PhotoItem(
      name: name,
      path: '/x/$name',
      sizeBytes: 10,
      modified: DateTime.fromMillisecondsSinceEpoch(modifiedMs),
    );

void main() {
  late Directory tmp;
  late File orderFile;
  late PhotoOrder order;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dn_galery_order_test');
    orderFile = File(p.join(tmp.path, kPhotoOrderFile));
    order = PhotoOrder(orderFile);
  });

  tearDown(() async {
    try {
      await tmp.delete(recursive: true);
    } catch (_) {}
  });

  test('file belum ada = peta kosong', () async {
    expect(await order.loadAll(), isEmpty);
    expect(await order.load('RPP A'), isEmpty);
  });

  test('round-trip simpan + baca ulang', () async {
    await order.save('RPP A', ['b.jpg', 'a.jpg', 'c.jpg']);
    final fresh = PhotoOrder(orderFile);
    expect(await fresh.load('RPP A'), ['b.jpg', 'a.jpg', 'c.jpg']);
    expect(await fresh.loadAll(), {
      'RPP A': ['b.jpg', 'a.jpg', 'c.jpg'],
    });
  });

  test('file rusak = peta kosong, bukan throw', () async {
    await orderFile.writeAsString('{bukan json');
    expect(await order.loadAll(), isEmpty);
    await orderFile.writeAsString('');
    expect(await order.loadAll(), isEmpty);
  });

  test('simpan daftar kosong = hapus entri', () async {
    await order.save('A', ['a.jpg']);
    await order.save('A', []);
    expect(await order.load('A'), isEmpty);
    expect(await order.loadAll(), isEmpty);
  });

  test('duplikat kunci dibersihkan, urutan pertama dipertahankan', () async {
    await order.save('A', ['a.jpg', 'b.jpg', 'a.jpg', 'c.jpg']);
    expect(await order.load('A'), ['a.jpg', 'b.jpg', 'c.jpg']);
  });

  test('ganti nama album membawa urutan', () async {
    await order.save('Lama', ['a.jpg', 'b.jpg']);
    await order.rename('Lama', 'Baru');
    expect(await order.load('Baru'), ['a.jpg', 'b.jpg']);
    expect(await order.load('Lama'), isEmpty);
    await order.rename('Tidak Ada', 'X');
    expect(await order.loadAll(), {
      'Baru': ['a.jpg', 'b.jpg'],
    });
  });

  test('hapus album menghilangkan entrinya', () async {
    await order.save('A', ['a.jpg']);
    await order.save('B', ['b.jpg']);
    await order.removeAlbum('A');
    expect(await order.loadAll(), {
      'B': ['b.jpg'],
    });
    await order.removeAlbum('Tidak Ada');
    expect(await order.loadAll(), {
      'B': ['b.jpg'],
    });
  });

  test('hapus satu foto dari urutan', () async {
    await order.save('A', ['a.jpg', 'b.jpg', 'c.jpg']);
    await order.removePhoto('A', 'b.jpg');
    expect(await order.load('A'), ['a.jpg', 'c.jpg']);
    await order.removePhoto('A', 'b.jpg');
    expect(await order.load('A'), ['a.jpg', 'c.jpg']);
  });

  group('PhotoOrder.moveBlock', () {
    // 8 foto: a b c d e f g h.
    const names = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'];

    test('drag tunggal ke bawah (ikut semantik onReorderItem)', () {
      // Geser a (indeks 0) ke posisi sisip 3 (daftar tanpa a:
      // [b,c,d,e,f,g,h] -> sisip sebelum e).
      expect(
        PhotoOrder.moveBlock(names, {'a'}, 0, 3),
        ['b', 'c', 'd', 'a', 'e', 'f', 'g', 'h'],
      );
    });

    test('drag tunggal ke atas', () {
      // Geser e (indeks 4) ke posisi sisip 1 (sebelum b).
      expect(
        PhotoOrder.moveBlock(names, {'e'}, 4, 1),
        ['a', 'e', 'b', 'c', 'd', 'f', 'g', 'h'],
      );
    });

    test('drag tunggal foto di luar pilihan: hanya foto itu yang pindah',
        () {
      // Pilihan {b, c}, yang digeser a -> a sendiri yang pindah.
      expect(
        PhotoOrder.moveBlock(names, {'b', 'c'}, 0, 5),
        ['b', 'c', 'd', 'e', 'f', 'a', 'g', 'h'],
      );
    });

    test('blok 5 foto ke tengah (urutan relatif tetap)', () {
      // Blok {b, c, d, e, f} digeser lewat b (indeks 1) ke posisi
      // sisip 6 (daftar tanpa b: [a,c,d,e,f,g,h] -> sisip sebelum h).
      // Sisa [a, g, h]; c,d,e,f sebelum posisi 6 -> target 6-4 = 2.
      expect(
        PhotoOrder.moveBlock(names, {'b', 'c', 'd', 'e', 'f'}, 1, 6),
        ['a', 'g', 'b', 'c', 'd', 'e', 'f', 'h'],
      );
    });

    test('blok 5 foto ke awal', () {
      // Blok {d, e, f, g, h} digeser lewat f (indeks 5) ke posisi 0.
      expect(
        PhotoOrder.moveBlock(names, {'d', 'e', 'f', 'g', 'h'}, 5, 0),
        ['d', 'e', 'f', 'g', 'h', 'a', 'b', 'c'],
      );
    });

    test('blok 5 foto ke akhir', () {
      // Blok {a, b, c, d, e} digeser lewat a (indeks 0) ke posisi
      // sisip 7 (ujung daftar tanpa a).
      expect(
        PhotoOrder.moveBlock(names, {'a', 'b', 'c', 'd', 'e'}, 0, 7),
        ['f', 'g', 'h', 'a', 'b', 'c', 'd', 'e'],
      );
    });

    test('blok digeser lewat anggota terakhirnya', () {
      // Blok {b, c} digeser lewat c (indeks 2) ke posisi sisip 6
      // (daftar tanpa c: [a,b,d,e,f,g,h] -> sisip sebelum h).
      expect(
        PhotoOrder.moveBlock(names, {'b', 'c'}, 2, 6),
        ['a', 'd', 'e', 'f', 'g', 'b', 'c', 'h'],
      );
    });

    test('blok dijatuhkan di dalam rentang blok sendiri = tidak berubah',
        () {
      // Blok {b, c, d} digeser lewat b ke posisi sisip 3 (daftar
      // tanpa b: [a,c,d,e,f,g,h] -> sebelum e); c,d sebelum posisi
      // itu -> target 3-2 = 1 -> [a, b, c, d, e, f, g, h].
      expect(
        PhotoOrder.moveBlock(names, {'b', 'c', 'd'}, 1, 3),
        ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'],
      );
    });

    test('blok tidak berurutan di daftar (pilihan tersebar)', () {
      // Blok {b, e, g} digeser lewat e (indeks 4) ke posisi sisip 1
      // (daftar tanpa e: [a,b,c,d,f,g,h] -> sebelum b). Yang sebelum
      // posisi 1 di L' hanya a (bukan blok) -> target 1.
      expect(
        PhotoOrder.moveBlock(names, {'b', 'e', 'g'}, 4, 1),
        ['a', 'b', 'e', 'g', 'c', 'd', 'f', 'h'],
      );
    });

    test('daftar asal tidak diubah', () {
      final copy = List.of(names);
      PhotoOrder.moveBlock(names, {'b', 'c'}, 1, 6);
      expect(names, copy);
    });
  });

  group('PhotoOrder.apply', () {
    // Daftar asal sudah menurut tanggal terbaru dulu.
    final photos = [
      _photo('c.jpg', 3000),
      _photo('b.jpg', 2000),
      _photo('a.jpg', 1000),
    ];

    test('urutan kosong = daftar asal (tanggal terbaru dulu)', () {
      expect(
        PhotoOrder.apply(photos, []).map((p) => p.name).toList(),
        ['c.jpg', 'b.jpg', 'a.jpg'],
      );
    });

    test('foto di urutan tampil dulu sesuai urutan itu', () {
      expect(
        PhotoOrder.apply(photos, ['c.jpg', 'a.jpg'])
            .map((p) => p.name)
            .toList(),
        ['c.jpg', 'a.jpg', 'b.jpg'],
      );
    });

    test('foto yang tidak di urutan di akhir menurut tanggal', () {
      // c paling baru (3000) lalu b (2000); hanya a yang diatur.
      expect(
        PhotoOrder.apply(photos, ['a.jpg']).map((p) => p.name).toList(),
        ['a.jpg', 'c.jpg', 'b.jpg'],
      );
    });

    test('kunci basi diabaikan', () {
      expect(
        PhotoOrder.apply(photos, ['hilang.jpg', 'b.jpg', 'lama.jpg'])
            .map((p) => p.name)
            .toList(),
        ['b.jpg', 'c.jpg', 'a.jpg'],
      );
    });

    test('daftar asal tidak diubah', () {
      final copy = List.of(photos);
      PhotoOrder.apply(photos, ['a.jpg', 'b.jpg', 'c.jpg']);
      expect(photos.map((p) => p.name).toList(),
          copy.map((p) => p.name).toList());
    });
  });

  group('album besar (400 foto)', () {
    // Album kerja user bisa berisi 400 foto BAHKAN LEBIH — logika
    // urutan harus tetap benar DAN cepat (tanpa perulangan kuadratik:
    // pencarian linear di dalam loop per foto membuat 400 item
    // terasa lambat). Batas waktu di bawah longgar (mesin tes lambat
    // pun lolos) tapi cukup untuk menangkap O(n^2) yang nyata.
    List<String> names400() =>
        List.generate(400, (i) => 'foto${i.toString().padLeft(3, '0')}.jpg');

    List<PhotoItem> photos400() => List.generate(
          400,
          (i) => _photo('foto${i.toString().padLeft(3, '0')}.jpg', i * 1000),
        );

    test('apply 400 foto: urutan tersimpan dulu, sisanya menurut tanggal',
        () {
      final photos = photos400();
      final orderKeys = [
        'foto399.jpg',
        'foto000.jpg',
        'foto200.jpg',
      ];
      final sw = Stopwatch()..start();
      final out = PhotoOrder.apply(photos, orderKeys);
      sw.stop();
      expect(out.map((p) => p.name).take(3).toList(), orderKeys);
      // Sisanya menurut tanggal terbaru dulu (foto398, foto397, ...).
      expect(out[3].name, 'foto398.jpg');
      expect(out.length, 400);
      expect(sw.elapsedMilliseconds, lessThan(2000));
    });

    test('moveBlock 400 foto: blok 5 ke tengah, urutan relatif tetap', () {
      final names = names400();
      final block = {
        'foto010.jpg',
        'foto011.jpg',
        'foto012.jpg',
        'foto013.jpg',
        'foto014.jpg',
      };
      final sw = Stopwatch()..start();
      // Geser dari anggota pertama blok (indeks 10) ke posisi 200
      // (dalam daftar tanpa foto yang digeser). 4 anggota blok lain
      // yang berada sebelum posisi itu ikut dikurangkan, jadi blok
      // mendarat di 196..200.
      final out = PhotoOrder.moveBlock(names, block, 10, 200);
      sw.stop();
      expect(out.length, 400);
      expect(out.sublist(196, 201).toList(), [
        'foto010.jpg',
        'foto011.jpg',
        'foto012.jpg',
        'foto013.jpg',
        'foto014.jpg',
      ]);
      // Foto sebelum blok: posisi 195 = foto200; sesudah blok:
      // posisi 201 = foto201.
      expect(out[195], 'foto200.jpg');
      expect(out[201], 'foto201.jpg');
      expect(sw.elapsedMilliseconds, lessThan(2000));
    });

    test('moveBlock 400 foto: blok 5 ke awal dan ke akhir', () {
      final names = names400();
      final block = {
        'foto100.jpg',
        'foto101.jpg',
        'foto102.jpg',
        'foto103.jpg',
        'foto104.jpg',
      };
      final toStart = PhotoOrder.moveBlock(names, block, 100, 0);
      expect(toStart.take(5).toList(), [
        'foto100.jpg',
        'foto101.jpg',
        'foto102.jpg',
        'foto103.jpg',
        'foto104.jpg',
      ]);
      expect(toStart[5], 'foto000.jpg');
      // Ke ujung: posisi sisip = panjang daftar tanpa foto yang
      // digeser (399) — blok mendarat di 5 posisi terakhir.
      final toEnd = PhotoOrder.moveBlock(names, block, 100, 399);
      expect(toEnd.sublist(395).toList(), [
        'foto100.jpg',
        'foto101.jpg',
        'foto102.jpg',
        'foto103.jpg',
        'foto104.jpg',
      ]);
      expect(toEnd[394], 'foto399.jpg');
    });

    test('simpan + baca ulang 400 kunci tetap benar', () async {
      final keys = names400();
      await order.save('RPP A', keys);
      expect(await order.load('RPP A'), keys);
      // Hapus 5 foto sekaligus dalam satu tulis file.
      await order.removePhotos('RPP A', keys.sublist(10, 15));
      final kept = await order.load('RPP A');
      expect(kept.length, 395);
      expect(kept, isNot(contains('foto010.jpg')));
      expect(kept.first, 'foto000.jpg');
    });
  });
}
