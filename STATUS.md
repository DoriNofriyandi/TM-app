# Status Proyek TM

Terakhir diperbarui: 2026-12-02 oleh DN

## Sudah selesai

- Toolchain di mesin DN: JDK 17 + Flutter + Android SDK (di `~/toolchain`, lokal).
- Proyek `tm_app` dibuat: package `com.tm.customermanager`, nama aplikasi "TM".
- Dependensi ditambahkan: sqflite, excel, file_picker, flutter_secure_storage,
  http, geolocator, print_bluetooth_thermal, permission_handler, intl, uuid,
  path_provider, share_plus, shared_preferences, crypto.
- Kontrak aktivasi Supabase dipulihkan dari APK lama dan terverifikasi hidup
  (lihat `KOLABORASI.md`).
- Repo git disiapkan + protokol kolaborasi DN ↔ OpenCode ditulis.

## Sedang / hambatan

- **Build APK di mesin DN masih gagal**: Gradle mati di tengah build karena RAM
  mesin DN (sel bersama) tersisa ±1 GB dari 8 GB. Pengaturan heap sudah dirampingkan
  ke 1 GB dan penyebab lama (berkas induk menimpa 3 GB) sudah dibetulkan; percobaan
  ke-5 (2026-12-02) tetap gagal di pesan daemon. Akan dicoba ulang berkala; build
  di HP (OpenCode) adalah jalur alternatif yang sah.
- Kode aplikasi BELUM ditulis — `lib/main.dart` masih templat bawaan Flutter.

## Berikutnya (siapa pun yang mulai duluan)

1. Tulis fondasi aplikasi: tema + navigasi (Aktivasi → Beranda).
2. Aktivasi perangkat sesuai kontrak di `KOLABORASI.md` + heartbeat.
3. Basis data SQLite: pelanggan, tagihan bulanan (YYYY-MM), transaksi.
4. Impor Excel multi-berkas (revisi 2 & 3), daftar pelanggan, detail pelanggan.
5. Struk + cetak Bluetooth 58mm, termasuk `{{document_time}}` (revisi 1 & 4).
