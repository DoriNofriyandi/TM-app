/// Konfigurasi bawaan + kunci penyimpanan aman TM Admin.
///
/// Sama seperti aplikasi lama: URL proyek dan anon key TIDAK
/// tertanam sebagai satu-satunya sumber — aplikasi punya layar
/// penyiapan server dan nilai disimpan di secure storage
/// (kunci tm_admin_supabase_url / tm_admin_supabase_anon_key).
/// Nilai bawaan di bawah adalah proyek TM yang sama
/// (knydukyocpwqeuobudzv, dipulihkan dari bedah APK TM) dan
/// dipakai sebagai isian awal layar penyiapan agar admin
/// tinggal menekan "Simpan & Hubungkan".
class AdminConfig {
  static const String defaultUrl = 'https://knydukyocpwqeuobudzv.supabase.co';
  static const String defaultAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImtueWR1a3lvY3B3cWV1b2J1ZHp2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTM4OTI3NTEsImV4cCI6MjEwOTQ2ODc1MX0.YYMit9Wyd3dWcGmjoYu2AzR88MkPGdhuZ-Ff4yZGSi4';

  static const String kUrl = 'tm_admin_supabase_url';
  static const String kAnonKey = 'tm_admin_supabase_anon_key';
  static const String kDemoMode = 'tm_admin_demo_mode';

  // Sesi login (token Supabase Auth). "Ingat saya" menentukan
  // apakah sesi ini disimpan; tanpa ingat saya sesi hanya
  // hidup di memori selama aplikasi berjalan.
  static const String kAccessToken = 'tm_admin.session.access_token';
  static const String kRefreshToken = 'tm_admin.session.refresh_token';
  static const String kSessionEmail = 'tm_admin.session.email';
  static const String kLoginEmail = 'tm_admin.login.email';

  // Pilihan tema (Revisi Admin-AD): nama enum AdminThemeChoice.
  static const String kTheme = 'tm_admin_theme';
}

/// Validasi isian layar penyiapan server (murni, teruji):
/// pesan galat Bahasa Indonesia atau null bila sah.
String? validateServerConfig(String url, String anonKey) {
  final u = url.trim();
  final k = anonKey.trim();
  if (u.isEmpty || k.isEmpty) return 'Project URL dan anon key wajib diisi.';
  if (!u.startsWith('https://')) return 'Project URL harus diawali https://';
  if (k.length < 20 || !k.startsWith('eyJ')) {
    return 'Anon public key terlihat tidak valid.';
  }
  return null;
}
