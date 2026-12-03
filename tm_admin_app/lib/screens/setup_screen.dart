import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api.dart';
import '../config.dart';
import '../main.dart';
import '../theme.dart';
import 'login_screen.dart';

/// Penyiapan server (layar pertama, seperti aplikasi lama):
/// Project URL + anon public key proyek Supabase. Nilai bawaan
/// proyek TM terisi awal agar tinggal menekan hubungkan.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _url = TextEditingController(text: AdminConfig.defaultUrl);
  final _key = TextEditingController(text: AdminConfig.defaultAnonKey);
  bool _busy = false;

  @override
  void dispose() {
    _url.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _paste(TextEditingController c) async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    if (d?.text != null && d!.text!.trim().isNotEmpty) {
      c.text = d.text!.trim();
    }
  }

  Future<void> _save() async {
    final err = validateServerConfig(_url.text, _key.text);
    if (err != null) {
      showAdminSnackBar(context, err);
      return;
    }
    setState(() => _busy = true);
    const store = FlutterSecureStorage();
    await store.write(key: AdminConfig.kUrl, value: _url.text.trim());
    await store.write(key: AdminConfig.kAnonKey, value: _key.text.trim());
    await store.delete(key: AdminConfig.kDemoMode);
    AdminRuntime.backend = SupabaseAdminApi(
      baseUrl: _url.text.trim(),
      anonKey: _key.text.trim(),
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Future<void> _demo() async {
    const store = FlutterSecureStorage();
    await store.write(key: AdminConfig.kDemoMode, value: '1');
    AdminRuntime.backend = DemoAdminApi();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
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
              const Text(
                'Masukkan Project URL dan anon public key dari dashboard Supabase.',
                style: TextStyle(color: AdminColors.textDim, fontSize: 13.5),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _url,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: 'Project URL',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.content_paste, size: 19),
                    onPressed: () => _paste(_url),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _key,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Anon public key',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.content_paste, size: 19),
                    onPressed: () => _paste(_key),
                  ),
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
                  'Hanya tempel anon public key. Jangan pernah memasukkan '
                  'service_role key ke aplikasi ini.',
                  style: TextStyle(
                      color: AdminColors.dangerText, fontSize: 12.5),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Skema database harus sudah dijalankan di SQL Editor '
                'Supabase sebelum aplikasi dipakai.',
                style: TextStyle(color: AdminColors.textFaint, fontSize: 12),
              ),
              const SizedBox(height: 22),
              AdminPrimaryButton(
                label: 'Simpan & Hubungkan',
                icon: Icons.link,
                busy: _busy,
                onPressed: _save,
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _demo,
                child: const Text('Coba Mode Demo',
                    style: TextStyle(color: AdminColors.accent)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
