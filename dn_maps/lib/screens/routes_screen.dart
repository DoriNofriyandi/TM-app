import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../geo.dart';
import '../map_style.dart';
import '../mock_engine.dart';
import '../models.dart';
import '../storage.dart';
import '../theme.dart';
import '../tile_cache.dart';
import '../widgets.dart';
import 'route_history_screen.dart';

/// Tab Banyak Rute — rute multi-titik: tap peta untuk menambah titik
/// bernomor, slider kecepatan + mode, tombol Hapus / Pindah.
///
/// Revisi 2: jalur gerak TIDAK mengikuti jalan — garis lurus antar titik
/// berurutan sesuai urutan tap (interpolasi great-circle). Tap pin di
/// peta untuk menghapus titik atau memulai gerakan dari titik itu.
class RoutesScreen extends StatefulWidget {
  final MovementEngine engine;
  final AppStore store;
  const RoutesScreen({super.key, required this.engine, required this.store});

  @override
  State<RoutesScreen> createState() => _RoutesScreenState();
}

class _RoutesScreenState extends State<RoutesScreen> {
  final MapController _mapController = MapController();

  final List<LatLng> _points = [];
  List<LatLng> _route = [];
  bool _busy = false;

  MovementEngine get _engine => widget.engine;

  @override
  void initState() {
    super.initState();
    // Revisi 18: dengarkan mesin supaya titik biru lokasi terkini
    // muncul begitu refreshRealPosition selesai.
    _engine.addListener(_onEngineChanged);
  }

  void _onEngineChanged() {
    if (!mounted) return;
    setState(() {});
  }

  /// Bangun jalur garis lurus antar titik berurutan (tanpa OSRM).
  /// Titik interpolasi rapat (~10 m) supaya gerakan mesin halus.
  void _updateRoute() {
    if (_points.length < 2) {
      setState(() => _route = []);
      _engine.waypointIndices = {};
      return;
    }
    final r = interpolateRoute(_points, 10);
    setState(() => _route = r);
    // Indeks waypoint untuk jeda otomatis: titik rute terdekat
    // dengan tiap waypoint asli.
    _engine.waypointIndices = _points
        .map((w) => nearestRouteIndex(r, w))
        .where((i) => i > 0 && i < r.length - 1)
        .toSet();
  }

  double get _totalDistance {
    var sum = 0.0;
    for (var i = 1; i < _route.length; i++) {
      sum += haversineMeters(_route[i - 1], _route[i]);
    }
    return sum;
  }

  /// Label jarak kecil di bawah pin: jarak ke titik berikutnya;
  /// titik terakhir menampilkan jarak dari titik sebelumnya.
  String _pointDistanceLabel(int i) {
    if (_points.length < 2) return '';
    final next = i < _points.length - 1 ? i + 1 : i - 1;
    final d = haversineMeters(_points[i], _points[next]);
    return formatDistance(d, _engine.settings.distanceUnit);
  }

  /// Tap pin di peta: pilihan hapus titik atau mulai dari titik itu.
  Future<void> _onPointTap(int i) async {
    if (_engine.state == EngineState.multiRoute) {
      showDnSnackBar(context, 'Berhenti dulu untuk mengubah titik.');
      return;
    }
    final hasNext = i < _points.length - 1;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Titik ${i + 1}'),
        content: Text(
          'Lat: ${_points[i].latitude.toStringAsFixed(5)}\n'
          'Lng: ${_points[i].longitude.toStringAsFixed(5)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'hapus'),
            child: Text(
              'Hapus titik',
              style: TextStyle(color: DnColors.dangerText),
            ),
          ),
          if (hasNext)
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'mulai'),
              child: const Text('Mulai dari titik ini'),
            ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'hapus') {
      setState(() => _points.removeAt(i));
      _updateRoute();
    } else if (choice == 'mulai') {
      setState(() => _points.removeRange(0, i));
      _updateRoute();
      await _start();
    }
  }

  /// Revisi 6: pindah peta ke lokasi asli saat ini.
  Future<void> _goToRealLocation() async {
    final p = await _engine.refreshRealPosition();
    if (p != null) _mapController.move(p, 16);
  }

  /// Tombol ikon kecil di atas peta (Lokasi Terkini / Riwayat Rute).
  Widget _mapButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: DnColors.card,
        border: Border.all(color: DnColors.fieldEdge),
        borderRadius: BorderRadius.circular(dnCorner),
      ),
      child: IconButton(
        icon: Icon(icon, color: DnColors.text),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }

  /// Buka layar Riwayat Rute; bila pengguna memilih satu entri, muat
  /// titik-titiknya kembali ke peta beserta mode & kecepatannya.
  Future<void> _openRouteHistory() async {
    final result = await Navigator.push<SavedRoute>(
      context,
      MaterialPageRoute(
        builder: (_) => RouteHistoryScreen(
          store: widget.store,
          engine: _engine,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _points.clear();
      _points.addAll(result.points);
    });
    _engine.updateSettings(
      _engine.settings.copyWith(
        moveMode: result.moveMode,
        speedKmh: result.speedKmh,
      ),
    );
    _updateRoute();
    if (_points.isNotEmpty) _mapController.move(_points.first, 15);
    showDnSnackBar(context, 'Rute "${result.name}" dimuat ke peta.');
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
    if (ok) {
      // Revisi 9: rute yang selesai dijalankan tersimpan otomatis
      // ke Riwayat Rute. Callback dibersihkan sesudah tersimpan
      // (atau saat rute dihentikan) supaya tidak menyimpan ulang
      // rute lain yang dijalankan dari Profil/Jadwal.
      final waypoints = List<LatLng>.of(_points);
      final mode = _engine.settings.moveMode;
      final speed = _engine.settings.speedKmh;
      final distance = _totalDistance;
      _engine.onMultiRouteFinished = () async {
        _engine.onMultiRouteFinished = null;
        final now = DateTime.now();
        await widget.store.addRouteHistory(
          SavedRoute(
            id: now.millisecondsSinceEpoch.toString(),
            name: 'Rute ${now.day}/${now.month} '
                '${now.hour.toString().padLeft(2, '0')}:'
                '${now.minute.toString().padLeft(2, '0')}',
            points: waypoints,
            moveMode: mode,
            speedKmh: speed,
            distanceMeters: distance,
            createdAt: now,
          ),
        );
      };
    }
    showDnSnackBar(
      context,
      ok ? 'Rute multi-titik dimulai.' : 'Gagal memulai — periksa mock location app.',
    );
  }

  /// Berhenti di tengah jalan: bersihkan callback simpan-riwayat.
  Future<void> _stopRoute() async {
    _engine.onMultiRouteFinished = null;
    await _engine.stop();
  }

  @override
  void dispose() {
    _engine.removeListener(_onEngineChanged);
    _engine.onMultiRouteFinished = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final moving = _engine.state == EngineState.multiRoute;
    final settings = _engine.settings;
    final real = _engine.realPoint;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: InfoBox(
                'Tap peta untuk menambah titik pemberhentian '
                '(${_points.length} titik). Titik akan dilewati berurutan '
                'lewat garis lurus.\n'
                'Tap pin titik di peta untuk menghapus atau mulai dari '
                'titik itu.',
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
                        // Revisi 15: template HARUS diteruskan — provider
                        // mengabaikan TileLayer.urlTemplate.
                        tileProvider: CachedTileProvider(
                          cacheDir: dnTileDir,
                          urlTemplate: tileUrlTemplateFor(
                            _engine.settings.mapType,
                          ),
                        ),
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
                          // Revisi 18: titik bulat biru lokasi terkini,
                          // sama seperti tab Lokasi (muncul setelah ketuk
                          // tombol Lokasi Terkini).
                          if (real != null)
                            Marker(
                              point: real,
                              width: 48,
                              height: 48,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0x332196F3),
                                    ),
                                  ),
                                  Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFF2196F3),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          for (var i = 0; i < _points.length; i++)

                            Marker(
                              point: _points[i],
                              width: 72,
                              height: 58,
                              alignment: Alignment.topCenter,
                              child: GestureDetector(
                                onTap: () => _onPointTap(i),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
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
                                    const SizedBox(height: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius:
                                            BorderRadius.circular(dnCorner),
                                      ),
                                      child: Text(
                                        _pointDistanceLabel(i),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  // Revisi 9: Lokasi Terkini pindah ke kanan BAWAH
                  // peta; di atasnya ikon Riwayat Rute.
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _mapButton(
                          icon: Icons.history,
                          tooltip: 'Riwayat Rute',
                          onPressed: _openRouteHistory,
                        ),
                        const SizedBox(height: 10),
                        _mapButton(
                          icon: Icons.my_location,
                          tooltip: 'Lokasi Terkini',
                          onPressed: _goToRealLocation,
                        ),
                      ],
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
                          onPressed: moving ? _stopRoute : _start,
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
