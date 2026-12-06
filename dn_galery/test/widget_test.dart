// Smoke test: shell DN Galery bisa dibangun dan buat album bekerja.
//
// Catatan: setup async file (temp dir + store.init) HARUS di setUp,
// bukan di dalam body testWidgets — body testWidgets jalan di zona
// FakeAsync dan future I/O file tidak akan selesai sebelum pump.
import 'dart:convert';
import 'dart:io';

import 'package:dn_galery/gallery_store.dart';
import 'package:dn_galery/main.dart';
import 'package:dn_galery/models.dart';
import 'package:dn_galery/photo_order.dart';
import 'package:dn_galery/screens/viewer_screen.dart';
import 'package:dn_galery/vault_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// PNG 1x1 transparan (bytes foto palsu untuk test).
final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

List<int> _photoBytes(int seed) =>
    [..._pngBytes, seed, seed + 1, seed + 2];

void main() {
  late Directory tmp;
  late GalleryStore store;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dn_galery_widget');
    final backend = FileVaultBackend(
      Directory(p.join(tmp.path, 'Pictures', 'DN Galery')),
    );
    store = GalleryStore(
      backend,
      photoOrder: PhotoOrder(File(p.join(tmp.path, kPhotoOrderFile))),
    );
    await store.init();
  });

  tearDown(() async {
    try {
      await tmp.delete(recursive: true);
    } catch (_) {}
  });

  testWidgets('layar album tampil + buat album lewat dialog',
      (tester) async {
    await tester.pumpWidget(DnGaleryApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('DN Galery'), findsOneWidget);
    // "Album" muncul dua kali: judul besar + tab nav bawah.
    expect(find.text('Album'), findsWidgets);
    expect(find.text('Belum ada album'), findsOneWidget);

    // Nav bawah mengambang: 4 item (Album / Backup / Restore /
    // Tong Sampah).
    expect(find.byKey(const Key('pill-nav')), findsOneWidget);
    expect(find.text('Backup'), findsOneWidget);
    expect(find.text('Restore'), findsOneWidget);
    expect(find.text('Tong Sampah'), findsOneWidget);

    // Buat album lewat tombol + di AppBar.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('Album Baru'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Liburan');
    await tester.tap(find.text('Buat'));
    await tester.pumpAndSettle(); // proses tap + pop dialog
    // createAlbum melakukan beberapa I/O file nyata yang dimulai dari
    // zona FakeAsync testWidgets — rantai future-nya baru selesai
    // setelah beberapa giliran pump + runAsync. Polling sampai UI
    // menampilkan albumnya (bukan cuma store.albums terisi — refresh()
    // masih menyelesaikan loadTrash + notifyListeners setelah itu).
    for (var i = 0;
        i < 30 && find.text('Liburan').evaluate().isEmpty;
        i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('Liburan'), findsOneWidget);
    expect(find.text('0 foto • 0 B'), findsOneWidget);
  });

  testWidgets('mode Susun: masuk, Ke awal memindah foto ke pertama',
      (tester) async {
    // Siapkan album berisi 3 foto (I/O nyata di runAsync).
    await tester.runAsync(() async {
      await store.createAlbum('RPP A');
      await store.movePickedPhotos('RPP A', [
        PickedPhoto(displayName: 'a.jpg', bytes: _photoBytes(1)),
        PickedPhoto(displayName: 'b.jpg', bytes: _photoBytes(2)),
        PickedPhoto(displayName: 'c.jpg', bytes: _photoBytes(3)),
      ]);
    });
    await tester.pumpWidget(DnGaleryApp(store: store));
    await tester.pumpAndSettle();

    // Buka album. Kartu album bisa berada di bawah nav bawah
    // mengambang di viewport tes (800x600) — gulir dulu supaya
    // ketukannya mengenai kartu, bukan nav.
    await tester.ensureVisible(find.text('RPP A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RPP A'));
    await tester.pumpAndSettle();

    // Masuk mode Susun.
    await tester.tap(find.byTooltip('Susun urutan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mode susun'), findsOneWidget);
    expect(find.text('Ke awal'), findsOneWidget);
    expect(find.text('Ke akhir'), findsOneWidget);

    // Foto kedua (lencana "2") dipindah ke awal.
    final namesBefore =
        store.albumByName('RPP A')!.photos.map((p) => p.name).toList();
    expect(namesBefore.length, 3);
    await tester.tap(find.text('2'));
    await tester.pump();
    await tester.tap(find.text('Ke awal'));
    // setPhotoOrder menulis file (I/O nyata) — di zona FakeAsync
    // testWidgets, rantai future itu baru selesai lewat runAsync.
    for (var i = 0;
        i < 30 &&
            store.albumByName('RPP A')!.photos.first.name !=
                namesBefore[1];
        i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(
      store.albumByName('RPP A')!.photos.first.name,
      namesBefore[1],
    );

    // Pilih DUA foto (lencana "1" dan "2" pada urutan baru) lalu
    // "Ke akhir": keduanya pindah ke ujung sebagai satu blok dengan
    // urutan relatif yang sama.
    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.tap(find.text('2'));
    await tester.pump();
    await tester.tap(find.text('Ke akhir'));
    // I/O file urutan (lihat polling di atas) — tunggu sampai urutan
    // di store berubah.
    final expected = [namesBefore[2], namesBefore[1], namesBefore[0]];
    bool orderMatches() =>
        store
            .albumByName('RPP A')!
            .photos
            .map((p) => p.name)
            .join(',') ==
        expected.join(',');
    for (var i = 0; i < 30 && !orderMatches(); i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(
      store.albumByName('RPP A')!.photos.map((p) => p.name).toList(),
      expected,
    );

    // Keluar mode Susun: petunjuk + bar Ke awal/Ke akhir hilang.
    await tester.tap(find.byTooltip('Selesai'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mode susun'), findsNothing);
    expect(find.text('Ke awal'), findsNothing);
  });

  testWidgets('nav bawah: ketuk Tong Sampah membuka layar tong sampah',
      (tester) async {
    await tester.pumpWidget(DnGaleryApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tong Sampah'));
    await tester.pumpAndSettle();
    expect(find.text('Tong sampah kosong'), findsOneWidget);
  });

  testWidgets('mode Susun: geser baris ke bawah mengubah urutan',
      (tester) async {
    // Siapkan album berisi 3 foto (I/O nyata di runAsync).
    await tester.runAsync(() async {
      await store.createAlbum('RPP A');
      await store.movePickedPhotos('RPP A', [
        PickedPhoto(displayName: 'a.jpg', bytes: _photoBytes(1)),
        PickedPhoto(displayName: 'b.jpg', bytes: _photoBytes(2)),
        PickedPhoto(displayName: 'c.jpg', bytes: _photoBytes(3)),
      ]);
    });
    await tester.pumpWidget(DnGaleryApp(store: store));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('RPP A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RPP A'));
    await tester.pumpAndSettle();

    // Masuk mode Susun.
    await tester.tap(find.byTooltip('Susun urutan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mode susun'), findsOneWidget);

    final namesBefore =
        store.albumByName('RPP A')!.photos.map((p) => p.name).toList();
    expect(namesBefore.length, 3);

    // Tahan baris pertama lalu geser ke bawah melewati 2 baris
    // (tinggi baris 72 + margin 6 = 78 px). Geser 3 x 80 px supaya
    // posisi akhir jelas melewati tengah baris terakhir (daftar
    // hanya 3 baris — drop dijepit ke ujung).
    // JANGAN pakai pumpAndSettle selama drag — animasi drag tidak
    // pernah "settle" dan tes menggantung.
    final center = tester.getCenter(find.text(namesBefore[0]));
    final gesture = await tester.startGesture(center);
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveBy(const Offset(0, 80));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveBy(const Offset(0, 80));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveBy(const Offset(0, 80));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 300));

    // setPhotoOrder menulis file (I/O nyata) — tunggu lewat polling
    // runAsync seperti tes Susun lainnya.
    final expected = [namesBefore[1], namesBefore[2], namesBefore[0]];
    bool orderMatches() =>
        store
            .albumByName('RPP A')!
            .photos
            .map((p) => p.name)
            .join(',') ==
        expected.join(',');
    for (var i = 0; i < 30 && !orderMatches(); i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(
      store.albumByName('RPP A')!.photos.map((p) => p.name).toList(),
      expected,
    );
  });

  testWidgets('viewer: cubit memperbesar + ketuk 2x toggle zoom',
      (tester) async {
    // Viewport potret seperti HP (400x800).
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Foto landscape 400x300 (file nyata).
    late List<int> bytes;
    await tester.runAsync(() async {
      bytes =
          await File('/tmp/exif-test/landscape-noexif.jpg').readAsBytes();
      await store.createAlbum('RPP A');
      await store.movePickedPhotos('RPP A', [
        PickedPhoto(displayName: 'foto.jpg', bytes: bytes),
      ]);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: ViewerScreen(
          store: store,
          albumName: 'RPP A',
          initialIndex: 0,
        ),
      ),
    );
    await tester.pump();

    // Catatan: ukuran gambar TIDAK diasert di sini — Image.file tidak
    // selesai load di zona FakeAsync testWidgets (precache di runAsync
    // pun menggantung karena load-nya mulai di zona fake). Aspek
    // foto dijamin kode: Image.file pakai BoxFit.contain (tampil
    // utuh, rasio asli, tidak ditarik/dipotong) + codec Flutter
    // menerapkan orientasi EXIF (dibuktikan tes codec 8 orientasi).
    final viewer = find.byType(InteractiveViewer).first;
    double scale() => tester
        .widget<InteractiveViewer>(viewer)
        .transformationController
        ?.value
        .getMaxScaleOnAxis() ??
        1.0;
    expect(scale(), closeTo(1.0, 0.01));

    // Cubit: dua jari menjauh dari tengah foto.
    final center = tester.getCenter(viewer);
    final g1 = await tester.startGesture(center + const Offset(-20, 0));
    final g2 = await tester.startGesture(center + const Offset(20, 0));
    await g1.moveBy(const Offset(-60, 0));
    await g2.moveBy(const Offset(60, 0));
    await tester.pump();
    await g1.up();
    await g2.up();
    await tester.pump();
    expect(scale(), greaterThan(1.5));

    // Ketuk 2x: sedang zoom -> kembali ke 1x.
    await tester.tap(viewer);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(viewer);
    await tester.pumpAndSettle();
    expect(scale(), closeTo(1.0, 0.01));

    // Ketuk 2x lagi: zoom 2.5x di titik ketukan.
    await tester.tap(viewer);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(viewer);
    await tester.pumpAndSettle();
    expect(scale(), closeTo(2.5, 0.01));
  });

  testWidgets('viewer: dua jari di layar mengunci pindah foto '
      '(seperti galeri bawaan)', (tester) async {
    // Viewport potret seperti HP (400x800).
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Dua foto asli (file nyata yang sama, nama beda).
    late List<int> bytes;
    await tester.runAsync(() async {
      bytes =
          await File('/tmp/exif-test/landscape-noexif.jpg').readAsBytes();
      await store.createAlbum('RPP A');
      await store.movePickedPhotos('RPP A', [
        PickedPhoto(displayName: 'foto1.jpg', bytes: bytes),
        PickedPhoto(displayName: 'foto2.jpg', bytes: bytes),
      ]);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: ViewerScreen(
          store: store,
          albumName: 'RPP A',
          initialIndex: 0,
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('1 dari 2'), findsOneWidget);

    ScrollPhysics? pagePhysics() =>
        tester.widget<PageView>(find.byType(PageView)).physics;
    final viewer = find.byType(InteractiveViewer).first;
    double scale() => tester
        .widget<InteractiveViewer>(viewer)
        .transformationController
        ?.value
        .getMaxScaleOnAxis() ??
        1.0;

    // Awal: satu foto, skala 1x — halaman bisa digeser.
    expect(pagePhysics(), isA<PageScrollPhysics>());

    // Satu jari: masih bisa digeser.
    final center = tester.getCenter(viewer);
    final g1 = await tester.startGesture(center + const Offset(-20, 0));
    await tester.pump();
    expect(pagePhysics(), isA<PageScrollPhysics>());

    // Jari kedua menyentuh layar (cubit dimulai, skala MASIH ~1.0):
    // halaman harus LANGSUNG terkunci — inilah perbaikan atas
    // celah balapan lama, di mana kunci baru aktif setelah skala
    // melewati 1.01 sehingga PageView sempat merebut gerakan
    // horizontal jari dan pindah foto. Di kode lama, assert ini
    // gagal (fisika tetap PageScrollPhysics).
    final g2 = await tester.startGesture(center + const Offset(20, 0));
    await tester.pump();
    expect(pagePhysics(), isA<NeverScrollableScrollPhysics>());

    // Cubit melebar (jari bergerak berlawanan arah, komponen
    // horizontal besar): zoom naik, foto TIDAK pindah.
    await g1.moveBy(const Offset(-60, 0));
    await g2.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(scale(), greaterThan(1.5));
    expect(find.textContaining('1 dari 2'), findsOneWidget);
    await g1.up();
    await g2.up();
    await tester.pump();

    // Setelah cubit selesai dan zoom kembali ke 1x (ketuk 2x),
    // kunci lepas lagi.
    await tester.tap(viewer);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(viewer);
    await tester.pumpAndSettle();
    expect(scale(), closeTo(1.0, 0.01));
    expect(pagePhysics(), isA<PageScrollPhysics>());

    // Kontrol: geser SATU jari ke kiri harus tetap pindah foto —
    // bukti harness bisa pindah halaman dan perbaikan tidak
    // mematikan swipe normal. (tester.fling = cara kanonik
    // menggeser PageView di tes.)
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.textContaining('2 dari 2'), findsOneWidget);
  });
}
