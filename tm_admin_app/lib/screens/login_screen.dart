import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api.dart';
import '../config.dart';
import '../main.dart';
import '../theme.dart';
import 'home_screen.dart';
import 'setup_screen.dart';

/// Masuk Admin: email + kata sandi akun admin Supabase
/// (atau akun demo pada mode demo).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _remember = true;
  bool _showPassword = false;
  bool _busy = false;

  bool get _isDemo => AdminRuntime.backend?.isDemo ?? false;

  @override
  void initState() {
    super.initState();
    if (_isDemo) {
      _email.text = 'admin@tm.local';
    } else {
      const store = FlutterSecureStorage();
      store.read(key: AdminConfig.kLoginEmail).then((v) {
        if (v != null && mounted && _email.text.isEmpty) {
          _email.text = v;
        }
      });
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final backend = AdminRuntime.backend;
    if (backend == null) return;
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      showAdminSnackBar(context, 'Email dan kata sandi wajib diisi.');
      return;
    }
    setState(() => _busy = true);
    try {
      final s = await backend.signIn(_email.text, _password.text);
      AdminRuntime.session = s;
      final supa = AdminRuntime.supabase;
      if (supa != null) {
        if (_remember) {
          await supa.persistSession(s);
          await AdminRuntime.store
              .write(key: AdminConfig.kLoginEmail, value: _email.text.trim());
        } else {
          await supa.clearPersistedSession();
        }
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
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

  Future<void> _changeServer() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminColors.card,
        title: const Text('Ubah konfigurasi server?'),
        content: const Text(
          'Sesi admin saat ini akan diakhiri dan pengaturan server '
          'dihapus dari perangkat ini.',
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
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const SetupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 36, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('TM Admin',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Pusat aktivasi dan monitoring perangkat TM.',
                  style: TextStyle(color: AdminColors.textDim, fontSize: 14)),
              const SizedBox(height: 28),
              const Text('Masuk Admin',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text(
                'Gunakan akun admin yang sudah terdaftar di server.',
                style: TextStyle(color: AdminColors.textDim, fontSize: 13),
              ),
              if (_isDemo) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AdminColors.greenBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Mode demo: email admin@tm.local dan kata sandi '
                    'admin123. Data hanya contoh dan tidak tersimpan.',
                    style: TextStyle(color: AdminColors.green, fontSize: 12.5),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'admin@contoh.com',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: !_showPassword,
                decoration: InputDecoration(
                  labelText: 'Kata sandi',
                  suffixIcon: IconButton(
                    icon: Icon(_showPassword
                        ? Icons.visibility_off
                        : Icons.visibility),
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
              ),
              Row(
                children: [
                  Checkbox(
                    value: _remember,
                    activeColor: AdminColors.accent,
                    onChanged: (v) => setState(() => _remember = v ?? false),
                  ),
                  const Text('Ingat saya',
                      style: TextStyle(color: AdminColors.textDim)),
                ],
              ),
              const SizedBox(height: 8),
              AdminPrimaryButton(
                label: 'Masuk',
                icon: Icons.login,
                busy: _busy,
                onPressed: _login,
              ),
              if (!_isDemo)
                TextButton(
                  onPressed: _changeServer,
                  child: const Text('Ubah server',
                      style: TextStyle(color: AdminColors.textDim)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
