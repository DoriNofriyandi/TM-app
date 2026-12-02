import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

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
    final device = BluetoothInfo(name: 'RPP02N', macAdress: '86:67:7A:D2:CC:84');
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
}
