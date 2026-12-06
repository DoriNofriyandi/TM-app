import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../geocoding.dart';
import '../mock_engine.dart';
import '../models.dart';
import '../storage.dart';
import '../theme.dart';
import '../widgets.dart';
import 'route_picker.dart';
import 'search_screen.dart';

const _dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

/// Jadwal otomatis — lokasi berubah sendiri sesuai jam & hari.
/// Berjalan selama aplikasi terbuka (timer 30 detik di main).
/// Batas v1: tidak jalan bila aplikasi dimatikan total.
class ScheduleScreen extends StatefulWidget {
  final AppStore store;
  final MovementEngine engine;

  /// Rute dari Riwayat Rute yang mau dijadikan jadwal (Revisi 9):
  /// bila diisi, dialog tambah jadwal langsung dibuka dengan rute ini.
  final SavedRoute? pendingRoute;
  const ScheduleScreen({
    super.key,
    required this.store,
    required this.engine,
    this.pendingRoute,
  });

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  List<ScheduleEntry> _schedules = [];

  @override
  void initState() {
    super.initState();
    _reload();
    // Revisi 9: datang dari Riwayat Rute — langsung buka dialog
    // tambah jadwal yang sudah terisi rute tersebut.
    if (widget.pendingRoute != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _add(widget.pendingRoute),
      );
    }
  }

  Future<void> _reload() async {
    final list = await widget.store.loadSchedules();
    if (mounted) setState(() => _schedules = list);
  }

  Future<void> _save(List<ScheduleEntry> list) async {
    await widget.store.saveSchedules(list);
    await _reload();
  }

  /// Pilih sumber jadwal baru (Revisi 17): cari lokasi, atau ambil
  /// rute dari Riwayat Rute.
  Future<void> _addChoice() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Tambah Jadwal'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'search'),
            child: const Text('Cari lokasi'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'route'),
            child: const Text('Ambil dari Riwayat Rute'),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'route') {
      final route = await pickRouteDialog(context, widget.store);
      if (route == null || !mounted) return;
      await _add(route);
    } else {
      await _add();
    }
  }

  /// Tambah jadwal. Bila [route] diisi (dari Riwayat Rute), lokasi
  /// diambil dari titik awal rute dan rutenya ikut tersimpan.
  Future<void> _add([SavedRoute? route]) async {
    LatLng point;
    String label;
    if (route != null) {
      point = route.points.first;
      label = route.name;
    } else {
      final res = await Navigator.push<PlaceResult>(
        context,
        MaterialPageRoute(
          builder: (_) => SearchScreen(
            hint: 'Cari lokasi jadwal',
            near: widget.engine.realPoint,
          ),
        ),
      );
      if (res == null || !mounted) return;
      point = res.point;
      label = res.displayName.split(',').first;
    }
    final entry = await _editDialog(
      context,
      label: label,
      point: point,
      route: route,
    );
    if (entry == null) return;
    final list = [..._schedules, entry];
    await _save(list);
    if (mounted) {
      showDnSnackBar(
        context,
        'Jadwal "${entry.label}" disimpan (${entry.timeLabel}).',
      );
    }
  }

  Future<ScheduleEntry?> _editDialog(
    BuildContext context, {
    required String label,
    required LatLng point,
    ScheduleEntry? existing,
    SavedRoute? route,
  }) async {
    final labelC = TextEditingController(text: existing?.label ?? label);
    var hour = existing?.hour ?? 8;
    var minute = existing?.minute ?? 0;
    var days = <int>{...(existing?.days ?? {1, 2, 3, 4, 5})};
    final result = await showDialog<ScheduleEntry>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Jadwal Baru' : 'Ubah Jadwal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: labelC,
                  decoration: const InputDecoration(labelText: 'Nama'),
                ),
                const SizedBox(height: 12),
                Text(
                  (route ?? existing?.routePoints) != null
                      ? 'Rute • ${(route?.points ?? existing!.routePoints!).length} titik • '
                          '${moveModeLabel(route?.moveMode ?? existing?.moveMode ?? 'walk')}\n'
                          'Mulai: ${point.latitude.toStringAsFixed(5)}, '
                          '${point.longitude.toStringAsFixed(5)}'
                      : 'Lokasi: ${point.latitude.toStringAsFixed(5)}, '
                          '${point.longitude.toStringAsFixed(5)}',
                  style: TextStyle(color: DnColors.textDim, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Jam: '),
                    FilledButton(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime:
                              TimeOfDay(hour: hour, minute: minute),
                        );
                        if (picked != null) {
                          setState(() {
                            hour = picked.hour;
                            minute = picked.minute;
                          });
                        }
                      },
                      child: Text(
                        '${hour.toString().padLeft(2, '0')}:'
                        '${minute.toString().padLeft(2, '0')}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Hari:'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    for (var d = 1; d <= 7; d++)
                      FilterChip(
                        label: Text(_dayLabels[d - 1]),
                        selected: days.contains(d),
                        onSelected: (sel) {
                          setState(() {
                            if (sel) {
                              days.add(d);
                            } else {
                              days.remove(d);
                            }
                          });
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: days.isEmpty
                  ? null
                  : () => Navigator.pop(
                        ctx,
                        ScheduleEntry(
                          id: existing?.id ??
                              DateTime.now()
                                  .millisecondsSinceEpoch
                                  .toString(),
                          label: labelC.text.trim().isEmpty
                              ? 'Jadwal'
                              : labelC.text.trim(),
                          lat: point.latitude,
                          lng: point.longitude,
                          hour: hour,
                          minute: minute,
                          days: days,
                          enabled: existing?.enabled ?? true,
                          // Rute baru (dari Riwayat) atau rute lama
                          // yang dipertahankan saat mengedit.
                          routePoints: route?.points ??
                              existing?.routePoints,
                          moveMode: route?.moveMode ??
                              existing?.moveMode,
                          speedKmh: route?.speedKmh ??
                              existing?.speedKmh,
                        ),
                      ),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    return result;
  }

  String _daysLabel(Set<int> days) {
    if (days.length == 7) return 'Setiap hari';
    if (days.length == 5 &&
        days.containsAll({1, 2, 3, 4, 5})) {
      return 'Senin–Jumat';
    }
    final sorted = [...days]..sort();
    return sorted.map((d) => _dayLabels[d - 1]).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Otomatis')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: InfoBox(
              'Di jam yang dijadwalkan, lokasi palsu pindah sendiri.\n'
              'Berjalan selama aplikasi terbuka. Bila aplikasi '
              'dimatikan total, jadwal tidak jalan (perlu WorkManager — v2).',
            ),
          ),
          Expanded(
            child: _schedules.isEmpty
                ? const EmptyState(
                    icon: Icons.schedule,
                    title: 'Belum ada jadwal',
                    message: 'Contoh: jam 08:00 pindah ke Kantor '
                        'Senin–Jumat, jam 17:00 kembali ke Rumah.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _schedules.length,
                    itemBuilder: (context, i) {
                      final s = _schedules[i];
                      return Card(
                        child: ListTile(
                          leading: Container(
                            width: 52,
                            height: 40,
                            decoration: BoxDecoration(
                              color: DnColors.cardSoft,
                              borderRadius:
                                  BorderRadius.circular(dnCorner),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              s.timeLabel,
                              style: TextStyle(
                                color: DnColors.accent,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          title: Text(s.label),
                          subtitle: Text(
                            s.isRoute
                                ? 'Rute • ${s.routePoints!.length} titik • '
                                    '${moveModeLabel(s.moveMode ?? 'walk')}\n'
                                    '${_daysLabel(s.days)}'
                                : '${_daysLabel(s.days)}\n'
                                    '${s.lat.toStringAsFixed(5)}, '
                                    '${s.lng.toStringAsFixed(5)}',
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(
                                value: s.enabled,
                                onChanged: (v) async {
                                  final list = [..._schedules];
                                  list[i] = ScheduleEntry(
                                    id: s.id,
                                    label: s.label,
                                    lat: s.lat,
                                    lng: s.lng,
                                    hour: s.hour,
                                    minute: s.minute,
                                    days: s.days,
                                    enabled: v,
                                    routePoints: s.routePoints,
                                    moveMode: s.moveMode,
                                    speedKmh: s.speedKmh,
                                  );
                                  await _save(list);
                                },
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.delete,
                                  color: DnColors.dangerText,
                                ),
                                onPressed: () async {
                                  final ok = await confirmDialog(
                                    context,
                                    'Hapus jadwal?',
                                    'Hapus jadwal "${s.label}" '
                                    '(${s.timeLabel}).',
                                  );
                                  if (!ok) return;
                                  final list = [..._schedules]
                                    ..removeAt(i);
                                  await _save(list);
                                },
                              ),
                            ],
                          ),
                          onTap: () async {
                            final edited = await _editDialog(
                              context,
                              label: s.label,
                              point: LatLng(s.lat, s.lng),
                              existing: s,
                            );
                            if (edited == null) return;
                            final list = [..._schedules];
                            list[i] = edited;
                            await _save(list);
                          },
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: BoxButton(
                label: 'Tambah Jadwal',
                icon: Icons.add,
                onPressed: _addChoice,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
