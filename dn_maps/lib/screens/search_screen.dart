import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../geo.dart';
import '../geocoding.dart';
import '../theme.dart';
import '../widgets.dart';

/// Layar cari alamat / koordinat (Nominatim OSM).
/// Mengembalikan [PlaceResult] yang dipilih, atau null bila batal.
///
/// Bila [near] diisi (lokasi asli HP), hasil diurutkan dari yang
/// terdekat ke lokasi tersebut, lalu makin jauh — seperti aplikasi peta.
class SearchScreen extends StatefulWidget {
  final String hint;
  final LatLng? near;
  const SearchScreen({
    super.key,
    this.hint = 'Alamat atau GPS koordinat',
    this.near,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  final _geo = GeocodingService();
  List<PlaceResult> _results = [];
  bool _busy = false;
  String? _error;

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await _geo.search(
        q,
        near: widget.near,
        limit: widget.near == null ? 5 : 10,
      );
      if (!mounted) return;
      setState(() {
        _results = res;
        if (res.isEmpty) _error = 'Tidak ditemukan. Coba kata kunci lain.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Gagal mencari (periksa internet).');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cari Lokasi')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: widget.hint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _busy
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _controller.clear();
                          setState(() => _results = []);
                        },
                      ),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: _search,
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: InfoBox(_error!),
            ),
          if (widget.near != null && _results.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Row(
                children: [
                  Icon(Icons.near_me, size: 16, color: DnColors.accent),
                  const SizedBox(width: 6),
                  Text(
                    'Diurutkan dari yang terdekat dengan lokasi Anda',
                    style: TextStyle(fontSize: 12, color: DnColors.textDim),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _results.isEmpty
                ? EmptyState(
                    icon: Icons.search,
                    title: 'Cari alamat atau koordinat',
                    message: widget.near != null
                        ? 'Contoh: "Monas", "Cikampek", '
                              'atau "-6.1754, 106.8272". Hasil terdekat '
                              'dari lokasi Anda muncul lebih dulu.'
                        : 'Contoh: "Monas", "Cikampek", '
                              'atau "-6.1754, 106.8272".',
                  )
                : ListView.builder(
                    itemCount: _results.length,
                    itemBuilder: (context, i) {
                      final r = _results[i];
                      final coords =
                          '${r.point.latitude.toStringAsFixed(5)}, '
                          '${r.point.longitude.toStringAsFixed(5)}';
                      final subtitle = r.distanceMeters == null
                          ? coords
                          : '${formatDistance(r.distanceMeters!, 'km')} · '
                                '$coords';
                      return Card(
                        child: ListTile(
                          leading: Icon(
                            Icons.location_on,
                            color: DnColors.accent,
                          ),
                          title: Text(
                            r.displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(subtitle),
                          onTap: () => Navigator.pop(context, r),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
