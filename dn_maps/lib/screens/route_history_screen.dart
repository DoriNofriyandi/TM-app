import 'package:material_ui/material_ui.dart';

import '../geo.dart';
import '../mock_engine.dart';
import '../models.dart';
import '../storage.dart';
import '../theme.dart';
import '../widgets.dart';
import 'schedule_screen.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Format tanggal singkat: "5 Des 2026 • 16:20".
String _formatDateTime(DateTime d) =>
    '${d.day} ${_months[d.month - 1]} ${d.year} • '
    '${d.hour.toString().padLeft(2, '0')}:'
    '${d.minute.toString().padLeft(2, '0')}';

/// Riwayat Rute (Revisi 9): rute multi-titik yang selesai dijalankan
/// tersimpan otomatis di sini. Tap entri = muat kembali ke peta.
/// Menu tiap entri: Simpan ke Profil, Jadikan Jadwal, Hapus.
class RouteHistoryScreen extends StatefulWidget {
  final AppStore store;
  final MovementEngine engine;
  const RouteHistoryScreen({
    super.key,
    required this.store,
    required this.engine,
  });

  @override
  State<RouteHistoryScreen> createState() => _RouteHistoryScreenState();
}

class _RouteHistoryScreenState extends State<RouteHistoryScreen> {
  List<SavedRoute> _routes = [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final list = await widget.store.loadRouteHistory();
    if (mounted) setState(() => _routes = list);
  }

  Future<String?> _askName(BuildContext context, String initial) async {
    final c = TextEditingController(text: initial);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nama profil'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'cth: Rute ke Kantor',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    return res;
  }

  Future<void> _saveToProfile(SavedRoute r) async {
    final name = await _askName(context, r.name);
    if (name == null || name.isEmpty || !mounted) return;
    await widget.store.addProfile(
      LocationProfile(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        lat: r.points.first.latitude,
        lng: r.points.first.longitude,
        routePoints: List.of(r.points),
        moveMode: r.moveMode,
        speedKmh: r.speedKmh,
      ),
    );
    if (mounted) {
      showDnSnackBar(context, 'Rute "$name" disimpan ke Profil.');
    }
  }

  Future<void> _makeSchedule(SavedRoute r) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScheduleScreen(
          store: widget.store,
          engine: widget.engine,
          pendingRoute: r,
        ),
      ),
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Rute')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: InfoBox(
              'Rute yang selesai dijalankan tersimpan di sini.\n'
              'Tap entri untuk memuatnya kembali ke peta; dari menu '
              'tiap entri bisa disimpan ke Profil atau dijadikan '
              'Jadwal Otomatis.',
            ),
          ),
          Expanded(
            child: _routes.isEmpty
                ? const EmptyState(
                    icon: Icons.history,
                    title: 'Belum ada riwayat rute',
                    message: 'Jalankan sebuah rute di tab Banyak Rute '
                        'sampai selesai — rutenya akan tersimpan di sini.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _routes.length,
                    itemBuilder: (context, i) {
                      final r = _routes[i];
                      return Card(
                        child: ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: DnColors.cardSoft,
                              borderRadius:
                                  BorderRadius.circular(dnCorner),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.route,
                              color: DnColors.accent,
                            ),
                          ),
                          title: Text(r.name),
                          subtitle: Text(
                            '${_formatDateTime(r.createdAt)} • '
                            '${moveModeLabel(r.moveMode)} • '
                            '${formatDistance(r.distanceMeters, 'km')} • '
                            '${r.pointCount} titik',
                          ),
                          trailing: PopupMenuButton<String>(
                            icon: Icon(
                              Icons.more_vert,
                              color: DnColors.textDim,
                            ),
                            onSelected: (value) async {
                              if (value == 'profil') {
                                await _saveToProfile(r);
                              } else if (value == 'jadwal') {
                                await _makeSchedule(r);
                              } else if (value == 'hapus') {
                                final ok = await confirmDialog(
                                  context,
                                  'Hapus riwayat?',
                                  'Hapus rute "${r.name}" dari riwayat.',
                                );
                                if (!ok) return;
                                await widget.store
                                    .removeRouteHistory(r.id);
                                await _reload();
                              }
                            },
                            itemBuilder: (ctx) => const [
                              PopupMenuItem(
                                value: 'profil',
                                child: Text('Simpan ke Profil'),
                              ),
                              PopupMenuItem(
                                value: 'jadwal',
                                child: Text('Jadikan Jadwal'),
                              ),
                              PopupMenuItem(
                                value: 'hapus',
                                child: Text('Hapus'),
                              ),
                            ],
                          ),
                          onTap: () => Navigator.pop(context, r),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
