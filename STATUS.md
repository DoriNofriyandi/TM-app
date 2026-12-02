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
- **Build APK debug berhasil** (2 Des 2026, 12:37):
  `tm_app/build/app/outputs/flutter-apk/app-debug.apk`, 157 MB (universal),
  SHA-256 `ef7ffc3f5fe4915ed9dc84f9212e35b86d8d9e1645ef8ff1998a72a4fb5f8ba6`.
  Hasil verifikasi `aapt2 dump badging`: package `com.tm.customermanager`,
  versionName 1.0.0, minSdk 24, targetSdk 36, compileSdk 37.
- Perbaikan khusus mesin ARM64 (tanpa mengubah kode/fitur):
  - `qemu-user` + `libc6-amd64-cross`; aapt2 x86_64 SDK dijalankan lewat
    wrapper `/root/toolchain/qemu-aapt2/aapt2`. Override disimpan di
    `~/.gradle/gradle.properties` (lokal, tidak di-commit) agar build
    x86_64/GitHub Actions tetap memakai aapt2 bawaan.
  - CMake/Ninja ARM64 native dipasang; `cmake.dir=/usr` ditulis di
    `android/local.properties` (lokal, tidak di-commit).
  - Biner x86_64 NDK 28 diganti shim clang ARM64 dari Termux; binari asli
    disimpan di `toolchains/llvm/prebuilt/linux-x86_64/bin.x86_64`.
- APK juga tersalin ke penyimpanan HP:
  `/sdcard/Download/TM-debug.apk`, 164.094.818 byte, SHA-256 sama.
- Sinkronisasi remote `ca9f629` (DN): konflik `gradle.properties` diselesaikan.
  Konfigurasi final yang dipertahankan: **compileSdk 37**, pubspec HP tanpa
  `dependency_overrides` (`permission_handler_android` 14.1.1), dan
  `gradle.properties` repo tanpa path mesin. Override aapt2 tetap hanya di
  `~/.gradle/gradle.properties`.
- Audit perilaku 4 revisi di perangkat belum dilakukan; implementasinya sudah
  ada di kode dan tes unit logika struk/periode tersedia.

## Sedang / hambatan

- Tidak ada hambatan build. APK debug universal 157 MB melebihi batas kirim
  Telegram 50 MB; perlu versi arm64-only/pecahan bila akan dikirim lewat bridge.

## Berikutnya (siapa pun yang mulai duluan)

1. Push repo ini ke GitHub (menunggu link repo privat dari Dori), lalu pasang
   workflow GitHub Actions untuk build APK otomatis tiap push.
2. Uji di perangkat nyata: aktivasi dengan kode asli, impor berkas WO asli,
   cetak ke printer RPP02N.
3. Lanjutkan fitur: ekspor Excel, arsip pelanggan, OCR (menyusul).
