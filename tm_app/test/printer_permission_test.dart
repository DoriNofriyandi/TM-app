import 'package:flutter_test/flutter_test.dart';

import 'package:tm_app/receipt.dart';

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
}
