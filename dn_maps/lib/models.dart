// Model data murni untuk DN Maps (tanpa dependensi Flutter).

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
class LocationProfile {
  const LocationProfile({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
  });

  final String id;
  final String name;
  final double lat;
  final double lng;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'lat': lat,
    'lng': lng,
  };

  factory LocationProfile.fromJson(Map<String, dynamic> json) =>
      LocationProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
      );
}

/// Jadwal teleport otomatis. [days] memakai 1=Senin .. 7=Minggu.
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
  });

  final String id;
  final String label;
  final double lat;
  final double lng;
  final int hour;
  final int minute;
  final Set<int> days;
  final bool enabled;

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
    this.pinEnabled = false,
    this.theme = 'midnightNeon',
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
  bool pinEnabled;
  String theme;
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
    bool? pinEnabled,
    String? theme,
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
    pinEnabled: pinEnabled ?? this.pinEnabled,
    theme: theme ?? this.theme,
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
    'pinEnabled': pinEnabled,
    'theme': theme,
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
    pinEnabled: json['pinEnabled'] as bool? ?? false,
    theme: json['theme'] as String? ?? 'midnightNeon',
    mapType: json['mapType'] as String? ?? 'standard',
  );
}
