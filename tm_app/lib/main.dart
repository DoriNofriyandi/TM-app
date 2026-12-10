import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'activation.dart';
import 'admin_auth.dart';
import 'db.dart';
import 'receipt.dart';
import 'screens/activation_screen.dart';
import 'screens/home_screen.dart';
import 'screens/password_screens.dart';
import 'theme.dart';

/// Lokalisasi aplikasi (Revisi AL — permintaan user 2026-12-03):
/// seluruh widget Material (kalender pemilih tanggal janji
/// bayar, dialog, dsb.) berbahasa Indonesia — nama bulan/hari
/// tidak lagi Inggris. Locale dipatok 'id' agar tampil
/// Indonesia di HP mana pun.
const Locale tmLocale = Locale('id', 'ID');
const List<Locale> tmSupportedLocales = [Locale('id', 'ID'), Locale('en')];
const List<LocalizationsDelegate<dynamic>> tmLocalizationsDelegates = [
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Revisi AI: muat pilihan tema tersimpan sebelum aplikasi
  // tampil; nilai tak dikenal / gagal baca (basis data belum
  // siap) memakai bawaan Midnight Neon dan tidak boleh
  // menghalangi aplikasi mulai.
  try {
    final saved = await AppDb.getSetting('theme_mode');
    for (final c in TmThemeChoice.values) {
      if (c.name == saved) tmTheme.value = c;
    }
  } catch (_) {
    // Abaikan: tema bawaan dipakai.
  }
  runApp(const TmApp());
}

class TmApp extends StatelessWidget {
  const TmApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Revisi AI: dengarkan tema aktif — berubah lewat pemilih
    // tema, seluruh aplikasi dibangun ulang dengan palet itu.
    return ValueListenableBuilder<TmThemeChoice>(
      valueListenable: tmTheme,
      builder: (context, choice, _) => MaterialApp(
        title: 'TM',
        debugShowCheckedModeBanner: false,
        theme: buildTmTheme(),
        // Revisi AL: bahasa Indonesia untuk semua widget Material.
        locale: tmLocale,
        supportedLocales: tmSupportedLocales,
        localizationsDelegates: tmLocalizationsDelegates,
        home: const GateScreen(),
      ),
    );
  }
}

/// Gerbang awal mengikuti alur aplikasi lama:
/// Aktivasi Perangkat -> Buat Password Administrator (pertama kali) ->
/// Password Administrator (buka kunci sesi) -> Pelanggan.
class GateScreen extends StatefulWidget {
  const GateScreen({super.key});

  @override
  State<GateScreen> createState() => _GateScreenState();
}

enum _GateStage { loading, activation, createPassword, unlock, home }

class _GateScreenState extends State<GateScreen>
    with WidgetsBindingObserver {
  final _activation = ActivationService();
  final _adminAuth = AdminAuth();
  _GateStage _stage = _GateStage.loading;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Revisi BD: setiap aplikasi kembali aktif (resume — termasuk
  /// baru dibuka), sambung ulang OTOMATIS ke printer default
  /// tersimpan. Laporan pengguna 2026-12-10: setelah pindah ke
  /// aplikasi PPOB yang juga memakai Bluetooth lalu kembali ke
  /// TM, koneksi printer putus dan harus disambung manual dari
  /// HP. Penyambungan berjalan di latar, best-effort: gagal pun
  /// aplikasi tetap bisa dipakai, dan jalur cetak mencoba lagi
  /// tepat sebelum mencetak.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _autoReconnectPrinter();
    }
  }

  Future<void> _autoReconnectPrinter() async {
    try {
      final printer = await AppDb.defaultPrinter();
      await PrinterService.autoReconnect(printer?.deviceId);
    } catch (_) {
      // Abaikan: best-effort, tidak boleh menghalangi aplikasi.
    }
  }

  Future<void> _check() async {
    final ok = await _activation.hasAccess();
    if (!mounted) return;
    if (!ok) {
      setState(() => _stage = _GateStage.activation);
      return;
    }
    final hasPw = await _adminAuth.hasPassword();
    if (!mounted) return;
    if (!hasPw) {
      setState(() => _stage = _GateStage.createPassword);
    } else if (!AdminAuth.sessionUnlocked) {
      setState(() => _stage = _GateStage.unlock);
    } else {
      setState(() => _stage = _GateStage.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _GateStage.loading:
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      case _GateStage.activation:
        return ActivationScreen(onActivated: _check);
      case _GateStage.createPassword:
        return CreatePasswordScreen(onDone: _check);
      case _GateStage.unlock:
        return UnlockPasswordScreen(onDone: _check);
      case _GateStage.home:
        return HomeScreen(onLocked: _check);
    }
  }
}
