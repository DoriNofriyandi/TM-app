import 'package:fakegps/models.dart';
import 'package:fakegps/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const store = AppStore();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('settings', () {
    test('roundtrip', () async {
      // Bawaan dulu bila belum pernah disimpan.
      expect((await store.loadSettings()).theme, 'midnightNeon');
      expect((await store.loadSettings()).speedKmh, 5);

      final custom = AppSettings(
        altitude: 250,
        accuracy: 3,
        decimals: 5,
        distanceUnit: 'mil',
        randomize: true,
        randomRadius: 50,
        speedKmh: 12,
        moveMode: 'bike',
        naturalMovement: false,
        dwellSeconds: 30,
        pinEnabled: true,
        theme: 'emeraldGlass',
      );
      await store.saveSettings(custom);
      final loaded = await store.loadSettings();
      expect(loaded.altitude, 250);
      expect(loaded.accuracy, 3);
      expect(loaded.decimals, 5);
      expect(loaded.distanceUnit, 'mil');
      expect(loaded.randomize, isTrue);
      expect(loaded.randomRadius, 50);
      expect(loaded.speedKmh, 12);
      expect(loaded.moveMode, 'bike');
      expect(loaded.naturalMovement, isFalse);
      expect(loaded.dwellSeconds, 30);
      expect(loaded.pinEnabled, isTrue);
      expect(loaded.theme, 'emeraldGlass');
    });
  });

  group('favorites', () {
    test('tambah lalu hapus', () async {
      expect(await store.loadFavorites(), isEmpty);
      final fav = Favorite(
        id: 'f1',
        name: 'Monas',
        lat: -6.1754,
        lng: 106.8272,
        createdAt: DateTime.utc(2026, 12, 5),
      );
      await store.addFavorite(fav);
      await store.addFavorite(Favorite(
        id: 'f2',
        name: 'Bandung',
        lat: -6.9175,
        lng: 107.6191,
        createdAt: DateTime.utc(2026, 12, 5),
      ));
      var list = await store.loadFavorites();
      expect(list.length, 2);
      expect(list.map((e) => e.name), containsAll(['Monas', 'Bandung']));

      await store.removeFavorite('f1');
      list = await store.loadFavorites();
      expect(list.length, 1);
      expect(list.first.id, 'f2');
    });
  });

  group('history', () {
    test('tambah 55 entri -> tersisa 50, terbaru dulu', () async {
      for (var i = 0; i < 55; i++) {
        await store.addHistory(HistoryEntry(
          id: 'h$i',
          lat: -6.17,
          lng: 106.82,
          label: 'Titik $i',
          at: DateTime.utc(2026, 12, 5, 0, i),
        ));
      }
      final list = await store.loadHistory();
      expect(list.length, 50);
      expect(list.first.id, 'h54'); // terbaru dulu
      expect(list.last.id, 'h5'); // 5 entri tertua terbuang
    });

    test('clearHistory mengosongkan', () async {
      await store.addHistory(HistoryEntry(
        id: 'h1',
        lat: 0,
        lng: 0,
        label: 'Nol',
        at: DateTime.utc(2026, 12, 5),
      ));
      expect(await store.loadHistory(), isNotEmpty);
      await store.clearHistory();
      expect(await store.loadHistory(), isEmpty);
    });
  });

  group('profiles', () {
    test('tambah, simpan, hapus', () async {
      await store.addProfile(const LocationProfile(
        id: 'p1',
        name: 'Rumah',
        lat: -6.2,
        lng: 106.8,
      ));
      var list = await store.loadProfiles();
      expect(list.length, 1);
      expect(list.first.name, 'Rumah');

      await store.saveProfiles(const [
        LocationProfile(id: 'p2', name: 'Kantor', lat: -6.1, lng: 106.9),
      ]);
      list = await store.loadProfiles();
      expect(list.length, 1);
      expect(list.first.id, 'p2');

      await store.removeProfile('p2');
      expect(await store.loadProfiles(), isEmpty);
    });
  });

  group('schedules', () {
    test('roundtrip termasuk days Set', () async {
      const entry = ScheduleEntry(
        id: 's1',
        label: 'Ke Kantor',
        lat: -6.1,
        lng: 106.9,
        hour: 8,
        minute: 0,
        days: {1, 2, 3, 4, 5},
      );
      await store.saveSchedules([entry]);
      final list = await store.loadSchedules();
      expect(list.length, 1);
      expect(list.first.days, {1, 2, 3, 4, 5});
      expect(list.first.timeLabel, '08:00');
      expect(list.first.enabled, isTrue);
      // matches: Senin 2026-12-07 jam 08:00.
      expect(list.first.matches(DateTime(2026, 12, 7, 8, 0)), isTrue);
      // Minggu 2026-12-06 bukan hari jadwal.
      expect(list.first.matches(DateTime(2026, 12, 6, 8, 0)), isFalse);
      // Jam berbeda.
      expect(list.first.matches(DateTime(2026, 12, 7, 9, 0)), isFalse);
    });
  });

  group('pin', () {
    test('simpan, baca, hapus', () async {
      expect(await store.loadPinHash(), isNull);
      await store.savePinHash('abc123');
      expect(await store.loadPinHash(), 'abc123');
      await store.clearPin();
      expect(await store.loadPinHash(), isNull);
    });
  });

  group('widget & tema', () {
    test('widget favorite & tema roundtrip', () async {
      await store.saveWidgetFavorite('{"id":"f1","name":"Monas"}');
      expect(
        await store.loadWidgetFavorite(),
        '{"id":"f1","name":"Monas"}',
      );
      await store.saveTheme('pastelEstetik');
      expect(await store.loadTheme(), 'pastelEstetik');
    });
  });

  test('clearAll menghapus semua kunci', () async {
    await store.saveSettings(AppSettings(speedKmh: 9));
    await store.savePinHash('hash');
    await store.saveTheme('royalHitamEmas');
    await store.clearAll();
    expect((await store.loadSettings()).speedKmh, 5);
    expect(await store.loadPinHash(), isNull);
    expect(await store.loadTheme(), isNull);
  });
}
