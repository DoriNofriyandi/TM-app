import 'package:material_ui/material_ui.dart';

import '../mock_engine.dart';
import '../storage.dart';
import '../theme.dart';
import '../widgets.dart';
import 'favorites_screen.dart';
import 'gpx_screen.dart';
import 'offline_map_screen.dart';
import 'profiles_screen.dart';
import 'schedule_screen.dart';
import 'settings_screen.dart';

/// Tab Tambang — menu tambahan (model referensi DN Maps):
/// VIP placeholder, Pin, Pengaturan, Opsi Pengembang, Umpan Balik,
/// Tentang, Kebijakan Privasi + menu fitur baru DN Maps.
class MoreScreen extends StatelessWidget {
  final MovementEngine engine;
  final AppStore store;
  final VoidCallback onSettingsChanged;

  const MoreScreen({
    super.key,
    required this.engine,
    required this.store,
    required this.onSettingsChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              color: DnColors.dangerBg,
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    color: DnColors.accent,
                    alignment: Alignment.center,
                    child: Text(
                      'DN',
                      style: TextStyle(
                        color: DnColors.onAccent,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DN Maps - v2.0.0',
                          style: TextStyle(
                            color: DnColors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Fake GPS • new version',
                          style: TextStyle(color: DnColors.textDim),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    color: DnColors.money,
                    child: Text(
                      'VIP',
                      style: TextStyle(
                        color: DnColors.card,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            MenuRow(
              icon: Icons.workspace_premium,
              title: 'Beli Sekarang (VIP)',
              subtitle: 'Segera hadir — monetisasi belum diputuskan',
              iconColor: DnColors.money,
              onTap: () => showDnSnackBar(
                context,
                'VIP belum tersedia di v2.0.0.',
              ),
            ),
            MenuRow(
              icon: Icons.palette,
              title: 'Tema',
              subtitle: 'Pilih dari 6 tema model TM',
              onTap: () async {
                final picked = await showDnThemePicker(context);
                if (picked != null) {
                  await saveDnTheme(picked);
                  onSettingsChanged();
                }
              },
            ),
            MenuRow(
              icon: Icons.person_pin_circle,
              title: 'Profil Lokasi',
              subtitle: 'Kerja, Rumah, Liburan — sekali tap ganti',
              onTap: () => _push(
                context,
                ProfilesScreen(store: store, engine: engine),
              ),
            ),
            MenuRow(
              icon: Icons.schedule,
              title: 'Jadwal Otomatis',
              subtitle: 'Lokasi berubah sendiri sesuai jam & hari',
              onTap: () => _push(
                context,
                ScheduleScreen(store: store, engine: engine),
              ),
            ),
            MenuRow(
              icon: Icons.route,
              title: 'GPX — Impor, Ekspor & Rekam',
              subtitle: 'Putar ulang rute, rekam rute asli',
              onTap: () => _push(
                context,
                GpxScreen(engine: engine),
              ),
            ),
            MenuRow(
              icon: Icons.download,
              title: 'Peta Offline',
              subtitle: 'Unduh peta wilayah, pakai tanpa internet',
              onTap: () => _push(
                context,
                OfflineMapScreen(engine: engine),
              ),
            ),
            MenuRow(
              icon: Icons.star,
              title: 'Favorit & Riwayat',
              subtitle: 'Titik favorit dan lokasi yang pernah dipakai',
              onTap: () => _push(
                context,
                FavoritesScreen(store: store, engine: engine),
              ),
            ),
            MenuRow(
              icon: Icons.lock,
              title: 'Pin',
              subtitle: 'Kunci aplikasi dengan PIN',
              onTap: () => _push(
                context,
                SettingsScreen(
                  store: store,
                  engine: engine,
                  onChanged: onSettingsChanged,
                  openPinSection: true,
                ),
              ),
            ),
            MenuRow(
              icon: Icons.settings,
              title: 'Pengaturan',
              subtitle: 'Ketinggian, akurasi, gerakan natural, dll.',
              onTap: () => _push(
                context,
                SettingsScreen(
                  store: store,
                  engine: engine,
                  onChanged: onSettingsChanged,
                ),
              ),
            ),
            MenuRow(
              icon: Icons.developer_mode,
              title: 'Opsi Pengembang',
              subtitle: 'Status mock location & info aplikasi',
              onTap: () => _showDevInfo(context),
            ),
            MenuRow(
              icon: Icons.feedback,
              title: 'Umpan Balik',
              subtitle: 'Kirim saran untuk DN Maps',
              onTap: () => _showInfoDialog(
                context,
                'Umpan Balik',
                'Punya saran fitur atau menemukan bug?\n\n'
                'Ceritakan ke pengembang lewat WhatsApp / channel '
                'yang biasa dipakai. Masukan bos selalu dibaca.',
              ),
            ),
            MenuRow(
              icon: Icons.info,
              title: 'Tentang',
              subtitle: 'DN Maps v2.0.0 — Fake GPS',
              onTap: () => _showInfoDialog(
                context,
                'Tentang DN Maps',
                'DN Maps v2.0.0 — aplikasi Fake GPS.\n\n'
                'Pilih titik di peta, teleport, navigasi rute, '
                'joystick, jadwal otomatis, GPX, dan peta offline.\n\n'
                'Peta: OpenStreetMap (gratis, tanpa API key).\n'
                'Dibuat dengan Flutter.',
              ),
            ),
            MenuRow(
              icon: Icons.privacy_tip,
              title: 'Kebijakan Privasi',
              subtitle: 'Data hanya tersimpan di HP ini',
              onTap: () => _showInfoDialog(
                context,
                'Kebijakan Privasi',
                'DN Maps menyimpan semua data (favorit, riwayat, '
                'profil, jadwal, pengaturan) HANYA di HP pengguna.\n\n'
                'Tidak ada akun, tidak ada server, tidak ada data '
                'yang dikirim ke mana pun — kecuali tile peta dan '
                'pencarian alamat yang diambil dari server '
                'OpenStreetMap/Nominatim saat dibutuhkan.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _showDevInfo(BuildContext context) async {
    final enabled = await engine.mock.isMockLocationEnabled();
    if (!context.mounted) return;
    _showInfoDialog(
      context,
      'Opsi Pengembang',
      'Package: com.dn.fakegps\n'
      'Versi: 2.0.0+1\n'
      'Mock location app: ${enabled ? 'AKTIF' : 'BELUM AKTIF'}\n'
      'Status mesin: ${engine.state.name}\n'
      'Titik palsu: ${engine.currentMockPoint == null ? '-' : '${engine.currentMockPoint!.latitude.toStringAsFixed(5)}, ${engine.currentMockPoint!.longitude.toStringAsFixed(5)}'}\n\n'
      'Bila mock belum aktif, pilih aplikasi ini di '
      'Developer Options > Select mock location app.',
    );
  }

  void _showInfoDialog(BuildContext context, String title, String body) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}
