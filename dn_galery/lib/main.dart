// DN Galery v1.0.0 — galeri foto terpisah per album (vault).
//
// Foto disimpan di folder publik Pictures/DN Galery/<Album>/, jadi
// selamat walau aplikasi di-uninstall. Album kosong dicatat di registry
// `albums.json` (penyimpanan privat aplikasi); .nomedia supaya foto
// tersembunyi dari galeri sistem hanya dibuat lewat SAF (izin sekali
// saja ke folder Pictures/DN Galery). Di perangkat Android semua
// operasi file vault berjalan lewat MediaStore (MediaStoreVaultBackend);
// di platform lain / test dipakai FileVaultBackend (dart:io biasa).
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'gallery_store.dart';
import 'media_store_backend.dart';
import 'models.dart';
import 'photo_order.dart';
import 'screens/albums_screen.dart';
import 'theme.dart';
import 'vault_backend.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final VaultBackend backend;
  PhotoOrder? order;
  if (Platform.isAndroid) {
    backend = MediaStoreVaultBackend();
    // Urutan foto (mode Susun) dicatat di penyimpanan privat.
    final docs = await getApplicationDocumentsDirectory();
    order = PhotoOrder(File(p.join(docs.path, kPhotoOrderFile)));
  } else {
    // Desktop/test: vault di folder sementara.
    final root = Directory(
      p.join(Directory.systemTemp.path, 'dn_galery_vault'),
    );
    backend = FileVaultBackend(root);
  }
  final store = GalleryStore(backend, photoOrder: order);
  await store.init();
  runApp(DnGaleryApp(store: store));
}

class DnGaleryApp extends StatelessWidget {
  final GalleryStore store;

  const DnGaleryApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DN Galery',
      theme: DnTheme.light,
      debugShowCheckedModeBanner: false,
      home: AlbumsScreen(store: store),
    );
  }
}
