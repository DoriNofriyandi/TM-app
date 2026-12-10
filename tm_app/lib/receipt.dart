import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:bluetooth_classic/bluetooth_classic.dart';
import 'package:bluetooth_classic/models/device.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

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
/// - Revisi R (MENGGANTIKAN aturan sembunyi-baris Revisi A): bila
///   nominal kosong, {{billing_amount}} dirender "-" dan barisnya
///   TETAP tampil di hasil render (pratinjau maupun cetak);
///   {{total_amount}} juga "-".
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
  // Revisi R: tidak ada lagi baris yang disembunyikan — nominal kosong
  // dirender "-" oleh peta nilai di atas.
  var out = template;
  values.forEach((k, v) => out = out.replaceAll(k, v));
  return out;
}

/// Jumlah huruf per baris kertas struk (Revisi AQ): font A
/// printer termal — 58mm = 32 huruf, 80mm = 48 huruf.
int receiptCharsPerLine(int widthMm) => widthMm == 80 ? 48 : 32;

/// Format teks struk untuk dicetak (Revisi AQ — keluhan user
/// 2026-12-03: hasil cetak tidak sejajar/rapi seperti susunan
/// template). Sebelumnya teks render dikirim MENTAH ke printer,
/// jadi printer memotong baris mengikuti lebar font bawaannya —
/// potongan jatuh di tengah kata/kode dan tidak sama dengan
/// pratinjau. Sekarang pemotongan baris dilakukan DI SINI,
/// mengikuti lebar kertas: baris panjang dibungkus pada batas
/// kata, token yang lebih panjang dari selebar kertas dipecah
/// paksa. Pratinjau memakai hasil format yang sama persis,
/// jadi yang terlihat = yang tercetak.
String formatReceiptForPrint(String text, int widthMm) {
  final width = receiptCharsPerLine(widthMm);
  final out = <String>[];
  for (final raw in sanitizeReceiptText(text).split('\n')) {
    out.addAll(_wrapReceiptLine(raw, width));
  }
  return out.join('\n');
}

/// Bersihkan teks struk dari aksara yang tidak dikenal printer
/// termal (Revisi AV): printer memakai tabel aksara ASCII lama —
/// tanda hubung panjang, kutip lengkung, elipsis, dsb. tercetak
/// sebagai aksara asing atau menggeser baris. Petakan ke padanan
/// ASCII-nya; aksara non-ASCII lain diganti '?'. Diterapkan di
/// dalam formatReceiptForPrint agar pratinjau menampilkan teks
/// yang sama persis dengan yang dikirim ke printer.
String sanitizeReceiptText(String text) {
  final buf = StringBuffer();
  for (final rune in text.runes) {
    if (rune == 0x0A || rune == 0x0D) {
      buf.writeCharCode(rune);
    } else if (rune >= 0x20 && rune < 0x7F) {
      buf.writeCharCode(rune);
    } else {
      buf.write(switch (rune) {
        0x2013 || 0x2014 || 0x2212 => '-', // – — −
        0x2018 || 0x2019 => "'",
        0x201C || 0x201D => '"',
        0x2026 => '...',
        0x2022 || 0x00B7 => '-', // • ·
        0x00A0 => ' ', // spasi tak putus
        _ => '?',
      });
    }
  }
  return buf.toString();
}

/// Rangkai muatan byte cetak (Revisi AV — "semua hasil printer
/// mengikuti arahan template"): SEBELUM teks terformat, kirim
/// perintah penyiapan ESC/POS yang memaksa printer ke keadaan
/// baku yang sama di semua merek — inisialisasi (ESC @), Font A
/// (ESC M 0), ukuran aksara normal (GS ! 0), jarak baris bawaan
/// (ESC 2). Tanpa ini, printer yang keadaan font/ukurannya
/// tertinggal dari aplikasi lain atau bawaan pabrik yang beda
/// mencetak teks terformat dengan lebar efektif berbeda, dan
/// struk kembali tidak sejajar. Di belakang teks: tiga baris
/// kosong umpan kertas seperti sebelumnya.
List<int> buildReceiptPrintBytes(String formattedText) => [
      0x1B, 0x40, // ESC @ — inisialisasi printer
      // ESC a 0 — rata KIRI tegas (Revisi AZ): sebagian printer
      // (dilaporkan pada Epson, 2026-12-03) bawaan/keadaan
      // terakhirnya rata tengah dan ESC @ saja tidak selalu
      // mengembalikannya, sehingga struk tercetak ke tengah.
      0x1B, 0x61, 0x00,
      0x1B, 0x4D, 0x00, // ESC M 0 — Font A
      0x1D, 0x21, 0x00, // GS ! 0 — ukuran normal
      0x1B, 0x32, // ESC 2 — jarak baris bawaan
      ...utf8.encode(formattedText),
      0x0A, 0x0A, 0x0A,
    ];

/// Bungkus satu baris logis menjadi baris-baris fisik selebar
/// [width] huruf. Spasi awal baris pertama dipertahankan
/// (indentasi template); baris lanjutan mulai dari kolom 0,
/// seperti perilaku printer.
List<String> _wrapReceiptLine(String line, int width) {
  final trimmedRight = line.trimRight();
  if (trimmedRight.length <= width) return [trimmedRight];
  final indentLen = trimmedRight.length - trimmedRight.trimLeft().length;
  final indent =
      indentLen > 0 && indentLen < width - 8 ? ' ' * indentLen : '';
  final words = trimmedRight.trim().split(RegExp(r'\s+'));
  final lines = <String>[];
  var current = indent;
  void flush() {
    lines.add(current.trimRight());
    current = '';
  }

  for (var word in words) {
    // Token lebih panjang dari ruang tersisa: pecah paksa.
    while (word.isNotEmpty) {
      final room = width - current.length - (current.isEmpty ? 0 : 1);
      if (word.length <= room) {
        current = current.isEmpty ? word : '$current $word';
        word = '';
      } else if (room <= 0) {
        flush();
      } else if (current.isEmpty || current == indent) {
        // Baris masih kosong: potong token tepat selebar baris.
        current = '$current${word.substring(0, room)}';
        word = word.substring(room);
        flush();
      } else {
        flush();
      }
    }
  }
  if (current.isNotEmpty) flush();
  return lines.isEmpty ? [''] : lines;
}

/// Pratinjau kertas putih monospace + toggle 58/80 seperti aplikasi lama.
/// Revisi AQ: pratinjau menampilkan teks yang SUDAH diformat
/// untuk lebar kertas terpilih — persis yang dikirim ke printer.
class ReceiptPaper extends StatelessWidget {
  final String text;
  final int widthMm; // 58 | 80
  const ReceiptPaper({super.key, required this.text, required this.widthMm});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widthMm == 58 ? 264 : 368,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(
        // Kertas struk selalu putih di kedua mode tema (Revisi AH).
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: SelectableText(
        formatReceiptForPrint(text, widthMm),
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: widthMm == 58 ? 12 : 11,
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
            style: TextStyle(color: TmColors.text)),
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
            foregroundColor: TmColors.text,
            side: BorderSide(color: TmColors.fieldEdge),
            visualDensity: VisualDensity.compact,
          ),
        ),
      ],
    );
  }
}

/// Satu perangkat Bluetooth yang terlihat aplikasi (sudah terpasang
/// atau ditemukan saat memindai) — model lokal agar layar-layar
/// tidak bergantung pada tipe data milik plugin (Revisi AE).
class PrinterDevice {
  final String name;
  final String address;

  const PrinterDevice({required this.name, required this.address});
}

/// Layanan printer Bluetooth Classic (Revisi AE: memakai plugin
/// bluetooth_classic — pustaka yang SAMA PERSIS dengan aplikasi
/// lama, terbukti dari bedah string APK lama 2026-12-03 (channel
/// com.matteogassend/bluetooth_classic). Rebuild sebelumnya memakai
/// print_bluetooth_thermal: di RPP02N user sambungan tampak
/// berhasil tetapi pengiriman datanya selalu gagal (uji cetak
/// selalu berakhir "Gagal mengirim cetak uji"), jadi pustakanya
/// diganti menyamai aplikasi asli yang terbukti mencetak di
/// printer yang sama. UUID layanan SPP standar, sama seperti
/// aplikasi lama.)
class PrinterService {
  static const String _sppUuid = '00001101-0000-1000-8000-00805F9B34FB';
  static final BluetoothClassic _classic = BluetoothClassic();

  static StreamController<PrinterDevice>? _scanController;

  /// Alamat printer yang saat ini DIKETAHUI terhubung lewat
  /// layanan ini (Revisi BD — sambung otomatis): diisi setiap
  /// sambungan berhasil dibuat di sini, dikosongkan begitu
  /// plugin melaporkan status terputus. Plugin melaporkan status
  /// koneksi sebagai aliran angka: 0 = terputus, 1 = sedang
  /// menyambung, 2 = terhubung (BluetoothClassicPlugin.kt).
  static String? _connectedAddress;
  static StreamSubscription<int>? _statusSub;

  /// Percobaan menyambung yang sedang berjalan, agar resume
  /// aplikasi + cetak yang nyaris bersamaan tidak membuka dua
  /// soket untuk printer yang sama.
  static Future<bool>? _connectInFlight;

  /// Mulai mengikuti status koneksi plugin (sekali saja):
  /// status terputus menghapus ingatan alamat terhubung, supaya
  /// [ensureConnected] tahu kapan harus menyambung ulang —
  /// mis. setelah koneksi diambil aplikasi PPOB lain.
  static void _trackConnectionStatus() {
    _statusSub ??= _classic.onDeviceStatusChanged().listen(
      (status) {
        if (status == 0) _connectedAddress = null;
      },
      onError: (_) {
        // Abaikan: status hanya pengingat; kegagalan menyambung
        // yang nyata dilaporkan jalur connect/cetak.
      },
    );
  }

  /// Benar bila layanan ini yakin sedang terhubung ke [address].
  static bool isConnectedTo(String address) {
    final current = _connectedAddress;
    return current != null &&
        current.toUpperCase() == address.toUpperCase();
  }

  static PrinterDevice _toDevice(Device d) => PrinterDevice(
        name: (d.name == null || d.name!.isEmpty) ? d.address : d.name!,
        address: d.address,
      );

  /// Aliran perangkat yang ditemukan selagi pemindaian berjalan.
  /// Dibungkus broadcast satu kali untuk selamanya karena aliran
  /// bawaan plugin hanya boleh didengarkan satu kali; daftar di
  /// layar boleh membuka-menutup langganannya berkali-kali.
  static Stream<PrinterDevice> get deviceDiscoveries {
    var controller = _scanController;
    if (controller == null) {
      controller = StreamController<PrinterDevice>.broadcast();
      _scanController = controller;
      _classic.onDeviceDiscovered().listen((d) {
        controller!.add(_toDevice(d));
      });
    }
    return controller.stream;
  }

  /// Minta izin Bluetooth runtime lewat plugin (Android 12+:
  /// BLUETOOTH_CONNECT dan BLUETOOTH_SCAN adalah izin berbahaya
  /// yang WAJIB diminta saat aplikasi berjalan — deklarasi di
  /// manifest saja tidak cukup; tanpa izin runtime daftar
  /// perangkat terpasang melempar SecurityException). Pelajaran
  /// Revisi AC. Best-effort: hasil permintaan tidak menghalangi
  /// percobaan berikutnya — kegagalan nyata dilaporkan pemanggil
  /// sebagai pesan error, bukan diam-diam kosong.
  static Future<void> ensurePermissions() async {
    try {
      await _classic.initPermissions();
    } catch (_) {
      // Abaikan: platform lama tidak mengenal izin ini; pemanggilan
      // Bluetooth di bawah yang menentukan berhasil/tidaknya.
    }
  }

  static Future<List<PrinterDevice>> bondedDevices() async {
    await ensurePermissions();
    final paired = await _classic.getPairedDevices();
    return paired.map(_toDevice).toList();
  }

  /// Mulai pemindaian perangkat baru (seperti aplikasi lama);
  /// hasilnya mengalir lewat [deviceDiscoveries].
  static Future<bool> startScan() async {
    await ensurePermissions();
    try {
      return await _classic.startScan();
    } catch (_) {
      return false;
    }
  }

  static Future<void> stopScan() async {
    try {
      await _classic.stopScan();
    } catch (_) {
      // Abaikan: pemindaian berhenti sendiri di sisi sistem.
    }
  }

  static Future<bool> connect(String address) async {
    _trackConnectionStatus();
    await ensurePermissions();
    try {
      final ok = await _classic.connect(address, _sppUuid);
      if (ok) _connectedAddress = address;
      return ok;
    } catch (_) {
      return false;
    }
  }

  /// Putuskan koneksi saat ini (Revisi BD). Best-effort: sisi
  /// Android plugin melempar bila belum ada koneksi, jadi semua
  /// kegagalan ditelan — pemanggil hanya perlu tahu ingatan
  /// alamat terhubung sudah dibersihkan.
  static Future<void> disconnect() async {
    _connectedAddress = null;
    try {
      await _classic.disconnect();
    } catch (_) {
      // Abaikan: memang belum/tidak terhubung.
    }
  }

  /// Pastikan terhubung ke [address] (Revisi BD — sambung
  /// otomatis): bila sudah terhubung ke alamat itu, langsung
  /// benar TANPA membuka soket baru; bila ada percobaan yang
  /// sedang berjalan, tunggu hasilnya; selain itu sambungkan.
  /// Tidak pernah melempar — kegagalan dikembalikan sebagai
  /// false agar UI tidak pernah terblokir/tertahan olehnya.
  static Future<bool> ensureConnected(String address) async {
    if (address.trim().isEmpty) return false;
    if (isConnectedTo(address)) return true;
    final inFlight = _connectInFlight;
    if (inFlight != null) {
      await inFlight;
      if (isConnectedTo(address)) return true;
    }
    final attempt = connect(address);
    _connectInFlight = attempt;
    try {
      return await attempt;
    } finally {
      if (identical(_connectInFlight, attempt)) {
        _connectInFlight = null;
      }
    }
  }

  /// Sambung paksa dari nol ke [address] (Revisi BD): putuskan
  /// dulu lalu sambung lagi. Dipakai memulihkan koneksi BASI —
  /// soket lama tampak hidup padahal printer sudah berpindah
  /// ke aplikasi lain (pengiriman pertama gagal).
  static Future<bool> reconnect(String address) async {
    if (address.trim().isEmpty) return false;
    await disconnect();
    return ensureConnected(address);
  }

  /// Sambung ulang otomatis ke printer tersimpan (Revisi BD —
  /// laporan pengguna 2026-12-10: setelah memakai aplikasi PPOB
  /// yang juga memakai Bluetooth, kembali ke TM koneksi printer
  /// putus dan harus disambung manual dari HP). Dipanggil saat
  /// aplikasi kembali aktif (resume) dengan alamat printer
  /// default dari pengaturan; diam-diam best-effort — tidak
  /// pernah melempar, tidak menampilkan apa pun, dan tidak
  /// menyambung bila alamat kosong/belum ada printer default.
  static Future<void> autoReconnect(String? address) async {
    if (address == null || address.trim().isEmpty) return;
    try {
      await ensureConnected(address);
    } catch (_) {
      // Abaikan: penyambungan berikutnya terjadi tepat sebelum
      // mencetak (ensureConnected di jalur cetak).
    }
  }

  static Future<bool> printText(String text) async {
    try {
      // Revisi AV: muatan selalu diawali perintah penyiapan
      // ESC/POS (buildReceiptPrintBytes) agar keadaan printer
      // baku di semua merek sebelum teks terformat dicetak.
      return await _classic.writeBytes(
        Uint8List.fromList(buildReceiptPrintBytes(text)),
      );
    } catch (_) {
      return false;
    }
  }
}
