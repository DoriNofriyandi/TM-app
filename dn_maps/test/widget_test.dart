// Smoke test: shell DN Maps (3 tab, Revisi 4) bisa dibangun.
// MethodChannel mock location dijawab default (tidak aktif) supaya
// HomeScreen tidak menggantung pada plugin native.
import 'dart:io';

import 'package:fakegps/main.dart';
import 'package:fakegps/mock_engine.dart';
import 'package:fakegps/mock_location.dart';
import 'package:fakegps/models.dart';
import 'package:fakegps/storage.dart';
import 'package:fakegps/tile_cache.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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

  testWidgets('Shell 3 tab tampil', (tester) async {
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

    expect(find.text('Lokasi'), findsWidgets);
    expect(find.text('Navigasi'), findsNothing);
    expect(find.text('Banyak Rute'), findsOneWidget);
    expect(find.text('Menu'), findsOneWidget);
    expect(find.text('Tambang'), findsNothing);
    expect(find.text('Lokasi Saat Ini'), findsOneWidget);
    expect(find.text('Lokasi Target'), findsOneWidget);
  });
}
