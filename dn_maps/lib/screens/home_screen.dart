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

/// Tab Lokasi — layar utama (Revisi 5):
/// bilah cari mengambang di atas peta, satu FAB aksi, pin target +
/// titik lokasi asli berhalo, panel bawah berupa bottom sheet yang
/// bisa dilipat (tertutup: Lokasi Target + Mulai; terbuka: detail
/// lengkap). Tetap gaya kotak/boxy.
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

  /// Tinggi panel bawah saat tertutup (dipakai juga untuk posisi FAB).
  static const double _collapsedSheetPx = 180;

  final MapController _mapController = MapController();
  final _geo = GeocodingService();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  LatLng? _selectedPoint;
  String? _currentAddress;
  String? _targetAddress;
  bool _mockAppEnabled = false;
  bool _busy = false;
  bool _joystickOn = false;
  bool _sheetExpanded = false;
  double _sheetMinSize = 0.25;

  MovementEngine get _engine => widget.engine;

  @override
  void initState() {
    super.initState();
    _refreshMockAppStatus();
    _engine.refreshRealPosition().then((_) => _loadCurrentAddress());
    _engine.addListener(_onEngineChanged);
    _engine.setJoystickHandlerSafe();
    _sheetController.addListener(_onSheetSizeChanged);
  }

  void _onEngineChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _onSheetSizeChanged() {
    if (!_sheetController.isAttached || !mounted) return;
    final expanded = _sheetController.size > 0.5;
    if (expanded != _sheetExpanded) {
      setState(() => _sheetExpanded = expanded);
    }
  }

  void _toggleSheet() {
    if (!_sheetController.isAttached) return;
    _sheetController.animateTo(
      _sheetExpanded ? _sheetMinSize : 0.85,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _sheetController.removeListener(_onSheetSizeChanged);
    _sheetController.dispose();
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

  Future<void> _goToRealLocation() async {
    final p = await _engine.refreshRealPosition();
    if (p != null) {
      _mapController.move(p, 16);
      _loadCurrentAddress();
    }
  }

  void _openFavorites() {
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

  /// Panel aksi — satu FAB membuka keenam aksi yang dulu berjejer
  /// di kolom kanan peta (Revisi 5: peta jadi lega).
  Future<void> _showActionPanel() async {
    final settings = _engine.settings;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: DnColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(dnCorner),
          topRight: Radius.circular(dnCorner),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: DnColors.textFaint,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ListTile(
              leading: Icon(Icons.my_location, color: DnColors.accent),
              title: const Text('Lokasi saya'),
              subtitle: const Text('Pindah peta ke posisi saat ini'),
              onTap: () {
                Navigator.pop(ctx);
                _goToRealLocation();
              },
            ),
            ListTile(
              leading: Icon(Icons.star, color: DnColors.accent),
              title: const Text('Favorit'),
              subtitle: const Text('Favorit & Riwayat tersimpan'),
              onTap: () {
                Navigator.pop(ctx);
                _openFavorites();
              },
            ),
            ListTile(
              leading: Icon(Icons.gamepad, color: DnColors.accent),
              title: const Text('Joystick'),
              subtitle: Text(
                _joystickOn
                    ? 'Aktif — tap untuk mematikan'
                    : 'Tampil di atas aplikasi lain',
              ),
              trailing: _joystickOn
                  ? Icon(Icons.check_circle, color: DnColors.accent)
                  : null,
              onTap: () {
                Navigator.pop(ctx);
                _toggleJoystick();
              },
            ),
            ListTile(
              leading: Icon(Icons.route, color: DnColors.accent),
              title: const Text('Rute'),
              subtitle: const Text('Buka Banyak Rute'),
              onTap: () {
                Navigator.pop(ctx);
                widget.onOpenRoutes();
              },
            ),
            ListTile(
              leading: Icon(Icons.layers, color: DnColors.accent),
              title: const Text('Jenis peta'),
              subtitle: Text(
                'Saat ini: ${mapTypeLabel(settings.mapType)} '
                '— tap untuk beralih',
              ),
              onTap: () {
                Navigator.pop(ctx);
                _toggleMapType();
              },
            ),
            ListTile(
              leading: Icon(Icons.settings, color: DnColors.accent),
              title: const Text('Pengaturan'),
              onTap: () {
                Navigator.pop(ctx);
                widget.onOpenSettings();
              },
            ),
          ],
        ),
      ),
    ),
  );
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            final minSize =
                (_collapsedSheetPx / constraints.maxHeight).clamp(0.18, 0.35);
            _sheetMinSize = minSize;
            return Stack(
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
                      urlTemplate: tileUrlTemplateFor(settings.mapType),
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
                // Bilah atas mengambang: marquee + cari + spanduk + Lat/Lng.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
                        child: MarqueeStrip(),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: InkWell(
                          onTap: () async {
                            final res =
                                await Navigator.push<PlaceResult>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SearchScreen(),
                              ),
                            );
                            if (res != null) {
                              _selectPoint(res.point, moveMap: true);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              color: DnColors.card,
                              border:
                                  Border.all(color: DnColors.fieldEdge),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x26000000),
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.search,
                                    color: DnColors.textDim),
                                const SizedBox(width: 10),
                                Text(
                                  'Alamat atau GPS koordinat',
                                  style:
                                      TextStyle(color: DnColors.textDim),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (!_mockAppEnabled)
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          child: MaterialBanner(
                            content: const Text(
                              'Aplikasi belum dipilih sebagai mock '
                              'location app. Aktifkan di Developer Options.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () async {
                                  await _engine.mock
                                      .openDeveloperSettings();
                                  await _refreshMockAppStatus();
                                },
                                child: const Text('BUKA PENGATURAN'),
                              ),
                            ],
                          ),
                        ),
                      if (target != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding:
                                const EdgeInsets.only(left: 12, top: 4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: DnColors.card,
                                border: Border.all(
                                    color: DnColors.fieldEdge),
                              ),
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
                        ),
                    ],
                  ),
                ),
                // Satu FAB aksi (Revisi 5) — di atas panel tertutup.
                Positioned(
                  right: 16,
                  bottom: _collapsedSheetPx + 16,
                  child: FloatingActionButton(
                    heroTag: 'map_actions',
                    onPressed: _showActionPanel,
                    tooltip: 'Aksi peta',
                    backgroundColor: DnColors.accent,
                    foregroundColor: DnColors.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(dnCorner),
                    ),
                    child: const Icon(Icons.layers, size: 28),
                  ),
                ),
                // Panel bawah lipat (Revisi 5).
                DraggableScrollableSheet(
                  controller: _sheetController,
                  initialChildSize: minSize,
                  minChildSize: minSize,
                  maxChildSize: 0.85,
                  snap: true,
                  snapSizes: [minSize, 0.85],
                  builder: (context, scrollController) {
                    return Container(
                      decoration: BoxDecoration(
                        color: DnColors.card,
                        border: Border(
                          top: BorderSide(color: DnColors.fieldEdge),
                          left: BorderSide(color: DnColors.fieldEdge),
                          right: BorderSide(color: DnColors.fieldEdge),
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(dnCorner),
                          topRight: Radius.circular(dnCorner),
                        ),
                      ),
                      child: SingleChildScrollView(
                        controller: scrollController,
                        child: _sheetContent(
                            mockActive, settings, target, real),
                      ),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Isi panel bawah. Tertutup: hanya Lokasi Target + Mulai.
  /// Ditarik ke atas: Lokasi Saat Ini + Lokasi Target + status + Mulai.
  Widget _sheetContent(
    bool mockActive,
    AppSettings settings,
    LatLng? target,
    LatLng? real,
  ) {
    final targetText = target == null
        ? 'Belum dipilih — tap peta.'
        : (_targetAddress ??
            '${target.latitude.toStringAsFixed(5)}, '
                '${target.longitude.toStringAsFixed(5)}');
    final targetPlus = target == null
        ? null
        : plusCodeEncode(target.latitude, target.longitude);
    final currentText = real == null
        ? 'Belum diketahui — tap ikon lokasi.'
        : (_currentAddress ??
            '${real.latitude.toStringAsFixed(5)}, '
                '${real.longitude.toStringAsFixed(5)}');
    final currentPlus =
        real == null ? null : plusCodeEncode(real.latitude, real.longitude);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: GestureDetector(
              key: const Key('sheet-handle'),
              onTap: _toggleSheet,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: DnColors.textFaint,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (_sheetExpanded) ...[
            _locationRow(
              'Lokasi Saat Ini',
              currentText,
              currentPlus,
              onEdit: real == null
                  ? null
                  : () => _mapController.move(real, 16),
            ),
            const SizedBox(height: 10),
          ],
          _locationRow(
            'Lokasi Target',
            targetText,
            targetPlus,
            onStar: target == null ? null : _toggleFavorite,
          ),
          if (_sheetExpanded) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  mockActive ? Icons.location_on : Icons.location_off,
                  color:
                      mockActive ? DnColors.green : DnColors.textDim,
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
                      color:
                          mockActive ? DnColors.green : DnColors.textDim,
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
          ],
          const SizedBox(height: 10),
          BoxButton(
            label: mockActive ? 'Berhenti' : 'Mulai',
            icon: mockActive ? Icons.stop : Icons.play_arrow,
            onPressed: _busy ? null : _toggleMock,
            busy: _busy,
            danger: mockActive,
          ),
        ],
      ),
    );
  }

  Widget _locationRow(
    String title,
    String address,
    String? plusCode, {
    VoidCallback? onEdit,
    VoidCallback? onStar,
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
        if (onStar != null)
          IconButton(
            icon: const Icon(Icons.star_border),
            tooltip: 'Simpan ke favorit',
            color: DnColors.accent,
            onPressed: onStar,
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
