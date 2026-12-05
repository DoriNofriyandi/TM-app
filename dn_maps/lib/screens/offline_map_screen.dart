import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../geo.dart';
import '../mock_engine.dart';
import '../theme.dart';
import '../tile_cache.dart';
import '../widgets.dart';

/// Peta offline — unduh tile OSM satu area supaya peta tetap tampil
/// tanpa internet. Tile tersimpan di cache yang sama dengan peta biasa.
class OfflineMapScreen extends StatefulWidget {
  final MovementEngine? engine;
  const OfflineMapScreen({super.key, this.engine});

  @override
  State<OfflineMapScreen> createState() => _OfflineMapScreenState();
}

class _OfflineMapScreenState extends State<OfflineMapScreen> {
  final _latC = TextEditingController(text: '-6.1754');
  final _lngC = TextEditingController(text: '106.8272');
  double _radiusKm = 5;
  int _tileCount = 0;
  int _cachedTiles = 0;
  int _cachedBytes = 0;
  int _done = 0;
  int _total = 0;
  bool _downloading = false;
  bool _busy = false;

  static const int _minZoom = 12;
  static const int _maxZoom = 16;

  @override
  void initState() {
    super.initState();
    final real = widget.engine?.realPoint;
    if (real != null) {
      _latC.text = real.latitude.toStringAsFixed(4);
      _lngC.text = real.longitude.toStringAsFixed(4);
    }
    _refreshStats();
    _estimate();
  }

  @override
  void dispose() {
    _latC.dispose();
    _lngC.dispose();
    super.dispose();
  }

  Future<void> _refreshStats() async {
    final provider = CachedTileProvider(cacheDir: dnTileDir);
    final (count, bytes) = await provider.cacheStats();
    if (mounted) {
      setState(() {
        _cachedTiles = count;
        _cachedBytes = bytes;
      });
    }
  }

  LatLngBounds? _bounds() {
    final lat = double.tryParse(_latC.text.trim());
    final lng = double.tryParse(_lngC.text.trim());
    if (lat == null || lng == null) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
    final center = LatLng(lat, lng);
    final radiusM = _radiusKm * 1000;
    final north = destinationPoint(center, 0, radiusM);
    final south = destinationPoint(center, 180, radiusM);
    final east = destinationPoint(center, 90, radiusM);
    final west = destinationPoint(center, 270, radiusM);
    return LatLngBounds(
      LatLng(south.latitude, west.longitude),
      LatLng(north.latitude, east.longitude),
    );
  }

  void _estimate() {
    final b = _bounds();
    if (b == null) {
      setState(() => _tileCount = 0);
      return;
    }
    setState(
      () => _tileCount =
          OfflineDownloader.countTiles(b, _minZoom, _maxZoom),
    );
  }

  Future<void> _download() async {
    final b = _bounds();
    if (b == null) {
      showDnSnackBar(context, 'Koordinat pusat tidak valid.');
      return;
    }
    if (_tileCount > OfflineDownloader.maxTiles) {
      showDnSnackBar(
        context,
        'Area terlalu besar ($_tileCount tile, maks '
        '${OfflineDownloader.maxTiles}). Perkecil radius.',
      );
      return;
    }
    setState(() {
      _downloading = true;
      _done = 0;
      _total = _tileCount;
    });
    try {
      await OfflineDownloader.downloadArea(
        bounds: b,
        minZoom: _minZoom,
        maxZoom: _maxZoom,
        cacheDir: dnTileDir,
        onProgress: (done, total) {
          if (mounted) {
            setState(() {
              _done = done;
              _total = total;
            });
          }
        },
      );
      await _refreshStats();
      if (mounted) {
        showDnSnackBar(
          context,
          'Selesai — $_done tile diunduh untuk area ini.',
        );
      }
    } on StateError catch (e) {
      if (mounted) showDnSnackBar(context, e.message);
    } catch (_) {
      if (mounted) {
        showDnSnackBar(context, 'Unduhan gagal — periksa internet.');
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  String _fmtBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final progress = _total > 0 ? _done / _total : 0.0;
    return Scaffold(
      appBar: AppBar(title: const Text('Peta Offline')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InfoBox(
            'Cache tile saat ini: $_cachedTiles tile '
            '(${_fmtBytes(_cachedBytes)}).\n'
            'Peta yang pernah dibuka otomatis tersimpan dan bisa '
            'dipakai offline.',
          ),
          const SizedBox(height: 16),
          const SectionTitle('Unduh Area Baru'),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _latC,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Lintang'),
                  onChanged: (_) => _estimate(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _lngC,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Bujur'),
                  onChanged: (_) => _estimate(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Radius: ${_radiusKm.toStringAsFixed(0)} km',
                  style: TextStyle(color: DnColors.text),
                ),
              ),
              Expanded(
                flex: 2,
                child: Slider(
                  value: _radiusKm,
                  min: 1,
                  max: 20,
                  divisions: 19,
                  onChanged: _downloading
                      ? null
                      : (v) {
                          setState(() => _radiusKm = v);
                          _estimate();
                        },
                ),
              ),
            ],
          ),
          Text(
            'Zoom $_minZoom–$_maxZoom • Perkiraan: $_tileCount tile '
            '(maks ${OfflineDownloader.maxTiles})',
            style: TextStyle(color: DnColors.textDim, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (_downloading) ...[
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 6),
            Text(
              'Mengunduh… $_done / $_total tile',
              style: TextStyle(color: DnColors.textDim),
            ),
            const SizedBox(height: 12),
          ],
          BoxButton(
            label: _downloading ? 'Mengunduh…' : 'Unduh Peta Area Ini',
            icon: Icons.download,
            busy: _downloading,
            onPressed: _downloading ? null : _download,
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Icon(Icons.delete, color: DnColors.dangerText),
              title: Text(
                'Hapus semua tile offline',
                style: TextStyle(color: DnColors.dangerText),
              ),
              subtitle: Text(
                '$_cachedTiles tile (${_fmtBytes(_cachedBytes)}) akan dihapus.',
              ),
              onTap: _busy
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await confirmDialog(
                        context,
                        'Hapus peta offline?',
                        'Semua tile yang tersimpan akan dihapus. '
                        'Peta akan diunduh ulang saat dibuka.',
                        yesLabel: 'Hapus',
                      );
                      if (!ok) return;
                      setState(() => _busy = true);
                      await CachedTileProvider(
                        cacheDir: dnTileDir,
                      ).clearCache();
                      await _refreshStats();
                      if (!mounted) return;
                      setState(() => _busy = false);
                      messenger.showSnackBar(
                        const SnackBar(
                          content:
                              Text('Cache peta offline dihapus.'),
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
