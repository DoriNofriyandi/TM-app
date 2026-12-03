import 'dart:async';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../activation.dart';
import '../admin_auth.dart';
import '../admin_import.dart';
import '../db.dart';
import '../models.dart';
import '../rupiah_input.dart';
import '../theme.dart';
import 'customers_screen.dart';
import 'documents_screen.dart';
import 'import_screen.dart';
import 'notes_screen.dart';
import 'print_history_screen.dart';
import 'settings_screen.dart';

/// Dialog konfirmasi hapus pelanggan (geser kiri di daftar Pelanggan —
/// keputusan user 2026-12-02). Pola sama dengan dialog "Hapus semua
/// pelanggan" di Pengaturan: Batal berupa tombol teks, Hapus merah.
/// Mengembalikan true HANYA bila user menekan Hapus; Batal / tutup
/// dialog mengembalikan false sehingga baris kembali ke tempatnya.
Future<bool> confirmDeleteCustomerDialog(
    BuildContext context, Customer c) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus pelanggan?'),
      content: Text(
        'Pelanggan ${c.name} akan dihapus beserta seluruh tagihannya. '
        'Tindakan ini tidak dapat dibatalkan.',
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Dialog konfirmasi hapus kelompok sumber pada sheet Pilih File
/// (Revisi X — keputusan user 2026-12-03: salah import satu berkas
/// harus bisa dihapus sendiri). Menyebut nama berkas dan JUMLAH
/// pelanggan di dalamnya; tombol Hapus merah, pola sama dengan
/// [confirmDeleteCustomerDialog]. Mengembalikan true HANYA bila user
/// menekan Hapus.
Future<bool> confirmDeleteSourceDialog(
    BuildContext context, String raw, int count) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus file?'),
      content: Text(
        "Hapus file '${sourceFileLabel(raw)}'? "
        '${groupThousands(count)} pelanggan beserta tagihannya akan '
        'dihapus. Dokumen struk dan riwayat cetak yang sudah tersimpan '
        'tidak ikut terhapus.',
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Dialog ganti nama kelompok sumber pada sheet Pilih File (Revisi P —
/// keputusan user 2026-12-02: nama kelompok yang tampil harus nama
/// berkas Excel asalnya, termasuk kelompok lama "Import awal").
/// Mengembalikan nama baru yang sudah dinormalisasi, atau null bila
/// dibatalkan. Nama kosong tidak diterima (tombol Simpan nonaktif).
Future<String?> renameSourceDialog(BuildContext context, String raw) {
  return showDialog<String>(
    context: context,
    builder: (_) => RenameSourceDialog(raw: raw),
  );
}

/// Isi dialog "Ganti nama file": field teks terisi nama kelompok saat
/// ini (label tampil [raw] menurut [sourceFileLabel]).
class RenameSourceDialog extends StatefulWidget {
  final String raw;
  const RenameSourceDialog({super.key, required this.raw});

  @override
  State<RenameSourceDialog> createState() => _RenameSourceDialogState();
}

class _RenameSourceDialogState extends State<RenameSourceDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: sourceFileLabel(widget.raw));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = normalizedSourceName(_ctrl.text);
    return AlertDialog(
      title: const Text('Ganti nama file'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Nama file'),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal')),
        FilledButton(
          onPressed: name == null ? null : () => Navigator.pop(context, name),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

/// Latar merah ikon tempat sampah yang tersingkap di belakang baris
/// pelanggan selama baris digeser ke kiri.
class CustomerDeleteBackground extends StatelessWidget {
  const CustomerDeleteBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.redAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 22),
      child: const Icon(Icons.delete, color: Colors.white),
    );
  }
}

/// Latar aksen yang tersingkap saat kartu pelanggan digeser ke
/// KANAN (Revisi AK): ikon status + tulisan "Status" — melepas
/// geseran membuka popup pilihan status kunjungan/pembayaran.
class CustomerStatusBackground extends StatelessWidget {
  const CustomerStatusBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: TmColors.accent,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 22),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.assignment_turned_in_outlined,
              color: TmColors.onAccent),
          const SizedBox(width: 6),
          Text('Status',
              style: TextStyle(
                  color: TmColors.onAccent, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// Popup pilihan status kunjungan/pembayaran (Revisi AK —
/// fitur user 2026-12-03): muncul saat kartu pelanggan digeser
/// ke kanan. Mengembalikan nilai status yang dipilih
/// (kVisitVisited / kVisitPromise / kVisitPaid), 'hapus' untuk
/// menghapus catatan status terakhir pelanggan ini, atau null
/// bila popup ditutup. Tanggal janji bayar dipilih pemanggil
/// lewat pemilih tanggal setelah popup ini.
Future<String?> showVisitStatusDialog(
  BuildContext context,
  Customer c, {
  required bool hasStatus,
}) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Status kunjungan'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(Icons.place_outlined, color: TmColors.dangerText),
            title: const Text('Sudah dikunjungi'),
            subtitle: const Text('Sudah didatangi, belum bayar'),
            onTap: () => Navigator.pop(ctx, kVisitVisited),
          ),
          ListTile(
            leading: Icon(Icons.event_outlined, color: TmColors.dangerText),
            title: const Text('Janji bayar'),
            subtitle: const Text('Pilih tanggal janji bayarnya'),
            onTap: () => Navigator.pop(ctx, kVisitPromise),
          ),
          ListTile(
            leading: Icon(Icons.check_circle_outline, color: TmColors.green),
            title: const Text('Lunas'),
            subtitle: const Text('Tagihan sudah dibayar'),
            onTap: () => Navigator.pop(ctx, kVisitPaid),
          ),
          if (hasStatus) ...[
            const Divider(),
            ListTile(
              leading: Icon(Icons.clear, color: TmColors.textDim),
              title: const Text('Hapus status terakhir'),
              subtitle: const Text('Kembali ke catatan sebelumnya'),
              onTap: () => Navigator.pop(ctx, 'hapus'),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Layar utama = "Pelanggan" persis aplikasi lama (spesifikasi §3–§5),
/// sekaligus menjalankan heartbeat 2 menit (kontrak backend, tak berubah).
class HomeScreen extends StatefulWidget {
  final VoidCallback onLocked;
  const HomeScreen({super.key, required this.onLocked});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  /// Penanda pilihan "Semua file" pada sheet pemilih berkas (Revisi C);
  /// dibedakan dari nilai source_file asli mana pun.
  static const String _allSources = '__ALL_SOURCES__';

  final _activation = ActivationService();
  Timer? _heartbeatTimer;
  Timer? _importTimer;
  List<Customer> _items = [];
  Map<String, VisitRecord> _statusByIdpel = {};
  String _query = '';
  String? _rbm; // null = Semua RBM
  String? _source; // null = Semua file (Revisi C)
  List<String> _sources = [];
  // Jumlah pelanggan untuk statistik kepala layar (Revisi N): mengikuti
  // berkas Excel yang sedang dipilih pada pemilih file (dan keadaan
  // aktif), TIDAK ikut tersaring pencarian teks maupun filter RBM.
  int _headerCount = 0;
  // Toggle tampil arsip di menu DIHAPUS (keputusan user 2026-12-02,
  // diganti Riwayat Cetak); daftar selalu menampilkan pelanggan aktif.
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _activation.heartbeat();
    // Fitur Kirim Excel: cek kiriman admin saat dibuka;
    // pemberitahuan tampil sekali sebagai snackbar bila ada
    // data baru masuk.
    AdminImportProcessor.checkAndProcess(_activation)
        .then((_) => _maybeShowAdminNotice());
    _heartbeatTimer = Timer.periodic(
      const Duration(minutes: 2),
      (_) => _activation.heartbeat(),
    );
    // Revisi BC: pemeriksaan kiriman dipercepat — tiap 30
    // detik selama aplikasi terbuka (dari sebelumnya mengikuti
    // detak heartbeat 2 menit), plus seketika saat aplikasi
    // kembali ke depan (didChangeAppLifecycleState).
    _importTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => AdminImportProcessor.checkAndProcess(_activation)
          .then((_) => _maybeShowAdminNotice()),
    );
    // Dialog izin lokasi sistem muncul saat pertama masuk (aplikasi lama).
    Permission.locationWhenInUse.request();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      AdminImportProcessor.checkAndProcess(_activation)
          .then((_) => _maybeShowAdminNotice());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _heartbeatTimer?.cancel();
    _importTimer?.cancel();
    super.dispose();
  }

  /// Pemberitahuan sekali tampil untuk data yang baru masuk
  /// dari admin (fitur Kirim Excel): teksnya disimpan pemroses
  /// di pengaturan; di sini ditampilkan lalu dibersihkan.
  Future<void> _maybeShowAdminNotice() async {
    final n = await AppDb.getSetting(AdminImportProcessor.noticeSettingKey);
    if (n == null || n.isEmpty) return;
    await AppDb.setSetting(AdminImportProcessor.noticeSettingKey, '');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(n), duration: const Duration(seconds: 6)),
    );
  }

  Future<void> _load() async {
    var items = await AppDb.customers(query: _query, archived: false);
    _sources = await AppDb.customerSources(archived: false);
    // Pilihan berkas yang sudah tidak ada (mis. beralih aktif/arsip)
    // dikembalikan ke "Semua file" agar daftar tidak terkunci kosong.
    if (_source != null && !_sources.contains(_source)) _source = null;
    // Revisi C: saring per berkas asal — berlaku bersamaan dengan
    // pencarian teks dan filter RBM.
    if (_source != null) {
      items = items.where((c) => c.sourceFile == _source).toList();
    }
    if (_rbm != null) {
      items = items.where((c) => rbmFromKddk(c.kddk) == _rbm).toList();
      // Dalam satu RBM, urutan = nomor urut KDDK (angka ujung) menaik.
      items.sort((a, b) {
        final sa = kddkSeqNo(a.kddk);
        final sb = kddkSeqNo(b.kddk);
        if (sa == null && sb == null) return 0;
        if (sa == null) return 1;
        if (sb == null) return -1;
        return sa.compareTo(sb);
      });
    }
    // Revisi N: angka kepala layar = jumlah pelanggan dari berkas yang
    // dipilih saja (atau semua pelanggan aktif bila "Semua file");
    // pencarian teks dan RBM hanya menyaring daftar di bawahnya.
    final headerCount =
        await AppDb.customerCount(archived: false, sourceFile: _source);
    // Revisi AK: status kunjungan/pembayaran yang berlaku per
    // pelanggan (catatan terbaru per idpel) untuk warna kartu.
    final statuses = await AppDb.latestVisitStatusByCustomer();
    if (!mounted) return;
    setState(() {
      _items = items;
      _headerCount = headerCount;
      _statusByIdpel = statuses;
      _loading = false;
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _load();
  }

  /// Hapus pelanggan setelah geseran dikonfirmasi user: keluarkan baris
  /// dari daftar lebih dulu (syarat Dismissible), lalu hapus pelanggan +
  /// tagihannya dari database dan muat ulang agar hitungan jumlah
  /// pelanggan dan daftar pemilih berkas ikut segar. Dokumen struk dan
  /// print_log adalah snapshot historis — tidak ikut terhapus.
  Future<void> _deleteCustomer(Customer c) async {
    setState(() => _items.removeWhere((e) => e.id == c.id));
    if (c.id != null) await AppDb.deleteCustomer(c.id!);
    _load();
  }

  void _logout() {
    AdminAuth.lockSession();
    widget.onLocked();
  }

  Future<void> _pickRbm() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pilih RBM',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: TmColors.text)),
              const SizedBox(height: 8),
              for (final opt in <String?>[
                null,
                'A',
                'B',
                'C',
                'D',
                'E',
              ])
                RadioListTile<String?>(
                  value: opt,
                  groupValue: _rbm,
                  activeColor: TmColors.accent,
                  title: Text(opt == null ? 'Semua RBM' : 'RBM $opt',
                      style: TextStyle(color: TmColors.text)),
                  onChanged: (v) => Navigator.pop(ctx, v ?? ''),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) {
      setState(() => _rbm = chosen.isEmpty ? null : chosen);
      _load();
    }
  }

  /// Pemilih berkas asal import (Revisi C) — pola sheet radio seperti
  /// Pilih RBM. Nilai yang dikembalikan adalah source_file mentah, atau
  /// [_allSources] untuk "Semua file".
  ///
  /// Revisi P: setiap baris kelompok sumber (selain "Semua file")
  /// punya ikon pensil di kanan untuk mengganti nama kelompok; sheet
  /// memakai StatefulBuilder agar daftarnya bisa dimuat ulang di tempat
  /// setelah nama diganti.
  ///
  /// Revisi X: di samping pensil ada ikon tempat sampah untuk
  /// menghapus data kelompok itu saja (pelanggan + tagihannya),
  /// dengan dialog konfirmasi menyebut nama berkas dan jumlah
  /// pelanggannya.
  Future<void> _pickSource() async {
    var sheetSources = List<String>.from(_sources);
    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.6,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pilih File',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: TmColors.text)),
                    const SizedBox(height: 8),
                    RadioListTile<String>(
                      value: _allSources,
                      groupValue: _source ?? _allSources,
                      activeColor: TmColors.accent,
                      title: Text('Semua file',
                          style: TextStyle(color: TmColors.text)),
                      onChanged: (v) => Navigator.pop(ctx, v),
                    ),
                    for (final raw in sheetSources)
                      RadioListTile<String>(
                        value: raw,
                        groupValue: _source ?? _allSources,
                        activeColor: TmColors.accent,
                        title: Text(sourceFileLabel(raw),
                            style: TextStyle(color: TmColors.text)),
                        secondary: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(Icons.edit_outlined,
                                  color: TmColors.accent),
                              tooltip: 'Ganti nama file',
                              onPressed: () async {
                                final newName =
                                    await renameSourceDialog(ctx, raw);
                                if (newName == null || newName == raw) return;
                                await AppDb.renameSourceGroup(raw, newName);
                                // Kelompok yang sedang menjadi filter aktif:
                                // filter mengikuti nama baru.
                                if (_source == raw) _source = newName;
                                final fresh = await AppDb.customerSources(
                                    archived: false);
                                setSheetState(() => sheetSources = fresh);
                                _load();
                              },
                            ),
                            // Revisi X: hapus data kelompok ini saja
                            // (pelanggan + tagihannya) tanpa menyentuh
                            // kelompok lain.
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.redAccent),
                              tooltip: 'Hapus file',
                              onPressed: () async {
                                final count = await AppDb.customerCount(
                                        sourceFile: raw) +
                                    await AppDb.customerCount(
                                        archived: true, sourceFile: raw);
                                if (!ctx.mounted) return;
                                final ok = await confirmDeleteSourceDialog(
                                    ctx, raw, count);
                                if (!ok) return;
                                await AppDb.deleteSourceGroup(raw);
                                // Kelompok yang sedang menjadi filter
                                // aktif hilang: kembali ke "Semua file".
                                if (_source == raw) _source = null;
                                final fresh = await AppDb.customerSources(
                                    archived: false);
                                setSheetState(() => sheetSources = fresh);
                                _load();
                                if (!ctx.mounted) return;
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        "File '${sourceFileLabel(raw)}' "
                                        'beserta datanya dihapus.'),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        onChanged: (v) => Navigator.pop(ctx, v),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (chosen != null) {
      setState(() => _source = chosen == _allSources ? null : chosen);
      _load();
    }
  }

  /// Ganti tema (Revisi AI — keputusan user 2026-12-03): ketuk
  /// teks berjalan "TM design by DN" membuka pemilih tema
  /// manual (6 gaya). Pilihan diterapkan langsung ke seluruh
  /// aplikasi — tanpa restart dan tanpa memasukkan password
  /// lagi — lalu disimpan; popup konfirmasi menutup alurnya.
  Future<void> _pickTheme() async {
    final chosen = await showTmThemePicker(context);
    if (chosen == null || chosen == tmTheme.value) return;
    tmTheme.value = chosen;
    await AppDb.setSetting('theme_mode', chosen.name);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tema diterapkan'),
        content: Text(
          'Tema "${tmThemeLabel(chosen)}" sudah diterapkan ke '
          'seluruh aplikasi.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Siap'),
          ),
        ],
      ),
    );
  }

  void _showMenu() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MenuRowCard(
                icon: Icons.search,
                title: 'Cari Dokumen',
                subtitle: 'Cari dokumen rincian tagihan yang sudah dibuat.',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(const DocumentSearchScreen());
                },
              ),
              MenuRowCard(
                icon: Icons.history,
                title: 'Riwayat Import',
                subtitle: 'Lihat hasil import Excel sebelumnya.',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(const ImportHistoryScreen());
                },
              ),
              MenuRowCard(
                icon: Icons.print_outlined,
                title: 'Riwayat Cetak',
                subtitle: 'Struk yang dicetak hari ini dan rekap bulanan.',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(const PrintHistoryScreen());
                },
              ),
              MenuRowCard(
                icon: Icons.note_alt_outlined,
                title: 'Catatan',
                subtitle: 'Catatan kecil untuk pengingat.',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(const NotesScreen());
                },
              ),
              MenuRowCard(
                icon: Icons.settings,
                title: 'Pengaturan',
                subtitle: 'Printer, template struk, password, dan data.',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(SettingsScreen(onLogout: _logout));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Kepala layar tema Midnight Neon: judul + strip teks
              // berjalan "TM DESIGN BY DN" (Revisi M) di kiri; statistik
              // total pelanggan (cyan neon) di kanan — mengikuti berkas
              // Excel yang dipilih (Revisi N; total tagihan dihilangkan).
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 16, 4, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pelanggan',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: TmColors.text,
                            ),
                          ),
                          SizedBox(height: 10),
                          MarqueeStrip(onTap: _pickTheme),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'TOTAL PELANGGAN',
                          style: TextStyle(
                            color: TmColors.textDim,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$_headerCount pelanggan',
                          style: TextStyle(
                            color: TmColors.accent,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            shadows: [
                              Shadow(color: TmColors.accent.withValues(alpha: 0.5), blurRadius: 10),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              TextField(
                decoration: InputDecoration(
                  prefixIcon:
                      Icon(Icons.search, color: TmColors.textDim),
                  hintText: 'Cari nama, ID, alamat, atau KDDK',
                  hintStyle: TextStyle(color: TmColors.textDim),
                  filled: true,
                  fillColor: TmColors.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide(color: TmColors.accent),
                  ),
                ),
                style: TextStyle(color: TmColors.text),
                onChanged: (v) {
                  _query = v;
                  _load();
                },
              ),
              const SizedBox(height: 10),
              // Revisi Y: baris tombol dibuat ringkas (tinggi 44, teks
              // 15.5) agar kepala layar rapi dan daftar dapat ruang
              // lebih; fungsi tidak berubah.
              Row(
                children: [
                  Expanded(
                    child: PillButton(
                      label: 'Import Excel',
                      icon: Icons.upload_file,
                      height: 44,
                      fontSize: 15.5,
                      iconSize: 18,
                      onPressed: () => _open(const ImportScreen()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinePillButton(
                      label: _rbm == null ? 'Pilih RBM' : 'RBM $_rbm',
                      icon: Icons.filter_alt_outlined,
                      height: 44,
                      fontSize: 15.5,
                      iconSize: 18,
                      onPressed: _pickRbm,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Revisi C + F: pemilih berkas di halaman depan — memilih
              // file Excel mana yang datanya sedang dipakai/ditampilkan.
              // Keterangan di atas tombol + panah pemilih di ujung kanan
              // memperjelas fungsinya (perilaku tidak berubah).
              // Revisi Y: pill ikut diringkas (tinggi 44, teks 14.5).
              Padding(
                padding: EdgeInsets.only(left: 4),
                child: Text(
                  'File Excel yang ditampilkan',
                  style: TextStyle(color: TmColors.textDim, fontSize: 11.5),
                ),
              ),
              const SizedBox(height: 5),
              OutlinePillButton(
                label:
                    _source == null ? 'Semua file' : sourceFileLabel(_source!),
                icon: Icons.description_outlined,
                trailingIcon: Icons.expand_more,
                height: 44,
                fontSize: 14.5,
                iconSize: 18,
                onPressed: _pickSource,
              ),
              const SizedBox(height: 6),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _items.isEmpty
                        ? EmptyState(
                            icon: Icons.person_outline,
                            title: 'Belum ada pelanggan',
                            message:
                                'Import file Excel untuk mulai mengisi '
                                'daftar pelanggan.',
                          )
                        : ListView.builder(
                            itemCount: _items.length,
                            itemBuilder: (ctx, i) =>
                                _customerRow(_items[i]),
                          ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                child: Text(
                  '${_items.length} pelanggan',
                  style: TextStyle(
                      color: TmColors.textDim, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showMenu,
        // Pill navy gelap bertepian cyan neon ala Midnight Neon.
        backgroundColor: TmColors.card,
        foregroundColor: TmColors.accent,
        shape: StadiumBorder(
          side: BorderSide(color: TmColors.accent, width: 1.4),
        ),
        icon: const Icon(Icons.grid_view),
        label: const Text('Menu',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }

  /// Terapkan pilihan status dari popup geser-kanan (Revisi
  /// AK): janji bayar membuka pemilih tanggal dulu (batal =
  /// tidak dicatat); pilihan lain langsung dicatat. Setiap
  /// catatan masuk tabel visit_status (tampil di Cari Dokumen)
  /// dan warna kartu mengikuti catatan terbaru.
  Future<void> _setVisitStatus(Customer c) async {
    final current = _statusByIdpel[c.idpel];
    final choice =
        await showVisitStatusDialog(context, c, hasStatus: current != null);
    if (choice == null || !mounted) return;
    if (choice == 'hapus') {
      if (current?.id != null) await AppDb.deleteVisitStatus(current!.id!);
      if (!mounted) return;
      showTmSnackBar(context, 'Catatan status terakhir ${c.name} dihapus.');
      _load();
      return;
    }
    var promiseDate = '';
    var promiseTime = '';
    if (choice == kVisitPromise) {
      final now = DateTime.now();
      final picked = await showDatePicker(
        context: context,
        initialDate: now.add(const Duration(days: 3)),
        firstDate: DateTime(now.year, now.month, now.day),
        lastDate: now.add(const Duration(days: 365)),
        helpText: 'Tanggal janji bayar',
        cancelText: 'Batal',
        confirmText: 'Pilih',
      );
      if (picked == null || !mounted) return; // batal: tidak dicatat
      String two(int v) => v.toString().padLeft(2, '0');
      promiseDate =
          '${picked.year}-${two(picked.month)}-${two(picked.day)}';
      // Revisi AM: jam janji bayar dipilih juga, bukan hanya
      // tanggalnya. Batal di langkah jam = batal seluruhnya.
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
        helpText: 'Jam janji bayar',
        cancelText: 'Batal',
        confirmText: 'Pilih',
      );
      if (time == null || !mounted) return; // batal: tidak dicatat
      promiseTime = '${two(time.hour)}:${two(time.minute)}';
    }
    await AppDb.insertVisitStatus(VisitRecord(
      customerKey: c.idpel,
      customerName: c.name,
      status: choice,
      promiseDate: promiseDate,
      promiseTime: promiseTime,
      createdAt: DateTime.now().toIso8601String(),
      // Revisi AM: potret berkas Excel asal pelanggan ini.
      sourceFile: c.sourceFile,
    ));
    if (!mounted) return;
    showTmSnackBar(
      context,
      'Tersimpan: ${c.name} — '
      '${visitStatusLabel(choice, promiseDate, promiseTime: promiseTime)}. '
      'Tercatat di Cari Dokumen.',
    );
    _load();
  }

  Widget _customerRow(Customer c) {
    // Geser ke kiri = hapus (keputusan user 2026-12-02): latar merah
    // ikon tempat sampah tersingkap selama menggeser; dialog konfirmasi
    // (confirmDismiss) menentukan jadi/tidak — Batal mengembalikan
    // baris ke posisi semula. Melekat per baris, jadi tetap bekerja
    // apa pun filter yang aktif (berkas, RBM, pencarian).
    //
    // Geser ke KANAN = status kunjungan/pembayaran (Revisi AK):
    // popup pilihan status muncul dan baris TIDAK jadi terlepas
    // (confirmDismiss mengembalikan false) — status dicatat oleh
    // _setVisitStatus, lalu daftar dimuat ulang agar warna kartu
    // berubah: merah lembut untuk sudah dikunjungi / janji bayar,
    // hijau lembut untuk lunas.
    final status = _statusByIdpel[c.idpel];
    return Dismissible(
      key: ValueKey('customer-${c.id}'),
      direction: DismissDirection.horizontal,
      background: const CustomerStatusBackground(),
      secondaryBackground: const CustomerDeleteBackground(),
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          await _setVisitStatus(c);
          return false;
        }
        return confirmDeleteCustomerDialog(context, c);
      },
      onDismissed: (_) => _deleteCustomer(c),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 4),
        color: status == null
            ? null
            : status.isPaid
                ? TmColors.statusPaidBg
                : TmColors.statusUnpaidBg,
        child: ListTile(
          leading: NeonAvatar(name: c.name, size: 46),
          // Hierarki teks (Revisi AA, keputusan user 2026-12-03): NAMA
          // pelanggan paling menonjol (18.5px, bold, putih terang);
          // alamat dan baris ID/tarif/daya lebih kecil + lebih redup
          // (TmColors.textFaint) agar mata langsung ke nama.
          title: Text(c.name,
              style: TextStyle(
                  color: TmColors.text,
                  fontSize: 18.5,
                  fontWeight: FontWeight.w700)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (c.address.isNotEmpty)
                Row(
                  children: [
                    Icon(Icons.location_on,
                        size: 13, color: TmColors.textFaint),
                    const SizedBox(width: 2),
                    Expanded(
                      child: Text(c.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: TmColors.textFaint, fontSize: 12)),
                    ),
                  ],
                ),
              Text(
                'ID: ${c.idpel}${c.tariff.isEmpty ? '' : ' • Tarif: ${c.tariff}'}${c.powerVa == 0 ? '' : ' • Daya: ${c.powerVa} VA'}',
                style:
                    TextStyle(color: TmColors.textFaint, fontSize: 11.5),
              ),
              // Baris status (Revisi AK): ikon + label status
              // berlaku — janji bayar menyertakan tanggalnya —
              // agar dua status merah bisa dibedakan sekilas.
              if (status != null) ...[
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(
                      status.isPaid
                          ? Icons.check_circle
                          : status.status == kVisitPromise
                              ? Icons.event
                              : Icons.place,
                      size: 13,
                      color: status.isPaid
                          ? TmColors.green
                          : TmColors.dangerText,
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(
                        status.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: TmColors.textDim,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          trailing: Icon(Icons.chevron_right, color: TmColors.textDim),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CustomerDetailScreen(customer: c),
              ),
            );
            _load();
          },
        ),
      ),
    );
  }
}
