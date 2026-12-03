import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api.dart';
import 'config.dart';
import 'screens/admin_shell.dart';
import 'screens/login_screen.dart';
import 'screens/setup_screen.dart';
import 'theme.dart';

/// Keadaan berjalan aplikasi: backend aktif + sesi. Dipegang
/// statis sederhana — satu admin, satu perangkat.
class AdminRuntime {
  static AdminBackend? backend;
  static AdminSession? session;
  static const store = FlutterSecureStorage();

  static SupabaseAdminApi? get supabase =>
      backend is SupabaseAdminApi ? backend as SupabaseAdminApi : null;

  /// Keluar: akhiri sesi, kembali ke layar masuk (konfigurasi
  /// server tetap tersimpan).
  static Future<void> logout() async {
    try {
      await backend?.signOut();
    } catch (_) {}
    session = null;
  }

  /// Ubah server: akhiri sesi DAN hapus konfigurasi lokal
  /// (seperti aplikasi lama).
  static Future<void> resetServer() async {
    await logout();
    await store.delete(key: AdminConfig.kUrl);
    await store.delete(key: AdminConfig.kAnonKey);
    await store.delete(key: AdminConfig.kDemoMode);
    backend = null;
  }

  /// Muat pilihan tema tersimpan (Revisi Admin-AD); bawaan
  /// Fintech Terang bila belum pernah memilih.
  static Future<void> loadTheme() async {
    final name = await store.read(key: AdminConfig.kTheme);
    if (name == null) return;
    for (final c in AdminThemeChoice.values) {
      if (c.name == name) adminTheme.value = c;
    }
  }

  /// Terapkan tema SEKETIKA + simpan (pola TM Revisi AI).
  static Future<void> applyTheme(AdminThemeChoice c) async {
    adminTheme.value = c;
    await store.write(key: AdminConfig.kTheme, value: c.name);
  }
}

void main() {
  runApp(const TmAdminApp());
}

class TmAdminApp extends StatelessWidget {
  const TmAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AdminThemeChoice>(
      valueListenable: adminTheme,
      builder: (context, _, __) => MaterialApp(
        title: 'TM Admin',
        debugShowCheckedModeBanner: false,
        theme: buildAdminTheme(),
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const _Bootstrap(),
      ),
    );
  }
}

/// Gerbang awal: tentukan layar pertama dari konfigurasi +
/// sesi tersimpan.
class _Bootstrap extends StatefulWidget {
  const _Bootstrap();

  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  @override
  void initState() {
    super.initState();
    _decide();
  }

  Future<void> _decide() async {
    const store = FlutterSecureStorage();
    await AdminRuntime.loadTheme();
    final demo = await store.read(key: AdminConfig.kDemoMode);
    if (demo == '1') {
      AdminRuntime.backend = DemoAdminApi();
      _go(const LoginScreen());
      return;
    }
    final url = await store.read(key: AdminConfig.kUrl);
    final key = await store.read(key: AdminConfig.kAnonKey);
    if (url == null || key == null || url.isEmpty || key.isEmpty) {
      _go(const SetupScreen());
      return;
    }
    final api = SupabaseAdminApi(baseUrl: url, anonKey: key);
    AdminRuntime.backend = api;
    final restored = await api.restoreSession();
    if (restored != null) {
      AdminRuntime.session = restored;
      _go(const AdminShell());
    } else {
      _go(const LoginScreen());
    }
  }

  void _go(Widget screen) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: CircularProgressIndicator(color: AdminColors.accent),
      ),
    );
  }
}
