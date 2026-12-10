import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tm_app/receipt.dart';
import 'package:tm_app/screens/printer_screen.dart';

/// Revisi AC: PrinterService.ensurePermissions adalah jalur izin
/// Bluetooth runtime yang best-effort — ia TIDAK boleh melempar,
/// apa pun jawaban platform (di lingkungan tes tidak ada plugin
/// permission_handler yang menjawab, dan itu pun harus ditelan).
/// Kegagalan Bluetooth yang nyata ditentukan oleh pemanggilan
/// berikutnya (pairedBluetooths/connect), bukan oleh permintaan
/// izin ini.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ensurePermissions tidak pernah melempar (revisi AC)', () async {
    await expectLater(PrinterService.ensurePermissions(), completes);
  });

  // ---------- Revisi AD: kotak perangkat Bluetooth terpilih ----------

  testWidgets('BondedDeviceTile terpilih: ada centang; tidak terpilih: '
      'tanpa centang; ketuk memanggil onTap (revisi AD)', (tester) async {
    var taps = 0;
    final device = PrinterDevice(name: 'RPP02N', address: '86:67:7A:D2:CC:84');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BondedDeviceTile(
            device: device,
            selected: true,
            onTap: () => taps++,
          ),
        ),
      ),
    );
    expect(find.text('RPP02N'), findsOneWidget);
    expect(find.text('86:67:7A:D2:CC:84'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    await tester.tap(find.text('RPP02N'));
    expect(taps, 1);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BondedDeviceTile(
            device: device,
            selected: false,
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.check_circle), findsNothing);
  });

  // ---------- Revisi BD: sambung ulang Bluetooth otomatis ----------
  //
  // Kanal plugin bluetooth_classic dimock: 'connect' menghitung
  // berapa kali soket dibuka, supaya terlihat ensureConnected
  // benar-benar melewati penyambungan ulang bila koneksi ke
  // printer yang sama masih hidup. Kanal status (EventChannel)
  // cukup menjawab 'listen'/'cancel' dengan null.
  group('PrinterService sambung otomatis (BD)', () {
    const mac = '86:67:7A:D2:CC:84';
    const btChannel = MethodChannel('com.matteogassend/bluetooth_classic');
    const statusChannel =
        MethodChannel('com.matteogassend/bluetooth_classic/status');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var connectCalls = 0;

    setUp(() async {
      connectCalls = 0;
      messenger.setMockMethodCallHandler(btChannel, (call) async {
        switch (call.method) {
          case 'initPermissions':
            return true;
          case 'connect':
            connectCalls++;
            return true;
          case 'disconnect':
            return true;
        }
        return null;
      });
      messenger.setMockMethodCallHandler(
          statusChannel, (call) async => null);
      // Bersihkan ingatan koneksi antar tes (statis di layanan).
      await PrinterService.disconnect();
      connectCalls = 0;
    });

    tearDown(() async {
      await PrinterService.disconnect();
      messenger.setMockMethodCallHandler(btChannel, null);
      messenger.setMockMethodCallHandler(statusChannel, null);
    });

    test('ensureConnected: percobaan kedua memakai koneksi yang '
        'masih hidup, tanpa membuka soket baru', () async {
      expect(await PrinterService.ensureConnected(mac), isTrue);
      expect(PrinterService.isConnectedTo(mac), isTrue);
      expect(await PrinterService.ensureConnected(mac), isTrue);
      expect(connectCalls, 1);
    });

    test('autoReconnect: alamat kosong/null tidak menyambung '
        'apa pun dan tidak melempar', () async {
      await expectLater(PrinterService.autoReconnect(null), completes);
      await expectLater(PrinterService.autoReconnect(''), completes);
      await expectLater(PrinterService.autoReconnect('  '), completes);
      expect(connectCalls, 0);
      // Alamat terisi: menyambung satu kali.
      await PrinterService.autoReconnect(mac);
      expect(connectCalls, 1);
      expect(PrinterService.isConnectedTo(mac), isTrue);
    });

    test('reconnect: memaksa putus lalu sambung lagi (pemulihan '
        'koneksi basi)', () async {
      expect(await PrinterService.ensureConnected(mac), isTrue);
      expect(connectCalls, 1);
      expect(await PrinterService.reconnect(mac), isTrue);
      expect(connectCalls, 2);
      expect(PrinterService.isConnectedTo(mac), isTrue);
    });
  });
}
