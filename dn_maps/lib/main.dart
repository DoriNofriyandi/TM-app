import 'dart:async';

import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'mock_engine.dart';
import 'mock_location.dart';
import 'pin_lock.dart';
import 'screens/home_screen.dart';
import 'screens/more_screen.dart';
import 'screens/navigation_screen.dart';
import 'screens/routes_screen.dart';
import 'screens/settings_screen.dart';
import 'storage.dart';
import 'theme.dart';
import 'tile_cache.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadDnTheme();
  dnTileDir = await tileCacheDir();

  final store = const AppStore();
  final settings = await store.loadSettings();
  // Tema dari pengaturan tersimpan menang atas tema default.
  for (final c in DnThemeChoice.values) {
    if (c.name == settings.theme) {
      dnTheme.value = c;
      break;
    }
  }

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
  bool _unlocked = false;
  Timer? _scheduleTimer;

  MovementEngine get _engine => widget.engine;

  @override
  void initState() {
    super.initState();
    _unlocked = !_engine.settings.pinEnabled;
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
    return ValueListenableBuilder<DnThemeChoice>(
      valueListenable: dnTheme,
      builder: (context, _, _) => MaterialApp(
        title: 'DN Maps',
        theme: buildDnTheme(),
        home: _unlocked ? _shell() : _pinGate(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }

  Widget _pinGate() {
    return PinScreen(
      title: 'DN Maps',
      subtitle: 'Masukkan PIN untuk membuka aplikasi.',
      onSubmit: (pin) async {
        final ok = await PinLockService(widget.store).verify(pin);
        if (ok && mounted) setState(() => _unlocked = true);
        return ok;
      },
    );
  }

  Widget _shell() {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(
            engine: _engine,
            store: widget.store,
            onOpenRoutes: () => _goTab(2),
            onOpenSettings: () {
              Navigator.push(
                context,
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
          NavigationScreen(engine: _engine),
          RoutesScreen(engine: _engine),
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
            icon: Icon(Icons.navigation),
            label: 'Navigasi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.route),
            label: 'Banyak Rute',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu),
            label: 'Tambang',
          ),
        ],
      ),
    );
  }
}
