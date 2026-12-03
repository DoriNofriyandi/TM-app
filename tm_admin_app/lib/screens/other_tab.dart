import 'package:flutter/material.dart';

import '../main.dart';
import '../theme.dart';
import 'deliveries_screen.dart';
import 'login_screen.dart';
import 'setup_screen.dart';

/// Tab Lainnya (Revisi Admin-AD): akun + server + tema +
/// keluar. Semua baris menu berbentuk KOTAK.
class OtherTab extends StatelessWidget {
  const OtherTab({super.key});

  Future<void> _pickTheme(BuildContext context) async {
    final chosen = await showAdminThemePicker(context);
    if (chosen == null || chosen == adminTheme.value) return;
    await AdminRuntime.applyTheme(chosen);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tema diterapkan'),
        content: Text('Tema sekarang: ${adminThemeLabel(chosen)}.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> _changeServer(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah server?'),
        content: const Text(
          'Kamu akan keluar dan konfigurasi server lokal dihapus. '
          'Layar penyiapan server akan tampil lagi.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ubah server')),
        ],
      ),
    );
    if (ok != true) return;
    await AdminRuntime.resetServer();
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const SetupScreen()),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari TM Admin?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Keluar')),
        ],
      ),
    );
    if (ok != true) return;
    await AdminRuntime.logout();
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final backend = AdminRuntime.backend;
    final email = AdminRuntime.session?.email ?? '-';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        const Text('Lainnya',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AdminColors.card,
            borderRadius: BorderRadius.circular(AdminRadius.r),
            border: Border.all(color: AdminColors.fieldEdge),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(email,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(backend?.serverLabel ?? '-',
                  style:
                      TextStyle(color: AdminColors.textDim, fontSize: 12.5)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ValueListenableBuilder<AdminThemeChoice>(
          valueListenable: adminTheme,
          builder: (context, choice, _) => _MenuRow(
            icon: Icons.palette_outlined,
            title: 'Tema',
            subtitle: adminThemeLabel(choice),
            onTap: () => _pickTheme(context),
          ),
        ),
        _MenuRow(
          icon: Icons.outbox_outlined,
          title: 'Kiriman Excel',
          subtitle: 'Status berkas yang dikirim ke perangkat',
          onTap: () {
            final b = AdminRuntime.backend;
            if (b == null) return;
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DeliveriesScreen(backend: b)),
            );
          },
        ),
        _MenuRow(
          icon: Icons.dns_outlined,
          title: 'Ubah server',
          subtitle: 'Keluar + atur ulang alamat server',
          onTap: () => _changeServer(context),
        ),
        _MenuRow(
          icon: Icons.logout,
          title: 'Keluar',
          subtitle: 'Akhiri sesi admin di perangkat ini',
          danger: true,
          onTap: () => _logout(context),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text('TM Admin • TM design by DN',
              style: TextStyle(color: AdminColors.textFaint, fontSize: 12)),
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool danger;
  final VoidCallback onTap;
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.danger = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? AdminColors.danger : AdminColors.text;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(AdminRadius.r),
        border: Border.all(color: AdminColors.fieldEdge),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AdminRadius.r),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Icon(icon,
                  size: 20,
                  color: danger ? AdminColors.danger : AdminColors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: color)),
                    Text(subtitle,
                        style: TextStyle(
                            color: AdminColors.textDim, fontSize: 12)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right,
                  color: AdminColors.textFaint, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
