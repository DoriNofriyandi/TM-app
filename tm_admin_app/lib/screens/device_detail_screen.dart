import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../main.dart';
import '../models.dart';
import '../theme.dart';
import 'send_excel_screen.dart';

/// Dialog ubah nama perangkat (dipakai layar detail).
/// Mengembalikan true bila nama berhasil diubah di server.
Future<bool> showRenameDeviceDialog(
    BuildContext context, AdminBackend api, AdminDevice d) async {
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
            onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        TextButton(
            onPressed: () => Navigator.pop(ctx, ctl.text),
            child: const Text('Simpan')),
      ],
    ),
  );
  if (name == null) return false;
  if (name.trim().length > 60) {
    if (context.mounted) {
      showAdminSnackBar(
          context, 'Nama perangkat terlalu panjang (maksimal 60 karakter).');
    }
    return false;
  }
  try {
    await api.renameDevice(d.deviceId, name);
    if (context.mounted) {
      showAdminSnackBar(context, 'Nama perangkat diperbarui.');
    }
    return true;
  } on AdminApiException catch (e) {
    if (context.mounted) showAdminSnackBar(context, e.message);
    return false;
  }
}

/// Dialog kunci perangkat (dipakai layar detail).
/// Mengembalikan true bila perangkat berhasil dikunci.
Future<bool> showLockDeviceDialog(
    BuildContext context, AdminBackend api, AdminDevice d) async {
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
            child:
                Text('Kunci', style: TextStyle(color: AdminColors.danger))),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    await api.lockDevice(d.deviceId);
    if (context.mounted) showAdminSnackBar(context, 'Perangkat dikunci.');
    return true;
  } on AdminApiException catch (e) {
    if (context.mounted) showAdminSnackBar(context, e.message);
    return false;
  }
}

/// Konfirmasi hapus perangkat (dipakai layar detail + geser
/// hapus di daftar). Hanya konfirmasi — penghapusan dilakukan
/// pemanggil lewat AdminBackend.deleteDevice.
Future<bool> confirmDeleteDeviceDialog(
    BuildContext context, AdminDevice d) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AdminColors.card,
      title: const Text('Hapus perangkat ini?'),
      content: Text(
        '${d.displayName} beserta riwayat kode aktivasinya akan '
        'dihapus permanen dari server. TM di HP pengguna itu akan '
        'nonaktif. Tindakan ini tidak bisa dibatalkan.',
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal')),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Hapus',
                style: TextStyle(color: AdminColors.danger))),
      ],
    ),
  );
  return ok == true;
}

/// Layar detail perangkat (Revisi Admin-AC — daftar dibuat
/// minimalis, semua rincian + aksi pindah ke sini): kotak
/// Device ID dengan salin, baris-baris info, aksi Ubah nama /
/// Kunci, dan zona bahaya Hapus perangkat.
class DeviceDetailScreen extends StatefulWidget {
  final AdminDevice device;
  const DeviceDetailScreen({super.key, required this.device});

  @override
  State<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends State<DeviceDetailScreen> {
  late AdminDevice _d;
  bool _changed = false;
  bool _deleting = false;

  AdminBackend get _api => AdminRuntime.backend!;

  @override
  void initState() {
    super.initState();
    _d = widget.device;
  }

  Future<void> _refresh() async {
    try {
      final all = await _api.devices();
      final matches = all.where((x) => x.deviceId == _d.deviceId).toList();
      final fresh = matches.isEmpty ? null : matches.first;
      if (mounted && fresh != null) setState(() => _d = fresh);
    } catch (_) {
      // Tampilan lokal tetap dipakai.
    }
  }

  Future<void> _rename() async {
    if (await showRenameDeviceDialog(context, _api, _d)) {
      _changed = true;
      _refresh();
    }
  }

  Future<void> _lock() async {
    if (await showLockDeviceDialog(context, _api, _d)) {
      _changed = true;
      _refresh();
    }
  }

  Future<void> _delete() async {
    if (!await confirmDeleteDeviceDialog(context, _d)) return;
    setState(() => _deleting = true);
    try {
      await _api.deleteDevice(_d.deviceId);
      if (!mounted) return;
      Navigator.pop(context, 'deleted');
    } on AdminApiException catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      showAdminSnackBar(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final online = d.isOnline();
    final chipLabel =
        d.isRevoked ? 'Terkunci' : (online ? 'Online' : 'Offline');
    final chipColor = d.isRevoked
        ? AdminColors.danger
        : (online ? AdminColors.green : AdminColors.textDim);
    return Scaffold(
        appBar: AppBar(
          title: const Text('Detail Perangkat'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () =>
                Navigator.pop(context, _changed ? 'changed' : null),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AdminColors.card,
                borderRadius: BorderRadius.circular(AdminRadius.r),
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
                            color: chipColor, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(d.displayName,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: chipColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(AdminRadius.r),
                          border: Border.all(
                              color: chipColor.withValues(alpha: 0.5)),
                        ),
                        child: Text(chipLabel,
                            style: TextStyle(
                                color: chipColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AdminColors.background,
                      borderRadius: BorderRadius.circular(AdminRadius.r),
                      border: Border.all(color: AdminColors.fieldEdge),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.fingerprint,
                            color: AdminColors.textDim, size: 19),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(d.deviceId,
                              style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12.5,
                                  color: AdminColors.textDim)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy, size: 18),
                          color: AdminColors.textDim,
                          tooltip: 'Salin Device ID',
                          onPressed: () async {
                            await Clipboard.setData(
                                ClipboardData(text: d.deviceId));
                            if (context.mounted) {
                              showAdminSnackBar(context, 'Device ID disalin.');
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _DetailRow(
                      label: 'Model',
                      value: d.deviceModel ?? 'Perangkat Android'),
                  _DetailRow(
                    label: 'Terakhir aktif',
                    value: d.lastSeenAt == null
                        ? 'Belum pernah'
                        : '${relativeTimeId(d.lastSeenAt)} • '
                            '${formatDateTimeId(d.lastSeenAt!)}',
                  ),
                  _DetailRow(
                    label: 'Lokasi terakhir',
                    value: d.hasLocation
                        ? '${d.locationText} • '
                            '${relativeTimeId(d.locationUpdatedAt)}'
                        : '-',
                    trailing: d.hasLocation
                        ? IconButton(
                            icon: Icon(Icons.map_outlined,
                                color: AdminColors.green, size: 20),
                            tooltip: 'Buka di Google Maps',
                            onPressed: () {
                              final uri = Uri.parse(
                                  'https://www.google.com/maps/search/?api=1&query=${d.lastLat},${d.lastLng}');
                              launchUrl(uri,
                                  mode: LaunchMode.externalApplication);
                            },
                          )
                        : null,
                  ),
                  _DetailRow(
                      label: 'Versi TM', value: d.appVersion ?? '-'),
                  _DetailRow(
                    label: 'Terdaftar',
                    value: d.createdAt == null
                        ? '-'
                        : formatDateTimeId(d.createdAt!),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: _rename,
                        icon: const Icon(Icons.edit, size: 17),
                        label: const Text('Ubah nama'),
                        style: TextButton.styleFrom(
                            foregroundColor: AdminColors.green),
                      ),
                      const SizedBox(width: 6),
                      if (!d.isRevoked)
                        TextButton.icon(
                          onPressed: _lock,
                          icon: const Icon(Icons.lock, size: 17),
                          label: const Text('Kunci'),
                          style: TextButton.styleFrom(
                              foregroundColor: AdminColors.danger),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        SendExcelScreen(backend: _api, device: _d),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminColors.accent,
                  side: BorderSide(color: AdminColors.accent),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AdminRadius.r)),
                ),
                icon: const Icon(Icons.upload_file, size: 19),
                label: const Text('Kirim Excel ke perangkat ini',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 22),
            Text('Zona bahaya',
                style: TextStyle(
                    color: AdminColors.textDim,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _deleting ? null : _delete,
                style: FilledButton.styleFrom(
                  backgroundColor: AdminColors.danger,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AdminRadius.r)),
                ),
                icon: _deleting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.delete_outline, size: 19),
                label: const Text('Hapus perangkat',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Perangkat dan riwayat kodenya dihapus permanen dari '
              'server. TM di HP pengguna itu akan nonaktif.',
              style: TextStyle(color: AdminColors.textFaint, fontSize: 12),
            ),
          ],
        ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Widget? trailing;
  const _DetailRow({required this.label, required this.value, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 118,
            child: Text(label,
                style: TextStyle(
                    color: AdminColors.textDim, fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontSize: 13.5),
                overflow: TextOverflow.ellipsis),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
