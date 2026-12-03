import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../main.dart';
import '../models.dart';
import '../theme.dart';
import 'create_code_screen.dart';
import 'login_screen.dart';

/// Layar utama admin (mengikuti aplikasi lama, tangkapan layar
/// user 2026-12-03): kepala + kartu ringkasan + spanduk info +
/// kartu perangkat lengkap dengan aksi di tempat.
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
        backgroundColor: AdminColors.card,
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

  Future<void> _rename(AdminDevice d) async {
    final ctl = TextEditingController(text: d.deviceName ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.card,
        title: const Text('Ubah nama perangkat'),
        content: TextField(
          controller: ctl,
          maxLength: 60,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nama perangkat'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctl.text),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (name == null) return;
    if (name.trim().length > 60) {
      if (mounted) {
        showAdminSnackBar(
            context, 'Nama perangkat terlalu panjang (maksimal 60 karakter).');
      }
      return;
    }
    try {
      await _api.renameDevice(d.deviceId, name);
      if (mounted) showAdminSnackBar(context, 'Nama perangkat diperbarui.');
      _load();
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnackBar(context, e.message);
    }
  }

  Future<void> _lock(AdminDevice d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.card,
        title: const Text('Kunci perangkat ini?'),
        content: const Text(
          'Perangkat dikunci. TM akan meminta kode aktivasi baru. '
          'Kunci berlaku saat perangkat online berikutnya; perangkat '
          'offline tetap bisa dipakai sampai verifikasi online '
          'berikutnya.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kunci',
                  style: TextStyle(color: AdminColors.danger))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _api.lockDevice(d.deviceId);
      if (mounted) showAdminSnackBar(context, 'Perangkat dikunci.');
      _load();
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnackBar(context, e.message);
    }
  }

  Future<void> _createCode() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreateCodeScreen()),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final online = _devices.where((d) => d.isOnline()).length;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createCode,
        backgroundColor: AdminColors.green,
        foregroundColor: AdminColors.onAccent,
        icon: const Icon(Icons.vpn_key),
        label: const Text('Buat kode',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AdminColors.accent,
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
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
                            style: const TextStyle(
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
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AdminColors.green.withValues(alpha: 0.35)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.vpn_key, color: AdminColors.green, size: 19),
                    SizedBox(width: 10),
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
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(
                    child: CircularProgressIndicator(
                        color: AdminColors.accent),
                  ),
                )
              else if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Column(
                    children: [
                      Text(_error!,
                          textAlign: TextAlign.center,
                          style:
                              const TextStyle(color: AdminColors.dangerText)),
                      const SizedBox(height: 10),
                      TextButton(
                          onPressed: _load, child: const Text('Coba lagi')),
                    ],
                  ),
                )
              else if (_devices.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Column(
                    children: [
                      Text('Belum ada perangkat',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                      SizedBox(height: 4),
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
                  _DeviceCard(
                    device: d,
                    onRename: () => _rename(d),
                    onLock: () => _lock(d),
                  ),
            ],
          ),
        ),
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
          borderRadius: BorderRadius.circular(16),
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
                style: const TextStyle(
                    color: AdminColors.textDim, fontSize: 12.5)),
          ],
        ),
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  final AdminDevice device;
  final VoidCallback onRename;
  final VoidCallback onLock;
  const _DeviceCard(
      {required this.device, required this.onRename, required this.onLock});

  @override
  Widget build(BuildContext context) {
    final d = device;
    final online = d.isOnline();
    final chipLabel = d.isRevoked ? 'Terkunci' : (online ? 'Online' : 'Offline');
    final chipColor = d.isRevoked
        ? AdminColors.danger
        : (online ? AdminColors.green : AdminColors.textDim);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.fieldEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: chipColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.displayName,
                        style: const TextStyle(
                            fontSize: 15.5, fontWeight: FontWeight.w700)),
                    Text(d.deviceModel ?? 'Perangkat Android',
                        style: const TextStyle(
                            color: AdminColors.textDim, fontSize: 12.5)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: chipColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: chipColor.withValues(alpha: 0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                          color: chipColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(chipLabel,
                        style: TextStyle(
                            color: chipColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AdminColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AdminColors.fieldEdge),
            ),
            child: Row(
              children: [
                const Icon(Icons.fingerprint,
                    color: AdminColors.textDim, size: 19),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(d.deviceId,
                      style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12.5,
                          color: AdminColors.textDim)),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18),
                  color: AdminColors.textDim,
                  tooltip: 'Salin Device ID',
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: d.deviceId));
                    if (context.mounted) {
                      showAdminSnackBar(context, 'Device ID disalin.');
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _InfoRow(
            icon: Icons.access_time,
            label: 'Terakhir aktif',
            value: relativeTimeId(d.lastSeenAt),
            right:
                d.lastSeenAt == null ? '' : formatDateTimeId(d.lastSeenAt!),
          ),
          _InfoRow(
            icon: Icons.location_on_outlined,
            label: 'Lokasi terakhir',
            value: d.locationText,
            right: d.hasLocation ? relativeTimeId(d.locationUpdatedAt) : '',
            trailing: d.hasLocation
                ? IconButton(
                    icon: const Icon(Icons.map_outlined,
                        color: AdminColors.green, size: 20),
                    tooltip: 'Buka di Google Maps',
                    onPressed: () {
                      final uri = Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=${d.lastLat},${d.lastLng}');
                      launchUrl(uri, mode: LaunchMode.externalApplication);
                    },
                  )
                : null,
          ),
          _InfoRow(
            icon: Icons.apps,
            label: 'Versi TM',
            value: d.appVersion ?? '-',
            right:
                d.createdAt == null ? '' : 'Aktif ${formatDateId(d.createdAt!)}',
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton.icon(
                onPressed: onRename,
                icon: const Icon(Icons.edit, size: 17),
                label: const Text('Ubah nama'),
                style: TextButton.styleFrom(
                    foregroundColor: AdminColors.green),
              ),
              const SizedBox(width: 6),
              if (!d.isRevoked)
                TextButton.icon(
                  onPressed: onLock,
                  icon: const Icon(Icons.lock, size: 17),
                  label: const Text('Kunci'),
                  style: TextButton.styleFrom(
                      foregroundColor: AdminColors.danger),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String right;
  final Widget? trailing;
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.right,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, color: AdminColors.textFaint, size: 18),
          const SizedBox(width: 10),
          SizedBox(
            width: 108,
            child: Text(label,
                style: const TextStyle(
                    color: AdminColors.textDim, fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontSize: 13.5),
                overflow: TextOverflow.ellipsis),
          ),
          if (right.isNotEmpty)
            Text(right,
                style: const TextStyle(
                    color: AdminColors.textFaint, fontSize: 11.5)),
          ?trailing,
        ],
      ),
    );
  }
}
