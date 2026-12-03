/// Model data TM Admin + format tampilan (Bahasa Indonesia).
/// Kolom mengikuti tabel server tm_devices / tm_activation_codes
/// (inspeksi backend 2026-12-03).

const List<String> _kMonthsId = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli',
  'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

/// "03 Des 2026 15:48" — format tanggal+jam ringkas ala aplikasi lama.
String formatDateTimeId(DateTime t) {
  final l = t.toLocal();
  final mon = _kMonthsId[l.month - 1].substring(0, 3);
  final dd = l.day.toString().padLeft(2, '0');
  final hh = l.hour.toString().padLeft(2, '0');
  final mm = l.minute.toString().padLeft(2, '0');
  return '$dd $mon ${l.year} $hh:$mm';
}

/// "03 Des 2026" — tanggal saja.
String formatDateId(DateTime t) {
  final l = t.toLocal();
  final mon = _kMonthsId[l.month - 1].substring(0, 3);
  final dd = l.day.toString().padLeft(2, '0');
  return '$dd $mon ${l.year}';
}

/// Waktu relatif ala aplikasi lama: "Baru saja", "4 menit lalu",
/// "2 jam lalu", "3 hari lalu", "Belum pernah" (null).
String relativeTimeId(DateTime? t, {DateTime? now}) {
  if (t == null) return 'Belum pernah';
  final n = now ?? DateTime.now();
  final d = n.difference(t.toLocal());
  if (d.isNegative || d.inSeconds < 60) return 'Baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  return '${d.inDays} hari lalu';
}

DateTime? _parseTs(dynamic v) {
  if (v == null) return null;
  if (v is DateTime) return v;
  return DateTime.tryParse(v.toString());
}

class AdminDevice {
  final String deviceId;
  final String? deviceName;
  final String? deviceModel;
  final String? appVersion;
  final String status; // 'active' | 'revoked' | lainnya
  final DateTime? lastSeenAt;
  final double? lastLat;
  final double? lastLng;
  final DateTime? locationUpdatedAt;
  final DateTime? createdAt;

  const AdminDevice({
    required this.deviceId,
    this.deviceName,
    this.deviceModel,
    this.appVersion,
    this.status = '',
    this.lastSeenAt,
    this.lastLat,
    this.lastLng,
    this.locationUpdatedAt,
    this.createdAt,
  });

  factory AdminDevice.fromJson(Map<String, dynamic> j) => AdminDevice(
        deviceId: j['device_id']?.toString() ?? '',
        deviceName: j['device_name']?.toString(),
        deviceModel: j['device_model']?.toString(),
        appVersion: j['app_version']?.toString(),
        status: j['status']?.toString() ?? '',
        lastSeenAt: _parseTs(j['last_seen_at']),
        lastLat: (j['last_lat'] as num?)?.toDouble(),
        lastLng: (j['last_lng'] as num?)?.toDouble(),
        locationUpdatedAt: _parseTs(j['location_updated_at']),
        createdAt: _parseTs(j['created_at']),
      );

  /// Nama tampil: nama pemberian admin, atau bawaan
  /// "Perangkat " + 10 aksara pertama Device ID (huruf besar,
  /// tanpa tanda hubung) seperti aplikasi lama.
  String get displayName {
    final n = deviceName?.trim() ?? '';
    if (n.isNotEmpty) return n;
    final compact = deviceId.replaceAll('-', '');
    final head = compact.length > 10 ? compact.substring(0, 10) : compact;
    return 'Perangkat ${head.toUpperCase()}';
  }

  bool get isRevoked => status == 'revoked';

  /// Online = terlihat dalam 5 menit terakhir (denyut TM tiap
  /// 2 menit selagi di depan; ambang 5 menit sesuai tampilan
  /// aplikasi lama: 4 menit lalu = Online, 5 menit = Offline).
  bool isOnline({DateTime? now}) {
    final s = lastSeenAt;
    if (s == null || isRevoked) return false;
    final n = now ?? DateTime.now();
    return n.difference(s.toLocal()) < const Duration(minutes: 5);
  }

  bool get hasLocation => lastLat != null && lastLng != null;

  String get locationText => hasLocation
      ? '${lastLat!.toStringAsFixed(5)}, ${lastLng!.toStringAsFixed(5)}'
      : 'Belum ada lokasi';

  AdminDevice copyWith({String? deviceName, String? status}) => AdminDevice(
        deviceId: deviceId,
        deviceName: deviceName ?? this.deviceName,
        deviceModel: deviceModel,
        appVersion: appVersion,
        status: status ?? this.status,
        lastSeenAt: lastSeenAt,
        lastLat: lastLat,
        lastLng: lastLng,
        locationUpdatedAt: locationUpdatedAt,
        createdAt: createdAt,
      );
}

class ActivationCode {
  final String id;
  final String deviceId;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final DateTime? usedAt;
  final String? usedByDevice;
  final bool revoked;

  const ActivationCode({
    required this.id,
    required this.deviceId,
    this.createdAt,
    this.expiresAt,
    this.usedAt,
    this.usedByDevice,
    this.revoked = false,
  });

  factory ActivationCode.fromJson(Map<String, dynamic> j) => ActivationCode(
        id: j['id']?.toString() ?? '',
        deviceId: j['device_id']?.toString() ?? '',
        createdAt: _parseTs(j['created_at']),
        expiresAt: _parseTs(j['expires_at']),
        usedAt: _parseTs(j['used_at']),
        usedByDevice: j['used_by_device']?.toString(),
        revoked: j['revoked'] == true,
      );

  /// Keadaan kode untuk label riwayat (istilah aplikasi lama:
  /// "Terpakai").
  String stateLabel({DateTime? now}) {
    if (revoked) return 'Dicabut';
    if (usedAt != null) return 'Terpakai';
    final e = expiresAt;
    final n = now ?? DateTime.now();
    if (e != null && e.toLocal().isBefore(n)) return 'Kedaluwarsa';
    return 'Belum dipakai';
  }
}

/// Hasil pembuatan kode: kode polos hanya ada SEKALI di sini
/// (server hanya menyimpan hash-nya).
class CreatedCode {
  final String code;
  final String deviceId;
  final DateTime? expiresAt;
  const CreatedCode({required this.code, required this.deviceId, this.expiresAt});
}

/// Satu kiriman Excel dari admin ke perangkat TM (fitur Kirim
/// Excel): berkas + pemetaan kolom + bulan tagihan, dikirim
/// lewat tabel tm_imports; TM tujuan mengunduh, mengimpor,
/// lalu melapor balik (status pending → delivered/failed).
class AdminImport {
  final String id;
  final String deviceId;
  final String fileName;
  final String status; // 'pending' | 'delivered' | 'failed'
  final String? result;
  final String? period;
  final DateTime? createdAt;
  final DateTime? ackAt;

  const AdminImport({
    required this.id,
    required this.deviceId,
    required this.fileName,
    required this.status,
    this.result,
    this.period,
    this.createdAt,
    this.ackAt,
  });

  factory AdminImport.fromJson(Map<String, dynamic> j) => AdminImport(
        id: j['id']?.toString() ?? '',
        deviceId: j['device_id']?.toString() ?? '',
        fileName: j['file_name']?.toString() ?? '',
        status: j['status']?.toString() ?? 'pending',
        result: j['result']?.toString(),
        period: j['period']?.toString(),
        createdAt: _parseTs(j['created_at']),
        ackAt: _parseTs(j['ack_at']),
      );

  String get statusLabel => switch (status) {
        'delivered' => 'Terkirim',
        'failed' => 'Gagal',
        _ => 'Menunggu',
      };
}
