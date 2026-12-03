import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tm_admin_app/api.dart';
import 'package:tm_admin_app/main.dart';
import 'package:tm_admin_app/screens/admin_shell.dart';
import 'package:tm_admin_app/screens/device_detail_screen.dart';
import 'package:tm_admin_app/screens/home_screen.dart';
import 'package:tm_admin_app/theme.dart';
import 'package:tm_admin_app/config.dart';
import 'package:tm_admin_app/models.dart';

void main() {
  test('manifes utama menyatakan izin INTERNET (Admin-AA)', () {
    // Tanpa izin ini build release tidak bisa menjangkau
    // server sama sekali ("Failed host lookup") — regresi
    // yang ditemukan dari uji langsung user 2026-12-03.
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.INTERNET'));
  });

  group('validateServerConfig', () {
    test('nilai bawaan proyek TM sah', () {
      expect(
        validateServerConfig(AdminConfig.defaultUrl, AdminConfig.defaultAnonKey),
        isNull,
      );
    });
    test('URL tanpa https ditolak', () {
      expect(
        validateServerConfig('http://x.supabase.co', AdminConfig.defaultAnonKey),
        'Project URL harus diawali https://',
      );
    });
    test('anon key tidak sah ditolak', () {
      expect(
        validateServerConfig(AdminConfig.defaultUrl, 'pendek'),
        'Anon public key terlihat tidak valid.',
      );
    });
    test('kosong ditolak', () {
      expect(validateServerConfig('', ''), isNotNull);
    });
  });

  group('AdminDevice', () {
    final now = DateTime(2026, 12, 3, 15, 52);
    AdminDevice dev({DateTime? seen, String status = 'active', String? name}) =>
        AdminDevice(
          deviceId: 'fc2efa17-5731-49af-bc98-b135f9285dfe',
          deviceName: name,
          status: status,
          lastSeenAt: seen,
        );

    test('nama bawaan = Perangkat + 10 aksara pertama ID', () {
      expect(dev().displayName, 'Perangkat FC2EFA1757');
    });
    test('nama admin didahulukan', () {
      expect(dev(name: 'HP Budi').displayName, 'HP Budi');
    });
    test('online bila terlihat < 5 menit', () {
      expect(dev(seen: now.subtract(const Duration(minutes: 4))).isOnline(now: now),
          isTrue);
      expect(dev(seen: now.subtract(const Duration(minutes: 5))).isOnline(now: now),
          isFalse);
    });
    test('terkunci tidak pernah online', () {
      expect(
          dev(seen: now.subtract(const Duration(minutes: 1)), status: 'revoked')
              .isOnline(now: now),
          isFalse);
    });
    test('fromJson membaca kolom server', () {
      final d = AdminDevice.fromJson({
        'device_id': 'abc',
        'device_name': null,
        'status': 'active',
        'last_seen_at': '2026-12-03T08:48:00Z',
        'last_lat': -6.28305,
        'last_lng': 107.45755,
      });
      expect(d.deviceId, 'abc');
      expect(d.locationText, '-6.28305, 107.45755');
    });
  });

  group('format waktu', () {
    final now = DateTime(2026, 12, 3, 15, 52);
    test('relativeTimeId', () {
      expect(relativeTimeId(null, now: now), 'Belum pernah');
      expect(relativeTimeId(now.subtract(const Duration(seconds: 30)), now: now),
          'Baru saja');
      expect(relativeTimeId(now.subtract(const Duration(minutes: 4)), now: now),
          '4 menit lalu');
      expect(relativeTimeId(now.subtract(const Duration(hours: 3)), now: now),
          '3 jam lalu');
      expect(relativeTimeId(now.subtract(const Duration(days: 2)), now: now),
          '2 hari lalu');
    });
    test('formatDateTimeId', () {
      expect(formatDateTimeId(DateTime(2026, 12, 3, 15, 48)),
          '03 Des 2026 15:48');
    });
  });

  group('ActivationCode.stateLabel', () {
    final now = DateTime(2026, 12, 3, 12, 0);
    test('belum dipakai / kedaluwarsa / dipakai / dicabut', () {
      expect(
          ActivationCode(
                  id: '1',
                  deviceId: 'd',
                  expiresAt: now.add(const Duration(hours: 2)))
              .stateLabel(now: now),
          'Belum dipakai');
      expect(
          ActivationCode(
                  id: '1',
                  deviceId: 'd',
                  expiresAt: now.subtract(const Duration(hours: 1)))
              .stateLabel(now: now),
          'Kedaluwarsa');
      expect(
          ActivationCode(id: '1', deviceId: 'd', usedAt: now)
              .stateLabel(now: now),
          'Terpakai');
      expect(
          ActivationCode(id: '1', deviceId: 'd', revoked: true)
              .stateLabel(now: now),
          'Dicabut');
    });
  });

  group('DemoAdminApi', () {
    test('login demo hanya admin@tm.local/admin123', () async {
      final api = DemoAdminApi();
      await expectLater(api.signIn('admin@tm.local', 'salah'),
          throwsA(isA<AdminApiException>()));
      final s = await api.signIn('admin@tm.local', 'admin123');
      expect(s.email, 'admin@tm.local');
    });
    test('buat kode demo + ganti nama + kunci', () async {
      final api = DemoAdminApi();
      await expectLater(api.createCode('tidak-ada-id', 72),
          throwsA(isA<AdminApiException>()));
      final devices = await api.devices();
      final offline =
          devices.firstWhere((d) => d.deviceId == 'demo-1122334455667788');
      final created = await api.createCode(offline.deviceId, 72);
      expect(created.code, startsWith('DEMO'));
      expect((await api.codes()).length, 1);
      await api.renameDevice(offline.deviceId, 'Nama Baru');
      expect(
          (await api.devices())
              .firstWhere((d) => d.deviceId == offline.deviceId)
              .displayName,
          'Nama Baru');
      await api.lockDevice(offline.deviceId);
      expect(
          (await api.devices())
              .firstWhere((d) => d.deviceId == offline.deviceId)
              .isRevoked,
          isTrue);
    });

    test('hapus perangkat demo + riwayat kodenya (Admin-AC)', () async {
      final api = DemoAdminApi();
      final devices = await api.devices();
      final target = devices.firstWhere((d) => !d.isOnline());
      await api.createCode(target.deviceId, 72);
      expect((await api.codes()).length, 1);
      await api.deleteDevice(target.deviceId);
      expect(
          (await api.devices()).any((d) => d.deviceId == target.deviceId),
          isFalse);
      expect((await api.codes()).length, 0);
      await expectLater(api.deleteDevice(target.deviceId),
          throwsA(isA<AdminApiException>()));
    });
  });

  group('Daftar minimalis + detail perangkat (Admin-AC)', () {
    Future<DemoAdminApi> signedInDemo() async {
      final api = DemoAdminApi();
      await api.signIn('admin@tm.local', 'admin123');
      AdminRuntime.backend = api;
      return api;
    }

    Widget app(Widget home) => MaterialApp(
          theme: buildAdminTheme(),
          locale: const Locale('id', 'ID'),
          supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: home,
        );

    testWidgets('baris perangkat ringkas; ketuk membuka detail + hapus',
        (tester) async {
      final api = await signedInDemo();
      final devices = await api.devices();
      await tester.pumpWidget(app(const Scaffold(body: HomeScreen())));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      // Baris minimalis menampilkan nama + status, BUKAN kotak
      // Device ID lengkap khas kartu lama.
      expect(find.text(devices.first.displayName), findsOneWidget);
      expect(find.text(devices.first.deviceId), findsNothing);
      await tester.tap(find.text(devices.first.displayName));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(DeviceDetailScreen), findsOneWidget);
      expect(find.text('Detail Perangkat'), findsOneWidget);
      expect(find.text('Hapus perangkat'), findsOneWidget);
      expect(find.text(devices.first.deviceId), findsOneWidget);
    });
  });

  group('Revisi Admin-AD — navigasi bawah + tema + kotak', () {
    double luminance(Color c) {
      double lin(double channel) {
        final s = channel / 255.0;
        return s <= 0.03928
            ? s / 12.92
            : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
      }

      return 0.2126 * lin(c.r * 255) +
          0.7152 * lin(c.g * 255) +
          0.0722 * lin(c.b * 255);
    }

    double contrast(Color a, Color b) {
      final la = luminance(a);
      final lb = luminance(b);
      final hi = math.max(la, lb);
      final lo = math.min(la, lb);
      return (hi + 0.05) / (lo + 0.05);
    }

    test('tema bawaan adalah Fintech Terang', () {
      expect(adminTheme.value, AdminThemeChoice.fintechTerang);
      expect(AdminPalette.fintechTerang.brightness, Brightness.light);
    });

    test('audit kontras WCAG semua palet (jaminan anti-bug)', () {
      for (final c in AdminThemeChoice.values) {
        final p = adminPaletteFor(c);
        final name = adminThemeLabel(c);
        expect(contrast(p.text, p.background), greaterThanOrEqualTo(4.5),
            reason: '$name text/background');
        expect(contrast(p.text, p.card), greaterThanOrEqualTo(4.5),
            reason: '$name text/card');
        expect(contrast(p.textDim, p.background), greaterThanOrEqualTo(4.5),
            reason: '$name textDim/background');
        expect(contrast(p.textFaint, p.background), greaterThanOrEqualTo(3.0),
            reason: '$name textFaint/background');
        expect(contrast(p.accent, p.card), greaterThanOrEqualTo(3.0),
            reason: '$name accent/card');
        expect(contrast(p.money, p.card), greaterThanOrEqualTo(3.0),
            reason: '$name money/card');
        expect(contrast(p.green, p.successBg), greaterThanOrEqualTo(3.0),
            reason: '$name green/successBg');
        expect(contrast(p.onAccent, p.green), greaterThanOrEqualTo(4.5),
            reason: '$name onAccent/green');
        expect(contrast(p.onAccent, p.accent), greaterThanOrEqualTo(4.5),
            reason: '$name onAccent/accent');
        expect(contrast(p.dangerText, p.dangerBg), greaterThanOrEqualTo(4.5),
            reason: '$name dangerText/dangerBg');
        expect(contrast(p.danger, p.card), greaterThanOrEqualTo(3.0),
            reason: '$name danger/card');
      }
    });

    test('radius kotak kecil (bukan oval/bulat)', () {
      expect(AdminRadius.r, lessThanOrEqualTo(8));
    });

    Future<DemoAdminApi> signedInDemo() async {
      final api = DemoAdminApi();
      await api.signIn('admin@tm.local', 'admin123');
      AdminRuntime.backend = api;
      return api;
    }

    Widget app(Widget home) => MaterialApp(
          theme: buildAdminTheme(),
          locale: const Locale('id', 'ID'),
          supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: home,
        );

    testWidgets('kerangka navigasi bawah 4 tab berpindah isi',
        (tester) async {
      await signedInDemo();
      await tester.pumpWidget(app(const AdminShell()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Perangkat TM'), findsOneWidget);
      await tester.tap(find.text('Buat Kode'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('Buat Kode Aktivasi'), findsOneWidget);
      await tester.tap(find.text('Riwayat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('Riwayat Kode'), findsOneWidget);
      await tester.tap(find.text('Lainnya'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('Ubah server'), findsOneWidget);
      expect(find.text('Tema'), findsOneWidget);
    });

    testWidgets('ketuk teks berjalan membuka pemilih 6 tema',
        (tester) async {
      await signedInDemo();
      await tester.pumpWidget(app(const Scaffold(body: HomeScreen())));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.byType(AdminMarqueeStrip));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Pilih Tema'), findsOneWidget);
      for (final c in AdminThemeChoice.values) {
        expect(find.text(adminThemeLabel(c)), findsOneWidget);
      }
      await tester.tap(find.text('Batal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    });

    testWidgets('render berasap di semua tema pada lebar 360',
        (tester) async {
      await signedInDemo();
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      for (final c in AdminThemeChoice.values) {
        adminTheme.value = c;
        await tester.pumpWidget(app(const AdminShell()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 30));
        expect(find.text('TM Admin'), findsOneWidget, reason: c.name);
      }
      adminTheme.value = AdminThemeChoice.fintechTerang;
    });
  });
}
