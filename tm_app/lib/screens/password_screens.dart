import 'package:flutter/material.dart';

import '../admin_auth.dart';
import '../theme.dart';

/// Field password dengan ikon mata (toggle tampil), ala aplikasi lama.
class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  const PasswordField(
      {super.key, required this.controller, required this.label});

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _show = false;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: !_show,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: widget.label,
        suffixIcon: IconButton(
          icon: Icon(_show ? Icons.visibility_off : Icons.visibility,
              color: TmColors.textDim),
          onPressed: () => setState(() => _show = !_show),
        ),
      ),
    );
  }
}

/// Buat Password Administrator — setelah aktivasi pertama (spesifikasi §2).
class CreatePasswordScreen extends StatefulWidget {
  final VoidCallback onDone;
  const CreatePasswordScreen({super.key, required this.onDone});

  @override
  State<CreatePasswordScreen> createState() => _CreatePasswordScreenState();
}

class _CreatePasswordScreenState extends State<CreatePasswordScreen> {
  final _auth = AdminAuth();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  String? _error;

  Future<void> _submit() async {
    if (_pw.text.length < 3) {
      setState(() => _error = 'Password minimal 3 karakter.');
      return;
    }
    if (_pw.text != _pw2.text) {
      setState(() => _error = 'Ulangi password tidak sama.');
      return;
    }
    await _auth.createPassword(_pw.text);
    if (mounted) widget.onDone();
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
                'Buat Password Administrator',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Password ini dipakai untuk membuka menu administrator pada '
                'aplikasi TM di perangkat ini. Simpan baik-baik; password '
                'hanya tersimpan lokal.',
                textAlign: TextAlign.center,
                style: TextStyle(color: TmColors.textDim),
              ),
              const SizedBox(height: 24),
              PasswordField(controller: _pw, label: 'Password baru'),
              const SizedBox(height: 16),
              PasswordField(controller: _pw2, label: 'Ulangi password'),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style: const TextStyle(color: TmColors.dangerText)),
              ],
              const SizedBox(height: 24),
              PillButton(label: 'Buat Password', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

/// Buka kunci sesi administrator (aplikasi dibuka / setelah "Keluar").
class UnlockPasswordScreen extends StatefulWidget {
  final VoidCallback onDone;
  const UnlockPasswordScreen({super.key, required this.onDone});

  @override
  State<UnlockPasswordScreen> createState() => _UnlockPasswordScreenState();
}

class _UnlockPasswordScreenState extends State<UnlockPasswordScreen> {
  final _auth = AdminAuth();
  final _pw = TextEditingController();
  String? _error;

  Future<void> _submit() async {
    final ok = await _auth.verify(_pw.text);
    if (!mounted) return;
    if (ok) {
      widget.onDone();
    } else {
      setState(() => _error = 'Password salah.');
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
                'Password Administrator',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Masukkan password administrator untuk membuka aplikasi TM '
                'di perangkat ini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: TmColors.textDim),
              ),
              const SizedBox(height: 24),
              PasswordField(controller: _pw, label: 'Password'),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style: const TextStyle(color: TmColors.dangerText)),
              ],
              const SizedBox(height: 24),
              PillButton(label: 'Masuk', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ganti Password (spesifikasi §13).
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _auth = AdminAuth();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _next2 = TextEditingController();
  String? _error;

  Future<void> _submit() async {
    if (_next.text.length < 3) {
      setState(() => _error = 'Password baru minimal 3 karakter.');
      return;
    }
    if (_next.text != _next2.text) {
      setState(() => _error = 'Ulangi password baru tidak sama.');
      return;
    }
    final ok = await _auth.changePassword(_current.text, _next.text);
    if (!mounted) return;
    if (!ok) {
      setState(() => _error = 'Password saat ini salah.');
      return;
    }
    showTmSnackBar(context, 'Password diubah.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          children: [
            const ScreenTitle('Ganti Password'),
            const Text(
              'Masukkan password saat ini dan password baru.',
              style: TextStyle(color: TmColors.textDim),
            ),
            const SizedBox(height: 20),
            PasswordField(controller: _current, label: 'Password saat ini'),
            const SizedBox(height: 16),
            PasswordField(controller: _next, label: 'Password baru'),
            const SizedBox(height: 16),
            PasswordField(controller: _next2, label: 'Ulangi password baru'),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(color: TmColors.dangerText)),
            ],
            const SizedBox(height: 24),
            PillButton(label: 'Simpan Password', onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
