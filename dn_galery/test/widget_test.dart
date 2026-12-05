// Smoke test: shell DN Galery bisa dibangun dan buat album bekerja.
//
// Catatan: setup async file (temp dir + store.init) HARUS di setUp,
// bukan di dalam body testWidgets — body testWidgets jalan di zona
// FakeAsync dan future I/O file tidak akan selesai sebelum pump.
import 'dart:io';

import 'package:dn_galery/gallery_store.dart';
import 'package:dn_galery/main.dart';
import 'package:dn_galery/vault_backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late GalleryStore store;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dn_galery_widget');
    final backend = FileVaultBackend(
      Directory(p.join(tmp.path, 'Pictures', 'DN Galery')),
    );
    store = GalleryStore(backend);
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
    expect(find.text('Album'), findsOneWidget);
    expect(find.text('Belum ada album'), findsOneWidget);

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
}
