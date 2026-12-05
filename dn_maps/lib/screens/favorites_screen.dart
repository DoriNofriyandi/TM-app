import 'dart:convert';

import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../mock_engine.dart';
import '../models.dart';
import '../storage.dart';
import '../theme.dart';
import '../widgets.dart';

String _fmtDate(DateTime d) =>
    '${d.day}/${d.month}/${d.year} '
    '${d.hour.toString().padLeft(2, '0')}:'
    '${d.minute.toString().padLeft(2, '0')}';

/// Favorit & Riwayat — tap item untuk memakai titiknya.
/// Bila [onPick] diisi (dibuka dari tab Lokasi), tap memilih titik di peta;
/// bila null (dibuka dari Tambang), tap langsung teleport.
class FavoritesScreen extends StatefulWidget {
  final AppStore store;
  final MovementEngine engine;
  final void Function(LatLng point)? onPick;

  const FavoritesScreen({
    super.key,
    required this.store,
    required this.engine,
    this.onPick,
  });

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Favorite> _favs = [];
  List<HistoryEntry> _hist = [];
  String? _widgetFavoriteId;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final favs = await widget.store.loadFavorites();
    final hist = await widget.store.loadHistory();
    final wf = await widget.store.loadWidgetFavorite();
    String? wid;
    if (wf != null) {
      try {
        final m = jsonDecode(wf) as Map<String, dynamic>;
        final lat = (m['lat'] as num?)?.toDouble();
        final lng = (m['lng'] as num?)?.toDouble();
        final match = favs.where(
          (f) => lat != null && lng != null && f.lat == lat && f.lng == lng,
        );
        if (match.isNotEmpty) wid = match.first.id;
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _favs = favs;
        _hist = hist;
        _widgetFavoriteId = wid;
      });
    }
  }

  Future<void> _use(LatLng point, String label) async {
    if (widget.onPick != null) {
      widget.onPick!(point);
      if (mounted) Navigator.pop(context);
      return;
    }
    final ok = await widget.engine.teleport(point);
    if (!mounted) return;
    showDnSnackBar(
      context,
      ok ? 'Teleport ke $label.' : 'Gagal — periksa mock location app.',
    );
  }

  Future<void> _setWidgetFavorite(Favorite f) async {
    await widget.store.saveWidgetFavorite(
      jsonEncode({'name': f.name, 'lat': f.lat, 'lng': f.lng}),
    );
    await widget.engine.mock.updateWidget(
      status: 'Siap',
      label: f.name,
    );
    await _reload();
    if (mounted) {
      showDnSnackBar(
        context,
        'Widget home screen kini menunjuk ke "${f.name}".',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Favorit & Riwayat'),
          bottom: TabBar(
            tabs: const [
              Tab(icon: Icon(Icons.star), text: 'Favorit'),
              Tab(icon: Icon(Icons.history), text: 'Riwayat'),
            ],
            labelColor: DnColors.accent,
            unselectedLabelColor: DnColors.textDim,
            indicatorColor: DnColors.accent,
          ),
        ),
        body: TabBarView(
          children: [_favoritesTab(), _historyTab()],
        ),
      ),
    );
  }

  Widget _favoritesTab() {
    if (_favs.isEmpty) {
      return const EmptyState(
        icon: Icons.star_border,
        title: 'Belum ada favorit',
        message: 'Pilih titik di peta, lalu tap ikon bintang '
            'untuk menyimpannya di sini.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _favs.length,
      itemBuilder: (context, i) {
        final f = _favs[i];
        final isWidget = f.id == _widgetFavoriteId;
        return Card(
          child: ListTile(
            leading: Icon(
              Icons.star,
              color: isWidget ? DnColors.money : DnColors.accent,
            ),
            title: Text(f.name),
            subtitle: Text(
              '${f.lat.toStringAsFixed(5)}, ${f.lng.toStringAsFixed(5)}\n'
              '${_fmtDate(f.createdAt)}'
              '${isWidget ? ' • Favorit widget' : ''}',
            ),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    isWidget ? Icons.widgets : Icons.widgets_outlined,
                    color: DnColors.textDim,
                  ),
                  tooltip: 'Jadikan favorit widget',
                  onPressed: () => _setWidgetFavorite(f),
                ),
                IconButton(
                  icon: Icon(Icons.delete, color: DnColors.dangerText),
                  onPressed: () async {
                    final ok = await confirmDialog(
                      context,
                      'Hapus favorit?',
                      'Hapus "${f.name}" dari favorit.',
                    );
                    if (!ok) return;
                    await widget.store.removeFavorite(f.id);
                    await _reload();
                  },
                ),
              ],
            ),
            onTap: () => _use(LatLng(f.lat, f.lng), f.name),
          ),
        );
      },
    );
  }

  Widget _historyTab() {
    return Column(
      children: [
        if (_hist.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: const Icon(Icons.delete_sweep, size: 18),
                label: const Text('Hapus riwayat'),
                onPressed: () async {
                  final ok = await confirmDialog(
                    context,
                    'Hapus semua riwayat?',
                    'Riwayat teleport akan dikosongkan.',
                  );
                  if (!ok) return;
                  await widget.store.clearHistory();
                  await _reload();
                },
              ),
            ),
          ),
        Expanded(
          child: _hist.isEmpty
              ? const EmptyState(
                  icon: Icons.history,
                  title: 'Riwayat kosong',
                  message: 'Setiap teleport yang berhasil '
                      'dicatat di sini (maks 50).',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _hist.length,
                  itemBuilder: (context, i) {
                    final h = _hist[i];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          Icons.location_on,
                          color: DnColors.accent,
                        ),
                        title: Text(
                          h.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${h.lat.toStringAsFixed(5)}, '
                          '${h.lng.toStringAsFixed(5)}\n${_fmtDate(h.at)}',
                        ),
                        isThreeLine: true,
                        onTap: () =>
                            _use(LatLng(h.lat, h.lng), h.label),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
