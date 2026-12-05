// Smoke test: shell DN Maps (3 tab, Revisi 4) bisa dibangun.
// MethodChannel mock location dijawab default (tidak aktif) supaya
// HomeScreen tidak menggantung pada plugin native.
// Revisi 5: panel bawah berupa bottom sheet lipat — tertutup hanya
// Lokasi Target + Mulai; ditarik ke atas baru tampil Lokasi Saat Ini.
import 'dart:io';

import 'package:fakegps/main.dart';
import 'package:fakegps/mock_engine.dart';
import 'package:fakegps/mock_location.dart';
import 'package:fakegps/models.dart';
import 'package:fakegps/storage.dart';
import 'package:fakegps/tile_cache.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dnTileDir = await Directory.systemTemp.createTemp('dn_tiles_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dn_fake_gps/mock_location'),
      (call) async {
        return switch (call.method) {
          'isMockLocationEnabled' => false,
          'isOverlayGranted' => false,
          'getLaunchAction' => null,
          _ => null,
        };
      },
    );
  });

  Future<void> pumpShell(WidgetTester tester) async {
    final engine = MovementEngine(
      MockLocationService(),
      settings: AppSettings.defaults(),
    );
    await tester.pumpWidget(
      DnMapsApp(store: const AppStore(), engine: engine),
    );
    // Jangan pakai pumpAndSettle: MarqueeStrip menganimasikan
    // teks berjalan tanpa henti sehingga frame tidak pernah "settle".
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('Shell 3 tab tampil, panel tertutup', (tester) async {
    await pumpShell(tester);

    expect(find.text('Lokasi'), findsWidgets);
    expect(find.text('Navigasi'), findsNothing);
    expect(find.text('Banyak Rute'), findsOneWidget);
    expect(find.text('Menu'), findsOneWidget);
    expect(find.text('Tambang'), findsNothing);
    // Panel bawah tertutup: hanya Lokasi Target + Mulai.
    expect(find.text('Lokasi Target'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
    expect(find.text('Lokasi Saat Ini'), findsNothing);
    // Satu FAB aksi (Revisi 5), bukan lagi kolom tombol.
    expect(find.byIcon(Icons.layers), findsOneWidget);
    expect(find.byIcon(Icons.my_location), findsNothing);
    expect(find.byIcon(Icons.gamepad), findsNothing);
  });

  testWidgets('Panel bawah ditarik ke atas menampilkan detail',
      (tester) async {
    await pumpShell(tester);

    await tester.drag(
      find.byKey(const Key('sheet-handle')),
      const Offset(0, -400),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Lokasi Saat Ini'), findsOneWidget);
    expect(find.text('Lokasi Target'), findsOneWidget);
    expect(find.text('Lokasi palsu tidak aktif'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
  });

  testWidgets('Tab Banyak Rute punya tombol Lokasi Terkini (Revisi 6)',
      (tester) async {
    await pumpShell(tester);

    await tester.tap(find.text('Banyak Rute'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byIcon(Icons.my_location), findsOneWidget);
    // Diketuk tidak boleh crash (Geolocator tidak ada di test).
    await tester.tap(find.byIcon(Icons.my_location));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byIcon(Icons.my_location), findsOneWidget);
  });

  testWidgets('FAB membuka panel aksi berisi keenam aksi',
      (tester) async {
    await pumpShell(tester);

    await tester.tap(find.byIcon(Icons.layers));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Lokasi saya'), findsOneWidget);
    expect(find.text('Favorit'), findsOneWidget);
    expect(find.text('Joystick'), findsOneWidget);
    expect(find.text('Rute'), findsOneWidget);
    expect(find.text('Jenis peta'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
  });
}
