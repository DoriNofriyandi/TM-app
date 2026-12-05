import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

/// Wrapper Dart untuk MethodChannel mock location di MainActivity (Kotlin).
///
/// Channel: 'dn_fake_gps/mock_location'
class MockLocationService {
  static const MethodChannel _channel =
      MethodChannel('dn_fake_gps/mock_location');

  /// Pasang lokasi palsu di [point]. Mengembalikan false bila aplikasi belum
  /// dipilih sebagai mock location app di Developer Options.
  /// [altitude] dan [accuracy] opsional (bawaan 0.0 / 3.0 seperti dulu).
  Future<bool> setMockLocation(
    LatLng point, {
    double altitude = 0,
    double accuracy = 3,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('setMockLocation', {
        'lat': point.latitude,
        'lng': point.longitude,
        'alt': altitude,
        'acc': accuracy,
      });
      return ok ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Hentikan mock location dan kembalikan lokasi asli.
  Future<bool> stopMockLocation() async {
    try {
      final ok = await _channel.invokeMethod<bool>('stopMockLocation');
      return ok ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Apakah aplikasi ini sudah dipilih sebagai mock location app.
  Future<bool> isMockLocationEnabled() async {
    try {
      final ok = await _channel.invokeMethod<bool>('isMockLocationEnabled');
      return ok ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Buka halaman Developer Options di Pengaturan.
  Future<void> openDeveloperSettings() async {
    try {
      await _channel.invokeMethod('openDeveloperSettings');
    } on PlatformException {
      // Abaikan — pengguna bisa membuka manual.
    }
  }

  /// Tampilkan notifikasi lokal (via NotificationManager native).
  Future<void> notify({
    required String title,
    required String body,
  }) async {
    try {
      await _channel.invokeMethod('notify', {
        'title': title,
        'body': body,
      });
    } on PlatformException {
      // Abaikan — notifikasi bersifat tambahan.
    }
  }

  /// Jalankan foreground service keep-running (notifikasi persisten).
  Future<void> startKeepRunning() async {
    try {
      await _channel.invokeMethod('startKeepRunning');
    } on PlatformException {
      // Abaikan.
    }
  }

  /// Hentikan foreground service keep-running.
  Future<void> stopKeepRunning() async {
    try {
      await _channel.invokeMethod('stopKeepRunning');
    } on PlatformException {
      // Abaikan.
    }
  }

  /// Apakah izin overlay (tampil di atas aplikasi lain) sudah diberikan.
  Future<bool> isOverlayGranted() async {
    try {
      final ok = await _channel.invokeMethod<bool>('isOverlayGranted');
      return ok ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Buka pengaturan izin overlay.
  Future<void> openOverlaySettings() async {
    try {
      await _channel.invokeMethod('openOverlaySettings');
    } on PlatformException {
      // Abaikan.
    }
  }

  /// Tampilkan joystick mengambang (overlay). False bila izin belum ada.
  Future<bool> startJoystick() async {
    try {
      final ok = await _channel.invokeMethod<bool>('startJoystick');
      return ok ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Sembunyikan joystick mengambang.
  Future<void> stopJoystick() async {
    try {
      await _channel.invokeMethod('stopJoystick');
    } on PlatformException {
      // Abaikan.
    }
  }

  /// Perbarui teks widget home screen.
  Future<void> updateWidget({
    required String status,
    required String label,
  }) async {
    try {
      await _channel.invokeMethod('updateWidget', {
        'status': status,
        'label': label,
      });
    } on PlatformException {
      // Abaikan.
    }
  }

  /// Ambil aksi yang dikirim widget home screen saat membuka aplikasi
  /// (sekali pakai): {action: 'teleport', lat, lng, name} atau
  /// {action: 'stop'}, atau null bila tidak ada.
  Future<Map<String, dynamic>?> getLaunchAction() async {
    try {
      final res =
          await _channel.invokeMethod<Map>('getLaunchAction');
      if (res == null) return null;
      return Map<String, dynamic>.from(res);
    } on PlatformException {
      return null;
    }
  }

  /// Daftarkan handler untuk panggilan DARI Kotlin (joystick overlay):
  /// 'joystickMove' {dx, dy} dan 'joystickEnd'.
  void setJoystickHandler(
    void Function(double dx, double dy) onMove,
    void Function() onEnd,
  ) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'joystickMove') {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        onMove(
          (args['dx'] as num).toDouble(),
          (args['dy'] as num).toDouble(),
        );
      } else if (call.method == 'joystickEnd') {
        onEnd();
      }
    });
  }
}
