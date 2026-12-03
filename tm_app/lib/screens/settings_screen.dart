import 'package:flutter/material.dart';

import '../db.dart';
import '../receipt.dart';
import '../rupiah_input.dart';
import '../theme.dart';
import 'password_screens.dart';
import 'printer_screen.dart';
import 'templates_screen.dart';

/// Pengaturan — sama persis aplikasi lama (spesifikasi §9).
class SettingsScreen extends StatefulWidget {
  final VoidCallback onLogout;
  const SettingsScreen({super.key, required this.onLogout});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _fee = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fee = await AppDb.globalAdminFee();
    if (!mounted) return;
    setState(() {
      // Revisi W: nilai awal tampil sudah terformat ribuan, sama
      // seperti kolom nominal lain (tanpa awalan "Rp").
      _fee.text = fee == 0 ? '' : formatRupiahPlain(fee);
      _loading = false;
    });
  }

  Future<void> _save() async {
    final digits = _fee.text.replaceAll(RegExp(r'[^0-9]'), '');
    await AppDb.setSetting('global_admin_fee', digits.isEmpty ? '0' : digits);
    if (!mounted) return;
    showTmSnackBar(context, 'Pengaturan disimpan.');
  }

  /// Pilih tema (Revisi AH): dialog dua pilihan — Mode malam
  /// (Midnight Neon) atau Mode siang (Kertas Langit). Pilihan
  /// langsung diterapkan ke seluruh aplikasi (notifier tema di
  /// theme.dart didengarkan MaterialApp) dan disimpan agar
  /// kembali seperti itu saat aplikasi dibuka lagi.
  Future<void> _chooseTheme() async {
    final chosen = await showDialog<TmThemeMode>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Tema aplikasi'),
        children: [
          for (final m in TmThemeMode.values)
            ListTile(
              leading: Icon(
                m == TmThemeMode.siang
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
                color: TmColors.accent,
              ),
              title: Text(tmThemeModeLabel(m)),
              subtitle: Text(tmThemeName(m)),
              trailing: tmThemeMode.value == m
                  ? Icon(Icons.check, color: TmColors.accent)
                  : null,
              onTap: () => Navigator.pop(ctx, m),
            ),
        ],
      ),
    );
    if (chosen == null || chosen == tmThemeMode.value) return;
    tmThemeMode.value = chosen;
    await AppDb.setSetting('theme_mode', chosen.name);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _deleteAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus semua pelanggan'),
        content: const Text(
          'Hapus permanen seluruh pelanggan, tagihan, dan dokumen rincian. '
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
    if (ok != true) return;
    await AppDb.deleteAllData();
    if (!mounted) return;
    showTmSnackBar(context, 'Semua data pelanggan dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  const ScreenTitle('Pengaturan'),
                  Text('Biaya admin global',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: TmColors.text)),
                  const SizedBox(height: 6),
                  Text(
                    'Nominal ini ditambahkan pada tampilan tagihan bulanan '
                    'dan struk baru tanpa mengubah data tagihan sumber. '
                    'Dokumen yang sudah tersimpan tetap memakai nilai '
                    'snapshot-nya.',
                    style: TextStyle(color: TmColors.textDim),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _fee,
                    keyboardType: TextInputType.number,
                    inputFormatters: [RupiahInputFormatter()],
                    style: TextStyle(color: TmColors.text),
                    decoration: const InputDecoration(
                      labelText: 'Nominal biaya admin global',
                      helperText:
                          'Kosongkan atau isi 0 untuk menonaktifkan.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  PillButton(label: 'Simpan Pengaturan', onPressed: _save),
                  const SizedBox(height: 20),
                  MenuRowCard(
                    icon: tmThemeMode.value == TmThemeMode.siang
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    title: 'Tema',
                    subtitle:
                        '${tmThemeModeLabel(tmThemeMode.value)} — ${tmThemeName(tmThemeMode.value)}',
                    onTap: _chooseTheme,
                  ),
                  MenuRowCard(
                    icon: Icons.print,
                    title: 'Printer',
                    subtitle: 'Kelola printer thermal dan cetak uji.',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const PrinterScreen()),
                    ),
                  ),
                  MenuRowCard(
                    icon: Icons.receipt_long,
                    title: 'Template Struk',
                    subtitle: 'Buat template manual atau dari foto struk (OCR).',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const TemplatesScreen()),
                    ),
                  ),
                  MenuRowCard(
                    icon: Icons.lock,
                    title: 'Ganti Password',
                    subtitle: 'Ubah password administrator aplikasi.',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ChangePasswordScreen()),
                    ),
                  ),
                  MenuRowCard(
                    icon: Icons.logout,
                    title: 'Keluar',
                    subtitle: 'Keluar dari akun administrator aplikasi.',
                    onTap: widget.onLogout,
                  ),
                  const SizedBox(height: 12),
                  // Kartu merah: hapus semua data.
                  Container(
                    decoration: BoxDecoration(
                      color: TmColors.dangerBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      leading: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          // Revisi AH: dulu Colors.white10 (tak terlihat
                          // di mode siang) — kini dangerBg palet.
                          color: TmColors.dangerBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.delete_forever,
                            color: TmColors.dangerText),
                      ),
                      title: Text('Hapus semua pelanggan',
                          style: TextStyle(
                              color: TmColors.dangerText,
                              fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        'Hapus permanen seluruh pelanggan, tagihan, dan '
                        'dokumen rincian.',
                        style: TextStyle(color: TmColors.dangerText),
                      ),
                      trailing: Icon(Icons.chevron_right,
                          color: TmColors.dangerText),
                      onTap: _deleteAll,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
      ),
    );
  }
}
