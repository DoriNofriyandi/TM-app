import 'dart:async';
import 'dart:ui';

import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'mock_engine.dart';
import 'mock_location.dart';
import 'screens/home_screen.dart';
import 'screens/more_screen.dart';
import 'screens/routes_screen.dart';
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

class _DnMapsAppState extends State<DnMapsApp>
    with WidgetsBindingObserver {
  int _tab = 0;
  Timer? _scheduleTimer;

  MovementEngine get _engine => widget.engine;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    WidgetsBinding.instance.removeObserver(this);
    _scheduleTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Revisi 16: "Berhenti" dari notifikasi mengeksekusi stop di sisi
    // native saat aplikasi sudah berjalan — tanpa ini, timer Dart
    // (kirim ulang tiap 1 detik) akan menyalakan lagi mock yang baru
    // dihentikan dan UI tetap menampilkan status aktif. Baca ulang
    // aksi saat aplikasi kembali ke depan.
    if (state == AppLifecycleState.resumed) {
      _handleLaunchAction();
    }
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
          // (punya Navigator). Dulu dipakai callback Pengaturan dari
          // panel aksi (bug laten sejak Revisi 5, diperbaiki Revisi 8);
          // callback itu dihapus di Revisi 11 bersama FAB, tapi
          // Builder tetap dipertahankan supaya context HomeScreen
          // selalu berada di bawah MaterialApp.
          Builder(
            builder: (_) => HomeScreen(
              engine: _engine,
              store: widget.store,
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
