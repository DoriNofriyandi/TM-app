# RENCANA — DN Galery v1.0.0

Aplikasi galeri foto terpisah (vault album) untuk Dori Nofriyandi.
Nama: **DN Galery** (ejaan sesuai permintaan user). Package: `com.dn.galery`.
Label: "DN Galery". v1.0.0+1.

## Masalah yang diselesaikan
Foto-foto pilihan bos tercampur dengan foto lain di galeri HP, padahal
sudah dibuat per album. Aplikasi ini menampung foto-foto tersebut di
albumnya sendiri, terpisah dari galeri utama.

## Keputusan user (2026-12-05 21:33)
- Nama: **DN Galery**.
- Gaya UI: **iOS** dengan **tema fintech** (terang, bersih, aksen biru —
  CupertinoApp, large title, list/grid gaya iOS, font Inter).
- Mode: **PINDAH** (bukan salin) — foto keluar dari galeri utama.
- **Backup/restore wajib**: foto harus selamat kalau aplikasi tidak
  sengaja terhapus.
- PIN lock: BELUM diputuskan (tidak ada di v1; bisa ditambah nanti).

## Prinsip penyimpanan (paling penting)
- Foto disimpan di **folder publik di HP** (mis. `Pictures/DN Galery/<Nama Album>/`),
  BUKAN di penyimpanan privat aplikasi — karena penyimpanan privat ikut
  terhapus saat aplikasi di-uninstall.
- Folder diberi file **.nomedia** supaya galeri sistem tidak menampilkan
  foto-foto ini (tetap tersembunyi dari galeri utama). .nomedia dibuat
  lewat `MediaStore.Images` (bukan `MediaStore.Files` — Files hanya
  mengizinkan Download/Documents dan melempar error untuk Pictures,
  yang dulu membuat aplikasi crash saat startup 2026-12-06).
- **Album kosong tetap muncul di daftar**: folder album ditemukan
  dari SEMUA baris vault (termasuk jangkar .nomedia), lalu .nomedia
  disaring keluar dari daftar foto — dulu daftar dibangun dari query
  foto yang menyaring .nomedia, sehingga album baru tidak terlihat
  sampai ada foto di dalamnya (bug 2026-12-06). `createAlbum`
  memverifikasi jangkar .nomedia benar ada dan melempar error yang
  jelas kalau tidak bisa dibuat (init tetap tahan gagal seperti
  sebelumnya — hanya aksi buat album yang ketat).
- Manifest tong sampah (`trash.json`) tinggal di **penyimpanan privat
  aplikasi** (path_provider), BUKAN di vault publik — alasannya sama
  (Files menolak Pictures). Kalau aplikasi di-uninstall, manifest
  ikut hilang, tapi foto di `.trash` tetap ada di folder publik.
- Tulis ke folder publik memakai MediaStore/SAF sesuai aturan Android
  (Android 13+). Hapus foto asli dari galeri memakai MediaStore delete
  (di kebanyakan HP foto masuk tong sampah 30 hari — sampaikan ini di
  dialog konfirmasi).
- Kalau aplikasi dihapus lalu di-install ulang, aplikasi membaca ulang
  folder itu dan semua album kembali.

## Fitur v1
1. **Daftar album** (grid): buat album, ganti nama, hapus album
   (hapus album = foto di dalamnya masuk tong sampah aplikasi, bukan
   langsung hilang).
2. **Tambah foto**: pilih banyak foto dari galeri (photo_manager /
   image_picker), pilih album tujuan.
3. **Pindahkan**: pilih foto → "Pindahkan ke album" → salin ke folder
   album → hapus yang asli dari galeri (dialog konfirmasi dulu,
   jelaskan foto asli keluar dari galeri dan masuk tong sampah HP
   30 hari).
4. **Grid foto per album**: thumbnail cepat, ketuk untuk lihat penuh
   (swipe antar foto, pinch zoom), bagikan, hapus, pindah antar album.
5. **Tong sampah aplikasi**: foto yang dihapus disimpan 30 hari,
   bisa dikembalikan atau dikosongkan.
6. **Backup**: ekspor semua album jadi satu file ZIP ke folder
   Download (per album juga bisa). **Restore**: pilih file ZIP →
   album dan foto kembali seperti semula.
7. **Info penyimpanan**: tiap album menampilkan jumlah foto + total
   ukuran (MB).
8. **Tanpa iklan, tanpa monetisasi** (v1).

## Bukan di v1
- PIN lock, backup otomatis ke Google Drive, pencarian foto, favorit,
  slideshow — ditampung untuk revisi berikutnya.

## Teknis
- Flutter (fork yang sama dengan TM/DN Maps). PERHATIAN: di fork ini
  `package:flutter/material.dart` SUDAH deprecated — pakai
  `package:material_ui/material_ui.dart`. Cek apakah
  `package:flutter/cupertino.dart` juga terdampak; kalau ya, buat gaya
  iOS lewat widget Material yang di-style iOS. Verifikasi dengan
  `flutter analyze`.
- AndroidManifest harus mencantumkan permission yang dipakai
  (baca media, tulis via MediaStore/SAF).
- Unit/widget test: album store (buat/ganti nama/hapus), backup ZIP
  round-trip (ekspor lalu restore kembali utuh), path folder album.
- `flutter analyze` bersih + semua test lolos sebelum diserahkan.

## Build
- Build APK di HP bos via Aluna (seperti DN Maps): repo TM-app,
  folder `dn_galery/`. Workflow GitHub Actions hanya build tm_app —
  jangan andalkan CI.
- Release arm64 split, signing key sama (debug), seperti TM/DN Maps.
