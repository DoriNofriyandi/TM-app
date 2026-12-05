import 'package:fakegps/models.dart';
import 'package:fakegps/screens/route_picker.dart';
import 'package:fakegps/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const store = AppStore();

  SavedRoute route(String id, String name) => SavedRoute(
        id: id,
        name: name,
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

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpHost(
    WidgetTester tester,
    void Function(SavedRoute?) onPicked,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () async {
                onPicked(await pickRouteDialog(ctx, store));
              },
              child: const Text('Pilih'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Pilih'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('riwayat kosong: beri tahu user (Revisi 17)',
      (tester) async {
    SavedRoute? picked = route('x', 'tidak terpakai');
    await pumpHost(tester, (r) => picked = r);
    expect(find.textContaining('Belum ada rute yang selesai dijalankan.'),
        findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pump();
    expect(picked, isNull);
  });

  testWidgets('pilih rute dari riwayat (Revisi 17)', (tester) async {
    await store.addRouteHistory(route('r1', 'Rute Kantor'));
    SavedRoute? picked;
    await pumpHost(tester, (r) => picked = r);
    expect(find.text('Ambil dari Riwayat Rute'), findsOneWidget);
    expect(find.text('Rute Kantor'), findsOneWidget);
    expect(find.text('3 titik • 1,2 km'), findsOneWidget);
    await tester.tap(find.text('Rute Kantor'));
    await tester.pump();
    expect(picked, isNotNull);
    expect(picked!.id, 'r1');
    expect(picked?.pointCount, 3);
  });
}
