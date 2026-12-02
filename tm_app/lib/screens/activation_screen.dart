import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../activation.dart';
import '../theme.dart';

/// Layar Aktivasi Perangkat — sama persis aplikasi lama (spesifikasi §1).
class ActivationScreen extends StatefulWidget {
  final VoidCallback onActivated;
  const ActivationScreen({super.key, required this.onActivated});

  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> {
  final _svc = ActivationService();
  final _code = TextEditingController();
  String _deviceId = '';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _svc.deviceId().then((id) {
      if (mounted) setState(() => _deviceId = id);
    });
  }

  Future<void> _copyDeviceId() async {
    await Clipboard.setData(ClipboardData(text: _deviceId));
    if (!mounted) return;
    showTmSnackBar(context, 'Device ID disalin. Kirim ke admin.');
  }

  Future<void> _submit() async {
    if (_code.text.trim().isEmpty) {
      setState(() => _error = 'Masukkan kode aktivasi dulu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await _svc.activate(_code.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err == null) {
      widget.onActivated();
    } else {
      setState(() => _error = err);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.lock, size: 72, color: TmColors.accent),
              const SizedBox(height: 16),
              const Text(
                'Aktivasi Perangkat',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Masukkan kode aktivasi dari aplikasi TM Admin. Kode hanya '
                'dapat dipakai satu kali pada perangkat ini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: TmColors.textDim),
              ),
              const SizedBox(height: 24),
              // Kartu Device ID + tombol salin.
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: TmColors.card,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.fingerprint,
                        color: TmColors.accent, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Device ID',
                              style: TextStyle(
                                  color: TmColors.textDim, fontSize: 12)),
                          const SizedBox(height: 2),
                          Text(
                            _deviceId,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 13,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy, color: TmColors.accent),
                      tooltip: 'Salin Device ID',
                      onPressed: _deviceId.isEmpty ? null : _copyDeviceId,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  letterSpacing: 2,
                  color: Colors.white,
                ),
                decoration: const InputDecoration(
                  labelText: 'Kode aktivasi',
                  suffixIcon: Icon(Icons.key, color: TmColors.textDim),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style: const TextStyle(color: TmColors.dangerText)),
              ],
              const SizedBox(height: 24),
              if (_busy)
                const Center(child: CircularProgressIndicator())
              else
                PillButton(
                  label: 'Aktifkan Perangkat',
                  onPressed: _submit,
                ),
              const SizedBox(height: 24),
              const Text(
                'Setelah aktivasi, perangkat mengirim heartbeat dan lokasi '
                '(bila diizinkan) ke server agar admin dapat memantau '
                'statusnya.',
                textAlign: TextAlign.center,
                style: TextStyle(color: TmColors.textDim, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
