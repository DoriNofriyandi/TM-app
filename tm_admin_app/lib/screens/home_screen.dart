import 'package:flutter/material.dart';

import '../api.dart';
import '../main.dart';
import '../models.dart';
import '../theme.dart';
import 'device_detail_screen.dart';
import 'login_screen.dart';

/// Tab Beranda (Revisi Admin-AD: isi layar utama kini tab di
/// kerangka navigasi bawah): kepala "TM Admin" + teks berjalan
/// "TM design by DN" (ketuk = pemilih tema, pola TM) + kartu
/// ringkasan + spanduk info + daftar perangkat MINIMALIS
/// (Revisi Admin-AC). Semua kolom KOTAK.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<AdminDevice> _devices = [];
  bool _loading = true;
  String? _error;

  AdminBackend get _api => AdminRuntime.backend!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await _api.devices();
      if (!mounted) return;
      setState(() {
        _devices = d;
        _loading = false;
      });
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal terhubung ke server: $e';
        _loading = false;
      });
    }
  }

  Future<void> _logout() async {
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
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  /// Ketuk teks berjalan → pemilih tema (pola TM Revisi AI):
  /// pilih → OK → diterapkan SEKETIKA + popup konfirmasi.
  Future<void> _pickTheme() async {
    final chosen = await showAdminThemePicker(context);
    if (chosen == null || chosen == adminTheme.value) return;
    await AdminRuntime.applyTheme(chosen);
    if (!mounted) return;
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

  Future<void> _openDetail(AdminDevice d) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DeviceDetailScreen(device: d)),
    );
    if (!mounted) return;
    if (result == 'deleted') {
      setState(() => _devices.removeWhere((x) => x.deviceId == d.deviceId));
      showAdminSnackBar(context, 'Perangkat dihapus.');
    }
    _load();
  }

  /// Geser kiri pada baris = hapus perangkat (konfirmasi +
  /// panggilan server; baris hanya hilang bila server
  /// mengonfirmasi).
  Future<bool> _swipeDelete(AdminDevice d) async {
    if (!await confirmDeleteDeviceDialog(context, d)) return false;
    try {
      await _api.deleteDevice(d.deviceId);
      if (mounted) showAdminSnackBar(context, 'Perangkat dihapus.');
      return true;
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnackBar(context, e.message);
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final online = _devices.where((d) => d.isOnline()).length;
    return RefreshIndicator(
      color: AdminColors.accent,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('TM Admin',
                        style: TextStyle(
                            fontSize: 26, fontWeight: FontWeight.w800)),
                    Text(_api.serverLabel,
                        style: TextStyle(
                            color: AdminColors.textDim, fontSize: 12.5)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Muat ulang',
                onPressed: _load,
              ),
              IconButton(
                icon: const Icon(Icons.logout),
                tooltip: 'Keluar',
                onPressed: _logout,
              ),
            ],
          ),
          const SizedBox(height: 10),
          AdminMarqueeStrip(onTap: _pickTheme),
          const SizedBox(height: 14),
          Row(
            children: [
              _StatCard(
                icon: Icons.devices_other,
                value: '${_devices.length}',
                label: 'Perangkat',
                color: AdminColors.text,
              ),
              const SizedBox(width: 10),
              _StatCard(
                icon: Icons.wifi,
                value: '$online',
                label: 'Online',
                color: AdminColors.green,
              ),
              const SizedBox(width: 10),
              _StatCard(
                icon: Icons.wifi_off,
                value: '${_devices.length - online}',
                label: 'Offline',
                color: AdminColors.textDim,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AdminColors.greenBg,
              borderRadius: BorderRadius.circular(AdminRadius.r),
              border:
                  Border.all(color: AdminColors.green.withValues(alpha: 0.35)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.vpn_key, color: AdminColors.green, size: 19),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Kode aktivasi hanya berlaku untuk satu Device ID. '
                    'Minta Device ID dari layar aktivasi TM, lalu buat '
                    'kode baru untuk perangkat tersebut.',
                    style: TextStyle(
                        color: AdminColors.green, fontSize: 12.5, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('Perangkat TM',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (_loading)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(
                child: CircularProgressIndicator(color: AdminColors.accent),
              ),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Column(
                children: [
                  Text(_error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AdminColors.dangerText)),
                  const SizedBox(height: 10),
                  TextButton(onPressed: _load, child: const Text('Coba lagi')),
                ],
              ),
            )
          else if (_devices.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Column(
                children: [
                  const Text('Belum ada perangkat',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    'Aktivasi TM di perangkat baru, lalu perangkat '
                    'akan muncul di sini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AdminColors.textDim),
                  ),
                ],
              ),
            )
          else
            for (final d in _devices)
              Dismissible(
                key: ValueKey(d.deviceId),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) => _swipeDelete(d),
                onDismissed: (_) => setState(() =>
                    _devices.removeWhere((x) => x.deviceId == d.deviceId)),
                background: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.only(right: 18),
                  alignment: Alignment.centerRight,
                  decoration: BoxDecoration(
                    color: AdminColors.dangerBg,
                    borderRadius: BorderRadius.circular(AdminRadius.r),
                  ),
                  child: Icon(Icons.delete_outline,
                      color: AdminColors.danger),
                ),
                child: _DeviceRow(
                  device: d,
                  onTap: () => _openDetail(d),
                ),
              ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  const _StatCard(
      {required this.icon,
      required this.value,
      required this.label,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
        decoration: BoxDecoration(
          color: AdminColors.card,
          borderRadius: BorderRadius.circular(AdminRadius.r),
          border: Border.all(color: AdminColors.fieldEdge),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 19),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(
                    fontSize: 23, fontWeight: FontWeight.w800, color: color)),
            Text(label,
                style:
                    TextStyle(color: AdminColors.textDim, fontSize: 12.5)),
          ],
        ),
      ),
    );
  }
}

/// Baris perangkat minimalis (Revisi Admin-AC): titik status +
/// nama + satu baris ringkas (model • terakhir aktif • versi) +
/// lencana status kecil KOTAK + chevron. Ketuk untuk detail.
class _DeviceRow extends StatelessWidget {
  final AdminDevice device;
  final VoidCallback onTap;
  const _DeviceRow({required this.device, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = device;
    final online = d.isOnline();
    final chipLabel = d.isRevoked ? 'Terkunci' : (online ? 'Online' : 'Offline');
    final chipColor = d.isRevoked
        ? AdminColors.danger
        : (online ? AdminColors.green : AdminColors.textDim);
    final sub = [
      d.deviceModel ?? 'Perangkat Android',
      if (d.lastSeenAt != null) relativeTimeId(d.lastSeenAt),
      if (d.appVersion != null) 'TM ${d.appVersion}',
    ].join(' • ');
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration:
                    BoxDecoration(color: chipColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: AdminColors.textDim, fontSize: 12.5)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: chipColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AdminRadius.r),
                  border: Border.all(color: chipColor.withValues(alpha: 0.5)),
                ),
                child: Text(chipLabel,
                    style: TextStyle(
                        color: chipColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right,
                  color: AdminColors.textFaint, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
