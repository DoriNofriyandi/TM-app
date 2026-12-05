import 'package:material_ui/material_ui.dart';

import '../map_style.dart';
import '../mock_engine.dart';
import '../models.dart';
import '../pin_lock.dart';
import '../storage.dart';
import '../theme.dart';
import '../widgets.dart';

/// Halaman Pengaturan — meniru referensi DN Maps + tambahan DN Maps:
/// ketinggian, akurasi, koordinat potong, satuan jarak, acak posisi,
/// berhenti tanpa buka emulator, hapus data, gerakan natural, jeda
/// otomatis, PIN lock, pemilih tema.
class SettingsScreen extends StatefulWidget {
  final AppStore store;
  final MovementEngine engine;
  final VoidCallback onChanged;
  final bool openPinSection;

  const SettingsScreen({
    super.key,
    required this.store,
    required this.engine,
    required this.onChanged,
    this.openPinSection = false,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AppSettings _s;
  final _pinKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _s = widget.engine.settings;
    if (widget.openPinSection) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _pinKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 300),
          );
        }
      });
    }
  }

  void _apply(AppSettings s) {
    setState(() => _s = s);
    widget.engine.updateSettings(s);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const SectionTitle('Tampilan'),
          Card(
            child: ListTile(
              leading: Icon(Icons.palette, color: DnColors.accent),
              title: const Text('Tema'),
              subtitle: Text(dnThemeLabel(dnTheme.value)),
              trailing: Icon(
                Icons.chevron_right,
                color: DnColors.textDim,
              ),
              onTap: () async {
                final picked = await showDnThemePicker(context);
                if (picked != null) {
                  await saveDnTheme(picked);
                  _apply(_s.copyWith(theme: picked.name));
                }
              },
            ),
          ),
          _choiceRow(
            'Jenis peta',
            [kMapTypeStandard, kMapTypeSatellite],
            _s.mapType,
            (v) => _apply(_s.copyWith(mapType: v)),
            labels: const {
              kMapTypeStandard: 'Biasa',
              kMapTypeSatellite: 'Satelit',
            },
          ),
          const SectionTitle('Lokasi Palsu'),
          _sliderRow(
            'Ketinggian',
            '${_s.altitude.toStringAsFixed(0)} m',
            _s.altitude,
            0,
            1000,
            100,
            (v) => _apply(_s.copyWith(altitude: v)),
          ),
          _sliderRow(
            'Akurasi',
            '${_s.accuracy.toStringAsFixed(0)} m',
            _s.accuracy,
            1,
            50,
            49,
            (v) => _apply(_s.copyWith(accuracy: v)),
          ),
          _sliderRow(
            'Koordinat potong',
            '${_s.decimals} digit desimal',
            _s.decimals.toDouble(),
            5,
            7,
            2,
            (v) => _apply(_s.copyWith(decimals: v.round())),
          ),
          _choiceRow(
            'Satuan jarak',
            ['km', 'mil'],
            _s.distanceUnit,
            (v) => _apply(_s.copyWith(distanceUnit: v)),
          ),
          _switchRow(
            'Acak posisi',
            'Geser titik palsu acak dalam radius tertentu',
            _s.randomize,
            (v) => _apply(_s.copyWith(randomize: v)),
          ),
          if (_s.randomize)
            _sliderRow(
              'Radius acak',
              '${_s.randomRadius.toStringAsFixed(0)} m',
              _s.randomRadius,
              5,
              200,
              39,
              (v) => _apply(_s.copyWith(randomRadius: v)),
            ),
          _switchRow(
            'Berhenti tanpa buka emulator',
            'Tombol Berhenti di notifikasi tetap bisa dipakai',
            _s.stopWithoutOpening,
            (v) => _apply(_s.copyWith(stopWithoutOpening: v)),
          ),
          const SectionTitle('Gerakan'),
          _sliderRow(
            'Kecepatan default',
            '${_s.speedKmh.toStringAsFixed(0)} km/h',
            _s.speedKmh,
            1,
            120,
            119,
            (v) => _apply(_s.copyWith(speedKmh: v)),
          ),
          _choiceRow(
            'Mode gerak default',
            ['walk', 'bike', 'drive'],
            _s.moveMode,
            (v) => _apply(_s.copyWith(moveMode: v)),
            labels: const {
              'walk': 'Jalan',
              'bike': 'Sepeda',
              'drive': 'Mobil',
            },
          ),
          _switchRow(
            'Gerakan natural',
            'Kecepatan naik-turun acak ±20% + kadang berhenti sejenak',
            _s.naturalMovement,
            (v) => _apply(_s.copyWith(naturalMovement: v)),
          ),
          _sliderRow(
            'Jeda otomatis di tiap titik',
            _s.dwellSeconds == 0
                ? 'Tidak ada jeda'
                : '${_s.dwellSeconds} detik',
            _s.dwellSeconds.toDouble(),
            0,
            60,
            60,
            (v) => _apply(_s.copyWith(dwellSeconds: v.round())),
          ),
          const SectionTitle('Keamanan'),
          Card(
            key: _pinKey,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.lock, color: DnColors.accent),
                  title: const Text('Kunci PIN'),
                  subtitle: Text(
                    _s.pinEnabled
                        ? 'Aktif — aplikasi terkunci saat dibuka'
                        : 'Tidak aktif',
                  ),
                  trailing: Switch(
                    value: _s.pinEnabled,
                    onChanged: (v) {
                      if (v) {
                        _setPin();
                      } else {
                        _disablePin();
                      }
                    },
                  ),
                ),
                if (_s.pinEnabled)
                  ListTile(
                    leading: const Icon(Icons.key),
                    title: const Text('Ubah PIN'),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: DnColors.textDim,
                    ),
                    onTap: _setPin,
                  ),
              ],
            ),
          ),
          const SectionTitle('Data'),
          Card(
            child: ListTile(
              leading: Icon(Icons.delete_forever, color: DnColors.dangerText),
              title: Text(
                'Hapus semua data',
                style: TextStyle(color: DnColors.dangerText),
              ),
              subtitle: const Text(
                'Favorit, riwayat, profil, jadwal, PIN & pengaturan',
              ),
              onTap: _clearAll,
            ),
          ),
          const SizedBox(height: 16),
          InfoBox(
            'DN Maps v2.0.0 • Fake GPS\n'
            'Peta: OpenStreetMap / Esri Satelit • Rute: OSRM • '
            'Cari alamat: Nominatim\n'
            'Semua data hanya tersimpan di HP ini.',
          ),
        ],
      ),
    );
  }

  Future<void> _setPin() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PinScreen(
          title: 'Buat PIN baru',
          subtitle: 'PIN 4 digit untuk membuka DN Maps.',
          onSubmit: (pin) async {
            await PinLockService(widget.store).setPin(pin);
            _apply(_s.copyWith(pinEnabled: true));
            if (mounted) Navigator.pop(context);
            return true;
          },
        ),
      ),
    );
  }

  Future<void> _disablePin() async {
    final ok = await confirmDialog(
      context,
      'Matikan kunci PIN?',
      'Aplikasi tidak lagi meminta PIN saat dibuka.',
    );
    if (!ok) return;
    await PinLockService(widget.store).clear();
    _apply(_s.copyWith(pinEnabled: false));
  }

  Future<void> _clearAll() async {
    final ok = await confirmDialog(
      context,
      'Hapus semua data?',
      'Favorit, riwayat, profil, jadwal, PIN, dan pengaturan '
      'akan dihapus. Tindakan ini tidak bisa dibatalkan.',
      yesLabel: 'Hapus',
    );
    if (!ok) return;
    await widget.store.clearAll();
    await saveDnTheme(DnThemeChoice.midnightNeon);
    _apply(AppSettings.defaults());
    if (mounted) showDnSnackBar(context, 'Semua data sudah dihapus.');
  }

  Widget _sliderRow(
    String title,
    String valueLabel,
    double value,
    double min,
    double max,
    int divisions,
    ValueChanged<double> onChanged,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: DnColors.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  valueLabel,
                  style: TextStyle(
                    color: DnColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }

  Widget _choiceRow(
    String title,
    List<String> options,
    String current,
    ValueChanged<String> onSelected, {
    Map<String, String>? labels,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: DnColors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final o in options)
                  ChoiceChip(
                    label: Text(labels?[o] ?? o),
                    selected: current == o,
                    onSelected: (_) => onSelected(o),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _switchRow(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Card(
      child: SwitchListTile(
        title: Text(title),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: DnColors.textDim, fontSize: 12.5),
        ),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
