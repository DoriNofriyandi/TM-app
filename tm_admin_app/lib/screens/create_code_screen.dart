import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api.dart';
import '../main.dart';
import '../models.dart';
import '../theme.dart';

/// Buat Kode Aktivasi (mengikuti aplikasi lama, tangkapan
/// layar user 2026-12-03): spanduk petunjuk + kartu formulir
/// (Device ID bertempel, masa berlaku dropdown, tombol Buat
/// Kode) + Riwayat kode di layar yang sama. Kode dibuat
/// server dan tampil SATU kali.
class CreateCodeScreen extends StatefulWidget {
  final String? prefillDeviceId;
  const CreateCodeScreen({super.key, this.prefillDeviceId});

  @override
  State<CreateCodeScreen> createState() => _CreateCodeScreenState();
}

class _CreateCodeScreenState extends State<CreateCodeScreen> {
  late final TextEditingController _deviceId;
  int _hours = 72;
  bool _busy = false;
  CreatedCode? _created;
  List<ActivationCode> _codes = [];
  bool _loadingCodes = true;

  static const _choices = [1, 24, 72, 168];
  static String _label(int h) => switch (h) {
        1 => '1 jam',
        24 => '24 jam',
        72 => '72 jam (3 hari)',
        _ => '168 jam (7 hari)',
      };

  @override
  void initState() {
    super.initState();
    _deviceId = TextEditingController(text: widget.prefillDeviceId ?? '');
    _loadCodes();
  }

  @override
  void dispose() {
    _deviceId.dispose();
    super.dispose();
  }

  Future<void> _loadCodes() async {
    setState(() => _loadingCodes = true);
    try {
      final c = await AdminRuntime.backend!.codes();
      if (!mounted) return;
      setState(() {
        _codes = c;
        _loadingCodes = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingCodes = false);
    }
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
      _loadCodes();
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
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Kode Aktivasi')),
      body: created != null
          ? SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: _resultView(created),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              children: [
                _banner(),
                const SizedBox(height: 14),
                _formCard(),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(
                      child: Text('Riwayat kode',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, size: 20),
                      tooltip: 'Muat ulang riwayat',
                      onPressed: _loadCodes,
                    ),
                  ],
                ),
                if (_loadingCodes)
                  const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: Center(
                      child: CircularProgressIndicator(
                          color: AdminColors.accent),
                    ),
                  )
                else if (_codes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('Belum ada kode aktivasi yang dibuat.',
                        style: TextStyle(color: AdminColors.textDim)),
                  )
                else
                  for (final c in _codes) _historyRow(c),
              ],
            ),
    );
  }

  Widget _banner() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AdminColors.greenBg,
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: AdminColors.green.withValues(alpha: 0.35)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: AdminColors.green, size: 19),
          SizedBox(width: 10),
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
        borderRadius: BorderRadius.circular(18),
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

  Widget _historyRow(ActivationCode c) {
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
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminColors.fieldEdge),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AdminColors.greenBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child:
                const Icon(Icons.vpn_key, color: AdminColors.green, size: 19),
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
                      style: const TextStyle(
                          color: AdminColors.textDim, fontSize: 12)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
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

  Widget _resultView(CreatedCode c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Icon(Icons.check_circle, color: AdminColors.green, size: 22),
            SizedBox(width: 8),
            Text('Kode aktivasi dibuat',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
          decoration: BoxDecoration(
            color: AdminColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AdminColors.edge),
          ),
          child: Column(
            children: [
              const Text('Kode',
                  style: TextStyle(color: AdminColors.textDim, fontSize: 12)),
              const SizedBox(height: 6),
              Text(
                c.code,
                style: const TextStyle(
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
                  style: const TextStyle(
                      color: AdminColors.textDim, fontSize: 12)),
              if (c.expiresAt != null)
                Text('Berlaku sampai: ${formatDateTimeId(c.expiresAt!)}',
                    style: const TextStyle(
                        color: AdminColors.textDim, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AdminColors.dangerBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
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
                  side: const BorderSide(color: AdminColors.edge),
                  padding: const EdgeInsets.symmetric(vertical: 13),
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
                  side: const BorderSide(color: AdminColors.edge),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AdminPrimaryButton(
          label: 'Selesai',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
