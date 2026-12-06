import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../geocoding.dart';
import '../mock_engine.dart';
import '../models.dart';
import '../storage.dart';
import '../theme.dart';
import '../widgets.dart';
import 'route_picker.dart';
import 'search_screen.dart';

/// Profil lokasi — sekali tap langsung teleport.
/// Saran bawaan: Rumah, Kerja, Liburan (dibuat sekali tap bila belum ada).
class ProfilesScreen extends StatefulWidget {
  final AppStore store;
  final MovementEngine engine;
  const ProfilesScreen({
    super.key,
    required this.store,
    required this.engine,
  });

  @override
  State<ProfilesScreen> createState() => _ProfilesScreenState();
}

class _ProfilesScreenState extends State<ProfilesScreen> {
  List<LocationProfile> _profiles = [];

  static const _suggestions = ['Rumah', 'Kerja', 'Liburan'];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final list = await widget.store.loadProfiles();
    if (mounted) setState(() => _profiles = list);
  }

  /// Pilih sumber profil baru (Revisi 17): cari lokasi, atau ambil
  /// rute dari Riwayat Rute.
  Future<void> _addProfileChoice([String? presetName]) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Tambah Profil'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'search'),
            child: const Text('Cari lokasi'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'route'),
            child: const Text('Ambil dari Riwayat Rute'),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'route') {
      final route = await pickRouteDialog(context, widget.store);
      if (route == null || !mounted) return;
      await _addProfile(presetName, route);
    } else {
      await _addProfile(presetName);
    }
  }

  /// Tambah profil. Bila [route] diisi (dari Riwayat Rute), profil
  /// menyimpan rutenya (sekali tap langsung menjalankan rute).
  Future<void> _addProfile([String? presetName, SavedRoute? route]) async {
    final LatLng point;
    if (route != null) {
      point = route.points.first;
    } else {
      final res = await Navigator.push<PlaceResult>(
        context,
        MaterialPageRoute(
          builder: (_) => SearchScreen(
            hint: 'Cari lokasi profil',
            near: widget.engine.realPoint,
          ),
        ),
      );
      if (res == null) return;
      if (!mounted) return;
      point = res.point;
    }
    final name = presetName ?? await _askName(context, route?.name);
    if (name == null || name.isEmpty) return;
    await widget.store.addProfile(
      LocationProfile(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        lat: point.latitude,
        lng: point.longitude,
        routePoints:
            route == null ? null : List.of(route.points),
        moveMode: route?.moveMode,
        speedKmh: route?.speedKmh,
      ),
    );
    await _reload();
    if (mounted) {
      showDnSnackBar(context, 'Profil "$name" disimpan.');
    }
  }

  Future<String?> _askName(BuildContext context, [String? initial]) async {
    final c = TextEditingController(text: initial);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nama profil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: c,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'cth: Rumah, Kerja, Liburan',
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final s in _suggestions)
                  ActionChip(
                    label: Text(s),
                    onPressed: () => Navigator.pop(ctx, s),
                  ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    return res;
  }

  Future<void> _use(LocationProfile p) async {
    // Revisi 9: profil rute menjalankan rutenya, bukan teleport.
    if (p.isRoute) {
      final ok = await widget.engine.startRouteFromWaypoints(
        p.routePoints!,
        moveMode: p.moveMode,
        speedKmh: p.speedKmh,
      );
      if (!mounted) return;
      showDnSnackBar(
        context,
        ok
            ? 'Rute "${p.name}" dimulai.'
            : 'Gagal — periksa mock location app.',
      );
      return;
    }
    final ok = await widget.engine.teleport(LatLng(p.lat, p.lng));
    if (!mounted) return;
    showDnSnackBar(
      context,
      ok
          ? 'Teleport ke profil "${p.name}".'
          : 'Gagal — periksa mock location app.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = _profiles.map((p) => p.name).toSet();
    final missing =
        _suggestions.where((s) => !existing.contains(s)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Lokasi')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: InfoBox(
              'Profil = lokasi yang sering dipakai. Sekali tap, '
              'lokasi palsu langsung pindah ke sana.',
            ),
          ),
          if (missing.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final s in missing)
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 16),
                      label: Text('Buat profil $s'),
                      onPressed: () => _addProfile(s),
                    ),
                ],
              ),
            ),
          Expanded(
            child: _profiles.isEmpty
                ? const EmptyState(
                    icon: Icons.person_pin_circle,
                    title: 'Belum ada profil',
                    message: 'Buat profil Rumah, Kerja, atau Liburan '
                        'supaya bisa pindah lokasi sekali tap.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _profiles.length,
                    itemBuilder: (context, i) {
                      final p = _profiles[i];
                      return Card(
                        child: ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: DnColors.cardSoft,
                              borderRadius:
                                  BorderRadius.circular(dnCorner),
                            ),
                            alignment: Alignment.center,
                            child: p.isRoute
                                ? Icon(
                                    Icons.route,
                                    color: DnColors.accent,
                                  )
                                : Text(
                                    p.name.isEmpty
                                        ? '?'
                                        : p.name[0].toUpperCase(),
                                    style: TextStyle(
                                      color: DnColors.accent,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 18,
                                    ),
                                  ),
                          ),
                          title: Text(p.name),
                          subtitle: Text(
                            p.isRoute
                                ? 'Rute • ${p.routePoints!.length} titik • '
                                    '${moveModeLabel(p.moveMode ?? 'walk')}'
                                : '${p.lat.toStringAsFixed(5)}, '
                                    '${p.lng.toStringAsFixed(5)}',
                          ),
                          trailing: IconButton(
                            icon: Icon(
                              Icons.delete,
                              color: DnColors.dangerText,
                            ),
                            onPressed: () async {
                              final ok = await confirmDialog(
                                context,
                                'Hapus profil?',
                                'Hapus profil "${p.name}".',
                              );
                              if (!ok) return;
                              await widget.store.removeProfile(p.id);
                              await _reload();
                            },
                          ),
                          onTap: () => _use(p),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: BoxButton(
                label: 'Tambah Profil',
                icon: Icons.add,
                onPressed: () => _addProfileChoice(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
