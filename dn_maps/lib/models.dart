// Model data murni untuk DN Maps (tanpa dependensi Flutter).
import 'package:latlong2/latlong.dart';

/// Label mode gerak untuk tampilan ('walk' -> 'Jalan', dst).
String moveModeLabel(String mode) => switch (mode) {
  'bike' => 'Sepeda',
  'drive' => 'Mobil',
  _ => 'Jalan',
};

/// Serialisasi daftar titik rute: [{'lat': .., 'lng': ..}, ...].
List<Map<String, double>> routePointsToJson(List<LatLng> points) =>
    points
        .map((p) => {'lat': p.latitude, 'lng': p.longitude})
        .toList();

/// Deserialisasi daftar titik rute; null bila tidak ada / bukan daftar.
List<LatLng>? routePointsFromJson(dynamic raw) {
  if (raw == null) return null;
  final points = <LatLng>[];
  for (final e in (raw as List<dynamic>)) {
    final m = e as Map<String, dynamic>;
    points.add(
      LatLng((m['lat'] as num).toDouble(), (m['lng'] as num).toDouble()),
    );
  }
  return points;
}

/// Satu rute tersimpan di Riwayat Rute (Revisi 9): waypoint ASLI yang
/// diketuk pengguna (bukan titik hasil interpolasi), beserta mode,
/// kecepatan, dan jarak total saat rute dibuat.
class SavedRoute {
  const SavedRoute({
    required this.id,
    required this.name,
    required this.points,
    required this.moveMode,
    required this.speedKmh,
    required this.distanceMeters,
    required this.createdAt,
  });

  final String id;
  final String name;
  final List<LatLng> points;
  final String moveMode; // 'walk' | 'bike' | 'drive'
  final double speedKmh;
  final double distanceMeters;
  final DateTime createdAt;

  int get pointCount => points.length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'points': routePointsToJson(points),
    'moveMode': moveMode,
    'speedKmh': speedKmh,
    'distanceMeters': distanceMeters,
    'createdAt': createdAt.toIso8601String(),
  };

  factory SavedRoute.fromJson(Map<String, dynamic> json) => SavedRoute(
    id: json['id'] as String,
    name: json['name'] as String,
    points: routePointsFromJson(json['points']) ?? const [],
    moveMode: json['moveMode'] as String? ?? 'walk',
    speedKmh: (json['speedKmh'] as num?)?.toDouble() ?? 5,
    distanceMeters: (json['distanceMeters'] as num?)?.toDouble() ?? 0,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

/// Lokasi favorit yang disimpan pengguna.
class Favorite {
  const Favorite({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.createdAt,
  });

  final String id;
  final String name;
  final double lat;
  final double lng;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'lat': lat,
    'lng': lng,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Favorite.fromJson(Map<String, dynamic> json) => Favorite(
    id: json['id'] as String,
    name: json['name'] as String,
    lat: (json['lat'] as num).toDouble(),
    lng: (json['lng'] as num).toDouble(),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

/// Satu entri riwayat teleport.
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.lat,
    required this.lng,
    required this.label,
    required this.at,
  });

  final String id;
  final double lat;
  final double lng;
  final String label;
  final DateTime at;

  Map<String, dynamic> toJson() => {
    'id': id,
    'lat': lat,
    'lng': lng,
    'label': label,
    'at': at.toIso8601String(),
  };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
    id: json['id'] as String,
    lat: (json['lat'] as num).toDouble(),
    lng: (json['lng'] as num).toDouble(),
    label: json['label'] as String,
    at: DateTime.parse(json['at'] as String),
  );
}

/// Profil lokasi (mis. Rumah, Kantor) untuk widget & akses cepat.
/// Revisi 9: profil bisa juga menyimpan RUTE (bukan satu titik) —
/// [routePoints] terisi berarti profil rute: diketuk, rutenya
/// dijalankan, bukan teleport. [lat]/[lng] tetap diisi titik awal
/// rute supaya data lama & widget tetap kompatibel.
class LocationProfile {
  const LocationProfile({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    this.routePoints,
    this.moveMode,
    this.speedKmh,
  });

  final String id;
  final String name;
  final double lat;
  final double lng;
  final List<LatLng>? routePoints;
  final String? moveMode;
  final double? speedKmh;

  /// True bila profil ini menyimpan rute multi-titik.
  bool get isRoute =>
      routePoints != null && routePoints!.length >= 2;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'lat': lat,
    'lng': lng,
    if (routePoints != null) 'points': routePointsToJson(routePoints!),
    if (moveMode != null) 'moveMode': moveMode,
    if (speedKmh != null) 'speedKmh': speedKmh,
  };

  factory LocationProfile.fromJson(Map<String, dynamic> json) =>
      LocationProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        routePoints: routePointsFromJson(json['points']),
        moveMode: json['moveMode'] as String?,
        speedKmh: (json['speedKmh'] as num?)?.toDouble(),
      );
}

/// Jadwal otomatis. [days] memakai 1=Senin .. 7=Minggu.
/// Tanpa rute: teleport ke satu titik. Revisi 9: [routePoints] terisi
/// berarti jadwal menjalankan RUTE multi-titik (bukan teleport).
/// [lat]/[lng] tetap diisi titik awal rute supaya data lama tetap
/// kompatibel.
class ScheduleEntry {
  const ScheduleEntry({
    required this.id,
    required this.label,
    required this.lat,
    required this.lng,
    required this.hour,
    required this.minute,
    required this.days,
    this.enabled = true,
    this.routePoints,
    this.moveMode,
    this.speedKmh,
  });

  final String id;
  final String label;
  final double lat;
  final double lng;
  final int hour;
  final int minute;
  final Set<int> days;
  final bool enabled;
  final List<LatLng>? routePoints;
  final String? moveMode;
  final double? speedKmh;

  /// True bila jadwal ini menjalankan rute multi-titik.
  bool get isRoute =>
      routePoints != null && routePoints!.length >= 2;

  /// Jam dalam format "08:00".
  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:'
      '${minute.toString().padLeft(2, '0')}';

  /// True bila jadwal aktif, hari ini termasuk [days], dan jam+menit cocok.
  bool matches(DateTime now) =>
      enabled &&
      days.contains(now.weekday) &&
      now.hour == hour &&
      now.minute == minute;

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'lat': lat,
    'lng': lng,
    'hour': hour,
    'minute': minute,
    // Diurutkan supaya JSON stabil.
    'days': [...days]..sort(),
    'enabled': enabled,
    if (routePoints != null) 'points': routePointsToJson(routePoints!),
    if (moveMode != null) 'moveMode': moveMode,
    if (speedKmh != null) 'speedKmh': speedKmh,
  };

  factory ScheduleEntry.fromJson(Map<String, dynamic> json) => ScheduleEntry(
    id: json['id'] as String,
    label: json['label'] as String,
    lat: (json['lat'] as num).toDouble(),
    lng: (json['lng'] as num).toDouble(),
    hour: json['hour'] as int,
    minute: json['minute'] as int,
    days: {
      for (final d in (json['days'] as List<dynamic>)) (d as num).toInt(),
    },
    enabled: json['enabled'] as bool? ?? true,
    routePoints: routePointsFromJson(json['points']),
    moveMode: json['moveMode'] as String?,
    speedKmh: (json['speedKmh'] as num?)?.toDouble(),
  );
}

/// Semua pengaturan aplikasi.
///
/// Field sengaja mutable (bukan final): engine & layar mengubah
/// [speedKmh]/[moveMode] langsung lalu menyimpan via [AppStore].
class AppSettings {
  AppSettings({
    this.altitude = 100,
    this.accuracy = 7,
    this.decimals = 7,
    this.distanceUnit = 'km',
    this.randomize = false,
    this.randomRadius = 20,
    this.stopWithoutOpening = false,
    this.speedKmh = 5,
    this.moveMode = 'walk',
    this.naturalMovement = true,
    this.dwellSeconds = 0,
    this.mapType = 'standard',
  });

  double altitude;
  double accuracy;
  int decimals;
  String distanceUnit; // 'km' atau 'mil'
  bool randomize;
  double randomRadius;
  bool stopWithoutOpening;
  double speedKmh;
  String moveMode; // 'walk' | 'bike' | 'drive'
  bool naturalMovement;
  int dwellSeconds;
  String mapType; // 'standard' | 'satellite'

  /// Pengaturan bawaan aplikasi.
  static AppSettings defaults() => AppSettings();

  /// Salinan dengan sebagian field diganti.
  AppSettings copyWith({
    double? altitude,
    double? accuracy,
    int? decimals,
    String? distanceUnit,
    bool? randomize,
    double? randomRadius,
    bool? stopWithoutOpening,
    double? speedKmh,
    String? moveMode,
    bool? naturalMovement,
    int? dwellSeconds,
    String? mapType,
  }) => AppSettings(
    altitude: altitude ?? this.altitude,
    accuracy: accuracy ?? this.accuracy,
    decimals: decimals ?? this.decimals,
    distanceUnit: distanceUnit ?? this.distanceUnit,
    randomize: randomize ?? this.randomize,
    randomRadius: randomRadius ?? this.randomRadius,
    stopWithoutOpening: stopWithoutOpening ?? this.stopWithoutOpening,
    speedKmh: speedKmh ?? this.speedKmh,
    moveMode: moveMode ?? this.moveMode,
    naturalMovement: naturalMovement ?? this.naturalMovement,
    dwellSeconds: dwellSeconds ?? this.dwellSeconds,
    mapType: mapType ?? this.mapType,
  );

  Map<String, dynamic> toJson() => {
    'altitude': altitude,
    'accuracy': accuracy,
    'decimals': decimals,
    'distanceUnit': distanceUnit,
    'randomize': randomize,
    'randomRadius': randomRadius,
    'stopWithoutOpening': stopWithoutOpening,
    'speedKmh': speedKmh,
    'moveMode': moveMode,
    'naturalMovement': naturalMovement,
    'dwellSeconds': dwellSeconds,
    'mapType': mapType,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    altitude: (json['altitude'] as num?)?.toDouble() ?? 100,
    accuracy: (json['accuracy'] as num?)?.toDouble() ?? 7,
    decimals: (json['decimals'] as num?)?.toInt() ?? 7,
    distanceUnit: json['distanceUnit'] as String? ?? 'km',
    randomize: json['randomize'] as bool? ?? false,
    randomRadius: (json['randomRadius'] as num?)?.toDouble() ?? 20,
    stopWithoutOpening: json['stopWithoutOpening'] as bool? ?? false,
    speedKmh: (json['speedKmh'] as num?)?.toDouble() ?? 5,
    moveMode: json['moveMode'] as String? ?? 'walk',
    naturalMovement: json['naturalMovement'] as bool? ?? true,
    dwellSeconds: (json['dwellSeconds'] as num?)?.toInt() ?? 0,
    mapType: json['mapType'] as String? ?? 'standard',
  );
}
