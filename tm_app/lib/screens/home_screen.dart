import 'dart:async';

import 'package:flutter/material.dart';

import '../activation.dart';
import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import 'customers_screen.dart';
import 'import_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onLocked;
  const HomeScreen({super.key, required this.onLocked});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _activation = ActivationService();
  Timer? _heartbeatTimer;
  int _customers = 0;
  Map<String, int> _stats = const {
    'unpaid_count': 0,
    'unpaid_total': 0,
    'paid_count': 0,
  };

  @override
  void initState() {
    super.initState();
    _load();
    // Heartbeat tiap 2 menit selama aplikasi dipakai (kontrak backend lama).
    _activation.heartbeat();
    _heartbeatTimer = Timer.periodic(
      const Duration(minutes: 2),
      (_) => _activation.heartbeat(),
    );
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final c = await AppDb.customerCount();
    final s = await AppDb.periodStats(currentPeriod());
    if (!mounted) return;
    setState(() {
      _customers = c;
      _stats = s;
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => screen));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TM'),
        actions: [
          IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: 'Kunci / aktivasi ulang',
            onPressed: () async {
              await _activation.clear();
              widget.onLocked();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Periode ${currentPeriod()}',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('Total pelanggan: $_customers'),
                    Text(
                        'Belum lunas: ${_stats['unpaid_count']} pelanggan (${formatRupiah(_stats['unpaid_total'] ?? 0)})'),
                    Text('Sudah lunas: ${_stats['paid_count']} pelanggan'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _menuButton(
              icon: Icons.people,
              label: 'Pelanggan',
              subtitle: 'Daftar, cari, tambah, dan kelola tagihan',
              onTap: () => _open(const CustomersScreen()),
            ),
            _menuButton(
              icon: Icons.upload_file,
              label: 'Impor Excel',
              subtitle: 'Impor banyak berkas sekaligus dari Excel',
              onTap: () => _open(const ImportScreen()),
            ),
            _menuButton(
              icon: Icons.receipt_long,
              label: 'Template Struk',
              subtitle: 'Atur isi struk dan placeholder-nya',
              onTap: () => _open(const SettingsScreen()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuButton({
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 32),
        title: Text(label,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
