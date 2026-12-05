import 'package:material_ui/material_ui.dart';

import '../geo.dart';
import '../models.dart';
import '../storage.dart';

/// Pilih satu rute dari Riwayat Rute (Revisi 17) — dipakai layar Jadwal
/// Otomatis dan Profil Lokasi supaya jadwal/profil bisa mengambil dari
/// hasil rute yang sudah dijalankan. Kembalikan null bila batal atau
/// riwayat masih kosong.
Future<SavedRoute?> pickRouteDialog(
  BuildContext context,
  AppStore store,
) async {
  final routes = await store.loadRouteHistory();
  if (!context.mounted) return null;
  if (routes.isEmpty) {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Riwayat Rute'),
        content: const Text(
          'Belum ada rute yang selesai dijalankan.\n'
          'Jalankan dulu sebuah rute di tab Banyak Rute.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    return null;
  }
  return showDialog<SavedRoute>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('Ambil dari Riwayat Rute'),
      children: [
        for (final r in routes)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, r),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    r.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${r.pointCount} titik • '
                    '${formatDistance(r.distanceMeters, 'km')}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
