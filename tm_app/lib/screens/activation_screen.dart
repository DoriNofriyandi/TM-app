import 'package:flutter/material.dart';

import '../activation.dart';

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
      appBar: AppBar(title: const Text('Aktivasi TM')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.lock_outline, size: 56),
            const SizedBox(height: 12),
            const Text(
              'Perangkat ini belum aktif. Masukkan kode aktivasi yang diberikan admin.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            SelectableText(
              'ID Perangkat: $_deviceId',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _code,
              decoration: const InputDecoration(
                labelText: 'Kode aktivasi',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.characters,
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Aktifkan'),
            ),
          ],
        ),
      ),
    );
  }
}
