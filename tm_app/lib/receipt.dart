import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import 'models.dart';
import 'theme.dart';

/// Template bawaan PERSIS seperti editor aplikasi lama
/// (SPESIFIKASI-VIDEO-2026-12-02.md §12).
const String kDefaultTemplate = '''RINCIAN TAGIHAN LISTRIK
Tanggal     : {{document_date}}
----------------------------
Nama        : {{customer_name}}
IDPEL       : {{customer_number}}
Tarif       : {{tariff_code}}
Daya        : {{power_va}}
Bulan       : {{billing_period}}
----------------------------
Rupiah tagihan  : {{billing_amount}}
Admin global    : {{global_admin_fee}}
----------------------------
TOTAL BAYAR: {{total_amount}}''';

/// Chip placeholder editor template: 9 chip aplikasi lama, lalu revisi 4
/// ("Jam dokumen") tepat setelah "Tanggal dokumen"... urutan tampil di
/// editor: chip lama sesuai spesifikasi, "Jam dokumen" sesudah
/// "Tanggal dokumen".
const List<Map<String, String>> kPlaceholders = [
  {'label': 'Nama pelanggan', 'value': '{{customer_name}}'},
  {'label': 'ID pelanggan', 'value': '{{customer_number}}'},
  {'label': 'Tarif', 'value': '{{tariff_code}}'},
  {'label': 'Daya', 'value': '{{power_va}}'},
  {'label': 'Bulan', 'value': '{{billing_period}}'},
  {'label': 'Rupiah tagihan', 'value': '{{billing_amount}}'},
  {'label': 'Admin global', 'value': '{{global_admin_fee}}'},
  {'label': 'Total', 'value': '{{total_amount}}'},
  {'label': 'Tanggal dokumen', 'value': '{{document_date}}'},
  // Revisi 4: chip BARU, tidak ada di aplikasi lama.
  {'label': 'Jam dokumen', 'value': '{{document_time}}'},
];

String formatRupiah(int v) =>
    'Rp ${NumberFormat('#,###', 'id_ID').format(v)}';

/// Format rupiah ringkas untuk label grafik (Riwayat Cetak):
/// 2500000 -> 'Rp 2,5 jt', 850000 -> 'Rp 850 rb', 500 -> 'Rp 500'.
String formatRupiahCompact(int v) {
  if (v >= 1000000) {
    var s = (v / 1000000).toStringAsFixed(1).replaceAll('.', ',');
    if (s.endsWith(',0')) s = s.substring(0, s.length - 2);
    return 'Rp $s jt';
  }
  if (v >= 1000) return 'Rp ${(v / 1000).round()} rb';
  return formatRupiah(v);
}

String formatRupiahPlain(int v) => NumberFormat('#,###', 'id_ID').format(v);

/// Merender struk dari template.
///
/// - Tanpa tagihan/nominal (revisi 1): total tampil "-".
/// - Revisi A: bila nominal kosong, baris template yang memuat
///   {{billing_amount}} DIHILANGKAN dari hasil render (pratinjau maupun
///   cetak); baris lain tidak berubah.
/// - Revisi G: {{document_date}} dan {{document_time}} SELALU dihitung
///   dari waktu saat render/cetak ([now], bawaan `DateTime.now()`),
///   BUKAN dari tanggal pembuatan dokumen atau tanggal tagihan.
///   Format: tanggal dd/MM/yyyy, jam 24 jam HH:mm.
/// - [periodOverride]/[amountOverride]/[adminFee] dipakai dokumen rincian
///   untuk snapshot yang bisa diedit (sheet tombol TM hijau).
String renderReceipt({
  required String template,
  required Customer customer,
  required Bill? bill,
  DateTime? now,
  String? periodOverride,
  int? amountOverride,
  bool clearAmount = false,
  int? adminFee,
}) {
  final n = now ?? DateTime.now();
  final period = periodOverride ?? bill?.period ?? currentPeriod();
  final int? amount =
      clearAmount ? null : (amountOverride ?? bill?.amount);
  final fee = adminFee ?? bill?.adminFee ?? 0;
  final values = <String, String>{
    '{{document_date}}': DateFormat('dd/MM/yyyy').format(n),
    '{{document_time}}': DateFormat('HH:mm').format(n),
    '{{customer_name}}': customer.name,
    '{{customer_number}}': customer.idpel,
    '{{tariff_code}}': customer.tariff.isEmpty ? '-' : customer.tariff,
    '{{power_va}}': customer.powerVa == 0 ? '-' : '${customer.powerVa} VA',
    '{{billing_period}}': periodLabel(period),
    '{{billing_amount}}': amount == null ? '-' : formatRupiah(amount),
    '{{global_admin_fee}}': formatRupiah(fee),
    '{{total_amount}}':
        amount == null ? '-' : formatRupiah(amount + fee),
  };
  var effectiveTemplate = template;
  if (amount == null) {
    // Revisi A: sembunyikan baris Rupiah tagihan selama nominal kosong.
    effectiveTemplate = template
        .split('\n')
        .where((line) => !line.contains('{{billing_amount}}'))
        .join('\n');
  }
  var out = effectiveTemplate;
  values.forEach((k, v) => out = out.replaceAll(k, v));
  return out;
}

/// Pratinjau kertas putih monospace + toggle 58/80 seperti aplikasi lama.
class ReceiptPaper extends StatelessWidget {
  final String text;
  final int widthMm; // 58 | 80
  const ReceiptPaper({super.key, required this.text, required this.widthMm});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widthMm == 58 ? 264 : 368,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: SelectableText(
        text,
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 12.5,
          height: 1.45,
          color: Colors.black,
        ),
      ),
    );
  }
}

/// Segmented "58 | 80" untuk pratinjau.
class PaperWidthToggle extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const PaperWidthToggle(
      {super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('Pratinjau ${value}mm',
            style: const TextStyle(color: Colors.white)),
        const Spacer(),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 58, label: Text('58')),
            ButtonSegment(value: 80, label: Text('80')),
          ],
          selected: {value},
          onSelectionChanged: (s) => onChanged(s.first),
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: TmColors.accent,
            selectedForegroundColor: TmColors.onAccent,
            foregroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFF2A3D66)),
            visualDensity: VisualDensity.compact,
          ),
        ),
      ],
    );
  }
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
