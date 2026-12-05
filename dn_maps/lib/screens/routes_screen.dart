import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../geo.dart';
import '../map_style.dart';
import '../mock_engine.dart';
import '../routing.dart';
import '../theme.dart';
import '../tile_cache.dart';
import '../widgets.dart';

/// Tab Banyak Rute — rute multi-titik: tap peta untuk menambah titik
/// bernomor, slider kecepatan + mode, tombol Hapus / Pindah.
class RoutesScreen extends StatefulWidget {
  final MovementEngine engine;
  const RoutesScreen({super.key, required this.engine});

  @override
  State<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends State<RoutesScreen> {
  final MapController _mapController = MapController();
  final _routing = RoutingService();

  final List<LatLng> _points = [];
  List<LatLng> _route = [];
  bool _busy = false;
  bool _routingBusy = false;

  MovementEngine get _engine => widget.engine;

  Future<void> _updateRoute() async {
    if (_points.length < 2) {
      setState(() => _route = []);
      return;
    }
    setState(() => _routingBusy = true);
    final r = await _routing.multiRoute(
      _points,
      _engine.settings.moveMode,
    );
    if (!mounted) return;
    setState(() {
      _route = r;
      _routingBusy = false;
      // Indeks waypoint untuk jeda otomatis: titik rute terdekat
      // dengan tiap waypoint asli.
      _engine.waypointIndices = _points
          .map((w) => _nearestIndex(r, w))
          .where((i) => i > 0 && i < r.length - 1)
          .toSet();
    });
  }

  int _nearestIndex(List<LatLng> route, LatLng w) {
    var best = 0;
    var bestDist = double.infinity;
    for (var i = 0; i < route.length; i++) {
      final d = haversineMeters(route[i], w);
      if (d < bestDist) {
        bestDist = d;
        best = i;
      }
    }
    return best;
  }

  double get _totalDistance {
    var sum = 0.0;
    for (var i = 1; i < _route.length; i++) {
      sum += haversineMeters(_route[i - 1], _route[i]);
    }
    return sum;
  }

  Future<void> _start() async {
    if (_route.length < 2) {
      showDnSnackBar(context, 'Tambah minimal 2 titik dulu (tap peta).');
      return;
    }
    setState(() => _busy = true);
    final ok = await _engine.startRoute(_route, multi: true);
    setState(() => _busy = false);
    if (!mounted) return;
    showDnSnackBar(
      context,
      ok ? 'Rute multi-titik dimulai.' : 'Gagal memulai — periksa mock location app.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final moving = _engine.state == EngineState.multiRoute;
    final settings = _engine.settings;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: InfoBox(
                'Tap peta untuk menambah titik pemberhentian '
                '(${_points.length} titik). Titik akan dilewati berurutan.',
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: const LatLng(-6.1754, 106.8272),
                      initialZoom: 14,
                      onTap: (tapPosition, point) {
                        if (moving) return;
                        setState(() => _points.add(point));
                        _updateRoute();
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: tileUrlTemplateFor(
                          _engine.settings.mapType,
                        ),
                        userAgentPackageName: 'com.dn.fakegps',
                        tileProvider: CachedTileProvider(cacheDir: dnTileDir),
                      ),
                      if (_route.isNotEmpty)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: _route,
                              color: DnColors.accent,
                              strokeWidth: 5,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          for (var i = 0; i < _points.length; i++)
                            Marker(
                              point: _points[i],
                              width: 36,
                              height: 36,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  if (_routingBusy)
                    const Positioned(
                      top: 12,
                      left: 0,
                      right: 0,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
            Container(
              color: DnColors.card,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _modeIcon('walk', Icons.directions_walk, 'Jalan'),
                      _modeIcon('bike', Icons.directions_bike, 'Sepeda'),
                      _modeIcon('drive', Icons.directions_car, 'Mobil'),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        '${settings.speedKmh.toStringAsFixed(0)} km/h',
                        style: TextStyle(
                          color: DnColors.dangerText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: settings.speedKmh,
                          min: 1,
                          max: 120,
                          divisions: 119,
                          onChanged: (v) {
                            setState(() {});
                            _engine.updateSettings(
                              _engine.settings.copyWith(speedKmh: v),
                            );
                          },
                        ),
                      ),
                      if (_route.isNotEmpty)
                        Text(
                          formatDistance(
                            _totalDistance,
                            settings.distanceUnit,
                          ),
                          style: TextStyle(color: DnColors.textDim),
                        ),
                    ],
                  ),
                  if (_points.isNotEmpty)
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _points.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(width: 6),
                        itemBuilder: (context, i) => Chip(
                          label: Text('Titik ${i + 1}'),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          onDeleted: moving
                              ? null
                              : () {
                                  setState(() => _points.removeAt(i));
                                  _updateRoute();
                                },
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: BoxButton(
                          label: 'Hapus',
                          outline: true,
                          danger: true,
                          onPressed: moving
                              ? null
                              : () {
                                  setState(() {
                                    _points.clear();
                                    _route = [];
                                  });
                                },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: BoxButton(
                          label: moving ? 'Berhenti' : 'Pindah',
                          danger: moving,
                          busy: _busy,
                          onPressed: moving
                              ? () => _engine.stop()
                              : _start,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeIcon(String mode, IconData icon, String label) {
    final selected = _engine.settings.moveMode == mode;
    return InkWell(
      onTap: () {
        _engine.updateSettings(
          _engine.settings.copyWith(moveMode: mode),
        );
        setState(() {});
        _updateRoute();
      },
      child: Column(
        children: [
          Icon(
            icon,
            color: selected ? DnColors.accent : DnColors.textDim,
            size: 28,
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: selected ? DnColors.accent : DnColors.textDim,
              fontWeight:
                  selected ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
