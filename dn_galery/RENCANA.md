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
- **Album kosong dicatat di registry `albums.json`** (penyimpanan
  privat aplikasi, ditulis sisi Dart) — MediaStore tidak mengenal
  folder sebelum ada foto di dalamnya. Daftar album = gabungan
  registry + discovery MediaStore + daftar folder SAF (didup per
  nama yang sudah dibersihkan). Registry digabung dengan hasil
  discovery tiap refresh, jadi folder berisi foto selalu tercatat
  walau registry sempat hilang. Kalau aplikasi di-uninstall, registry
  ikut hilang — album kosong (tanpa foto) ikut hilang; album berisi
  foto selalu kembali lewat discovery.
- **.nomedia HANYA dibuat lewat SAF** (Storage Access Framework):
  user memilih folder Pictures/DN Galery sekali saja, izin
  persistable disimpan di `saf_state.json`, lalu file .nomedia dibuat
  sebagai file sungguhan lewat DocumentFile (di root vault + tiap
  folder album + folder .trash). **JANGAN PERNAH lagi membuat
  .nomedia lewat MediaStore.Images** — trik itu TERBUKTI GAGAL di HP
  user (2026-12-06, build 002330a: insert tidak menghasilkan baris,
  createAlbum melempar "Album tidak bisa dibuat di perangkat ini") dan
  sudah dihapus total dari kode. Tanpa izin SAF, aplikasi tetap jalan
  penuh — foto hanya mungkin terlihat di galeri sistem. Kartu setup
  SAF muncul sekali di layar album ("Nanti saja" menyembunyikannya;
  bisa dibuka lagi dari menu ••• "Sembunyikan dari galeri sistem").
  Uninstall mencabut izin SAF dari sistem — setelah install ulang,
  kartu setup muncul lagi.
- **Buat album tidak pernah gagal karena .nomedia/folder**: nama
  ditulis ke registry dan sukses; folder fisik + .nomedia dibuat
  bridge via SAF bila ada izin, kalau tidak, folder terbentuk saat
  foto pertama ditambahkan (insert foto via MediaStore.Images membuat
  foldernya sendiri).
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
2. **Tambah foto**: pilih banyak foto sekaligus dari galeri lewat
   Android Photo Picker bawaan sistem (ketuk beberapa foto,
   konfirmasi sekali) — bukan satu-satu. Fallback: ACTION_GET_CONTENT
   + EXTRA_ALLOW_MULTIPLE bila Photo Picker tidak tersedia di
   perangkat (perangkat lama tanpa backport). **Atau "Pilih 1 album
   galeri"**: user sudah mengatur galeri HP-nya per album — pilih
   SATU album galeri dari daftar (nama + jumlah foto + cover), semua
   fotonya dipindahkan ke album DN Galery dalam sekali jalan. Daftar
   album dibaca langsung dari MediaStore bucket (BUCKET_ID) dan
   butuh izin baca galeri (READ_MEDIA_IMAGES Android 13+ /
   READ_EXTERNAL_STORAGE sebelumnya, diminta saat dibutuhkan; bila
   ditolak, UI menampilkan "Izin galeri diperlukan untuk melihat
   album"). Salin memakai logika yang sama dengan tambah foto
   (satu foto dalam satu waktu, tanpa memuat semua byte ke memori);
   hanya foto yang berhasil disalin yang dihapus aslinya.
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
8. **Sembunyikan dari galeri sistem (SAF)**: kartu setup sekali saja
   di layar album — user memilih folder Pictures/DN Galery, aplikasi
   membuat file .nomedia sungguhan di root vault + tiap folder album.
   Bisa dilewati ("Nanti saja") dan dibuka lagi dari menu •••.
9. **Tanpa iklan, tanpa monetisasi** (v1).
10. **Mode Susun (susun urutan foto)**: tombol "Susun" di dalam album
    → list lazy (bukan grid) yang bisa digeser: ketuk baris untuk
    memilih beberapa foto, tahan & geser untuk memindah — bila foto
    yang digeser termasuk dalam pilihan, seluruh kelompok pindah
    bersama sebagai satu blok; "Ke awal"/"Ke akhir" memindahkan
    kelompok terpilih ke ujung. Urutan tersimpan di `photo_order.json`
    (penyimpanan privat) dan bertahan setelah tutup/buka album.
    List HARUS lazy (ReorderableListView.builder dari material_ui):
    grid reorder yang membangun semua anak sekaligus DILARANG untuk
    album 400+ foto (risiko OOM/FC).
11. **Tampilkan ke galeri sistem**: kembalikan foto ke galeri HP —
    per album (dari sheet album) atau per foto terpilih (dari bar
    seleksi). Foto dipindah ke Pictures/<nama album> (update
    RELATIVE_PATH MediaStore + scan supaya langsung tampil tanpa
    reboot); tabrakan nama di tujuan diberi "(2)".
12. **Nav bawah mengambang di layar album**: bar pill (Album /
    Backup / Restore / Tong Sampah) gaya DN Maps Revisi 10; menu •••
    hanya tersisa "Sembunyikan dari galeri sistem".
13. **Hapus Tulisan (magic eraser, GRATIS, offline, tanpa API
    key)**: hapus stempel GPS / watermark yang menempel di foto.
    Dua tempat: (1) di dalam foto yang dibuka (viewer) — kuas
    coret tulisan (ukuran kuas bisa diubah, undo + hapus coretan),
    pratinjau, terapkan; (2) di level album — "Hapus Watermark
    Album": pilih satu foto contoh, coret masker SEKALI, masker
    yang sama dipakai ke semua foto di album (stempel selalu di
    tempat yang sama), satu foto dalam satu waktu dengan dialog
    progres ("Foto ke-n/total — nama", bisa dibatalkan) dan laporan
    "N berhasil, M gagal" di akhir; foto yang gagal dibiarkan utuh.
    Foto hasil edit MENGGANTIKAN yang asli; yang asli masuk tong
    sampah aplikasi (pulih 30 hari). Inpainting Dart murni (paket
    `image`, isi diffusion BFS) di isolate, resolusi penuh —
    opencv_dart DITOLAK (compile OpenCV dari source saat build,
    build HP hampir pasti gagal) dan TFLite LaMa DITOLAK (jalan di
    256/512 px lalu di-upscale + aset model 15-40 MB); NOL tambahan
    ukuran APK. Masker dirasterisasi sebagai kapsul EKSAK (jarak
    titik-ke-segmen, +3 px margin) — raster lingkaran bergerigi
    DILARANG (pernah membiarkan piksel putih tak bermasker dan BFS
    menyebarkan putih). Diukur ~4-6 dtk/foto (4000x3000); batch 400
    foto ≈ 25-40 menit. Batas: tulisan tipis bersih; kotak logo
    besar jadi bercak halus (jarang, diterima); HEIC gagal dengan
    asli utuh.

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
  (baca media, tulis via MediaStore/SAF). SAF sendiri tidak butuh
  permission tambahan — izin diberikan user lewat picker folder.
  Dependensi `androidx.documentfile:documentfile:1.0.1` ditambahkan
  ke `android/app/build.gradle.kts` untuk DocumentFile (SAF).
- Unit/widget test: album store (buat/ganti nama/hapus), backup ZIP
  round-trip (ekspor lalu restore kembali utuh), path folder album.
- `flutter analyze` bersih + semua test lolos sebelum diserahkan.

## Build
- Build APK di HP bos via Aluna (seperti DN Maps): repo TM-app,
  folder `dn_galery/`. Workflow GitHub Actions hanya build tm_app —
  jangan andalkan CI.
- Release arm64 split, signing key sama (debug), seperti TM/DN Maps.
