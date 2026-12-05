# DN Galery v1.0.0

Galeri foto terpisah (vault album) untuk Dori Nofriyandi.
Package `com.dn.galery`, label "DN Galery".

## Konsep

Foto pilihan dipindahkan dari galeri HP ke albumnya sendiri di aplikasi,
supaya tidak bercampur dengan foto lain. Mode **PINDAH** (bukan salin):
foto keluar dari galeri utama.

## Penyimpanan (paling penting)

Foto disimpan di **folder publik** `Pictures/DN Galery/<Nama Album>/`
+ file `.nomedia` — BUKAN penyimpanan privat aplikasi, jadi foto
**selamat walau aplikasi di-uninstall** dan tersembunyi dari galeri
sistem. Di Android 11+ tulis ke folder publik memakai MediaStore
(`GalleryBridge.kt`); hapus foto asli dari galeri memakai
`MediaStore.createDeleteRequest` (dialog persetujuan sistem).

## Fitur v1

- Daftar album (buat / ganti nama / hapus — hapus album masuk tong
  sampah, bukan langsung hilang)
- Tambah foto dari galeri (pilih banyak) + alur pindah dengan dialog
  konfirmasi (foto asli masuk tong sampah HP ~30 hari)
- Grid foto per album, lihat penuh (swipe + pinch zoom), bagikan,
  hapus, pindah antar album
- Tong sampah aplikasi (30 hari, bisa dipulihkan / dikosongkan)
- Backup semua album (atau satu album) ke file ZIP di folder Download;
  restore dari file ZIP
- Info tiap album: jumlah foto + total ukuran (MB)
- Tanpa iklan, tanpa monetisasi, tanpa PIN (v1)

## Build

Build APK di HP bos via Aluna (seperti DN Maps). Release arm64 split,
signing key sama (debug). Workflow GitHub Actions hanya build tm_app.

## Verifikasi

`flutter analyze` bersih + `flutter test` semua lolos sebelum diserahkan.
Operasi MediaStore / photo picker / hapus asli hanya bisa diverifikasi
di HP asli.
