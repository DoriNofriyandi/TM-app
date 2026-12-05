import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../geo.dart';
import '../geocoding.dart';
import '../map_style.dart';
import '../mock_engine.dart';
import '../models.dart';
import '../storage.dart';
import '../theme.dart';
import '../tile_cache.dart';
import '../widgets.dart';
import 'favorites_screen.dart';
import 'search_screen.dart';

/// Tab Lokasi — layar utama (meniru referensi DN Maps):
/// kolom cari, peta OSM, pin target + titik lokasi asli, panel
/// Lokasi Saat Ini & Lokasi Target (Plus Code), tombol Mulai/Berhenti.
class HomeScreen extends StatefulWidget {
  final MovementEngine engine;
  final AppStore store;
  final VoidCallback onOpenRoutes;
  final VoidCallback onOpenSettings;

  const HomeScreen({
    super.key,
    required this.engine,
    required this.store,
    required this.onOpenRoutes,
    required this.onOpenSettings,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const LatLng _initialCenter = LatLng(-6.1754, 106.8272);

  final MapController _mapController = MapController();
  final _geo = GeocodingService();

  LatLng? _selectedPoint;
  String? _currentAddress;
  String? _targetAddress;
  bool _mockAppEnabled = false;
  bool _busy = false;
  bool _joystickOn = false;

  MovementEngine get _engine => widget.engine;

  @override
  void initState() {
    super.initState();
    _refreshMockAppStatus();
    _engine.refreshRealPosition().then((_) => _loadCurrentAddress());
    _engine.addListener(_onEngineChanged);
    _engine.setJoystickHandlerSafe();
  }

  void _onEngineChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _engine.removeListener(_onEngineChanged);
    super.dispose();
  }

  Future<void> _refreshMockAppStatus() async {
    final enabled = await _engine.mock.isMockLocationEnabled();
    if (mounted) setState(() => _mockAppEnabled = enabled);
  }

  Future<void> _loadCurrentAddress() async {
    final p = _engine.realPoint;
    if (p == null) return;
    final addr = await _geo.reverse(p);
    if (mounted) setState(() => _currentAddress = addr);
  }

  Future<void> _loadTargetAddress(LatLng p) async {
    final addr = await _geo.reverse(p);
    if (mounted) setState(() => _targetAddress = addr);
  }

  void _selectPoint(LatLng point, {bool moveMap = false}) {
    setState(() => _selectedPoint = point);
    _loadTargetAddress(point);
    if (moveMap) _mapController.move(point, 16);
  }

  Future<void> _toggleMock() async {
    if (_busy) return;
    if (_engine.state != EngineState.idle) {
      setState(() => _busy = true);
      await _engine.stop();
      if (mounted) setState(() => _busy = false);
      return;
    }
    final point = _selectedPoint;
    if (point == null) {
      showDnSnackBar(context, 'Tap peta dulu untuk memilih titik.');
      return;
    }
    if (!_mockAppEnabled) {
      final go = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Mock location belum aktif'),
          content: const Text(
            'Aplikasi ini harus dipilih sebagai "mock location app" di '
            'Developer Options dulu. Buka pengaturannya sekarang?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Nanti'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Buka Pengaturan'),
            ),
          ],
        ),
      );
      if (go == true) {
        await _engine.mock.openDeveloperSettings();
        await _refreshMockAppStatus();
      }
      return;
    }
    setState(() => _busy = true);
    final ok = await _engine.teleport(point);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      await widget.store.addHistory(
        HistoryEntry(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          lat: point.latitude,
          lng: point.longitude,
          label: _targetAddress ?? 'Titik peta',
          at: DateTime.now(),
        ),
      );
      if (!mounted) return;
      showDnSnackBar(
        context,
        'Lokasi palsu aktif: ${point.latitude.toStringAsFixed(5)}, '
        '${point.longitude.toStringAsFixed(5)}',
      );
    } else {
      showDnSnackBar(context, 'Gagal memasang lokasi palsu.');
    }
  }

  Future<void> _toggleFavorite() async {
    final point = _selectedPoint;
    if (point == null) {
      showDnSnackBar(context, 'Pilih titik dulu di peta.');
      return;
    }
    final favs = await widget.store.loadFavorites();
    if (!mounted) return;
    final exists = favs.any((f) =>
        (f.lat - point.latitude).abs() < 0.00001 &&
        (f.lng - point.longitude).abs() < 0.00001);
    if (exists) {
      showDnSnackBar(context, 'Titik ini sudah ada di favorit.');
      return;
    }
    final name = await _askName(context, 'Nama favorit');
    if (name == null || name.isEmpty) return;
    await widget.store.addFavorite(
      Favorite(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        lat: point.latitude,
        lng: point.longitude,
        createdAt: DateTime.now(),
      ),
    );
    if (!mounted) return;
    showDnSnackBar(context, 'Ditambahkan ke favorit.');
  }

  Future<String?> _askName(BuildContext context, String title) async {
    final c = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Nama'),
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

  void _toggleMapType() {
    final current = _engine.settings.mapType;
    final next =
        current == kMapTypeSatellite ? kMapTypeStandard : kMapTypeSatellite;
    _engine.updateSettings(_engine.settings.copyWith(mapType: next));
    showDnSnackBar(context, 'Tampilan peta: ${mapTypeLabel(next)}.');
  }

  Future<void> _toggleJoystick() async {
    if (_joystickOn) {
      await _engine.mock.stopJoystick();
      if (!mounted) return;
      setState(() => _joystickOn = false);
      return;
    }
    final granted = await _engine.mock.isOverlayGranted();
    if (!mounted) return;
    if (!granted) {
      final go = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Izin overlay belum ada'),
          content: const Text(
            'Joystick mengambang butuh izin "tampil di atas aplikasi lain". '
            'Buka pengaturannya sekarang?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Nanti'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Buka Pengaturan'),
            ),
          ],
        ),
      );
      if (go == true) await _engine.mock.openOverlaySettings();
      return;
    }
    final ok = await _engine.mock.startJoystick();
    if (!mounted) return;
    setState(() => _joystickOn = ok);
    if (!ok) showDnSnackBar(context, 'Gagal menampilkan joystick.');
  }

  @override
  Widget build(BuildContext context) {
    final mockActive = _engine.state != EngineState.idle;
    final settings = _engine.settings;
    final target = _selectedPoint ?? _engine.currentMockPoint;
    final real = _engine.realPoint;
    final distance = (real != null && target != null)
        ? haversineMeters(real, target)
        : null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: MarqueeStrip(
                onTap: () async {
                  final picked = await showDnThemePicker(context);
                  if (picked != null) await saveDnTheme(picked);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: InkWell(
                onTap: () async {
                  final res = await Navigator.push<PlaceResult>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SearchScreen(),
                    ),
                  );
                  if (res != null) _selectPoint(res.point, moveMap: true);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: DnColors.card,
                    border: Border.all(color: DnColors.fieldEdge),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search, color: DnColors.textDim),
                      const SizedBox(width: 10),
                      Text(
                        'Alamat atau GPS koordinat',
                        style: TextStyle(color: DnColors.textDim),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (!_mockAppEnabled)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: MaterialBanner(
                  content: const Text(
                    'Aplikasi belum dipilih sebagai mock location app. '
                    'Aktifkan di Developer Options.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () async {
                        await _engine.mock.openDeveloperSettings();
                        await _refreshMockAppStatus();
                      },
                      child: const Text('BUKA PENGATURAN'),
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
                      initialCenter: _initialCenter,
                      initialZoom: 15,
                      onTap: (tapPosition, point) => _selectPoint(point),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            tileUrlTemplateFor(settings.mapType),
                        userAgentPackageName: 'com.dn.fakegps',
                        tileProvider: CachedTileProvider(cacheDir: dnTileDir),
                      ),
                      if (_engine.currentRoute.isNotEmpty)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: _engine.currentRoute,
                              color: DnColors.accent,
                              strokeWidth: 4,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          if (real != null)
                            Marker(
                              point: real,
                              width: 24,
                              height: 24,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          if (target != null)
                            Marker(
                              point: target,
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
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Column(
                      children: [
                        _mapButton(
                          Icons.my_location,
                          'Lokasi saya',
                          () async {
                            final p =
                                await _engine.refreshRealPosition();
                            if (p != null) {
                              _mapController.move(p, 16);
                              _loadCurrentAddress();
                            }
                          },
                        ),
                        const SizedBox(height: 8),
                        _mapButton(
                          Icons.star,
                          'Favorit',
                          _toggleFavorite,
                        ),
                        const SizedBox(height: 8),
                        _mapButton(
                          Icons.gamepad,
                          'Joystick',
                          _toggleJoystick,
                          active: _joystickOn,
                        ),
                        const SizedBox(height: 8),
                        _mapButton(
                          Icons.route,
                          'Rute',
                          widget.onOpenRoutes,
                        ),
                        const SizedBox(height: 8),
                        _mapButton(
                          Icons.layers,
                          'Jenis peta: ${mapTypeLabel(settings.mapType)}',
                          _toggleMapType,
                          active: settings.mapType == kMapTypeSatellite,
                        ),
                        const SizedBox(height: 8),
                        _mapButton(
                          Icons.settings,
                          'Pengaturan',
                          widget.onOpenSettings,
                        ),
                      ],
                    ),
                  ),
                  if (target != null)
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        color: DnColors.card,
                        child: Text(
                          'Lat:${target.latitude.toStringAsFixed(7)}\n'
                          'Lng:${target.longitude.toStringAsFixed(7)}'
                          '${distance != null ? '\nJarak: ${formatDistance(distance, settings.distanceUnit)}' : ''}',
                          style: TextStyle(
                            color: DnColors.dangerText,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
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
                  _locationRow(
                    'Lokasi Saat Ini',
                    real == null
                        ? 'Belum diketahui — tap ikon lokasi.'
                        : (_currentAddress ??
                            '${real.latitude.toStringAsFixed(5)}, '
                                '${real.longitude.toStringAsFixed(5)}'),
                    real == null
                        ? null
                        : plusCodeEncode(
                            real.latitude, real.longitude),
                    onEdit: real == null
                        ? null
                        : () => _mapController.move(real, 16),
                  ),
                  const SizedBox(height: 10),
                  _locationRow(
                    'Lokasi Target',
                    target == null
                        ? 'Belum dipilih — tap peta.'
                        : (_targetAddress ??
                            '${target.latitude.toStringAsFixed(5)}, '
                                '${target.longitude.toStringAsFixed(5)}'),
                    target == null
                        ? null
                        : plusCodeEncode(
                            target.latitude, target.longitude),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        mockActive
                            ? Icons.location_on
                            : Icons.location_off,
                        color: mockActive
                            ? DnColors.green
                            : DnColors.textDim,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          mockActive
                              ? 'Lokasi palsu AKTIF'
                                  '${_engine.state == EngineState.navigating || _engine.state == EngineState.multiRoute ? ' — bergerak ${formatDistance(_engine.totalDistanceMeters, settings.distanceUnit)}' : ''}'
                              : 'Lokasi palsu tidak aktif',
                          style: TextStyle(
                            color: mockActive
                                ? DnColors.green
                                : DnColors.textDim,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (mockActive &&
                          (_engine.state == EngineState.navigating ||
                              _engine.state == EngineState.multiRoute))
                        Text(
                          '${_engine.currentSpeedKmh.toStringAsFixed(1)} km/h',
                          style: TextStyle(color: DnColors.textDim),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: BoxButton(
                          label: mockActive ? 'Berhenti' : 'Mulai',
                          icon: mockActive
                              ? Icons.stop
                              : Icons.play_arrow,
                          onPressed: _busy ? null : _toggleMock,
                          busy: _busy,
                          danger: mockActive,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: BoxButton(
                          label: 'Favorit & Riwayat',
                          icon: Icons.history,
                          outline: true,
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => FavoritesScreen(
                                  store: widget.store,
                                  engine: _engine,
                                  onPick: (p) {
                                    _selectPoint(p, moveMap: true);
                                  },
                                ),
                              ),
                            );
                          },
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

  Widget _mapButton(
    IconData icon,
    String tooltip,
    VoidCallback onPressed, {
    bool active = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: active ? DnColors.accent : DnColors.card,
        border: Border.all(color: DnColors.fieldEdge),
      ),
      child: IconButton(
        icon: Icon(
          icon,
          color: active ? DnColors.onAccent : DnColors.text,
        ),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }

  Widget _locationRow(
    String title,
    String address,
    String? plusCode, {
    VoidCallback? onEdit,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: DnColors.dangerText,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                address,
                style: TextStyle(color: DnColors.text, fontSize: 13),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (plusCode != null)
                Text(
                  plusCode,
                  style: TextStyle(
                    color: DnColors.textDim,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
        if (onEdit != null)
          FilledButton(
            onPressed: onEdit,
            style: FilledButton.styleFrom(
              backgroundColor: DnColors.dangerBg,
              foregroundColor: DnColors.dangerText,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(dnCorner),
              ),
            ),
            child: const Text('Ubah'),
          ),
      ],
    );
  }
}

/// Daftarkan handler joystick dari Kotlin ke engine (sekali saja).
extension on MovementEngine {
  void setJoystickHandlerSafe() {
    mock.setJoystickHandler(
      (dx, dy) => joystickMove(dx, dy),
      () {},
    );
  }
}
