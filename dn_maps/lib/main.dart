import 'dart:async';
import 'dart:ui';

import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'mock_engine.dart';
import 'mock_location.dart';
import 'screens/home_screen.dart';
import 'screens/more_screen.dart';
import 'screens/routes_screen.dart';
import 'screens/settings_screen.dart';
import 'storage.dart';
import 'theme.dart';
import 'tile_cache.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  dnTileDir = await tileCacheDir();

  final store = const AppStore();
  final settings = await store.loadSettings();

  final engine = MovementEngine(
    MockLocationService(),
    settings: settings,
  );
  runApp(DnMapsApp(store: store, engine: engine));
}

class DnMapsApp extends StatefulWidget {
  final AppStore store;
  final MovementEngine engine;
  const DnMapsApp({super.key, required this.store, required this.engine});

  @override
  State<DnMapsApp> createState() => _DnMapsAppState();
}

class _DnMapsAppState extends State<DnMapsApp> {
  int _tab = 0;
  Timer? _scheduleTimer;

  MovementEngine get _engine => widget.engine;

  @override
  void initState() {
    super.initState();
    // Simpan pengaturan ke disk setiap kali berubah.
    _engine.onSettingsChanged = (s) => widget.store.saveSettings(s);
    // Notifikasi saat tiba di tujuan akhir.
    _engine.onArrive = () {
      _engine.mock.notify(
        title: 'DN Maps',
        body: 'Sudah sampai tujuan.',
      );
    };
    // Aksi dari widget home screen / notifikasi (sekali baca).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleLaunchAction();
    });
    // Jadwal otomatis: periksa tiap 30 detik.
    _scheduleTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _checkSchedules(),
    );
  }

  @override
  void dispose() {
    _scheduleTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleLaunchAction() async {
    final action = await _engine.mock.getLaunchAction();
    if (action == null) return;
    // Native sudah mengeksekusi aksinya juga — di sini hanya
    // sinkronisasi state mesin Dart supaya UI konsisten.
    if (action['action'] == 'teleport') {
      final lat = (action['lat'] as num?)?.toDouble();
      final lng = (action['lng'] as num?)?.toDouble();
      if (lat != null && lng != null) {
        await _engine.teleport(LatLng(lat, lng));
      }
    } else if (action['action'] == 'stop') {
      await _engine.stop();
    }
  }

  Future<void> _checkSchedules() async {
    final schedules = await widget.store.loadSchedules();
    if (schedules.isEmpty) return;
    final applied = await _engine.applyDueSchedule(
      schedules,
      DateTime.now(),
    );
    if (applied != null) {
      await _engine.mock.notify(
        title: 'Jadwal DN Maps',
        body: 'Pindah ke ${applied.label} (${applied.timeLabel}).',
      );
    }
  }

  void _goTab(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    // Tema tunggal tetap (Revisi 5) — tidak ada lagi pemilih tema.
    return MaterialApp(
      title: 'DN Maps',
      theme: buildDnTheme(),
      home: _shell(),
      debugShowCheckedModeBanner: false,
    );
  }

  Widget _shell() {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          // Builder: context di sini berada DI BAWAH MaterialApp
          // (punya Navigator). Tanpa ini, Navigator.push dari context
          // State (di atas MaterialApp) gagal — bug laten sejak
          // Revisi 5, ketahuan saat tes Revisi 8 mengetuk 'Pengaturan'.
          Builder(
            builder: (innerContext) => HomeScreen(
              engine: _engine,
              store: widget.store,
              onOpenRoutes: () => _goTab(1),
              onOpenSettings: () {
                Navigator.push(
                  innerContext,
                  MaterialPageRoute(
                    builder: (_) => SettingsScreen(
                      store: widget.store,
                      engine: _engine,
                      onChanged: () => setState(() {}),
                    ),
                  ),
                );
              },
            ),
          ),
          RoutesScreen(engine: _engine, store: widget.store),
          MoreScreen(
            engine: _engine,
            store: widget.store,
            onSettingsChanged: () => setState(() {}),
          ),
        ],
      ),
      // Revisi 10: nav bawah pill mengambang ala iPhone — kapsul
      // dengan margin bawah + samping, bayangan lembut, latar
      // semi-transparan blur. Ditaruh di slot bottomNavigationBar
      // (bukan menumpuk di atas body) supaya tidak menutupi panel
      // bawah lipat di tab Lokasi.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: _pillNav(),
        ),
      ),
    );
  }

  /// Bar pill navigasi ala iPhone: kapsul 3 tab, tab aktif
  /// ber-highlight pill abu-abu.
  Widget _pillNav() {
    return Container(
      key: const Key('pill-nav'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: DnColors.card.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: DnColors.edge),
            ),
            child: Row(
              children: [
                _pillTab(
                  icon: Icons.location_on,
                  label: 'Lokasi',
                  selected: _tab == 0,
                  onTap: () => _goTab(0),
                ),
                _pillTab(
                  icon: Icons.route,
                  label: 'Banyak Rute',
                  selected: _tab == 1,
                  onTap: () => _goTab(1),
                ),
                _pillTab(
                  icon: Icons.menu,
                  label: 'Menu',
                  selected: _tab == 2,
                  onTap: () => _goTab(2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pillTab({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? DnColors.cardSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 24,
                color: selected ? DnColors.accent : DnColors.textDim,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                      selected ? FontWeight.w700 : FontWeight.normal,
                  color: selected ? DnColors.accent : DnColors.textDim,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
