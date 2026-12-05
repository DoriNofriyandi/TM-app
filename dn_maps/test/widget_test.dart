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
import 'package:fakegps/theme.dart';
import 'package:fakegps/tile_cache.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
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

  testWidgets('Nav pill mengambang ala iPhone (Revisi 10)',
      (tester) async {
    await pumpShell(tester);

    // Bar pill ada (bukan BottomNavigationBar biasa).
    expect(find.byKey(const Key('pill-nav')), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);
    // 3 tab dengan ikon + label.
    expect(find.text('Lokasi'), findsWidgets);
    expect(find.text('Banyak Rute'), findsOneWidget);
    expect(find.text('Menu'), findsOneWidget);
    // Pindah tab lewat pill tetap jalan.
    await tester.tap(find.text('Banyak Rute'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byIcon(Icons.my_location), findsOneWidget);
    await tester.tap(find.text('Menu'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Profil Lokasi'), findsOneWidget);
  });

  test('Semua bentuk bulat ala iPhone (Revisi 10)', () {
    expect(dnCorner, 20);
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

  testWidgets('Riwayat Rute: ikon di atas Lokasi Terkini, layar kosong '
      '(Revisi 9)', (tester) async {
    await pumpShell(tester);

    await tester.tap(find.text('Banyak Rute'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    // Kedua ikon ada di kanan peta.
    expect(find.byIcon(Icons.history), findsOneWidget);
    expect(find.byIcon(Icons.my_location), findsOneWidget);

    // Ketuk Riwayat → layar Riwayat Rute (kosong).
    await tester.tap(find.byIcon(Icons.history));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Riwayat Rute'), findsOneWidget);
    expect(find.text('Belum ada riwayat rute'), findsOneWidget);
  });

  testWidgets('Riwayat Rute: tap entri memuat kembali ke peta (Revisi 9)',
      (tester) async {
    // Seeded: satu rute tersimpan (3 titik).
    final route = SavedRoute(
      id: 'r1',
      name: 'Rute Tes',
      points: const [
        LatLng(-6.1754, 106.8272),
        LatLng(-6.1800, 106.8300),
        LatLng(-6.1850, 106.8350),
      ],
      moveMode: 'walk',
      speedKmh: 5,
      distanceMeters: 1200,
      createdAt: DateTime.utc(2026, 12, 5, 9, 0),
    );
    SharedPreferences.setMockInitialValues({
      'route_history':
          '[{"id":"r1","name":"Rute Tes","points":'
          '[{"lat":-6.1754,"lng":106.8272},'
          '{"lat":-6.18,"lng":106.83},'
          '{"lat":-6.185,"lng":106.835}],'
          '"moveMode":"walk","speedKmh":5,"distanceMeters":1200,'
          '"createdAt":"2026-12-05T09:00:00.000Z"}]',
    });
    await pumpShell(tester);

    await tester.tap(find.text('Banyak Rute'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byIcon(Icons.history));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Rute Tes'), findsOneWidget);

    await tester.tap(find.text('Rute Tes'));
    // Biarkan animasi pop selesai (300ms) supaya layar Riwayat
    // benar-benar hilang sebelum assert.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 200));
    // Kembali di tab Banyak Rute dengan 3 titik dimuat.
    expect(find.textContaining('3 titik'), findsOneWidget);
    expect(route.pointCount, 3);
  });

  testWidgets('FAB kecil membuka aksi mengambang (Revisi 8)',
      (tester) async {
    // Viewport setinggi HP (900px): kolom speed-dial (±384px) di atas
    // panel bawah tidak muat di viewport uji bawaan (600px) sehingga
    // tombol paling atas jatuh di luar layar. (Terlalu tinggi, mis.
    // 1400px, justru membuat panel bawah menutupi FAB karena tinggi
    // minimal panel 18% dari layar.)
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await pumpShell(tester);

    // Awal: FAB kecil ada, keenam aksi tersembunyi.
    expect(find.byIcon(Icons.layers), findsOneWidget);
    expect(find.byTooltip('Lokasi saya'), findsNothing);
    expect(find.byTooltip('Joystick'), findsNothing);

    // Ketuk FAB → keenam aksi mengambang muncul di kanan peta.
    await tester.tap(find.byIcon(Icons.layers));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byTooltip('Lokasi saya'), findsOneWidget);
    expect(find.byTooltip('Favorit'), findsOneWidget);
    expect(find.byTooltip('Joystick'), findsOneWidget);
    expect(find.byTooltip('Rute'), findsOneWidget);
    expect(find.byTooltip('Jenis peta'), findsOneWidget);
    expect(find.byTooltip('Pengaturan'), findsOneWidget);
    // Tombol utama berubah jadi ikon tutup saat kolom terbuka.
    expect(find.byIcon(Icons.close), findsOneWidget);

    // Ketuk lagi → kolom hilang.
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Lokasi saya'), findsNothing);
    expect(find.byIcon(Icons.layers), findsOneWidget);

    // Memilih satu aksi juga menutup kolom + aksinya jalan.
    await tester.tap(find.byIcon(Icons.layers));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('Jenis peta'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip('Jenis peta'), findsNothing);
    expect(find.textContaining('Tampilan peta:'), findsOneWidget);
  });

  testWidgets('Keenam aksi mengambang tetap jalan (Revisi 8)',
      (tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await pumpShell(tester);

    Future<void> openActions() async {
      await tester.tap(find.byIcon(Icons.layers));
      await tester.pump(const Duration(milliseconds: 200));
    }

    // Lokasi saya: jalan tanpa crash (Geolocator tidak ada di test),
    // kolom menutup sesudah dipilih.
    await openActions();
    await tester.tap(find.byTooltip('Lokasi saya'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byTooltip('Lokasi saya'), findsNothing);

    // Favorit: buka layar lalu kembali.
    await openActions();
    await tester.tap(find.byTooltip('Favorit'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Favorit & Riwayat'), findsOneWidget);
    await tester.pageBack();
    // Biarkan animasi pop selesai (300ms) sebelum mengetuk FAB lagi.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    // Joystick: dialog izin muncul (mock: belum diberikan), pilih Nanti.
    await openActions();
    await tester.tap(find.byTooltip('Joystick'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Izin overlay belum ada'), findsOneWidget);
    await tester.tap(find.text('Nanti'));
    await tester.pump(const Duration(milliseconds: 200));

    // Rute: pindah ke tab Banyak Rute, lalu kembali ke Lokasi.
    await openActions();
    await tester.tap(find.byTooltip('Rute'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Lokasi'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byIcon(Icons.layers), findsOneWidget);

    // Pengaturan: buka layar lalu kembali.
    await openActions();
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Pengaturan'), findsOneWidget);
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.layers), findsOneWidget);
  });
}
