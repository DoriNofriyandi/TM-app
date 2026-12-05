import 'dart:async';
import 'dart:math';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'geo.dart';
import 'gpx.dart';
import 'mock_location.dart';
import 'models.dart';

/// Keadaan mesin gerak.
enum EngineState { idle, teleport, navigating, multiRoute, recording }

/// Mesin gerak lokasi palsu: teleport, navigasi rute, rute multi-titik,
/// joystick, rekam rute asli, dan jadwal otomatis.
///
/// Semua pergerakan bermuara ke [MockLocationService.setMockLocation] tiap
/// detik (atau tiap tick), supaya aplikasi lain membaca lokasi yang bergerak.
class MovementEngine extends ChangeNotifier {
  final MockLocationService _mock;
  final Random _random = Random();

  /// Akses layanan mock (untuk layar: cek status, joystick, dll).
  MockLocationService get mock => _mock;

  AppSettings settings;
  EngineState state = EngineState.idle;

  /// Titik palsu saat ini (bila mock aktif).
  LatLng? currentMockPoint;

  /// Posisi asli HP terakhir (bila izin lokasi diberikan).
  LatLng? realPoint;

  /// Rute yang sedang diikuti (titik-titik hasil interpolasi).
  List<LatLng> currentRoute = [];

  /// Indeks titik rute yang sedang dituju.
  int routeIndex = 0;

  /// Kemajuan rute 0..1.
  double get progress =>
      currentRoute.length < 2 ? 0 : routeIndex / (currentRoute.length - 1);

  /// Jarak tempuh (meter) sejak navigasi dimulai.
  double totalDistanceMeters = 0;

  /// Kecepatan sesaat (km/h) — untuk tampilan.
  double currentSpeedKmh = 0;

  /// Sisa detik jeda di titik pemberhentian (multi-rute).
  int dwellRemaining = 0;

  Timer? _timer;
  StreamSubscription<Position>? _recordingSub;
  List<GpxPoint> _recorded = [];

  /// Dipanggil saat tiba di tujuan akhir.
  void Function()? onArrive;

  /// Dipanggil saat rute MULTI-titik selesai dijalankan (tiba di titik
  /// terakhir). Dipakai tab Banyak Rute untuk menyimpan rute ke
  /// Riwayat Rute (Revisi 9). Tidak dipanggil bila rute dihentikan
  /// di tengah jalan atau bila yang jalan adalah teleport/navigasi
  /// biasa.
  void Function()? onMultiRouteFinished;

  MovementEngine(this._mock, {required this.settings});

  void updateSettings(AppSettings s) {
    settings = s;
    onSettingsChanged?.call(s);
    notifyListeners();
  }

  /// Dipanggil saat pengaturan berubah (dipakai main untuk menyimpan
  /// pengaturan ke disk).
  void Function(AppSettings s)? onSettingsChanged;

  // ------------------------------------------------------------------
  // Teleport
  // ------------------------------------------------------------------

  /// Pindah instan ke [point] dan tahan di sana.
  Future<bool> teleport(LatLng point) async {
    final ok = await _mock.setMockLocation(
      point,
      altitude: settings.altitude,
      accuracy: settings.accuracy,
    );
    if (!ok) return false;
    currentMockPoint = point;
    state = EngineState.teleport;
    totalDistanceMeters = 0;
    currentSpeedKmh = 0;
    await _mock.startKeepRunning();
    _startTick(const Duration(seconds: 1));
    notifyListeners();
    return true;
  }

  /// Hentikan semua mock (teleport / navigasi / rute).
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    await _recordingSub?.cancel();
    _recordingSub = null;
    await _mock.stopMockLocation();
    await _mock.stopKeepRunning();
    await _mock.stopJoystick();
    currentMockPoint = null;
    currentRoute = [];
    routeIndex = 0;
    dwellRemaining = 0;
    currentSpeedKmh = 0;
    state = EngineState.idle;
    notifyListeners();
  }

  // ------------------------------------------------------------------
  // Navigasi & rute multi-titik
  // ------------------------------------------------------------------

  /// Ikuti [routePoints] (sudah berupa titik-titik rapat hasil OSRM atau
  /// interpolasi) dengan kecepatan dari pengaturan.
  Future<bool> startRoute(
    List<LatLng> routePoints, {
    required bool multi,
  }) async {
    if (routePoints.length < 2) return false;
    final ok = await _mock.setMockLocation(
      routePoints.first,
      altitude: settings.altitude,
      accuracy: settings.accuracy,
    );
    if (!ok) return false;
    currentRoute = routePoints;
    routeIndex = 0;
    currentMockPoint = routePoints.first;
    totalDistanceMeters = 0;
    dwellRemaining = 0;
    state = multi ? EngineState.multiRoute : EngineState.navigating;
    await _mock.startKeepRunning();
    _startTick(const Duration(seconds: 1));
    notifyListeners();
    return true;
  }

  /// Jalankan rute dari daftar waypoint ASLI (bukan titik interpolasi):
  /// diinterpolasi rapat, indeks waypoint dihitung untuk jeda otomatis,
  /// lalu dijalankan sebagai rute multi-titik. Dipakai Profil rute,
  /// Jadwal rute, dan Riwayat Rute (Revisi 9). Mode/kecepatan dari
  /// rute diterapkan ke pengaturan bila diberikan.
  Future<bool> startRouteFromWaypoints(
    List<LatLng> waypoints, {
    String? moveMode,
    double? speedKmh,
  }) async {
    if (waypoints.length < 2) return false;
    if (moveMode != null || speedKmh != null) {
      updateSettings(
        settings.copyWith(
          moveMode: moveMode ?? settings.moveMode,
          speedKmh: speedKmh ?? settings.speedKmh,
        ),
      );
    }
    final route = interpolateRoute(waypoints, 10);
    waypointIndices = waypoints
        .map((w) => nearestRouteIndex(route, w))
        .where((i) => i > 0 && i < route.length - 1)
        .toSet();
    return startRoute(route, multi: true);
  }

  void _startTick(Duration interval) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => _tick());
  }

  Future<void> _tick() async {
    // Teleport: tahan posisi (kirim ulang tiap detik).
    if (state == EngineState.teleport) {
      final p = currentMockPoint;
      if (p != null) {
        await _mock.setMockLocation(
          _maybeRandomized(p),
          altitude: settings.altitude,
          accuracy: settings.accuracy,
        );
      }
      return;
    }
    // Navigasi / multi-rute.
    if (state != EngineState.navigating && state != EngineState.multiRoute) {
      return;
    }
    if (currentRoute.isEmpty) return;

    // Jeda di titik pemberhentian (multi-rute).
    if (dwellRemaining > 0) {
      dwellRemaining--;
      currentSpeedKmh = 0;
      notifyListeners();
      return;
    }

    // Gerakan natural: kadang berhenti sejenak seperti manusia.
    if (settings.naturalMovement && shouldPause(_random)) {
      currentSpeedKmh = 0;
      notifyListeners();
      return;
    }

    final speedKmh = settings.naturalMovement
        ? jitteredSpeed(settings.speedKmh, _random)
        : settings.speedKmh;
    currentSpeedKmh = speedKmh;
    var stepMeters = speedKmh * 1000 / 3600; // per 1 detik

    var current = currentMockPoint ?? currentRoute[routeIndex];
    while (stepMeters > 0 && routeIndex < currentRoute.length - 1) {
      final target = currentRoute[routeIndex + 1];
      final dist = haversineMeters(current, target);
      if (dist <= stepMeters) {
        stepMeters -= dist;
        totalDistanceMeters += dist;
        current = target;
        routeIndex++;
        // Jeda otomatis di tiap titik rute (multi-rute).
        if (state == EngineState.multiRoute &&
            settings.dwellSeconds > 0 &&
            routeIndex < currentRoute.length - 1 &&
            _isWaypoint(routeIndex)) {
          dwellRemaining = settings.dwellSeconds;
          break;
        }
      } else {
        final bearing = bearingDegrees(current, target);
        current = destinationPoint(current, bearing, stepMeters);
        totalDistanceMeters += stepMeters;
        stepMeters = 0;
      }
    }

    currentMockPoint = current;
    await _mock.setMockLocation(
      _maybeRandomized(current),
      altitude: settings.altitude,
      accuracy: settings.accuracy,
    );

    // Tiba di tujuan akhir.
    if (routeIndex >= currentRoute.length - 1) {
      final wasMulti = state == EngineState.multiRoute;
      state = EngineState.teleport;
      currentSpeedKmh = 0;
      notifyListeners();
      onArrive?.call();
      if (wasMulti) onMultiRouteFinished?.call();
      return;
    }
    notifyListeners();
  }

  /// Titik rute yang merupakan waypoint asli (bukan titik interpolasi):
  /// pendekatan sederhana — jeda hanya di titik yang jaraknya dari titik
  /// awal rute merupakan kelipatan kasar tidak dipakai; sebagai gantinya
  /// jeda diterapkan di setiap titik bernomor yang disimpan di
  /// [waypointIndices].
  Set<int> waypointIndices = {};

  bool _isWaypoint(int index) => waypointIndices.contains(index);

  LatLng _maybeRandomized(LatLng p) {
    if (!settings.randomize) return p;
    return randomOffset(p, settings.randomRadius, _random);
  }

  // ------------------------------------------------------------------
  // Joystick
  // ------------------------------------------------------------------

  /// Gerakkan titik palsu sesuai vektor joystick (dx, dy dalam [-1, 1]).
  /// Dipanggil tiap event drag dari overlay.
  Future<void> joystickMove(double dx, double dy) async {
    final base = currentMockPoint;
    if (base == null || (dx == 0 && dy == 0)) return;
    // Satu event ~0,1 detik gerak.
    final step = settings.speedKmh * 1000 / 3600 * 0.1;
    final bearing = atan2(dx, -dy) * 180 / pi; // utara = -dy
    final next = destinationPoint(base, bearing, step * sqrt(dx * dx + dy * dy));
    currentMockPoint = next;
    await _mock.setMockLocation(
      next,
      altitude: settings.altitude,
      accuracy: settings.accuracy,
    );
    notifyListeners();
  }

  // ------------------------------------------------------------------
  // Lokasi asli + rekam rute
  // ------------------------------------------------------------------

  /// Posisi asli HP saat ini (minta izin bila perlu). Null bila ditolak.
  Future<LatLng?> refreshRealPosition() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return null;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
        ),
      ).timeout(const Duration(seconds: 10));
      realPoint = LatLng(pos.latitude, pos.longitude);
      notifyListeners();
      return realPoint;
    } catch (_) {
      return null;
    }
  }

  /// Mulai merekam rute asli (GPS nyata) — untuk diputar ulang sebagai GPX.
  Future<bool> startRecording() async {
    final ok = await refreshRealPosition();
    if (ok == null) return false;
    _recorded = [
      GpxPoint(lat: ok.latitude, lng: ok.longitude, time: DateTime.now()),
    ];
    state = EngineState.recording;
    _recordingSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 5,
      ),
    ).listen((pos) {
      _recorded.add(
        GpxPoint(
          lat: pos.latitude,
          lng: pos.longitude,
          ele: pos.altitude,
          time: DateTime.now(),
        ),
      );
      notifyListeners();
    });
    notifyListeners();
    return true;
  }

  /// Berhenti merekam dan kembalikan treknya (null bila titik < 2).
  Future<GpxTrack?> stopRecording({String name = 'Rekaman rute'}) async {
    await _recordingSub?.cancel();
    _recordingSub = null;
    final track = _recorded.length >= 2
        ? GpxTrack(name: name, points: List.of(_recorded))
        : null;
    _recorded = [];
    state = EngineState.idle;
    notifyListeners();
    return track;
  }

  /// Jumlah titik yang sudah direkam.
  int get recordedCount => _recorded.length;

  // ------------------------------------------------------------------
  // Jadwal otomatis
  // ------------------------------------------------------------------

  /// Periksa jadwal yang jatuh tempo pada [now]; bila ada, terapkan
  /// lokasinya (teleport, atau jalankan rutenya bila jadwal menyimpan
  /// rute — Revisi 9) dan kembalikan entri itu. Dipanggil berkala
  /// (tiap 30 detik) dari main.
  Future<ScheduleEntry?> applyDueSchedule(
    List<ScheduleEntry> schedules,
    DateTime now,
  ) async {
    for (final s in schedules) {
      if (!s.matches(now)) continue;
      if (s.isRoute) {
        // Jangan mulai ulang bila rutenya sedang berjalan, atau bila
        // sudah tiba di titik akhir rute (timer 30 detik bisa mengenai
        // menit yang sama dua kali).
        if (state == EngineState.multiRoute) continue;
        final p = currentMockPoint;
        if (p != null &&
            state == EngineState.teleport &&
            haversineMeters(p, s.routePoints!.last) < 20) {
          continue;
        }
        final ok = await startRouteFromWaypoints(
          s.routePoints!,
          moveMode: s.moveMode,
          speedKmh: s.speedKmh,
        );
        if (ok) return s;
        continue;
      }
      // Jangan terapkan ulang bila sudah di titik itu.
      final p = currentMockPoint;
      if (p != null &&
          haversineMeters(p, LatLng(s.lat, s.lng)) < 20 &&
          state == EngineState.teleport) {
        return null;
      }
      final ok = await teleport(LatLng(s.lat, s.lng));
      if (ok) return s;
    }
    return null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recordingSub?.cancel();
    super.dispose();
  }
}
