import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';

/// Fitur Kirim Excel — daftar kiriman beserta status
/// terkininya: Menunggu (TM tujuan belum mengambil), Terkirim
/// (sudah diimpor, dengan ringkasan hasil), Gagal (dengan
/// alasan dari TM tujuan).
class DeliveriesScreen extends StatefulWidget {
  final AdminBackend backend;
  const DeliveriesScreen({super.key, required this.backend});

  @override
  State<DeliveriesScreen> createState() => _DeliveriesScreenState();
}

class _DeliveriesScreenState extends State<DeliveriesScreen> {
  List<AdminImport> _items = [];
  Map<String, String> _names = {};
  bool _loading = true;
  String? _error;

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
      final items = await widget.backend.listImports();
      var names = <String, String>{};
      try {
        final devices = await widget.backend.devices();
        names = {for (final d in devices) d.deviceId: d.displayName};
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _items = items;
        _names = names;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _statusColor(String status) => switch (status) {
        'delivered' => AdminColors.green,
        'failed' => AdminColors.dangerText,
        _ => AdminColors.money,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kiriman Excel'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!,
                        style: TextStyle(color: AdminColors.dangerText)),
                  ),
                )
              : _items.isEmpty
                  ? Center(
                      child: Text('Belum ada kiriman Excel.',
                          style: TextStyle(color: AdminColors.textFaint)),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (ctx, i) {
                          final it = _items[i];
                          final name = _names[it.deviceId] ??
                              (it.deviceId.length > 10
                                  ? it.deviceId.substring(0, 10).toUpperCase()
                                  : it.deviceId);
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.table_view,
                                          size: 18,
                                          color: AdminColors.accent),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(it.fileName,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AdminColors.cardSoft,
                                          borderRadius: BorderRadius.circular(
                                              AdminRadius.r),
                                        ),
                                        child: Text(it.statusLabel,
                                            style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color:
                                                    _statusColor(it.status))),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Ke: $name'
                                    '${it.period != null ? ' • Bulan ${it.period}' : ''}'
                                    '${it.createdAt != null ? ' • ${formatDateTimeId(it.createdAt!)}' : ''}',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: AdminColors.textFaint),
                                  ),
                                  if (it.result != null &&
                                      it.result!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(it.result!,
                                        style: const TextStyle(fontSize: 12)),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
