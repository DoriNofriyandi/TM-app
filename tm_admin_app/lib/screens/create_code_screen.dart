import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api.dart';
import '../main.dart';
import '../models.dart';
import '../theme.dart';

/// Tab Buat Kode (Revisi Admin-AD: dulu layar tersendiri,
/// kini tab navigasi bawah): spanduk petunjuk + kartu formulir
/// (Device ID bertempel, masa berlaku dropdown, tombol Buat
/// Kode). Kode dibuat server dan tampil SATU kali; selesai
/// menekan "Selesai" kembali ke formulir.
class CreateCodeTab extends StatefulWidget {
  const CreateCodeTab({super.key});

  @override
  State<CreateCodeTab> createState() => _CreateCodeTabState();
}

class _CreateCodeTabState extends State<CreateCodeTab> {
  final TextEditingController _deviceId = TextEditingController();
  int _hours = 72;
  bool _busy = false;
  CreatedCode? _created;

  static const _choices = [1, 24, 72, 168];
  static String _label(int h) => switch (h) {
        1 => '1 jam',
        24 => '24 jam',
        72 => '72 jam (3 hari)',
        _ => '168 jam (7 hari)',
      };

  @override
  void dispose() {
    _deviceId.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    if (d?.text != null && d!.text!.trim().isNotEmpty) {
      setState(() => _deviceId.text = d.text!.trim());
    }
  }

  Future<void> _create() async {
    if (_deviceId.text.trim().isEmpty) {
      showAdminSnackBar(context, 'device_id wajib diisi');
      return;
    }
    setState(() => _busy = true);
    try {
      final c =
          await AdminRuntime.backend!.createCode(_deviceId.text, _hours);
      if (!mounted) return;
      setState(() => _created = c);
    } on AdminApiException catch (e) {
      if (mounted) showAdminSnackBar(context, e.message);
    } catch (e) {
      if (mounted) {
        showAdminSnackBar(context, 'Gagal terhubung ke server: $e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _detailText(CreatedCode c) {
    final exp = c.expiresAt == null ? '-' : formatDateTimeId(c.expiresAt!);
    return 'Kode aktivasi TM\nKode: ${c.code}\nDevice ID: ${c.deviceId}\n'
        'Berlaku sampai: $exp';
  }

  @override
  Widget build(BuildContext context) {
    final created = _created;
    if (created != null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: _resultView(created),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        const Text('Buat Kode Aktivasi',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        _banner(),
        const SizedBox(height: 14),
        _formCard(),
      ],
    );
  }

  Widget _banner() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AdminColors.greenBg,
        borderRadius: BorderRadius.circular(AdminRadius.r),
        border: Border.all(color: AdminColors.green.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AdminColors.green, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Buka TM di perangkat baru, salin Device ID yang tampil '
              'di layar aktivasi, lalu tempel di sini.',
              style: TextStyle(
                  color: AdminColors.green, fontSize: 12.5, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(AdminRadius.r),
        border: Border.all(color: AdminColors.fieldEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Device ID',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(height: 8),
          TextField(
            controller: _deviceId,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 13.5),
            decoration: InputDecoration(
              hintText: 'Tempel Device ID dari TM',
              prefixIcon: const Icon(Icons.fingerprint, size: 20),
              suffixIcon: IconButton(
                icon: const Icon(Icons.content_paste, size: 19),
                tooltip: 'Tempel dari clipboard',
                onPressed: _paste,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Masa berlaku kode',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            initialValue: _hours,
            dropdownColor: AdminColors.card,
            items: [
              for (final h in _choices)
                DropdownMenuItem(value: h, child: Text(_label(h))),
            ],
            onChanged: (v) => setState(() => _hours = v ?? 72),
          ),
          const SizedBox(height: 18),
          AdminPrimaryButton(
            label: _busy ? 'Membuat kode...' : 'Buat Kode',
            icon: Icons.vpn_key,
            busy: _busy,
            onPressed: _create,
          ),
        ],
      ),
    );
  }

  Widget _resultView(CreatedCode c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.check_circle, color: AdminColors.green, size: 22),
            const SizedBox(width: 8),
            const Text('Kode aktivasi dibuat',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
          decoration: BoxDecoration(
            color: AdminColors.card,
            borderRadius: BorderRadius.circular(AdminRadius.r),
            border: Border.all(color: AdminColors.edge),
          ),
          child: Column(
            children: [
              Text('Kode',
                  style: TextStyle(color: AdminColors.textDim, fontSize: 12)),
              const SizedBox(height: 6),
              Text(
                c.code,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3,
                  color: AdminColors.green,
                ),
              ),
              const SizedBox(height: 10),
              Text('Device ID: ${c.deviceId}',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: AdminColors.textDim, fontSize: 12)),
              if (c.expiresAt != null)
                Text('Berlaku sampai: ${formatDateTimeId(c.expiresAt!)}',
                    style:
                        TextStyle(color: AdminColors.textDim, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AdminColors.dangerBg,
            borderRadius: BorderRadius.circular(AdminRadius.r),
          ),
          child: Text(
            'Catat kode sekarang. Server hanya menyimpan hash, jadi '
            'kode tidak dapat ditampilkan lagi setelah halaman ini '
            'ditutup.',
            style: TextStyle(color: AdminColors.dangerText, fontSize: 12.5),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: c.code));
                  if (mounted) {
                    showAdminSnackBar(context, 'Kode aktivasi disalin.');
                  }
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Salin kode'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminColors.accent,
                  side: BorderSide(color: AdminColors.edge),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AdminRadius.r)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                      ClipboardData(text: _detailText(c)));
                  if (mounted) {
                    showAdminSnackBar(context, 'Detail kode disalin.');
                  }
                },
                icon: const Icon(Icons.copy_all, size: 18),
                label: const Text('Salin detail'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminColors.accent,
                  side: BorderSide(color: AdminColors.edge),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AdminRadius.r)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AdminPrimaryButton(
          label: 'Selesai',
          onPressed: () => setState(() {
            _created = null;
            _deviceId.clear();
          }),
        ),
      ],
    );
  }
}

/// Tab Riwayat kode (Revisi Admin-AD: dulu menyatu di layar
/// Buat Kode, kini tab sendiri di navigasi bawah).
class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  List<ActivationCode> _codes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final c = await AdminRuntime.backend!.codes();
      if (!mounted) return;
      setState(() {
        _codes = c;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AdminColors.accent,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Riwayat Kode',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 20),
                tooltip: 'Muat ulang riwayat',
                onPressed: _load,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loading)
            Padding(
              padding: const EdgeInsets.only(top: 32),
              child: Center(
                child:
                    CircularProgressIndicator(color: AdminColors.accent),
              ),
            )
          else if (_codes.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('Belum ada kode aktivasi yang dibuat.',
                  style: TextStyle(color: AdminColors.textDim)),
            )
          else
            for (final c in _codes) ActivationCodeRow(code: c),
        ],
      ),
    );
  }
}

/// Satu baris riwayat kode: ikon kunci + Device ID terpotong +
/// waktu + keping status (KOTAK).
class ActivationCodeRow extends StatelessWidget {
  final ActivationCode code;
  const ActivationCodeRow({super.key, required this.code});

  @override
  Widget build(BuildContext context) {
    final c = code;
    final label = c.stateLabel();
    final color = switch (label) {
      'Terpakai' => AdminColors.green,
      'Belum dipakai' => AdminColors.accent,
      'Dicabut' => AdminColors.danger,
      _ => AdminColors.textFaint,
    };
    final shortId =
        c.deviceId.length > 30 ? '${c.deviceId.substring(0, 30)}…' : c.deviceId;
    final sub = c.usedAt != null
        ? 'Dipakai ${formatDateTimeId(c.usedAt!)}'
        : c.createdAt != null
            ? 'Dibuat ${formatDateTimeId(c.createdAt!)}'
            : '';
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(AdminRadius.r),
        border: Border.all(color: AdminColors.fieldEdge),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AdminColors.greenBg,
              borderRadius: BorderRadius.circular(AdminRadius.r),
            ),
            child: Icon(Icons.vpn_key, color: AdminColors.green, size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(shortId,
                    style: const TextStyle(
                        fontFamily: 'monospace', fontSize: 12.5),
                    overflow: TextOverflow.ellipsis),
                if (sub.isNotEmpty)
                  Text(sub,
                      style: TextStyle(
                          color: AdminColors.textDim, fontSize: 12)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AdminRadius.r),
              border: Border.all(color: color.withValues(alpha: 0.55)),
            ),
            child: Text(label,
                style: TextStyle(
                    color: color, fontSize: 11.5, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
