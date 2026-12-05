import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../geo.dart';
import '../geocoding.dart';
import '../map_style.dart';
import '../mock_engine.dart';
import '../routing.dart';
import '../theme.dart';
import '../tile_cache.dart';
import '../widgets.dart';
import 'search_screen.dart';

/// Tab Navigasi — rute awal → tujuan mengikuti jalan (OSRM),
/// mode Berjalan kaki / Bersepeda / Mengemudi.
class NavigationScreen extends StatefulWidget {
  final MovementEngine engine;
  const NavigationScreen({super.key, required this.engine});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final MapController _mapController = MapController();
  final _routing = RoutingService();

  LatLng? _start;
  String _startLabel = 'Lokasi saat ini';
  LatLng? _dest;
  String _destLabel = 'Pilih tujuan';
  List<LatLng> _route = [];
  bool _busy = false;
  bool _routingBusy = false;

  MovementEngine get _engine => widget.engine;

  String get _mode => _engine.settings.moveMode;

  Future<void> _pickPoint({required bool isStart}) async {
    final res = await Navigator.push<PlaceResult>(
      context,
      MaterialPageRoute(builder: (_) => const SearchScreen()),
    );
    if (res == null) return;
    setState(() {
      if (isStart) {
        _start = res.point;
        _startLabel = res.displayName;
      } else {
        _dest = res.point;
        _destLabel = res.displayName;
      }
      _route = [];
    });
    _mapController.move(res.point, 15);
    _updateRoute();
  }

  Future<void> _updateRoute() async {
    final from = _start ?? _engine.realPoint;
    final to = _dest;
    if (from == null || to == null) return;
    setState(() => _routingBusy = true);
    final r = await _routing.route(from, to, _mode);
    if (mounted) {
      setState(() {
        _route = r;
        _routingBusy = false;
      });
    }
  }

  void _setMode(String mode) {
    _engine.updateSettings(_engine.settings.copyWith(moveMode: mode));
    setState(() {});
    _updateRoute();
  }

  Future<void> _startNavigation() async {
    if (_route.length < 2) {
      showDnSnackBar(context, 'Tentukan titik awal dan tujuan dulu.');
      return;
    }
    setState(() => _busy = true);
    final ok = await _engine.startRoute(_route, multi: false);
    setState(() => _busy = false);
    if (!mounted) return;
    if (ok) {
      showDnSnackBar(context, 'Navigasi dimulai.');
    } else {
      showDnSnackBar(
        context,
        'Gagal memulai — periksa mock location app.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final from = _start ?? _engine.realPoint;
    final navigating = _engine.state == EngineState.navigating;
    final distance = _route.length >= 2
        ? _route.fold<double>(0, (sum, p) {
            final i = _route.indexOf(p);
            if (i == 0) return 0;
            return sum + haversineMeters(_route[i - 1], p);
          })
        : 0.0;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  _addressField(
                    dotColor: DnColors.green,
                    label: _startLabel,
                    onTap: () => _pickPoint(isStart: true),
                  ),
                  const SizedBox(height: 8),
                  _addressField(
                    dotColor: Colors.orange,
                    label: _destLabel,
                    onTap: () => _pickPoint(isStart: false),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _modeChip('walk', Icons.directions_walk, 'Berjalan kaki'),
                      const SizedBox(width: 8),
                      _modeChip('bike', Icons.directions_bike, 'Bersepeda'),
                      const SizedBox(width: 8),
                      _modeChip('drive', Icons.directions_car, 'Mengemudi'),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter:
                          from ?? const LatLng(-6.1754, 106.8272),
                      initialZoom: 14,
                      onTap: (tapPosition, point) {
                        setState(() {
                          _dest = point;
                          _destLabel =
                              '${point.latitude.toStringAsFixed(5)}, '
                              '${point.longitude.toStringAsFixed(5)}';
                          _route = [];
                        });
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
                          if (from != null)
                            Marker(
                              point: from,
                              width: 32,
                              height: 32,
                              child: Icon(
                                Icons.my_location,
                                color: DnColors.green,
                                size: 32,
                              ),
                            ),
                          if (_dest != null)
                            Marker(
                              point: _dest!,
                              width: 48,
                              height: 48,
                              child: const Icon(
                                Icons.location_pin,
                                color: Colors.red,
                                size: 48,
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
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 12,
                    child: Center(
                      child: FilledButton(
                        onPressed: () {
                          final p = _mapController.camera.center;
                          setState(() {
                            _start = p;
                            _startLabel =
                                '${p.latitude.toStringAsFixed(5)}, '
                                '${p.longitude.toStringAsFixed(5)}';
                            _route = [];
                          });
                          _updateRoute();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: DnColors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(dnCorner),
                          ),
                        ),
                        child: const Text('Sebagai titik awal'),
                      ),
                    ),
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
                  if (_route.isNotEmpty)
                    Text(
                      'Jarak rute: ${formatDistance(distance, _engine.settings.distanceUnit)}'
                      ' • Kecepatan: ${_engine.settings.speedKmh.toStringAsFixed(0)} km/h',
                      style: TextStyle(color: DnColors.textDim),
                    ),
                  const SizedBox(height: 8),
                  BoxButton(
                    label: navigating ? 'Berhenti Navigasi' : 'Mulai Navigasi',
                    icon: navigating ? Icons.stop : Icons.navigation,
                    danger: navigating,
                    busy: _busy,
                    onPressed: navigating
                        ? () => _engine.stop()
                        : _startNavigation,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _addressField({
    required Color dotColor,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: DnColors.card,
          border: Border.all(color: DnColors.fieldEdge),
        ),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: DnColors.text),
              ),
            ),
            Icon(Icons.search, color: DnColors.textDim, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _modeChip(String mode, IconData icon, String label) {
    final selected = _mode == mode;
    return Expanded(
      child: InkWell(
        onTap: () => _setMode(mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? DnColors.cardSoft : DnColors.card,
            border: Border.all(
              color: selected ? DnColors.accent : DnColors.fieldEdge,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 18,
                  color:
                      selected ? DnColors.accent : DnColors.textDim),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        selected ? FontWeight.w700 : FontWeight.normal,
                    color:
                        selected ? DnColors.accent : DnColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
