# Status Proyek TM

Terakhir diperbarui: 2026-12-02 oleh OpenCode

## Sudah selesai

- Toolchain di mesin DN: JDK 17 + Flutter + Android SDK (di `~/toolchain`, lokal).
- Proyek `tm_app` dibuat: package `com.tm.customermanager`, nama aplikasi "TM".
- Dependensi ditambahkan: sqflite, excel, file_picker, flutter_secure_storage,
  http, geolocator, print_bluetooth_thermal, permission_handler, intl, uuid,
  path_provider, share_plus, shared_preferences, crypto.
- Kontrak aktivasi Supabase dipulihkan dari APK lama dan terverifikasi hidup
  (lihat `KOLABORASI.md`).
- Repo git disiapkan + protokol kolaborasi DN ↔ OpenCode ditulis.

## Kode v1 selesai (oleh DN, 2026-12-02)

- Fondasi: gerbang Aktivasi → Beranda; heartbeat tiap 2 menit.
- Aktivasi Supabase sesuai kontrak di `KOLABORASI.md`
  (CATATAN: bentuk balikan RPC tm_activate_device belum teramati langsung —
  parsing dibuat fleksibel; verifikasi saat aktivasi pertama di perangkat nyata).
- SQLite: pelanggan, tagihan (YYYY-MM), pengaturan/template.
- Pelanggan: cari, tambah/ubah, detail, tambah tagihan, tandai lunas.
- Impor Excel multi-berkas + daftar berkas (revisi 2), periode bawaan bulan
  berjalan (revisi 3), RPTAG membentuk tagihan.
- Struk: Cetak Struk selalu aktif, nominal "-" tanpa tagihan (revisi 1);
  template bisa diedit + tombol sisip "Jam dokumen" `{{document_time}}`
  (revisi 4); cetak Bluetooth (print_bluetooth_thermal).
- `flutter analyze`: 0 error. Tes unit logika struk/periode ada di
  `tm_app/test/widget_test.dart`.

## Pemeriksaan OpenCode (2026-12-02)

- Toolchain Flutter 3.50.1 (Dart 3.14.0) ARM64 dipasang di
  `/root/toolchain/flutter-3.50.1`; `flutter pub get` berhasil.
- `flutter analyze`: **0 error, 0 warning**, 7 `info` — semuanya
  `deprecated_member_use` untuk `package:flutter/material.dart`
  (disarankan `package:material_ui/material_ui.dart` oleh Flutter 3.50).
  Tidak ada perubahan kode/fitur.
- Berikutnya: audit 4 revisi di `tm_app`, lalu build APK debug di HP.

## Sedang / hambatan

- **Build APK di mesin DN masih gagal**: proses Gradle dibunuh paksa sistem
  (RAM server fisik penuh oleh pemakai lain; sisa bebas ±900 MB dari 8 GB).
  Sudah dibuktikan bukan salah konfigurasi/jaringan/sistem berkas. Lingkaran
  12x percobaan otomatis (heap 512 MB) pada 2026-12-02 habis tanpa hasil.
  Jalur utama sekarang: **GitHub Actions** (build di server GitHub) dan/atau
  build di HP lewat OpenCode.

## Berikutnya (siapa pun yang mulai duluan)

1. Push repo ini ke GitHub (menunggu link repo privat dari Dori), lalu pasang
   workflow GitHub Actions untuk build APK otomatis tiap push.
2. Uji di perangkat nyata: aktivasi dengan kode asli, impor berkas WO asli,
   cetak ke printer RPP02N.
3. Lanjutkan fitur: ekspor Excel, arsip pelanggan, OCR (menyusul).
