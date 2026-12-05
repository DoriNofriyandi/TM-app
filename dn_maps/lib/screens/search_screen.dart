import 'package:material_ui/material_ui.dart';

import '../geocoding.dart';
import '../theme.dart';
import '../widgets.dart';

/// Layar cari alamat / koordinat (Nominatim OSM).
/// Mengembalikan [PlaceResult] yang dipilih, atau null bila batal.
class SearchScreen extends StatefulWidget {
  final String hint;
  const SearchScreen({super.key, this.hint = 'Alamat atau GPS koordinat'});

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
      final res = await _geo.search(q);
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
          Expanded(
            child: _results.isEmpty
                ? EmptyState(
                    icon: Icons.search,
                    title: 'Cari alamat atau koordinat',
                    message: 'Contoh: "Monas", "Cikampek", '
                        'atau "-6.1754, 106.8272".',
                  )
                : ListView.builder(
                    itemCount: _results.length,
                    itemBuilder: (context, i) {
                      final r = _results[i];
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
                          subtitle: Text(
                            '${r.point.latitude.toStringAsFixed(5)}, '
                            '${r.point.longitude.toStringAsFixed(5)}',
                          ),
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
