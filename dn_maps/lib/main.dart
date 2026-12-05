import 'dart:async';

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
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: _goTab,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.location_on),
            label: 'Lokasi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.route),
            label: 'Banyak Rute',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu),
            label: 'Menu',
          ),
        ],
      ),
    );
  }
}
