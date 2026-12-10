import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../rupiah_input.dart';
import '../theme.dart';

/// Rincian Tagihan — dokumen struk bernomor, sama persis aplikasi lama
/// (spesifikasi §8). Membuka layar ini membuat dokumen baru; dokumen
/// tersimpan dan muncul di Riwayat Dokumen. Revisi R: nominal dokumen
/// TIDAK PERNAH diambil dari tagihan pelanggan — selalu mulai kosong
/// dan hanya terisi lewat edit "Rupiah tagihan" pada menu TM.
class ReceiptScreen extends StatefulWidget {
  final Customer customer;
  final ReceiptDocument? document;
  const ReceiptScreen({super.key, required this.customer, this.document});

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  ReceiptDocument? _doc;
  String _template = kDefaultTemplate;
  int _paper = 58;
  bool _busy = false;

  /// Kunci batas tangkap pratinjau kertas untuk dibagikan
  /// sebagai gambar (Revisi AU).
  final GlobalKey _paperKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final tpl = await AppDb.defaultTemplate();
    _template = tpl?.content ??
        await AppDb.getSetting('receipt_template') ??
        kDefaultTemplate;
    if (widget.document != null) {
      if (mounted) setState(() => _doc = widget.document);
      return;
    }
    final fee = await AppDb.globalAdminFee();
    final number = await AppDb.newDocumentNumber();
    // Revisi R: dokumen baru mulai TANPA nominal (blankReceiptDocument)
    // — nominal tidak disalin dari tagihan terbaru; bulan berjalan
    // (Revisi B).
    final doc = blankReceiptDocument(
      number: number,
      customer: widget.customer,
      adminFee: fee,
    );
    final rendered = _render(doc);
    final id = await AppDb.insertDocument(
        doc.copyWith(renderedText: rendered));
    if (!mounted) return;
    setState(() => _doc = ReceiptDocument(
          id: id,
          number: doc.number,
          customerId: doc.customerId,
          customerName: doc.customerName,
          period: doc.period,
          amount: doc.amount,
          adminFee: doc.adminFee,
          renderedText: rendered,
          createdAt: doc.createdAt,
        ));
  }

  String _render(ReceiptDocument doc) {
    // Revisi G: JANGAN oper tanggal pembuatan dokumen — {{document_date}}
    // dan {{document_time}} harus waktu saat render/cetak (renderReceipt
    // memakai DateTime.now() secara bawaan).
    return renderReceipt(
      template: _template,
      customer: widget.customer,
      bill: null,
      periodOverride: doc.period,
      amountOverride: doc.amount,
      clearAmount: doc.amount == null,
      adminFee: doc.adminFee,
    );
  }

  Future<void> _reload() async {
    final doc = _doc;
    if (doc == null) return;
    final fee = await AppDb.globalAdminFee();
    final number = await AppDb.newDocumentNumber();
    var next = doc.copyWith(
      number: number,
      // Revisi B: muat ulang juga kembali ke bulan berjalan.
      period: currentPeriod(),
      // Revisi R: muat ulang juga mengosongkan nominal — tidak pernah
      // diisi dari tagihan; user mengisi sendiri lewat menu TM.
      clearAmount: true,
      adminFee: fee,
    );
    next = next.copyWith(renderedText: _render(next));
    await AppDb.updateDocument(next);
    if (mounted) setState(() => _doc = next);
  }

  Future<void> _editPeriod() async {
    final doc = _doc;
    if (doc == null) return;
    final ctrl = TextEditingController(text: doc.period);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bulan'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Bulan',
            helperText: 'Format YYYY-MM, contoh 2026-11.',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    final parsed = parsePeriodText(ctrl.text) ?? ctrl.text.trim();
    var next = doc.copyWith(period: parsed);
    next = next.copyWith(renderedText: _render(next));
    await AppDb.updateDocument(next);
    if (mounted) setState(() => _doc = next);
  }

  Future<void> _editAmount() async {
    final doc = _doc;
    if (doc == null) return;
    final ctrl = TextEditingController(
        text: doc.amount == null ? '' : formatRupiahPlain(doc.amount!));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rupiah tagihan'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          // Revisi W: ketikan langsung terformat pemisah ribuan
          // (2000000 → 2.000.000) agar tidak kelebihan digit.
          inputFormatters: [RupiahInputFormatter()],
          decoration: const InputDecoration(
            labelText: 'Rupiah tagihan',
            helperText: 'Kosongkan bila nominal tidak tersedia.',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    // Revisi W: teks kolom sudah terformat ribuan; uraikan kembali ke
    // angka murni. Kosong → nominal tetap tidak tersedia (Revisi R).
    final amount = parseRupiahInput(ctrl.text);
    var next = amount == null
        ? doc.copyWith(clearAmount: true)
        : doc.copyWith(amount: amount);
    next = next.copyWith(renderedText: _render(next));
    await AppDb.updateDocument(next);
    if (mounted) setState(() => _doc = next);
  }

  void _showEditSheet() {
    final doc = _doc;
    if (doc == null) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  title: Text('Bulan',
                      style: TextStyle(color: TmColors.text)),
                  subtitle: Text(periodLabel(doc.period),
                      style: TextStyle(color: TmColors.textDim)),
                  trailing:
                      Icon(Icons.edit, color: TmColors.accent),
                  onTap: () {
                    Navigator.pop(ctx);
                    _editPeriod();
                  },
                ),
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  title: Text('Rupiah tagihan',
                      style: TextStyle(color: TmColors.text)),
                  subtitle: Text(
                      doc.amount == null
                          ? '-'
                          : formatRupiah(doc.amount!),
                      style: TextStyle(color: TmColors.textDim)),
                  trailing:
                      Icon(Icons.edit, color: TmColors.accent),
                  onTap: () {
                    Navigator.pop(ctx);
                    _editAmount();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Bagikan struk secara digital (Revisi AU — permintaan user
  /// 2026-12-03: hasil cetak bisa dibagikan ke orang lain,
  /// mis. via WhatsApp, bukan hanya struk fisik). Pilihan:
  /// sebagai GAMBAR (tangkapan PNG pratinjau kertas — sesudah
  /// Revisi AQ tampilannya sama persis dengan hasil cetak)
  /// atau sebagai TEKS (isi struk yang sudah diformat selebar
  /// kertas). Keduanya lewat lembar berbagi Android. Seperti
  /// mencetak, struk dirender ulang dulu agar tanggal/jamnya
  /// mutakhir (Revisi G).
  Future<void> _share() async {
    final doc = _doc;
    if (doc == null) return;
    final mode = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: const Text('Bagikan sebagai gambar'),
              subtitle: const Text(
                  'Tampilan struk seperti hasil cetak (PNG)'),
              onTap: () => Navigator.pop(ctx, 'image'),
            ),
            ListTile(
              leading: const Icon(Icons.text_snippet_outlined),
              title: const Text('Bagikan sebagai teks'),
              subtitle:
                  const Text('Isi struk sebagai pesan teks biasa'),
              onTap: () => Navigator.pop(ctx, 'text'),
            ),
          ],
        ),
      ),
    );
    if (mode == null || !mounted) return;
    final fresh = doc.copyWith(renderedText: _render(doc));
    await AppDb.updateDocument(fresh);
    if (mounted) setState(() => _doc = fresh);
    if (mode == 'text') {
      await Share.share(
        formatReceiptForPrint(fresh.renderedText, _paper),
        subject: 'Struk ${fresh.number}',
      );
      return;
    }
    try {
      // Tunggu pratinjau menggambar teks segar sebelum ditangkap.
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _paperKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        if (mounted) {
          showTmSnackBar(context, 'Pratinjau struk belum siap.');
        }
        return;
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final bytes =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) {
        if (mounted) {
          showTmSnackBar(context, 'Gagal membuat gambar struk.');
        }
        return;
      }
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/struk-${fresh.number}.png');
      await file.writeAsBytes(bytes.buffer.asUint8List());
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Struk pembayaran ${fresh.number}',
      );
    } catch (e) {
      if (mounted) {
        showTmSnackBar(context, 'Gagal membagikan gambar struk: $e');
      }
    }
  }

  Future<void> _print() async {
    final doc = _doc;
    if (doc == null) return;
    setState(() => _busy = true);
    String msg;
    try {
      {
        String? mac = (await AppDb.defaultPrinter())?.deviceId;
        if (mac == null || mac.isEmpty) {
          final devices = await PrinterService.bondedDevices();
          if (!mounted) return;
          if (devices.isEmpty) {
            msg = 'Tidak ada printer terpasang. Pasangkan printer di '
                'pengaturan Bluetooth HP dulu.';
            setState(() => _busy = false);
            showTmSnackBar(context, msg);
            return;
          }
          final chosen = await showDialog<PrinterDevice>(
            context: context,
            builder: (ctx) => SimpleDialog(
              title: const Text('Pilih printer'),
              children: devices
                  .map((d) => SimpleDialogOption(
                        onPressed: () => Navigator.pop(ctx, d),
                        child: Text('${d.name} (${d.address})'),
                      ))
                  .toList(),
            ),
          );
          if (chosen == null) {
            setState(() => _busy = false);
            return;
          }
          mac = chosen.address;
        }
        // Revisi BD: pastikan terhubung tepat sebelum mencetak —
        // ensureConnected melewati penyambungan bila koneksi ke
        // printer ini masih hidup (mis. hasil sambung otomatis
        // saat aplikasi kembali aktif), dan menyambung ulang
        // bila koneksi sudah putus/diambil aplikasi lain.
        final okConnect = await PrinterService.ensureConnected(mac);
        if (!okConnect) {
          msg = 'Gagal tersambung ke printer. Pastikan Bluetooth '
              'aktif, printer menyala, dan tidak sedang tersambung '
              'ke aplikasi lain.';
        } else {
          // Revisi G: render ulang tepat sebelum mencetak supaya tanggal
          // dan jam pada struk adalah saat mencetak, bukan saat dokumen
          // dibuat. Hasil render segar disimpan + ditampilkan agar
          // pratinjau sama persis dengan yang tercetak.
          final fresh = doc.copyWith(renderedText: _render(doc));
          await AppDb.updateDocument(fresh);
          if (mounted) setState(() => _doc = fresh);
          // Revisi AQ: kirim teks yang sudah diformat mengikuti
          // lebar kertas terpilih (pemotongan baris di aplikasi,
          // bukan oleh printer) agar hasil cetak sejajar dan
          // rapi seperti susunan template + pratinjau.
          var okPrint = await PrinterService.printText(
              formatReceiptForPrint(fresh.renderedText, _paper));
          if (!okPrint) {
            // Revisi BD: pengiriman pertama gagal — koneksi bisa
            // jadi BASI (soket tampak hidup padahal printer sudah
            // berpindah ke aplikasi PPOB lain). Paksa sambung
            // ulang dari nol lalu kirim sekali lagi sebelum
            // menyatakan gagal ke user.
            if (await PrinterService.reconnect(mac)) {
              okPrint = await PrinterService.printText(
                  formatReceiptForPrint(fresh.renderedText, _paper));
            }
          }
          if (okPrint) {
            // Riwayat Cetak: satu pengiriman terkirim = satu lembar.
            // Cetak ulang menekan tombol ini lagi = lembar baru.
            await AppDb.insertPrintLog(PrintLogEntry(
              printedAt: DateTime.now().toIso8601String(),
              documentNumber: fresh.number,
              customerName: fresh.customerName,
              total: fresh.total,
            ));
          }
          msg = okPrint
              ? 'Struk terkirim ke printer.'
              : 'Gagal mengirim ke printer.';
        }
      }
    } catch (e) {
      msg = 'Gagal mencetak: $e';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    showTmSnackBar(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    final doc = _doc;
    return Scaffold(
      body: SafeArea(
        child: doc == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      children: [
                        const ScreenTitle('Rincian Tagihan'),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Nomor dokumen: ${doc.number}',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  color: TmColors.text,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _reload,
                              child: Text('Muat ulang',
                                  style:
                                      TextStyle(color: TmColors.accent)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: TmColors.card,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Rincian tagihan',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: TmColors.text)),
                              const SizedBox(height: 12),
                              _billRow('Bulan', periodLabel(doc.period)),
                              // Revisi R: baris Rupiah tagihan SELALU
                              // tampil; "-" selama nominal belum diisi
                              // lewat menu TM.
                              _billRow(
                                  'Rupiah tagihan',
                                  doc.amount == null
                                      ? '-'
                                      : formatRupiah(doc.amount!)),
                              if (doc.adminFee > 0)
                                _billRow('Admin global',
                                    formatRupiah(doc.adminFee)),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: TmColors.teal,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text('Total bayar',
                                          style: TextStyle(
                                              color: TmColors.text,
                                              fontWeight: FontWeight.w600)),
                                    ),
                                    Text(
                                      doc.total == null
                                          ? '-'
                                          : formatRupiah(doc.total!),
                                      style: TextStyle(
                                          // Revisi V: nilai Total bayar
                                          // kuning tema (amber uang);
                                          // labelnya tetap putih.
                                          color: TmColors.money,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 16,
                                          fontFeatures: [
                                            FontFeature.tabularFigures()
                                          ]),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        PaperWidthToggle(
                          value: _paper,
                          onChanged: (v) => setState(() => _paper = v),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: RepaintBoundary(
                            key: _paperKey,
                            child: ReceiptPaper(
                                text: doc.renderedText, widthMm: _paper),
                          ),
                        ),
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(
                      children: [
                        // Revisi AU: bagikan struk secara digital
                        // (gambar/teks lewat WhatsApp dsb.).
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: TmColors.card,
                            border: Border.all(color: TmColors.edge),
                          ),
                          child: IconButton(
                            tooltip: 'Bagikan struk',
                            icon: Icon(Icons.share,
                                color: TmColors.text),
                            onPressed: _busy ? null : _share,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PillButton(
                            label: 'Cetak Struk',
                            icon: Icons.print,
                            busy: _busy,
                            onPressed: _print,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
      floatingActionButton: doc == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 84),
              // Revisi V: tombol TM mengikuti tema Midnight Neon —
              // navy gelap bertepian + cahaya cyan neon (seragam
              // tombol Menu), teks "TM" kuning tema.
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: TmColors.accent.withValues(alpha: 0.35),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: FloatingActionButton(
                  onPressed: _showEditSheet,
                  backgroundColor: TmColors.card,
                  foregroundColor: TmColors.money,
                  shape: CircleBorder(
                    side: BorderSide(color: TmColors.accent, width: 1.4),
                  ),
                  child: Text('TM',
                      style: TextStyle(
                          color: TmColors.money,
                          fontWeight: FontWeight.w800,
                          fontSize: 16)),
                ),
              ),
            ),
    );
  }

  Widget _billRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(color: TmColors.textDim)),
          ),
          Text(value,
              style: TextStyle(
                  color: TmColors.text,
                  // Revisi S: angka tabular agar digit nominal sejajar.
                  fontFeatures: [FontFeature.tabularFigures()])),
        ],
      ),
    );
  }
}
