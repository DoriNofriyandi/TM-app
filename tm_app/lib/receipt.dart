import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import 'models.dart';

const String kDefaultTemplate = '''
STRUK TAGIHAN
{{document_date}} {{document_time}}
------------------------------
Nama    : {{customer_name}}
IDPEL   : {{customer_number}}
Tarif   : {{tariff_code}}
Daya    : {{power_va}} VA
Periode : {{billing_period}}
Tagihan : {{billing_amount}}
Admin   : {{global_admin_fee}}
Total   : {{total_amount}}
------------------------------
RINCIAN TAGIHAN - BUKAN BUKTI
PEMBAYARAN RESMI PLN
Terima kasih
''';

const List<Map<String, String>> kPlaceholders = [
  {'label': 'Tanggal dokumen', 'value': '{{document_date}}'},
  {'label': 'Jam dokumen', 'value': '{{document_time}}'},
  {'label': 'Nama pelanggan', 'value': '{{customer_name}}'},
  {'label': 'IDPEL', 'value': '{{customer_number}}'},
  {'label': 'Tarif', 'value': '{{tariff_code}}'},
  {'label': 'Daya (VA)', 'value': '{{power_va}}'},
  {'label': 'Periode', 'value': '{{billing_period}}'},
  {'label': 'Tagihan', 'value': '{{billing_amount}}'},
  {'label': 'Biaya admin', 'value': '{{global_admin_fee}}'},
  {'label': 'Total', 'value': '{{total_amount}}'},
];

String formatRupiah(int v) =>
    'Rp${NumberFormat('#,###', 'id_ID').format(v)}';

/// Merender struk dari template. Bila [bill] null (pelanggan belum punya
/// tagihan), nominal tampil '-' sesuai revisi 1: tombol Cetak Struk selalu
/// bisa ditekan dan struk dibuat dari data pelanggan saja.
String renderReceipt({
  required String template,
  required Customer customer,
  required Bill? bill,
  DateTime? now,
}) {
  final n = now ?? DateTime.now();
  final values = <String, String>{
    '{{document_date}}': DateFormat('dd-MM-yyyy').format(n),
    '{{document_time}}': DateFormat('HH:mm').format(n),
    '{{customer_name}}': customer.name,
    '{{customer_number}}': customer.idpel,
    '{{tariff_code}}': customer.tariff.isEmpty ? '-' : customer.tariff,
    '{{power_va}}': customer.powerVa == 0 ? '-' : '${customer.powerVa}',
    '{{billing_period}}': bill?.period ?? currentPeriod(),
    '{{billing_amount}}': bill == null ? '-' : formatRupiah(bill.amount),
    '{{global_admin_fee}}': bill == null ? '-' : formatRupiah(bill.adminFee),
    '{{total_amount}}': bill == null ? '-' : formatRupiah(bill.total),
  };
  var out = template;
  values.forEach((k, v) => out = out.replaceAll(k, v));
  return out;
}

class PrinterService {
  static Future<bool> isEnabled() => PrintBluetoothThermal.bluetoothEnabled;

  static Future<List<BluetoothInfo>> bondedDevices() =>
      PrintBluetoothThermal.pairedBluetooths;

  static Future<bool> connect(String mac) =>
      PrintBluetoothThermal.connect(macPrinterAddress: mac);

  static Future<bool> printText(String text) async {
    final bytes = utf8.encode('$text\n\n\n');
    return PrintBluetoothThermal.writeBytes(bytes);
  }
}
