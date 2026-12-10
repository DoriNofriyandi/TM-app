# Status Proyek TM

Terakhir diperbarui: 2026-12-05 oleh DN; catatan build #10, #11, #12 (final), build release + cadangan debug (termasuk build release2 0ade80f), dan build release arm64 sukses via shim gen_snapshot qemu oleh OpenCode; revisi D/E/F oleh DN; revisi G/H oleh DN; revisi I (Riwayat Cetak) oleh DN; revisi J (hapus tambah pelanggan manual) oleh DN; revisi K (geser kiri hapus pelanggan) oleh DN; revisi L (Detail Pelanggan dibersihkan) oleh DN; tema Midnight Neon + Revisi M (teks berjalan) oleh DN; revisi N (kepala layar: total tagihan hilang, total pelanggan per berkas) dan O (avatar satu huruf awal) oleh DN; revisi P (ganti nama kelompok sumber dari sheet Pilih File) oleh DN; revisi Q (Detail Pelanggan disederhanakan total: tanpa sunting, tanpa arsip, satu kartu) oleh DN; revisi R (Rincian Tagihan: nominal TIDAK otomatis dari tagihan — selalu mulai kosong, tampil "-"; menggantikan aturan sembunyi-baris Revisi A) oleh DN; revisi S (font tampilan gaya iPhone: Inter terbundel menggantikan SF Pro) oleh DN; revisi T (template struk bisa dibagikan & diimpor antar perangkat/install) oleh DN; revisi U (Hasil Import hanya ringkasan — daftar pelanggan terimpor dihapus) oleh DN; revisi V (Total bayar kuning tema + tombol TM mengikuti Midnight Neon, teks TM kuning) oleh DN; revisi W (pemisah ribuan langsung saat mengetik nominal di semua kolom rupiah) oleh DN; revisi X (hapus data per berkas Excel dari sheet Pilih File — tombol tempat sampah per kelompok sumber) oleh DN; revisi Y (tombol Import Excel, tombol Pilih RBM, dan pill pemilih berkas di halaman Pelanggan dibuat lebih kecil/ringkas) oleh DN; revisi Z (Riwayat Import bisa dihapus: geser kiri per entri + tombol Hapus semua — hanya catatan riwayat, data pelanggan tidak terpengaruh) oleh DN; ikon launcher TM (konsep 6B final tanpa titik amber, via flutter_launcher_icons) oleh DN; perbaikan build release R8 (aturan ProGuard -dontwarn kelas skrip ML Kit + shrinkResources nonaktif) oleh DN; revisi AA (hierarki teks kartu pelanggan: nama paling menonjol, alamat + ID/tarif/daya lebih kecil dan lebih redup) oleh DN; revisi AB (Cari Dokumen bisa dihapus: geser kiri per dokumen + tombol Hapus semua untuk yang sedang tampil — hanya dokumennya, data pelanggan/tagihan/Riwayat Cetak tidak terpengaruh) oleh DN; revisi AC (perbaikan printer Bluetooth: aplikasi kini meminta izin Bluetooth runtime sendiri — akar masalah "tidak mau cari" adalah izin BLUETOOTH_CONNECT yang belum diberikan dan error yang ditelan diam-diam) oleh DN; revisi AD (form printer: daftar perangkat Bluetooth menjadi kotak kecil rapi sejajar kolom isian + penanda terpilih yang jelas, tombol Pilih perangkat Bluetooth ikut berkotak) oleh DN; revisi AE (pustaka printer diganti ke bluetooth_classic — pustaka yang sama dengan aplikasi lama menurut bedah APK; print_bluetooth_thermal terbukti gagal mengirim data ke RPP02N — plus pemindaian perangkat baru di pemilih printer) oleh DN; build release arm64 untuk AB+AC+AD+AE (commit f43a41f) sukses oleh OpenCode via init script Gradle compileSdk 37 di luar repo; build release arm64 untuk AF+AG+AI (commit ce78b73) juga sukses oleh OpenCode dengan shim/init script yang sama; revisi AF (Riwayat Cetak ringkas: daftar hari ini di balik baris yang bisa diketuk + catatan cetak bisa dihapus agar cetakan tester tidak terhitung) dan AG (menu Catatan baru + kolom menu dibuat ringkas) oleh DN; revisi AH (dua tema: mode malam Midnight Neon + mode siang Kertas Langit, dipilih manual di Pengaturan → Tema dan tersimpan) oleh DN; revisi AI (pemilih tema manual 6 gaya penawaran DN semalam — Emerald Glass, Fintech Terang, Midnight Neon, Pastel Estetik, Royal Hitam-Emas, Cyber Terminal — dibuka dengan mengetuk teks berjalan 'TM design by DN', pilih → OK → diterapkan langsung tanpa restart + popup konfirmasi; menggantikan skema mode siang/malam AH dan entri Tema di Pengaturan; audit kontras WCAG + tes render per tema lulus — warna tema terang diketatkan agar tak ada teks tertutup/tak terbaca) oleh DN; build release arm64 untuk AJ (commit e977fb4) sukses oleh OpenCode dengan shim/init script yang sama; revisi AJ (editor Catatan per baris: format Teks/Ceklis/Nomor — ceklis bisa dicentang dan yang tercentang tampil dicoret, daftar bernomor bernomor urut otomatis; isi tetap teks berpenanda tanpa migrasi DB) oleh DN; build release arm64 untuk AK (commit d2ab4bc) sukses oleh OpenCode dengan shim/init script yang sama; revisi AK (status kunjungan/pembayaran: geser kanan kartu pelanggan → popup status Sudah dikunjungi / Janji bayar (dengan pemilih tanggal janji) / Lunas; kartu jadi merah lembut bila belum lunas dan hijau lembut bila lunas + baris label status; semua pilihan tercatat di tabel visit_status (DB v6) dan tampil di Cari Dokumen, bisa digeser-hapus di sana; status berlaku = catatan terbaru per idpel) oleh DN; revisi AL (lokalisasi Indonesia: locale aplikasi dipatok id_ID + flutter_localizations — kalender pemilih tanggal dan semua widget Material berbahasa Indonesia, bukan Inggris) oleh DN; revisi AM (seksi rekaman status di Cari Dokumen: keterangan berkas Excel asal di semua kartu status, tombol saring per status, pengelompokan kunjungan per hari, dan janji bayar kini memakai tanggal + JAM — DB v8) oleh DN; revisi AN (editor Catatan: mode Teks Bebas — satu kolom teks utuh agar tempelan banyak baris dari WhatsApp masuk apa adanya, tidak menyambung seperti di kolom per baris; kembali ke Mode Baris menguraikan penanda [x]/[ ] menjadi kotak centang sungguhan) oleh DN; revisi AO (Cari Dokumen dirombak: dua tab terpisah Status Kunjungan | Dokumen — dokumen rincian tagihan tidak lagi di bawah kunjungan; tab status memilih tanggal seperti kalender (panah geser hari + ketuk untuk kalender, bawaan hari ini) dan kartu catatan dibuat ringkas agar tidak menyusun panjang ke bawah) oleh DN; build release arm64 untuk AL+AM (commit ae31131) sukses oleh OpenCode dengan shim/init script yang sama; build release arm64 untuk AN+AO (commit a8a0458) juga sukses dengan shim/init script yang sama; revisi AP (Detail Pelanggan: nilai kolom diperbesar 17px tetapi tidak melebihi nama 21px + pemisah baris tipis), AQ (cetak struk diformat mengikuti lebar kertas 58mm=32/80mm=48 karakter di aplikasi — potong baris per kata, token panjang dipotong rapi — agar hasil cetak sejajar seperti template; pratinjau menampilkan teks terformat yang sama), AR (tab Dokumen di Cari Dokumen diganti tab Detail: rekap kunjungan per tanggal terpilih — total + kartu angka sudah dikunjungi/janji bayar/lunas + batang proporsi), AS (isian Riwayat Cetak bisa diketuk untuk membuka Rincian Tagihan dokumennya + grafik Riwayat Cetak dapat dipilih Per hari (bawaan) atau Per bulan), AT (editor Catatan: gaya seluruh catatan Bebas | Ceklis | Nomor menggantikan tombol per baris AJ dan Bebas/Mode Baris AN + tombol Salin menyalin judul+isi ke clipboard), dan AU (tombol Bagikan di Rincian Tagihan: struk dibagikan sebagai gambar PNG pratinjau kertas atau sebagai teks lewat lembar berbagi Android — mis. WhatsApp) oleh DN; build release arm64 AP–AU (commit 28c1804) BERHASIL oleh OpenCode via shim qemu gen_snapshot + init script compileSdk 37 yang sama; revisi AV (cetak mengikuti template di SEMUA printer: muatan cetak diawali penyiapan ESC/POS baku — inisialisasi, Font A, ukuran normal, jarak baris bawaan — dan teks disanitasi ke ASCII agar aksara asing tidak menggeser baris) dan AW (import data besar: penulisan per berkas menjadi SATU transaksi basis data lewat AppDb.importBatch + penanganan error menyeluruh — kasus FC import di HP teman user; berkas yogi 1.268 baris terbukti bersih dan terdekode sempurna, jadi perbaikan diarahkan ke fase penulisan yang dulu ribuan transaksi kecil tanpa penanganan error) oleh DN — build release arm64 AV+AW (merge commit 1dc1814) BERHASIL oleh OpenCode via shim qemu `gen_snapshot` + init script compileSdk 37 yang sama; revisi AX (baca Excel di isolate latar: penguraian berkas dipindah dari isolate utama memakai compute menjadi kisi teks ringan + kartu "Membaca berkas…" — akar FC import Yogi yang terkonfirmasi: FC tepat setelah memilih berkas saat loading pada build terbaru, berkas kecil lancar; sekaligus memenuhi tuntutan user agar aplikasi ringan untuk HP spek rendah-menengah) dan AY (pilih perangkat Bluetooth tidak terasa loading lama: daftar terpasang tampil seketika, indikator memuat hanya saat daftar dibaca, pemindaian berjalan di latar dengan keterangan kecil dan berhenti sendiri setelah 15 detik) oleh DN — build release arm64 AX+AY (commit 483f714) BERHASIL oleh OpenCode via shim qemu `gen_snapshot` + init script compileSdk 37 yang sama (user mengonfirmasi import Yogi tidak FC lagi 2026-12-03 15:26 — kasus FC import DITUTUP); revisi AZ (cetak Epson selalu ke tengah: muatan cetak kini memuat perintah rata kiri tegas ESC a 0 tepat setelah inisialisasi ESC @ di buildReceiptPrintBytes — sebagian printer bawaannya rata tengah dan ESC @ saja tidak mengembalikannya) oleh DN — build release arm64 AZ (commit f9a03e7) BERHASIL oleh OpenCode via shim qemu `gen_snapshot` + init script compileSdk 37 yang sama; TM ADMIN v1 SELESAI oleh DN (proyek baru tm_admin_app/, paket com.tm.tmadminbaru, tema Midnight Neon + aksi utama hijau sesuai keputusan user 2026-12-03; layar: penyiapan server → masuk → dasbor perangkat mengikuti tangkapan layar aplikasi lama → buat kode + riwayat sehalaman → mode demo; backend Supabase REST/Auth + RPC admin_* yang sama; tes 14/14) — build release arm64 BERHASIL oleh OpenCode (setelah wrapper qemu CMake/Ninja di luar repo); tinggal uji langsung akun admin user; revisi Admin-AA (build release TM Admin v1 tidak bisa menjangkau server: izin INTERNET hilang dari manifes utama — di TM ikut terbawa manifes plugin; + pesan galat jaringan dibuat ramah) oleh DN — build ulang release arm64 Admin-AA BERHASIL oleh OpenCode; izin INTERNET terverifikasi ada di APK, tinggal uji login akun admin user; revisi Admin-AC+AD (daftar minimalis + Detail Perangkat + hapus perangkat; navigasi bawah 4 tab + semua kolom kotak + tema bawaan Fintech Terang & pemilih 6 tema via teks berjalan) oleh DN — build release arm64 Admin-AC+AD BERHASIL oleh OpenCode; revisi Admin-AE (Kirim Excel + status kiriman, bareng TM BA & backend tm_imports live) oleh DN — build release arm64 Admin-AE BERHASIL oleh OpenCode; revisi BA (TM menerima kiriman Excel + impor otomatis + ack status) oleh DN — build release arm64 TM BA BERHASIL oleh OpenCode; revisi BB+BC (TM melaporkan model perangkat; Kirim Excel diperiksa tiap 30 detik/resume/tombol periksa, kiriman admin terlindungi dari hapus kelompok + cadangan & pulihkan) oleh DN — build release arm64 TM BB+BC BERHASIL oleh OpenCode; DN Maps v2.0.0 (proyek Fake GPS baru `dn_maps/`) oleh DN — build release arm64 BERHASIL oleh OpenCode setelah izin mock diberi `tools:ignore="MockLocation"`; Revisi 1-4 DN Maps (pilihan peta Biasa/Satelit, Banyak Rute garis lurus + kelola titik via tap pin, Tambang→Menu + tema bawaan Fintech Terang tanpa PIN, hapus mode Navigasi) oleh DN — build release arm64 Revisi 1-4 BERHASIL oleh OpenCode
Nama asisten/agen: **ALUNA** — setiap perintah pengguna dijalankan dengan nama ini (ALUNA/OpenCode), dicatat 2026-12-03.


## DN Maps v2.0.0 — Aplikasi Fake GPS Baru (oleh DN, 2026-12-05; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Proyek baru `dn_maps/` di repo ini (paket `com.dn.fakegps`, label "DN Maps", v2.0.0+1) — new version dari aplikasi referensi "DN maps" v1.7.0 (`com.mobile.fakelocation`) yang dibedah dari APK kiriman user + 5 screenshot halamannya.

- **Fitur inti (meniru referensi)**: tab Lokasi / Navigasi / Banyak Rute / Tambang; peta tap-to-place; cari alamat/koordinat (Nominatim); favorit + riwayat; teleport; joystick mengambang; rute mengikuti jalan (OSRM demo server, fallback garis lurus); multi-rute + slider kecepatan; pengaturan (ketinggian, akurasi, koordinat potong, satuan jarak, acak posisi, dll); PIN lock; foreground service keep-running.
- **Ide baru DN (semua masuk v1)**: impor/ekspor GPX + rekam rute asli, peta OpenStreetMap (tanpa API key), widget home screen (native), jadwal otomatis lokasi, gerakan natural (kecepatan acak + jeda), jeda otomatis di tiap titik rute, profil lokasi (Kerja/Rumah/Liburan), notifikasi sampai tujuan, peta offline (cache tile).
- **Tema**: model tema TM — 6 gaya (Emerald Glass, Fintech Terang, Midnight Neon bawaan, Pastel Estetik, Royal Hitam-Emas, Cyber Terminal), pemilih manual di Pengaturan. **UI kotak/boxy** (radius 4) seperti TM Admin.
- `flutter analyze` bersih; `flutter test` 36/36. Monetisasi terbuka (belum ada premium/VIP).
- **Catatan build DN Maps (OpenCode, HEAD `fde6aa7`):** percobaan release pertama **GAGAL** di lint Android (log `~/tm-build-release-dnmaps.log`) dengan error utama apa adanya:

  ```
  Lint found 1 error. First failure:
  /root/TM-app/dn_maps/android/app/src/main/AndroidManifest.xml:4: Error: Mock locations should only be requested in a test or debug-specific manifest file (typically src/debug/AndroidManifest.xml) [MockLocation]
      <uses-permission android:name="android.permission.ACCESS_MOCK_LOCATION" />
  ```

  Perbaikan minimal: izin `ACCESS_MOCK_LOCATION` **tetap dipertahankan** (aplikasi memang perlu muncul sebagai mock location app di Developer Options), lalu ditambahkan namespace `tools` + `tools:ignore="MockLocation"` pada izin tersebut di `AndroidManifest.xml` — perilaku aplikasi tidak berubah, hanya cek lint yang dibisukan untuk izin yang memang disengaja. Build release ulang `--split-per-abi` **BERHASIL** dalam 132,8 s (log `~/tm-build-release-dnmaps2.log`). Hasil arm64 disalin ke `/sdcard/Download/DN-Maps-release-arm64.apk`: 19.643.425 byte, package `com.dn.fakegps` v2.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, SHA-256 `174f077082bcba949aee7ec55963abee01994af04b8bcf5eeab4b548fcdb5da1`. Varian lain: `app-armeabi-v7a-release.apk` 17.509.149 byte, SHA-256 `92a51a10cada734f4d780ab226746ffe0d1d0d5bc8a0fdfe4abc805634766318`; `app-x86_64-release.apk` 21.009.909 byte, SHA-256 `944f0e3ffc95aacdda3b1df8371c8c18641f785f78603257ca692b6e2de861ed`. `aapt2 dump permissions` menunjukkan `android.permission.ACCESS_MOCK_LOCATION` dan `android.permission.INTERNET` tetap ada. Sebelum perbaikan, cadangan debug juga sudah dibuat: `/sdcard/Download/DN-Maps-debug.apk` — 171.983.824 byte, SHA-256 `f96670cbb325b6d3a74b093cc55d27af71a2dbb9ad9f10de84a9e422e2ade886` (log `~/tm-build-debug-dnmaps.log`). Init script compileSdk 37, shim qemu, dan wrapper CMake/Ninja tidak diubah.

## Revisi 1 DN Maps — Pilihan Tampilan Peta: Biasa / Satelit (oleh DN, 2026-12-05 siang; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Bos menginstal APK v1 (build OpenCode), suka tampilannya, dan meminta pilihan tampilan peta: Satelit atau Biasa.

- `AppSettings.mapType` baru ('standard' bawaan | 'satellite'), tersimpan otomatis seperti pengaturan lain; JSON lama tanpa field ini tetap terbaca sebagai Biasa.
- `lib/map_style.dart` baru: Biasa = ubin OpenStreetMap, Satelit = citra Esri World Imagery (gratis, tanpa API key).
- Tombol baru di kolom kanan peta (ikon layers) pada tab Lokasi — ketuk untuk beralih Biasa ↔ Satelit (+ snackbar penanda); pilihan yang sama ada di Pengaturan → Jenis peta. Berlaku di semua peta: Lokasi, Navigasi, Banyak Rute.
- `flutter analyze` bersih; `flutter test` 43/43 (36 lama + 7 baru).
- Menunggu build ulang release arm64 oleh OpenCode dari HEAD baru.

## Revisi 2 DN Maps — Banyak Rute: Garis Lurus Antar Titik + Kelola Titik Lewat Tap Pin (oleh DN, 2026-12-05 siang; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 13:33 (dengan screenshot 15 titik): di menu Banyak Rute, perilaku saat ini: jalur gerak mengikuti jalan (OSRM, garis biru menempel jalan) + titik tampil sebagai pin bernomor di peta DAN baris chip "Titik 1 ×, Titik 2 ×, ..." yang bisa di-scroll ke kanan di bawah slider kecepatan.

- **Jalur gerak TIDAK lagi mengikuti jalan**: di Banyak Rute, alur gerak mengikuti pola titik yang ditentukan user — garis lurus dari titik ke titik sesuai urutan tap. (Tab Navigasi tetap mengikuti jalan seperti sekarang.)
- **Baris chip titik dihapus**: tidak ada lagi "Titik 1 ×, Titik 2 ×, ..." di bawah slider — tidak ada lagi scroll ke kanan walau titik banyak.
- **Kelola titik lewat tap pin di peta**: mengetuk pin titik di peta memunculkan pilihan: **"Hapus titik"** (hapus titik itu dari daftar, jalur diperbarui) atau **"Mulai dari titik ini"** (gerakan dimulai dari titik itu, titik-titik sebelumnya dilewati/dihapus dari antrean).
- **Tanda tanya TERJAWAB oleh contoh screenshot referensi (user, 13:34)**: nomor di pin peta **TETAP** — tiap pin bernomor + label jarak kecil di sampingnya ("33 m", "21 m", ... = jarak ke titik berikutnya). Panel bawah contoh referensi: total jarak ("Jarak: 1,5km"), ikon mode jalan/sepeda/mobil, slider kecepatan, tombol **Hapus** + **Pindah** saja — tanpa baris chip. Jadi pin tetap bernomor + label jarak, chip dihapus, panel bawah mengikuti contoh itu.
- **Dikerjakan (subagen DN, 2026-12-05 siang)**: `_updateRoute()` di `routes_screen.dart` kini memakai garis lurus `interpolateRoute` (~10 m) ganti OSRM — polyline + gerakan mesin mengikutinya; baris chip "Titik 1 × ..." dihapus; pin tetap bernomor + label jarak kecil (titik terakhir = jarak dari titik sebelumnya); tap pin membuka dialog **Hapus titik** / **Mulai dari titik ini** (mulai = buang titik-titik sebelumnya lalu gerakan dimulai dari titik itu); panel bawah tinggal total jarak + mode + slider + Hapus/Pindah. `routing.dart` (OSRM) dihapus karena tak terpakai lagi.
- `flutter analyze` bersih; `flutter test` 43/43 (termasuk tes baru multi-waypoint garis lurus di `geo_test.dart`). Menunggu push + build ulang Aluna.

## Revisi 3 DN Maps — "Tambang" jadi "Menu", Tema Bawaan Fintech Terang, Hapus Kunci Aplikasi + Umpan Balik + Kebijakan Privasi (oleh DN, 2026-12-05 siang; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 13:37:

- **"Tambang" → "Menu"**: label tab bawah ke-4 diganti dari "Tambang" menjadi "Menu" (main.dart + komentar terkait).
- **Tema bawaan Fintech Terang**: tema default aplikasi diganti dari Midnight Neon menjadi Fintech Terang (AppSettings theme bawaan, dnTheme bawaan, dan reset "Hapus semua data" ikut Fintech Terang). Pemilih 6 tema tetap ada.
- **Hapus fungsi kunci aplikasi**: fitur Kunci PIN dihapus seluruhnya — bagian Kunci PIN di Pengaturan, layar buat PIN, pemeriksaan PIN saat aplikasi dibuka, dan file pendukungnya (pin_lock.dart + kunci tersimpan).
- **Hapus "Umpan Balik" dan "Kebijakan Privasi"**: dua entri itu dihapus dari tab Menu (Tambang). Entri lain tetap: Beli Sekarang (VIP), Pengaturan, Opsi Pengembang, Tentang. (Entri "Pin" ikut terhapus — bagian dari fungsi kunci aplikasi.)
- **Dikerjakan (subagen DN, 2026-12-05 siang)**: label tab bawah "Tambang" → "Menu"; tema bawaan jadi Fintech Terang (`AppSettings.theme`, `dnTheme`, reset "Hapus semua data") — pemilih 6 tema tetap; fungsi Kunci PIN dihapus seluruhnya (seksi di Pengaturan, layar PIN, gerbang PIN di `main.dart`, `lib/pin_lock.dart`, `keyPinHash` di `AppStore` + entri "Pin" di tab Menu; ekstensi `AppSettingsCopy` yang sudah mati di `mock_engine.dart` ikut dibersihkan); entri "Umpan Balik" + "Kebijakan Privasi" dihapus dari tab Menu.
- `flutter analyze` bersih; `flutter test` 43/43 (smoke test shell + roundtrip pengaturan diperbarui). Menunggu push + build ulang Aluna.

## Revisi 4 DN Maps — Hapus Mode Navigasi (oleh DN, 2026-12-05 siang; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 13:40: **hilangkan mode Navigasi** — tab Navigasi dihapus dari aplikasi (navigasi awal → tujuan mengikuti jalan tidak lagi ada). Bottom nav tinggal 3 tab: Lokasi, Banyak Rute, Menu. Layar NavigationScreen + entri nav-nya dihapus; fungsi rute di engine yang dipakai Banyak Rute tetap dipertahankan.

**Aba-aba build (user, 13:40): "oke itu saja dulu build"** — kerjakan Revisi 1 (sudah dikode), 2, 3, 4 sekaligus, lalu push + build ulang oleh Aluna.

## Revisi 5 DN Maps — Perombakan UI: Peta Lega, Tombol Aksi Satu FAB, Gaya Peta Modern, TANPA Pemilih Tema (oleh DN, 2026-12-05 sore; mockup 2 disetujui 15:06 + tanpa pemilih tema 15:08 — SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 15:01 (dengan screenshot build v1 — nav masih menampilkan Navigasi + Tambang karena build Revisi 1–4 belum terinstal): tampilan UI harus direvisi — peta terlihat penuh/sesak, dan tampilan kota-kotanya terasa kaku/klasik.

- **Kolom tombol mengambang di kanan peta (yang dicoret hijau di screenshot) diganti satu FAB**: tombol-tombol Lokasi saya / Favorit / Joystick / Rute / Jenis peta / Pengaturan tidak lagi tampil semua sekaligus. Satu tombol mengambang saja di peta; diketuk baru muncul panel aksi (popup/sheet) berisi semua tombol itu. Peta jadi lega.
- **Gaya peta modern (ganti kesan kaku/klasik ubin OSM bawaan)**: opsi ubin CartoDB Positron (terang, bersih, minimal) dan CartoDB Dark Matter (gelap, menyatu dengan tema gelap) — gratis tanpa API key; peta bisa mengikuti tema aplikasi (tema terang → Positron, tema gelap → Dark Matter). Tetap ada pilihan Satelit (Esri) dari Revisi 1.
- **Bilah cari mengambang di atas peta** (ala Google Maps) ganti tumpukan marquee + kotak cari + spanduk di atas peta, supaya peta dapat ruang lebih.
- **Panel bawah bisa dilipat** (bottom sheet): tertutup hanya menampilkan target + tombol Mulai; ditarik ke atas untuk detail Lokasi Saat Ini / Lokasi Target.
- **Pin modern**: pin target aksen aplikasi + titik lokasi asli dengan halo berdenyut (ala Google Maps).
- **TANPA pemilih tema (tambahan user 15:08, menggantikan tema bawaan Fintech Terang dari Revisi 3)**: pemilih 6 tema dihapus seluruhnya — marquee tidak lagi membuka pemilih tema (jadi judul statis), entri "Tema" di Pengaturan dihapus. Aplikasi memakai satu tema tetap ala Google Maps: terang, bersih, permukaan putih/abu muda, aksen biru Google (#1a73e8). Ubin peta "Biasa" cukup CartoDB Positron (terang); Dark Matter tidak diperlukan. Pilihan Satelit (Esri) tetap ada.
- Bos menyetujui mockup 2 (panel bawah expanded) 15:06 — Revisi 5 DIKERJAKAN (satu FAB + panel aksi, peta modern, bilah cari mengambang, panel bawah lipat, pin modern, tanpa pemilih tema).
- **Model peta ala Google Maps (penegasan user 15:14)**: ubin "Biasa" harus terlihat seperti Google Maps — terang, bersih, jalan putih bertepi abu-abu, taman hijau lembut, air biru — yaitu CartoDB Positron. Bukan krem klasik OSM. Pilihan Satelit (Esri) tetap ada.
- **DIPUSH 2026-12-05 15:18: HEAD 543ea4a** (rebase bersih di atas build Aluna 30958d6; analyze bersih, test 47/47) — blok build Aluna dikirim ke user; blok lama (bbceec8) tidak berlaku lagi.
- **Tindak lanjut Revisi 5 (user 15:21, "cuma pilih titik di peta")**: tombol bintang simpan-favorit di baris Lokasi Target DIHAPUS — tidak ada dialog nama favorit; pilih titik cukup dengan ketuk peta. Favorit lama tetap bisa dibuka lewat panel aksi FAB → Favorit. Dikerjakan DN 15:21 (analyze bersih, test 47/47), dipush, blok build baru dikirim (blok bed8b46 tidak berlaku lagi).
- **DIPUSH + build 2026-12-05 (HEAD `bed8b46`)**: Revisi 5+6 masuk `main`; build release arm64 oleh OpenCode BERHASIL dari `bed8b46` (lihat catatan build di bawah). Tindak lanjut hapus tombol bintang (`e88f011`) BELUM termasuk di APK ini.
- **SELESAI dikode (subagen DN, 2026-12-05 sore)**: `lib/theme.dart` satu tema tetap Google Maps (biru #1a73e8, permukaan putih/abu muda, teks gelap; pemilih 6 tema + DnThemeChoice/loadDnTheme/saveDnTheme/showDnThemePicker dihapus); `lib/map_style.dart` ubin "Biasa" = CartoDB Positron saja (Dark Matter dihapus), Satelit Esri tetap; `lib/models.dart` field tema di AppSettings + keyTheme/loadTheme/saveTheme di `lib/storage.dart` dihapus; `lib/screens/home_screen.dart` ditulis ulang (bilah cari mengambang + marquee statis "DN MAPS", satu FAB ikon layers di kanan bawah peta → panel aksi berisi 6 aksi, DraggableScrollableSheet panel bawah dengan gagang tarik, pin target merah + titik lokasi asli biru berhalo, tombol bintang simpan favorit di baris target — TIDAK lagi tombol "Favorit & Riwayat" di panel bawah); entri "Tema" dihapus dari `settings_screen.dart` + `more_screen.dart`; `main.dart` disederhanakan (tanpa loadDnTheme/ValueListenableBuilder); tes diperbarui (map_style_test, storage_test, widget_test).
- **Verifikasi**: `flutter analyze` bersih (0 masalah); `flutter test` **47/47 lolos**. Perbaikan saat verifikasi: (a) widget_test kehilangan `import 'package:flutter/services.dart'` → MethodChannel tidak dikenal — import dikembalikan; (b) panel aksi 6 ListTile meluber 91 px di layar pendek — konten panel dibungkus SingleChildScrollView (aman juga di HP layar kecil/font besar).

## Revisi 6 DN Maps — Tombol Lokasi Terkini di Tab Banyak Rute (oleh DN, 2026-12-05 sore; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 15:13 (dengan screenshot tab Banyak Rute dari build Revisi 1–4 yang sudah terinstal — info banner baru "lewat garis lurus" + nav 3 tab terlihat di screenshot): tambahkan tombol lokasi terkini di tab Banyak Rute.

- Tombol kotak ikon my_location di peta tab Banyak Rute (kanan atas); diketuk → peta pindah ke lokasi asli saat ini (refreshRealPosition + zoom 16), seperti tombol Lokasi saya di tab Lokasi.
- Dikerjakan bareng Revisi 5 (satu paket kirim berikutnya).
- **SELESAI dikode (subagen DN, 2026-12-05 sore)**: `lib/screens/routes_screen.dart` — helper `_goToRealLocation` + tombol kotak my_location di kanan atas peta; tes widget baru (pindah ke tab Banyak Rute, ikon my_location ada, diketuk tanpa crash — Geolocator tidak ada di tes, refreshRealPosition menangkap dan mengembalikan null). Verifikasi bareng Revisi 5: analyze bersih, test 47/47 lolos.

- **Dikerjakan (subagen DN, 2026-12-05 siang)**: `lib/screens/navigation_screen.dart` dihapus; `main.dart` tanpa tab Navigasi (IndexedStack + BottomNavigationBar tinggal Lokasi/Banyak Rute/Menu, `onOpenRoutes` kini ke tab 1); fungsi `startRoute`/`_tick` di engine dipertahankan (dipakai Banyak Rute + replay GPX).
- `flutter analyze` bersih; `flutter test` 43/43 (smoke test shell diperbarui ke 3 tab). Menunggu push + build ulang Aluna.

**Catatan build DN Maps Revisi 5+6 (OpenCode, HEAD `bed8b46`):** `flutter build apk --release --split-per-abi` **BERHASIL** dalam 435,4 s (log `~/tm-build-release-dnmaps-r56.log`), tanpa kegagalan lint (perbaikan `tools:ignore="MockLocation"` tetap ada). Arm64 disalin ke `/sdcard/Download/DN-Maps-release-arm64.apk`: 19.708.485 byte, package `com.dn.fakegps` v2.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, SHA-256 `4ce9cfc5a31ec27c15eec9f727eeb09fca7525f4e7576a01434e4cbac3424229`. Varian lain: `app-armeabi-v7a-release.apk` 17.541.441 byte, SHA-256 `b65ec848dd6fa9399496abfe90e794b9d755dd29c92f72d8ab8445085e88dfe2`; `app-x86_64-release.apk` 21.009.433 byte, SHA-256 `d2037952cb8a62a79d7fc8f7e7db3c6a93de185fed05f57c2449f9b8c7e64377`. Build ini memuat Revisi 5 (UI Google Maps: bilah cari mengambang, satu FAB + panel aksi, peta CartoDB Positron, panel bawah lipat, pin modern, tanpa pemilih tema) dan Revisi 6 (tombol lokasi terkini di tab Banyak Rute). Tidak perlu debug fallback. Init script compileSdk 37, shim qemu, dan wrapper CMake/Ninja tidak diubah.

**Catatan build DN Maps Revisi 1-4 (OpenCode, HEAD `bbceec8`):** `flutter build apk --release --split-per-abi` **BERHASIL** dalam 483,7 s (log `~/tm-build-release-dnmaps-r14.log`), tanpa kegagalan lint (perbaikan `tools:ignore="MockLocation"` dari build sebelumnya tetap ada). Arm64 disalin ke `/sdcard/Download/DN-Maps-release-arm64.apk`: 19.643.073 byte, package `com.dn.fakegps` v2.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, SHA-256 `e5a42da5433e89146e7fc602c381310fcbefeab7bbbc0ad1a96296373cfb3575`. Varian lain: `app-armeabi-v7a-release.apk` 17.459.645 byte, SHA-256 `627f5c36e0bd493a24a3e185431292f4d08c8d9fd086cebe29a822755b7e10b8`; `app-x86_64-release.apk` 20.944.021 byte, SHA-256 `2549c872276faeca16b7938a461796e9cdb91acacc2d69f6959b8e9aa423eb9e`. Build ini memuat Revisi 1 (pilihan peta Biasa/Satelit), 2 (Banyak Rute garis lurus + kelola titik via tap pin, chip dihapus), 3 (Tambang→Menu, tema bawaan Fintech Terang, hapus PIN/Umpan Balik/Kebijakan Privasi), dan 4 (hapus mode Navigasi; bottom nav 3 tab). Tidak perlu debug fallback. Init script compileSdk 37, shim qemu, dan wrapper CMake/Ninja tidak diubah.

## Revisi 7 DN Maps — Peta Default OSM Klasik + Satelit Saja (oleh DN, 2026-12-05 sore; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 15:39 (dengan screenshot aplikasi referensi): tampilan peta default bisakah seperti contoh — peta berwarna ala Google Maps (lahan hijau, air biru, label tempat berwarna).

- **TEMUAN 15:41 — CARTO minta API key**: saat membuat contoh visual dari ubin asli, ketiga gaya CartoDB (Voyager/Positron/Dark Matter) ternyata mengembalikan ubin watermark "API KEY REQUIRED" — tidak bisa dipakai gratis tanpa daftar key.
- **Perbandingan visual dibuat dari ubin asli 6 gaya yang berfungsi** (`dn_maps/docs/perbandingan-gaya-peta.jpg`, lokasi sama di Karawang): CyclOSM, Esri Jalan, OSM Humanitarian, Topografi (OpenTopoMap), OSM Klasik, Satelit (Esri).
- **KEPUTUSAN FINAL user 15:46: default = OSM Klasik** (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`), **pilihan hanya 2: Biasa (OSM Klasik) + Satelit (Esri)** — tidak ada gaya tambahan. Kode Voyager yang sempat dibuat 15:39 DIBATALKAN dan dikembalikan (belum di-push) karena CartoDB butuh API key.
- **SELESAI dikode (DN, 2026-12-05 sore)**: saat user meminta APK revisi ("nanti kasih revisi apk nya ya", 16:29), Revisi 7 ikut dikode supaya peta di build tidak menampilkan watermark API-key CartoDB — `map_style.dart`: template Biasa Positron → OSM Klasik; tes disesuaikan. Analyze bersih, test 56/56. Ikut di-push bersama Revisi 9–12.

## Revisi 8 DN Maps — Perbaiki Mock Location Tidak Berjalan + FAB Kecil dengan Aksi Mengambang (oleh DN, 2026-12-05 sore; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Laporan user 2026-12-05 15:53 (dengan screenshot build Revisi 5+6 bed8b46 — masih ada tombol bintang, jadi build e88f011 belum dipakai): (a) mock location TIDAK berjalan padahal DN Maps sudah dipilih sebagai mock location app di Developer Options; (b) tombol ikon lapisan (FAB) dibuat kecil, dan saat diklik hasilnya mengambang saja di area yang ditandai (sisi kanan peta, di atas tombol), jadi tidak membuka menu lagi.

- **BUG mock (dugaan kuat dari baca kode)**: `MockEngine.addTestProvider` punya penjaga `if (lm.getProvider(provider) == null)` — di HP asli provider GPS/Network selalu ada (yang asli), jadi `addTestProvider` TIDAK PERNAH dipanggil; lalu `setTestProviderEnabled` dipanggil pada provider asli dan gagal → `start()` mengembalikan false → "Gagal memasang lokasi palsu." Perbaikan: panggil `addTestProvider` tanpa syarat (bila sudah ada sebagai test provider, hapus dulu lalu tambah lagi), baru `setTestProviderEnabled(true)`. Plus: `_toggleMock` menyegarkan status mock app tepat sebelum mengecek, supaya pilihan di Developer Options yang dibuat saat aplikasi sudah terbuka langsung berlaku tanpa restart.
- **FAB kecil + aksi mengambang**: FAB 56px diganti tombol kecil (~40px, ikon layers); diketuk, keenam aksi (Lokasi saya, Favorit, Joystick, Rute, Jenis peta, Pengaturan) muncul sebagai kolom tombol kecil mengambang di sisi kanan peta di atas tombol (speed-dial), bukan bottom sheet menu lagi; diketuk lagi untuk menyembunyikan. `_showActionPanel` (bottom sheet) dihapus.
- **SELESAI dikode (subagen DN, 2026-12-05 sore)**: `MockEngine.kt` — `addTestProvider` tanpa syarat + retry hapus-pasang bila IllegalArgumentException, `addTestProviderRaw` diekstrak; `removeTestProvider`/`stop()`/pengiriman 1 detik/Fused tidak berubah; API MethodChannel tidak berubah. `home_screen.dart` — `_toggleMock` refresh status sebelum cek; FAB jadi `FloatingActionButton.small` 40px (ikon 22, kotak) + kolom speed-dial 6 tombol kecil (ikon + tooltip, aksi sama seperti ListTile dulu; Joystick aktif ditandai latar hijau; diketuk → kolom menutup lalu aksi jalan); `_showActionPanel` dihapus; panel bawah + Mulai tidak berubah. **Bug laten ketahuan + diperbaiki**: `onOpenSettings` di `main.dart` memakai context State (di atas MaterialApp, tanpa Navigator) sehingga tap 'Pengaturan' dari panel aksi selalu gagal sejak Revisi 5 — diperbaiki dengan membungkus HomeScreen dalam `Builder`. **Verifikasi: flutter analyze bersih; flutter test 48/48 lolos** (47 lama − 1 tes panel lama + 2 tes baru: FAB kecil buka/tutup speed-dial; keenam aksi jalan — Lokasi saya, Favorit, Joystick/dialog izin, Rute, Jenis peta, Pengaturan). **Belum bisa diverifikasi**: perbaikan Kotlin TIDAK terjangkau flutter test — wajib uji di HP asli (pilih titik → Mulai → lokasi palsu aktif, cek di aplikasi peta lain).
- Build bed8b46 yang sedang diuji user tetap dipakai dulu; Revisi 8 ikut di build berikutnya (masih menunggu aba-aba build dari user).

## Revisi 9 DN Maps — Tombol Lokasi Terkini Pindah ke Bawah + Ikon Riwayat Rute (oleh DN, 2026-12-05 sore; SELESAI dikode atas aba-aba user 16:17 "Gas, kerjakan Revisi 9–12 sekarang"; build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 16:05 (dengan screenshot tab Banyak Rute): (a) ikon Lokasi Terkini dipindah ke BAWAH, jangan di atas; (b) di atasnya diberi ikon Riwayat; (c) fungsi Riwayat: merekam hasil rute yang dibuat sebelumnya, dan bisa disimpan di Profil atau dijadikan Jadwal Otomatis.

- **Posisi tombol**: Lokasi Terkini (saat ini `Positioned right: 12, top: 12` di routes_screen.dart) pindah ke bawah; ikon Riwayat menempati posisi di atasnya (kanan peta).
- **Riwayat Rute (fitur baru)**: model baru untuk satu rute tersimpan (daftar titik + mode + kecepatan + nama + tanggal + jarak) — model yang ada belum bisa: HistoryEntry hanya satu titik teleport, LocationProfile satu titik, ScheduleEntry satu titik + waktu. Rute yang selesai dijalankan (tiba di titik terakhir) otomatis tersimpan ke Riwayat; daftar riwayat bisa dimuat kembali ke peta, dihapus, dan dari tiap entri bisa "Simpan ke Profil" (rute bernama di Profil) dan "Jadikan Jadwal" (jadwal otomatis yang menjalankan rute itu — penjadwal saat ini hanya teleport ke satu titik, jadi perlu diperluas ke rute multi-titik).
- **Urutan kerja**: dikerjakan SETELAH Revisi 8 selesai (agen Revisi 8 sedang berjalan saat Revisi 9 dicatat) supaya tidak bentrok di file yang sama.
- **SELESAI dikode (subagen DN, 2026-12-05 sore; commit 1607490; analyze bersih, test 54/54)**: Lokasi Terkini pindah ke kanan bawah peta (`routes_screen.dart`), ikon Riwayat di atasnya. Model baru `SavedRoute` (waypoint asli + mode + kecepatan + jarak + tanggal) + kunci store `route_history` (maks 50). Rute yang selesai dijalankan tersimpan otomatis via `MovementEngine.onMultiRouteFinished` (hanya bila selesai; dihentikan di tengah jalan tidak tersimpan; callback dibersihkan saat Berhenti/dispose supaya tidak menyimpan ulang rute dari Profil/Jadwal). Layar baru `route_history_screen.dart`: tap = muat kembali ke peta, menu Simpan ke Profil / Jadikan Jadwal / Hapus. Desain perluasan: `LocationProfile` dan `ScheduleEntry` menyimpan daftar titik OPSIONAL (`routePoints` + `moveMode` + `speedKmh`; `lat`/`lng` tetap titik awal untuk kompatibilitas data lama); `isRoute` menandai profil/jadwal rute. Profil rute diketuk → rutenya dijalankan (`startRouteFromWaypoints` — interpolasi + `waypointIndices` + mode/kecepatan diterapkan); jadwal rute dijalankan penjadwal 30 detik (`applyDueSchedule` cabang rute, dengan pengaman jangan mulai ulang bila sedang berjalan/sudah tiba). `ScheduleScreen` menerima `pendingRoute` dari Riwayat (dialog tambah langsung terbuka terisi rute). GPX replay tidak ikut tersimpan otomatis (waypoint-nya bukan dari tab Banyak Rute).

## Revisi 11 DN Maps — Hapus FAB, Tampilkan Langsung 4 Ikon Kecil Tanpa Background di Bawah Peta (oleh DN, 2026-12-05 sore; SELESAI dikode atas aba-aba user 16:17; build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 16:14 (dengan screenshot tab Lokasi): hilangkan fungsi FAB yang kalau diklik baru muncul; ganti dengan langsung menampilkan di paling bawah ikon Lokasi Terkini, Joystick, Favorit, dan Jenis Peta. Ikon jangan terlalu besar seperti itu — hanya ikon saja, jangan diberi background.

- **FAB dihapus**: speed-dial Revisi 8 (FAB kecil 40px + kolom aksi mengambang saat diklik) DIBATALKAN — tidak jadi dipakai (kode Revisi 8 sudah di-push tapi belum pernah di-build). Tidak ada lagi tombol FAB di peta.
- **Baris 4 ikon langsung tampil**: di paling bawah peta (di atas panel bawah lipat, posisi FAB lama) tampil permanen 4 ikon kecil: Lokasi Terkini (my_location), Joystick (gamepad), Favorit (star), Jenis Peta (layers) — selalu terlihat, tanpa perlu diklik. Aksi Rute dan Pengaturan tidak masuk baris ini (Rute sudah ada di tab bawah "Banyak Rute", Pengaturan di tab "Menu").
- **Gaya ikon**: kecil (kisaran 24px), hanya ikon saja tanpa background/kotak/tombol — langsung di atas peta, bukan tombol berlatar biru seperti FAB lama.
- **Urutan kerja**: DICATAT dulu saja (instruksi user 16:09); implementasi menunggu aba-aba user bersama Revisi 9+10.
- **SELESAI dikode (subagen DN, 2026-12-05 sore; commit b3fbcdc; analyze bersih, test 55/55)**: FAB kecil + speed-dial Revisi 8 dihapus total (`_actionsOpen`, `_miniActionButton`, blok FAB; tidak ada sisa referensi). Diganti baris permanen 4 ikon kecil 24px tanpa background di paling bawah peta (di atas panel bawah lipat): Lokasi Terkini, Joystick (hijau bila aktif), Favorit, Jenis Peta — ikon gelap dengan bayangan putih tipis supaya terbaca di atas ubin peta. Callback `onOpenRoutes`/`onOpenSettings` di HomeScreen dihapus (Rute & Pengaturan sudah di tab bawah); Builder di main.dart tetap dipertahankan. Perbaikan mock Revisi 8 (MockEngine.kt) tidak disentuh.

## Revisi 12 DN Maps — Hapus Badge VIP di Header Menu + Hapus Baris "Beli Sekarang (VIP)" (oleh DN, 2026-12-05 sore; SELESAI dikode atas aba-aba user 16:17; build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 16:15 (dengan screenshot tab Menu): di menu ini hilangkan tulisan VIP, terus tampilkan Beli Sekarang VIP — lalu dikoreksi user 16:16: "beli sekarang juga hapus".

- **Badge VIP header dihapus**: lencana hijau "VIP" di kanan header "DN Maps - v2.0.0" (`more_screen.dart` baris ~83) dihapus.
- **Baris "Beli Sekarang (VIP)" JUGA dihapus** (koreksi 16:16): entri menu pertama dihapus seluruhnya — tidak ada lagi jejak VIP/Beli Sekarang di Menu.
- **Urutan kerja**: DICATAT dulu saja (instruksi user 16:09); implementasi menunggu aba-aba user bersama Revisi 9–11.
- **SELESAI dikode (subagen DN, 2026-12-05 sore; commit 9c7da0f; analyze bersih, test 56/56)**: lencana hijau "VIP" di header + seluruh baris "Beli Sekarang (VIP)" dihapus dari `more_screen.dart` (termasuk subjudul & aksi ketuknya); tidak ada lagi jejak VIP/Beli Sekarang di Menu (tes: 'VIP' & 'Beli Sekarang' findsNothing).

## Revisi 10 DN Maps — Navigasi Ala iPhone (Pill Mengambang) + Semua Bentuk Jadi Bulat (oleh DN, 2026-12-05 sore; SELESAI dikode atas aba-aba user 16:17; build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 16:06 (dengan screenshot contoh nav iPhone ala WhatsApp): UI navigasi dibuat seperti contoh — bar pill mengambang ala iPhone — dan semua bentuk tab juga diubah, jangan kotak lagi, serasi dengan gaya ini.

- **Nav bawah baru**: pill mengambang (bukan full-width menempel tepi bawah) dengan 3 tab (Lokasi, Banyak Rute, Menu); tiap tab ikon + label; tab aktif ber-highlight pill abu-abu seperti "Chats" di contoh; latar semi-transparan/blur bila memungkinkan; ada margin bawah + samping dan bayangan lembut. Menggantikan `BottomNavigationBar` biasa di main.dart.
- **Semua bentuk jadi bulat**: gaya kotak/boxy (keputusan Revisi 3, `dnCorner = 4` di theme.dart) DICABUT untuk DN Maps — `dnCorner` dinaikkan (kisaran 20) sehingga kartu, tombol, panel bawah lipat, tombol peta, dan FAB ikut membulat; sudut kotak yang di-hardcode di tempat lain ikut diseragamkan. Tombol pill yang sudah bulat tetap.
- **Tidak ada tombol lingkaran terpisah**: contoh punya tombol lingkaran (pencarian) terpisah di kanan — TIDAK ditambahkan karena peta sudah punya search bar mengambang; user bisa minta bila mau.
- **Urutan kerja**: dikerjakan bareng Revisi 9 oleh satu agen berurutan (Revisi 9 dulu, lalu Revisi 10), supaya tidak bentrok file; verifikasi gabungan, lalu push.
- **SELESAI dikode (subagen DN, 2026-12-05 sore; commit f56d45e; analyze bersih, test 56/56)**: `BottomNavigationBar` diganti bar pill mengambang ala iPhone (kapsul 64px, margin 16/12, bayangan lembut, latar putih 88% + blur BackdropFilter, tab aktif ber-highlight pill abu-abu + aksen biru); ditaruh di slot `bottomNavigationBar` Scaffold (bukan menumpuk di atas body) supaya tidak menutupi panel bawah lipat. `dnCorner` 4 → 20: kartu, tombol, dialog, panel bawah, snackbar ikut membulat; sudut kotak yang tersisa diseragamkan (InfoBox, EmptyState, MenuRow, MarqueeStrip, search bar + chip Lat/Lng, header Menu + logo DN, leading jadwal/profil/riwayat, label jarak pin). `bottomNavigationBarTheme` dihapus (tidak dipakai lagi).

**Catatan build DN Maps Revisi 7-12 (OpenCode, HEAD `b9f465b`):** `flutter build apk --release --split-per-abi` **BERHASIL** dalam 675,6 s (log `~/tm-build-release-dnmaps-r712.log`), tanpa kegagalan lint (perbaikan `tools:ignore="MockLocation"` tetap ada). Arm64 disalin ke `/sdcard/Download/DN-Maps-release-arm64.apk`: 19.642.797 byte, package `com.dn.fakegps` v2.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, SHA-256 `ccaa9129b99defc77fc8595306f1f016f4abcfce3753772726466e30740bc34e`. Varian lain: `app-armeabi-v7a-release.apk` 17.524.905 byte, SHA-256 `c87c529f38c10af0e7ed5d90ea0d184b5e913dda3a86657575d4b27498c70cb9`; `app-x86_64-release.apk` 21.009.281 byte, SHA-256 `39b07ee123a4a9ec2d6783c82ea68c0a8604fa6a00fc0586da64272fe3b853b7`. Build ini memuat Revisi 7 (default peta OSM Klasik + Satelit saja), Revisi 8 (perbaikan mock location + FAB kecil, walau FAB kemudian dihapus Revisi 11), Revisi 9 (Riwayat Rute + Lokasi Terkini pindah ke bawah), Revisi 10 (nav pill ala iPhone + semua bentuk bulat), Revisi 11 (4 ikon kecil tanpa FAB), dan Revisi 12 (hapus VIP). Tidak perlu debug fallback. Init script compileSdk 37, shim qemu, dan wrapper CMake/Ninja tidak diubah.

## Revisi 13 DN Maps — Perbaiki Force Close Saat Tap Mulai (Channel Notifikasi Belum Dibuat) (oleh DN, 2026-12-05 sore; DIKERJAKAN LANGSUNG karena crash — SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Laporan user 2026-12-05 16:50: aplikasi force close pas tentukan titik terus tap Mulai (di APK baru Revisi 7–12 — build lama tidak pernah sampai ke titik ini karena mock selalu gagal dulu).

- **Penyebab (dari baca kode)**: `KeepRunningService.onStartCommand` memanggil `startForeground` dengan notifikasi channel 'dn_maps' — tapi channel itu BELUM PERNAH dibuat saat pertama kali Mulai (channel hanya dibuat di `MockEngine.notify()`/`buildNotification()`, yang tidak terpanggil di jalur teleport). Di Android 8+, startForeground dengan channel yang belum ada → `RemoteServiceException: Bad notification for startForeground: invalid channel` → force close. Crash ini baru muncul justru karena perbaikan mock Revisi 8 berhasil — teleport akhirnya lolos dan sampai ke service.
- **Perbaikan**: `KeepRunningService.onStartCommand` kini memanggil `MockEngine.ensureNotificationChannel(this)` SEBELUM `startForeground`. Satu baris, di titik crash persis.
- **Verifikasi**: perbaikan Kotlin tidak bisa dibuktikan lewat flutter test (tidak ada emulator di VM) — WAJIB uji di HP asli setelah build: tentukan titik → Mulai → aplikasi tidak FC dan notifikasi persisten "DN Maps — Lokasi palsu aktif" muncul. Ikut di-push bersama catatan ini; blok build baru diserahkan ke user.

## Revisi 14 DN Maps — 4 Ikon Kecil di Menu Awal Disusun ke Atas (oleh DN, 2026-12-05 sore; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 17:32: "untuk tampilan icon di menu awal buat keatas jangan menyamping" — 4 ikon kecil Revisi 11 (Lokasi Terkini, Joystick, Favorit, Jenis Peta) yang tadinya berbaris horizontal di bawah peta kini disusun vertikal ke atas (Column, kanan bawah peta, di atas panel bawah lipat). Ikon tetap 24px tanpa background. Analyze bersih, test 56/56. Blok build b2aa8de (Revisi 13) diganti blok baru yang memuat Revisi 14.

**Catatan build DN Maps Revisi 14 (OpenCode, HEAD `7b7e543`):** `flutter build apk --release --split-per-abi` **BERHASIL** dalam 485,6 s (log `~/tm-build-release-dnmaps-r14b.log`), tanpa kegagalan lint (perbaikan `tools:ignore="MockLocation"` tetap ada). Arm64 disalin ke `/sdcard/Download/DN-Maps-release-arm64.apk`: 19.642.797 byte, package `com.dn.fakegps` v2.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, SHA-256 `d64669df9520a00c16c077669543eba8ef500bd4fd361f6abff5d8deb35db5fe`. Varian lain: `app-armeabi-v7a-release.apk` 17.524.905 byte, SHA-256 `57976a14123f076c4a904fddd8af31e9b8ec62820b3208f4302009452e5f940a`; `app-x86_64-release.apk` 21.009.281 byte, SHA-256 `196f37fdaff9b9411f8c51333453c32d183028993563ed3da525f6753cd7e908`. Ukuran ketiga APK kebetulan sama persis dengan build Revisi 7-12, tetapi hash berbeda (build baru, bukan artefak basi) karena perubahan hanya menyusun ulang 4 ikon. Build ini memuat Revisi 13 (perbaikan FC saat Mulai: channel notifikasi dibuat sebelum `startForeground`) dan Revisi 14 (4 ikon kecil disusun vertikal ke atas). Perbaikan Kotlin Revisi 13 tidak terjangkau flutter test — wajib uji di HP asli. Tidak perlu debug fallback. Init script compileSdk 37, shim qemu, dan wrapper CMake/Ninja tidak diubah.
## Revisi 15 DN Maps — Perbaiki Pilihan Satelit Tidak Mengubah Peta (oleh DN, 2026-12-05 sore; SELESAI dikode)

Laporan user 2026-12-05 18:15: "jika milih tampilan satelit peta tidak berubah". (Sebelumnya user sempat bertanya gaya peta aplikasi fakegps referensi — itu Google Maps — lalu mengoreksi sendiri: maksud sebenarnya adalah bug pilihan Satelit.)

- **Penyebab (dari baca kode)**: `CachedTileProvider` mengabaikan `TileLayer.urlTemplate` — provider memakai template bawaannya sendiri (OSM) dan tidak pernah membaca template pilihan user. Jadi pilihan Biasa/Satelit tidak pernah berpengaruh: peta selalu OSM Klasik sejak v1. (Ini juga menjelaskan kenapa peta di screenshot user selalu tampak OSM, bukan Positron/CartoDB.)
- **Perbaikan**: template pilihan kini diteruskan ke provider di home_screen + routes_screen (`CachedTileProvider(urlTemplate: tileUrlTemplateFor(...))`); cache tile dipisah per gaya (`<dir>/osm/...` vs `<dir>/esri/...`) supaya tile lama tidak tertukar; bila ubin utama gagal dimuat, dicoba sekali ke OSM Klasik (tanpa disimpan ke cache); unduhan offline ditulis ke folder `osm`. Gaya tetap sesuai keputusan Revisi 7: Biasa = OSM Klasik, Satelit = Esri.
- **Verifikasi**: analyze bersih, test 60/60 (tes baru tile_cache). WAJIB uji di HP asli: pilih Satelit → peta berubah jadi citra satelit; kembali ke Biasa → peta jalan lagi. Catatan: cache tile lama (tanpa namespace) jadi yatim — tile diunduh ulang sekali setelah update.

## Revisi 16 DN Maps — Kembalikan Tombol Bintang di Lokasi Target + Berhenti dari Notifikasi Benar-Benar Berhenti (oleh DN, 2026-12-05 sore; SELESAI dikode)

Permintaan user 2026-12-05 18:20: (a) kembalikan tombol bintang di baris Lokasi Target; (b) beri notifikasi saat fake GPS sudah mulai dan bisa diberhentikan dari tampilan notif.

- **(a) Bintang kembali**: `_toggleFavorite` + `_askName` + parameter `onStar` di `_locationRow` dipulihkan persis seperti sebelum dihapus (e88f011) — ketuk bintang → minta nama → titik target tersimpan ke Favorit (dicek duplikat dulu). Tombol ini sempat dihapus atas permintaan user 15:21, kini dikembalikan atas permintaannya 18:20.
- **(b) Notifikasi sudah ada, tapi Berhenti-nya bocor**: notifikasi persisten "DN Maps — Lokasi palsu aktif" dengan aksi "Berhenti" sudah ada sejak v1 (KeepRunningService → MainActivity ACTION_STOP → `MockEngine.stop()` + `stopKeepRunning()`). Namun ditemukan celah nyata: bila aplikasi sudah berjalan, stop dari notifikasi hanya terjadi di sisi native — timer Dart (kirim ulang lokasi tiap 1 detik) akan menyalakan lagi mock dalam 1 detik dan UI tetap menampilkan status aktif. Perbaikan: `_DnMapsAppState` kini `WidgetsBindingObserver` — setiap aplikasi kembali ke depan (`resumed`), aksi peluncur dibaca ulang (`_handleLaunchAction` → `_engine.stop()`), sehingga stop dari notifikasi benar-benar menghentikan mock + timer + UI.
- **Verifikasi**: analyze bersih, test 60/60. WAJIB uji di HP asli: (1) ketuk bintang di Lokasi Target → beri nama → muncul di Favorit; (2) Mulai → notifikasi persisten muncul → ketuk "Berhenti" di notifikasi → mock berhenti, notifikasi hilang, aplikasi menampilkan status tidak aktif.

## DN Galery v1 — Aplikasi Galeri Foto Terpisah (oleh DN, 2026-12-05 malam; SELESAI dikode, analyze bersih, test 17/17, menunggu build Aluna)

Permintaan user 2026-12-05 21:25–21:33: aplikasi untuk menampung foto
dari galeri HP supaya tidak bercampur dengan foto lain. Keputusan:
nama **DN Galery**, gaya UI **iOS tema fintech** (terang, bersih,
aksen biru), mode **PINDAH** (foto keluar dari galeri utama), dan
**backup/restore wajib** (foto harus selamat kalau aplikasi terhapus).
Spesifikasi lengkap: `dn_galery/RENCANA.md`.
Prinsip penyimpanan: foto di folder publik `Pictures/DN Galery/<Album>/`
+ `.nomedia` (tersembunyi dari galeri sistem, selamat dari uninstall),
backup ZIP ke Download + restore, tong sampah 30 hari, info ukuran
per album. PIN lock belum diputuskan (tidak ada di v1).
Paket `com.dn.galery`, v1.0.0+1. WAJIB uji di HP asli: pick foto →
pindah ke album (original terhapus dari galeri + masuk trash HP 30
hari), backup ZIP → hapus aplikasi → install ulang → foto kembali,
restore dari ZIP.

**BUG startup di HP asli (dilaporkan user 2026-12-06 08:29, screenshot)**:
aplikasi terbuka tapi daftar album kosong + toast
`PlatformException(GALERY_ERROR, Primary directory Pictures not
allowed for content://media/external/file; allowed directories are
[Download, Documents])`. Akar masalah (dari kode): `GalleryBridge.kt`
membuat `.nomedia` (~`ensureNomedia`) dan `trash.json` lewat
`MediaStore.Files` dengan `RELATIVE_PATH "Pictures/DN Galery/..."` —
koleksi Files Android hanya mengizinkan Download/Documents sebagai
direktori utama; Pictures hanya menerima gambar via
`MediaStore.Images`. `init()` yang tidak terlindungi meneruskan
lemparan itu sebagai GALERY_ERROR ke UI.
**Perbaikan (2026-12-06, build release arm64 BERHASIL oleh OpenCode)**: (1) `.nomedia`
dibuat lewat insert `MediaStore.Images` (DISPLAY_NAME ".nomedia",
MIME image/jpeg, file 0-byte) dan disaring keluar dari semua query
daftar foto (`DISPLAY_NAME != '.nomedia'`); (2) `trash.json` pindah
ke penyimpanan privat aplikasi (Dart: path_provider
`getApplicationDocumentsDirectory`, dikirim ke bridge saat init;
fallback bridge `context.filesDir`) — skema JSON sama; konsekuensi:
uninstall menghilangkan manifest, tapi foto di `.trash` tetap ada
di folder publik; (3) init tahan banting: `ensureNomedia` menelan
gagalannya sendiri + log, `purgeExpiredTrash` tidak pernah melempar,
sisi Dart menelan kegagalan channel `init` — layar album tetap
dimuat walau .nomedia gagal di mana-mana; (4) tidak ada lagi
pemakaian `MediaStore.Files` di kode (hanya disebut di komentar);
`MediaStore.Downloads` untuk ekspor ZIP tetap (Download memang
diizinkan). Verifikasi: analyze bersih, test 21/21 (baru: filter
.nomedia; init kirim path trash.json privat; init tahan bila bridge
gagal — album tetap dimuat; round-trip skema JSON manifest).
**WAJIB uji di HP asli setelah Aluna build**: aplikasi terbuka tanpa
error GALERY_ERROR; buat album → album muncul; pindah foto → foto
masuk album; tutup-buka lagi → album tetap ada; hapus aplikasi →
install ulang → album kembali; foto di album TIDAK muncul di galeri
sistem (tanda .nomedia bekerja). Catatan: kode Kotlin bridge tidak
bisa dites di VM (tanpa perangkat Android) — trik insert .nomedia
lewat Images BELUM terbukti di HP asli.

**Catatan build GALERY_ERROR (OpenCode, HEAD `0aa0487`):** `flutter build apk --release --split-per-abi` **BERHASIL** dalam 564,4 s (log `~/tm-build-release-dngalery-fix.log`). Arm64 disalin ke `/sdcard/Download/DN-Galery-release-arm64.apk`: 17.898.846 byte, package `com.dn.galery` v1.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, SHA-256 `d1d1dcd44cdccbdbd39b98e4180739f318aae489632c3ff98f8ef8a40113db00`. Varian lain: `app-armeabi-v7a-release.apk` 15.551.576 byte, SHA-256 `ec2e6f2106d8fd199c3f70d92aa5f3fa5b0b217073bfad7aa3e696211a5ec6b0`; `app-x86_64-release.apk` 19.199.797 byte, SHA-256 `65c3ddc9ccf9ec86e822048082a43e40743450f7553d6b3d552428ef7d82a1a3`. Init script compileSdk 37, qemu aapt2 wrapper, dan shim tidak diubah. Install + uji di HP belum bisa dijalankan dari shell Termux ini (tanpa root/adb; `install-write` ditolak `Reverse mode only supported from shell or system`) — APK perlu dipasang manual lalu 4 uji di atas dijalankan.

**BUG 2 album kosong tidak muncul (dilaporkan user 2026-12-06 08:58)**:
setelah install build perbaikan di atas, user membuat album tapi
album tidak ada di daftar. Akar masalah (dari kode): `createAlbum`
hanya memanggil `ensureNomedia` (insert baris `.nomedia` 0-byte via
MediaStore.Images), sedangkan `listVaultJson` membangun album HANYA
dari `queryImages` yang menyaring `.nomedia` keluar — album yang
isinya baru jangkar `.nomedia` menghasilkan nol baris sehingga tidak
terlihat; album baru muncul setelah ada foto sungguhan dipindahkan
ke dalamnya. **Perbaikan (2026-12-06, build release arm64 BERHASIL oleh OpenCode)**:
(1) `listVaultJson` memakai discovery query baru `queryAllVaultRows`
(tanpa filter `.nomedia`) — folder album dibuat entrinya walau hanya
berisi `.nomedia`, tapi `.nomedia` tetap disaring dari array `photos`;
album yang sudah dibuat sebelum perbaikan muncul retroaktif dengan
0 foto; `queryImages` sendiri TIDAK diubah (tetap terfilter untuk
semua keperluan daftar foto); (2) `createAlbum` kini memverifikasi
baris `.nomedia` benar ada setelah `ensureNomedia` — kalau tidak ada,
lempar `IllegalStateException("Album tidak bisa dibuat di perangkat
ini")` yang diteruskan MainActivity sebagai GALERY_ERROR dan
ditampilkan UI lewat `GalleryStore.lastError` (init tetap tahan
gagal seperti sebelumnya — hanya aksi buat album yang ketat);
(3) dicek: rename album kosong (jangkar ikut pindah via
`queryNomedia`), hapus album kosong (jangkar dihapus, album hilang),
pindah foto KE album kosong yang baru dibuat, tambah foto ke album
kosong, dan restore sampah ke album yang sudah dihapus — semuanya
tidak bergantung pada adanya baris foto, jadi jalan; (4) bonus:
`exportBackup` semua album juga memakai discovery yang sama supaya
album kosong ikut masuk manifest backup dan kembali saat restore;
(5) sabuk pengaman sisi Dart: `_albumFromJson` menyaring foto
bernama `.nomedia`. Verifikasi: analyze bersih, test 25/25 (baru:
album kosong muncul dengan 0 foto; `.nomedia` tidak pernah jadi
foto; gagal buat album dilaporkan bukan diam-diam sukses — ketiganya
di media_store_backend_test, plus album kosong di gallery_store_test).
**WAJIB uji di HP asli setelah Aluna build**: buat album → album
langsung muncul (0 foto); buat album kedua → keduanya muncul;
pindah foto ke album kosong → foto masuk; ganti nama album kosong;
hapus album kosong; tutup-buka lagi → album kosong tetap ada.
**Pemeriksaan penuh DN (2026-12-06, sebelum kirim build)**: seluruh
GalleryBridge.kt (849 baris) dibaca baris demi baris + sisi Dart
(media_store_backend, gallery_store, albums_screen, MainActivity):
tidak ada pemakaian MediaStore.Files di kode (hanya 2 komentar);
init tahan gagal; createAlbum ketat + error tampil di UI (snackbar
lastError); rename/hapus/pindah/tambah-foto/sampah/restore/purge/
backup/restore semua dicek melawan aturan MediaStore dan jalan
untuk album kosong. Dua catatan kecil (sudah ada sejak v1, bukan
dari perbaikan ini): foto 0-byte kalau URI sumber dari picker tidak
terbaca; file sampah bisa yatim kalau moveToTrash gagal baca ulang
— keduanya langka, tidak menghalangi build ini.

**Catatan build ALBUM KOSONG (OpenCode, HEAD `002330a`):** `flutter build apk --release --split-per-abi` **BERHASIL** dalam 541,2 s (log `~/tm-build-release-dngalery-albumfix2.log`; percobaan pertama mati diam-diam saat sesi tool diinterupsi, lalu diulang). Arm64 disalin ke `/sdcard/Download/DN-Galery-release-arm64.apk`: 17.898.846 byte, package `com.dn.galery` v1.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, SHA-256 `9437172a8ca423c3bc5cca0b2673d040e3784b9fe6204d3013d37e595d21fd68`. Varian lain: `app-armeabi-v7a-release.apk` 15.551.576 byte, SHA-256 `80e77edac33f9a8deaa028cee5fda01f940d885a577d89719712234be94ebc41`; `app-x86_64-release.apk` 19.199.797 byte, SHA-256 `dfbb6b4f422ee9e74fb667f822702fb8486cd987ea4b49420b92c3fa5fa4c20b`. Init script compileSdk 37, qemu aapt2 wrapper, dan shim tidak diubah. Install + uji di HP belum bisa dijalankan dari shell Termux ini (tanpa root/adb) — APK perlu dipasang manual lalu uji: buat album → album langsung muncul (0 foto), buat album kedua, pindah foto ke album kosong, ganti nama & hapus album kosong, tutup-buka lagi.

**Catatan merge (2026-12-06)**: OpenCode juga memperbaiki bug album kosong secara mandiri (commit `7927f3b`: registry album privat sisi Kotlin + verifikasi jangkar memakai URI hasil insert, bukan query ulang — hipotesisnya MediaStore menyembunyikan baris berawalan titik dari query). Perbaikan itu digantikan desain SAF di bawah: registry sisi Dart sudah mencakup hal yang sama (buat/ganti-nama/hapus/ekspor/restore), dan hanya SAF yang bisa membuat file .nomedia sungguhan di HP user. Wawasan Aluna (jangan verifikasi .nomedia lewat query ulang) dicatat — desain SAF memang tidak lagi memakai query .nomedia sama sekali.

**BUG 3 trik .nomedia lewat Images GAGAL di HP user (dilaporkan
2026-12-06 09:28, screenshot)**: setelah install build 002330a,
membuat album menampilkan `PlatformException(GALERY_ERROR, Album
tidak bisa dibuat di perangkat ini)`. Pesan itu adalah verifikasi
baru di `createAlbum` — dan verifikasi itu BEKERJA sebagaimana
dirancang: insert `.nomedia` lewat MediaStore.Images memang gagal
di HP user (tidak menghasilkan baris), jadi triknya yang mati, bukan
verifikasinya. Kesimpulan: STOP memakai MediaStore.Images untuk
.nomedia, selamanya.
**Desain baru (2026-12-06, build release arm64 BERHASIL oleh OpenCode)**:
(1) `ensureNomedia`/`queryNomedia` DIHAPUS total dari
GalleryBridge.kt — tidak ada lagi insert .nomedia lewat Images di
kode mana pun; (2) **registry album `albums.json`** (penyimpanan
privat aplikasi, ditulis sisi Dart, `lib/album_registry.dart`):
`createAlbum` menulis nama ke registry dan selalu sukses — tidak
pernah gagal karena .nomedia/folder; daftar album = gabungan
registry + discovery MediaStore + daftar folder SAF (dedup per
nama); registry digabung dengan discovery tiap refresh; hapus
album menghapus dari registry, ganti nama memperbaruinya;
uninstall menghilangkan registry (album kosong ikut hilang —
diterima, karena tidak berisi foto); (3) **SAF sekali saja**
untuk menyembunyikan foto: kartu setup di layar album ("Supaya foto
di DN Galery tidak muncul di galeri sistem, izinkan akses ke folder
Pictures/DN Galery — sekali saja") + tombol "Pilih folder" (buka
ACTION_OPEN_DOCUMENT_TREE di Pictures/DN Galery) + "Nanti saja"
(kartu bisa dibuka lagi dari menu ••• "Sembunyikan dari galeri
sistem"); izin persistable disimpan di `saf_state.json`
(`lib/saf_setup.dart`), dikirim ke bridge saat init; bridge membuat
file .nomedia SUNGGUHAN lewat DocumentFile (root vault + tiap folder
album + .trash) dan membuat folder album + .nomedia saat
`createAlbumFolder` bila ada izin; folder di luar Pictures internal
ditolak (SAF_WRONG_FOLDER); tanpa izin, aplikasi jalan penuh —
foto hanya mungkin terlihat di galeri sistem; (4) foto tetap via
MediaStore.Images (tidak diubah), trash.json tetap privat (tidak
diubah), backup/restore tidak diubah kecuali manifest ekspor memakai
daftar gabungan nama album (album kosong ikut tercatat) dan restore
mengembalikan nama album ke registry; (5) dependensi baru
`androidx.documentfile:documentfile:1.0.1` di build.gradle.kts.
Verifikasi: analyze bersih, test 44/44 (baru: registry round-trip
8 tes; SAF setup 7 tes — izin tersimpan, batal, folder salah,
"Nanti saja", izin dicabut; gabung registry+MediaStore+SAF dedup;
buat album tanpa SAF tanpa .nomedia; rename/hapus registry; ekspor
kirim daftar gabungan; restore catat nama ke registry).
**WAJIB uji di HP asli setelah Aluna build**: (1) kartu setup muncul
sekali saat pertama buka; (2) "Pilih folder" → pilih Pictures/DN
Galery → .nomedia dibuat → foto di album TIDAK muncul di galeri
sistem; (3) "Nanti saja" → aplikasi jalan normal, kartu bisa dibuka
lagi dari menu •••; (4) buat album → langsung muncul (0 foto), tanpa
izin SAF pun; (5) uninstall → install ulang → kartu setup muncul
lagi, album berisi foto kembali. Catatan: kode Kotlin/SAF tidak bisa
dites di VM (tanpa perangkat Android) — daftar uji di atas wajib
dijalankan di HP asli.

**Catatan build REGISTRY + SAF (OpenCode, HEAD `17f5a1b`):** `flutter build apk --release --split-per-abi` **BERHASIL** dalam 419 s (log `~/tm-build-release-dngalery-saf2.log`; percobaan pertama `saf` mati diam-diam saat sesi tool diinterupsi, lalu diulang). Dependensi baru `androidx.documentfile:documentfile:1.0.1` berhasil diunduh Gradle dan ikut terpaket. Arm64 disalin ke `/sdcard/Download/DN-Galery-release-arm64.apk` dan `/root/tg-opencode/outbox/DN-Galery-v1.0.0-arm64-release.apk`: 17.964.775 byte, package `com.dn.galery` v1.0.0 (split versionCode 2001), minSdk 24/targetSdk 36/compileSdk 37, label "DN Galery", SHA-256 `2bceb05c7c19a3221c2da1be9657b9426089c0b21584b1354f249ceffb1928b9`. Varian lain: `app-armeabi-v7a-release.apk` 15.601.121 byte, SHA-256 `f707e7c36572b4aac328a724d79371fd9a08dd40fd42ce72a960288e29976121`; `app-x86_64-release.apk` 19.265.730 byte, SHA-256 `9d28c6ccd4d0b86b987ce51d7e1a016a0f877c38dae70997c6580e307a74a506`. Init script compileSdk 37, qemu aapt2 wrapper, dan shim tidak diubah. Install + uji di HP belum bisa dijalankan dari shell Termux ini (tanpa root/adb; `install-write` ditolak `Reverse mode only supported from shell or system`) — APK perlu dipasang manual lalu 5 uji WAJIB di atas dijalankan.

**Pilih foto massal — Android Photo Picker (2026-12-06, belum
di-build ulang)**: user melaporkan pemilihan foto hanya bisa satu
demi satu. Akar masalah (dari kode): `pickImages` memakai
`ACTION_GET_CONTENT` + `EXTRA_ALLOW_MULTIPLE` — kodenya benar
(ClipData dibaca dengan benar), tapi intent itu didelegasikan ke
aplikasi galeri/file-manager HP, dan yang di HP user ternyata hanya
mengizinkan pilih satu foto. **Perbaikan**: jalur utama kini
Android Photo Picker (`ActivityResultContracts.PickMultipleVisualMedia`,
didaftarkan di `MainActivity.onCreate`) — UI multi-select bawaan
sistem: ketuk beberapa foto, konfirmasi sekali; tanpa batas kecil
(kontrak tanpa argumen = batas maksimum sistem). Kontrak channel
`pickImages` -> [{uri, displayName}] TIDAK berubah — sisi Dart
tidak diubah sama sekali (dialog konfirmasi sudah menampilkan
jumlah, `addPhotos` sudah menyalin satu per satu). Fallback:
ACTION_GET_CONTENT lama tetap dipertahankan bila Photo Picker tidak
tersedia (`PickVisualMedia.isPhotoPickerAvailable` false) atau
launch-nya gagal. Dependensi baru `androidx.activity:activity-ktx:1.9.3`
di build.gradle.kts. Verifikasi: analyze bersih, test 46/46 (2 baru:
pickPhotos mengurai 3 foto dari bridge; batal = daftar kosong).
**WAJIB uji di HP asli setelah Aluna build**: buka album → tambah
foto → ketuk beberapa foto → konfirmasi sekali → dialog "Pindahkan
N foto?" → semua foto masuk album dalam satu jalan; batalkan
pemilihan → tidak ada yang berubah.

**Impor 1 album galeri sekaligus (2026-12-06, belum di-build ulang)**:
user menjelaskan galeri HP-nya sudah diatur per album — dia ingin
tinggal memilih 1 album galeri dan semua fotonya pindah ke album DN
Galery dalam sekali jalan. **Fitur baru**: tombol + di dalam album
kini membuka pilihan "Pilih foto" (Photo Picker multi-select,
tidak berubah) atau "Pilih 1 album galeri" (daftar album galeri HP
dari MediaStore bucket: nama + jumlah foto + cover foto terbaru,
urut foto terbanyak dulu; ketuk satu → dialog konfirmasi "Pindahkan
N foto dari album 'X'?" → semua fotonya disalin, lalu yang asli
dihapus dari galeri lewat dialog persetujuan sistem yang sama
seperti alur pilih foto). Bridge: `listGalleryAlbumsJson()` (query
BUCKET_ID/BUCKET_DISPLAY_NAME, vault + .trash dikecualikan, gagal =
daftar kosong, tidak pernah throw) dan `importGalleryAlbum()`
(menggunakan ulang logika salin satu foto `copyOnePhoto` — refactor
dari `addPhotos`, perilaku tambah foto tidak berubah; satu foto
dalam satu waktu, byte tidak dimuat semua ke memori; mengembalikan
{"added", "failed", "sources"} — hanya foto yang berhasil disalin
yang dihapus aslinya). Izin: query bucket butuh READ_MEDIA_IMAGES
(Android 13+) / READ_EXTERNAL_STORAGE (lama) — sudah ada di
AndroidManifest, diminta runtime oleh MainActivity sebelum daftar
ditampilkan (RequestPermission launcher); bila ditolak, error
PERMISSION_DENIED dan UI menampilkan "Izin galeri diperlukan untuk
melihat album". Alur Photo Picker TIDAK butuh izin ini dan tetap
jalan tanpa izin. Dart: model `GalleryAlbum` + `AlbumImportResult`
(models.dart), backend `listGalleryAlbums()` +
`importGalleryAlbum()` (abstract + FileVaultBackend kosong),
`GalleryStore.moveGalleryAlbum()` (salin → hapus asli → refresh,
`MoveResult` kini membawa `failed`). Verifikasi: analyze bersih,
test 51/51 (baru: urai daftar bucket, daftar kosong, penolakan izin
diteruskan, urai hasil impor + gagal + sumber, alur store lewat
fallback file). **WAJIB uji di HP asli setelah Aluna build**: buka
album DN Galery → + → "Pilih 1 album galeri" → daftar menampilkan
album-album galeri HP beserta jumlah fotonya → ketuk satu → konfirmasi
→ semua foto pindah dalam sekali jalan → dialog persetujuan sistem
muncul → setelah "Izinkan", foto asli hilang dari galeri HP; tolak
izin baca galeri → pesan "Izin galeri diperlukan untuk melihat
album". Kode Kotlin/izin HANYA bisa dites di HP asli.

**Mode Susun — susun urutan foto di dalam album + drag kelompok
(2026-12-06, belum di-build ulang)**: user ingin menentukan sendiri
foto mana yang pertama dan terakhir di album (album kerjanya berisi
ratusan foto meter/rumah dan urutannya penting). **Urutan tersimpan**
di `photo_order.json` (penyimpanan privat, pola AlbumRegistry):
`{namaAlbum: [namaFoto, ...]}` — kunci = nama file (unik per album,
stabil saat album diganti nama; PhotoItem tidak membawa ID/content
URI MediaStore). Foto yang ada di urutan tampil dulu sesuai urutan
itu; foto baru/belum diatur tampil di akhir menurut tanggal terbaru
dulu; kunci basi dibersihkan saat refresh. Ganti nama album membawa
entrinya; foto pindah album/dihapus dikeluarkan dari urutan album
lama. **UI**: tombol "Susun" (ikon reorder) di app bar album →
mode Susun: ketuk baris = pilih/batal-pilih (centang + sorot biru),
tahan & geser baris = pindah; "Ke awal"/"Ke akhir" di bar bawah
memindahkan seluruh kelompok terpilih sebagai satu blok (urutan
relatif tetap); mode pilih biasa juga punya "Ke awal"/"Ke akhir".
Urutan disimpan segera tiap drop/aksi cepat. **Drag kelompok**:
bila foto yang digeser termasuk dalam pilihan, seluruh kelompok
terpilih keluar dari daftar lalu disisipkan di posisi drop
(`PhotoOrder.moveBlock`, semantik onReorderItem: posisi sisip
setelah foto yang digeser dikeluarkan — anggota blok lain sebelum
posisi itu dikurangkan dari target); bila bukan, hanya foto itu
yang pindah. **STABILITAS (syarat user: album 400+ foto, aplikasi
TIDAK BOLEH FC)**: mode Susun memakai `ReorderableListView.builder`
dari `material_ui` (fork) — LAZY, hanya membangun baris yang
terlihat (thumbnail 56px, cacheWidth 120). Paket `reorderables`
(`ReorderableWrap`) SENGAJA DICABUT: Wrap membangun SEMUA anak
sekaligus — album 400 foto berarti ~400 thumbnail ter-decode
sekaligus, berisiko OOM/FC. Paket itu juga memicu crash
"MaterialLocalizations tidak ditemukan" di fork (memanggil
`MaterialLocalizations.of` dari flutter, sedangkan MaterialApp
fork hanya menyediakan kelas fork-nya) — dibuktikan 3 probe test;
ReorderableListView fork memakai lokalisasi fork sendiri sehingga
tidak butuh wrapper maupun `flutter_localizations` (keduanya
dihapus dari pubspec). Grid album biasa tetap `GridView.builder`
lazy + `Image.file` cacheWidth/Height 300 (tidak rusak). Dua bug
yang ditemukan lewat tes dan diperbaiki: (1) aksi cepat tidak
membersihkan pilihan — ketukan lencana berikutnya justru membatalkan
pilihan (tes "Ke akhir" gagal); kini `_moveReorderSelectedToEdge`
membersihkan pilihan. (2) snackbar "Urutan disimpan" menutupi bar
bawah selama 4 detik sehingga ketukan "Ke awal"/"Ke akhir"
berikutnya tidak mengenai tombol — snackbar DIHAPUS dari jalur
Susun (baris yang pindah sudah terlihat langsung sebagai
konfirmasi). Perulangan kuadratik di `_applyPhotoOrders`
(`photos.any` di dalam loop per kunci) diganti Set nama foto
(linear). `PhotoOrder.removePhotos` baru (hapus banyak kunci dalam
satu baca+tulis file). Verifikasi: analyze bersih, test 95/95
(baru: moveBlock blok 5 ke tengah/awal/akhir + pilihan tersebar;
apply-order; 400 item sintetis untuk apply + moveBlock + simpan/
baca ulang + restore — batas waktu longgar 2 detik untuk logika,
10 detik untuk restore 400 foto; widget: drag baris ke bawah
mengubah urutan — long-press + geser 3x80px, tanpa pumpAndSettle
selama drag; nav 4 item + ketuk Tong Sampah). Catatan tes: simulasi
drag di widget test hanya andal bila geseran jelas melewati tengah
baris tujuan (geser 160px mendarat satu baris kurang — artefak
ambang piksel harness, bukan bug aplikasi); I/O file di body
testWidgets HARUS lewat `tester.runAsync` + polling (zona FakeAsync).
**WAJIB uji di HP asli setelah Aluna build**: masuk mode Susun di
album besar → scroll mulus (tidak jank/FC); pilih 5 foto → geser
salah satunya ke tengah/awal/akhir → kelimanya pindah sebagai satu
kelompok dengan urutan relatif sama; geser foto yang tidak terpilih
→ hanya foto itu yang pindah; "Ke awal"/"Ke akhir" untuk kelompok;
tutup lalu buka lagi album → urutan bertahan.

**Tampilkan lagi ke galeri sistem (2026-12-06, belum di-build
ulang)**: user meminta foto bisa dikembalikan ke galeri sistem.
Dua cara. (1) Per album: sheet album (tahan lama kartu album)
punya "Tampilkan ke Galeri Sistem" → dialog konfirmasi ("N foto
akan dipindah ke galeri sistem (Pictures/<nama album>) dan tidak
ada lagi di DN Galery") → semua foto pindah. (2) Per foto: bar
seleksi di dalam album punya aksi "Ke Galeri" → dialog konfirmasi
→ hanya foto terpilih yang keluar. **Bridge** (`restoreToGallery`
di GalleryBridge.kt, dipanggil lewat channel, jalan di thread
latar): tiap baris foto di "Pictures/DN Galery/<album>/" (atau
subset nama yang diminta) di-update RELATIVE_PATH menjadi
"Pictures/<album>/" + DISPLAY_NAME unik bila ada tabrakan nama di
tujuan (nama tujuan dibaca SEKALI ke Set — bukan satu query per
foto); lalu `MediaScannerConnection.scanFile` (batch, path baru
yang dihitung dari DATA lama) supaya galeri sistem langsung
menampilkan tanpa reboot; mengembalikan {moved, failed}; foto
yang gagal tetap di vault. Restore penuh yang berhasil semua ikut
menghapus folder SAF album (sudah kosong). **Dart**:
`VaultBackend.restoreToGallery(album, {photoNames})` + model
`GalleryRestoreResult` (moved/failed); `MediaStoreVaultBackend`
mengurai JSON channel dan menghapus album dari registry bila
restore penuh berhasil semua; `FileVaultBackend` (fallback
test/desktop) memindah file ke Pictures/<album> di sebelah vault
dan menghapus folder album bila restore penuh berhasil (hanya
tersisa .nomedia). `GalleryStore.restoreAlbumToGallery` (hapus
entri photo-order + refresh) dan `restorePhotosToGallery`
(prune urutan lewat `removePhotos` batch). Operasi massal
menampilkan dialog progres (`runWithProgress` di widgets.dart)
selama berjalan. Verifikasi: analyze bersih, test 95/95 (baru:
store — restore terpilih, restore penuh, tabrakan nama jadi
"(2)", restore 400 foto; media backend mock — urai moved/failed,
restore penuh hapus registry, restore sebagian tidak). **WAJIB uji
di HP asli setelah Aluna build**: restore satu album penuh → album
hilang dari DN Galery, foto muncul di galeri sistem sebagai
Pictures/<album> tanpa reboot; restore foto terpilih → hanya foto
itu yang keluar; tabrakan nama di tujuan → nama "(2)" dan foto
lama tidak tertimpa; dialog progres muncul untuk album besar.
Kode Kotlin (update RELATIVE_PATH + scanFile) HANYA bisa dites di
HP asli.

**Nav bawah mengambang di layar album (2026-12-06, belum di-build
ulang)**: user menandai area bawah layar daftar album yang kosong
dan meminta fitur-fitur ditaruh di navigasi mengambang di sana.
**Bar pill** (gaya DN Maps Revisi 10: kapsul 64px, margin 16/12,
bayangan lembut, putih 88% + blur BackdropFilter, radius 32) di
slot `bottomNavigationBar` Scaffold layar album (bukan menumpuk di
atas body) — 4 item ikon+label: Album (layar saat ini, aksen
biru), Backup (ekspor semua album ZIP — alur sama seperti menu
••• sebelumnya), Restore (impor ZIP — pakai ulang `_restoreFromZip`),
Tong Sampah (buka layar tong sampah, lencana jumlah merah bila
tidak kosong). Grid album diberi padding bawah 32 supaya tidak
tertutup nav. Menu ••• kini hanya berisi "Sembunyikan dari galeri
sistem" (SAF) dan tombolnya disembunyikan bila SAF sudah diberi
(tidak ada lagi isi menunya); tombol "+" (buat album) tetap di app
bar. Verifikasi: analyze bersih, test 95/95 (widget: nav tampil
4 item + ketuk Tong Sampah membuka layar tong sampah). **WAJIB uji
di HP asli**: nav terlihat di bawah daftar album, keempat ketukan
berjalan (Backup/Restore/Tong Sampah sama seperti menu lama).

**Catatan build Photo Picker + Susun + Tampilkan lagi + nav mengambang (OpenCode, HEAD `24ef0ee`):** `flutter build apk --release --split-per-abi` **GAGAL** di kompilasi Kotlin — `BUILD FAILED in 7m 1s` (flutter 422,8 s; log `~/tm-build-release-dngalery-v2.log`). Dependensi baru `androidx.activity:activity-ktx:1.9.3` BERHASIL diunduh Gradle (bukan masalah dependensi); kegagalan murni di kode Kotlin baru. Error utama apa adanya:
```
* What went wrong:
Execution failed for task ':app:compileReleaseKotlin' (registered by plugin 'kotlin-android').
> A failure occurred while executing org.jetbrains.kotlin.compilerRunner.btapi.BuildToolsApiCompilationWork
   > Compilation error. See log for more details

e: .../GalleryBridge.kt:832:23 Function invocation 'isNotEmpty()' expected.
e: .../MainActivity.kt:94:30 Unresolved reference 'registerForActivityResult'.
e: .../MainActivity.kt:110:44 Unresolved reference 'registerForActivityResult'.
```
Penyebab dari kode: (1) `GalleryBridge.kt:832` menulis `if (scanPaths.isNotEmpty) {` — kurang tanda kurung, seharusnya `isNotEmpty()`; (2) `MainActivity` memakai `registerForActivityResult` tetapi di fork Flutter ini `FlutterActivity extends android.app.Activity` (diverifikasi `javap` pada `flutter_embedding_release`), bukan `ComponentActivity`/`ActivityResultCaller`, jadi method itu tidak tersedia meski `activity-ktx:1.9.3` ada di classpath. Arah perbaikan (BELUM diterapkan, menunggu DN): tambahkan `()` dan pakai `FlutterFragmentActivity` (extends FragmentActivity → ComponentActivity) atau jalur manual `startActivityForResult`/`onActivityResult`. Fallback **DEBUG** juga dicoba dan **GAGAL** dengan tiga error Kotlin yang sama — `BUILD FAILED in 1m 33s` (log `~/tm-build-debug-dngalery-v2.log`). Tidak ada APK baru yang dihasilkan; file APK di `build/app/outputs/flutter-apk/` masih build lama HEAD `17f5a1b` (02:55:01) dan TIDAK disalin/diirim. `/sdcard/Download/DN-Galery-release-arm64.apk` juga masih APK lama `17f5a1b` — jangan dipasang sebagai build 24ef0ee. Kode TIDAK diubah; init script compileSdk 37, qemu aapt2 wrapper, dan shim tidak disentuh.

**Tindak lanjut — DIPERBAIKI & BUILD BERHASIL (OpenCode, HEAD `93a834e`):** Dua error Kotlin di atas diperbaiki: (1) `GalleryBridge.kt:832` → `scanPaths.isNotEmpty()`; (2) `MainActivity` kini extends `io.flutter.embedding.android.FlutterFragmentActivity` (extends `FragmentActivity` → `ComponentActivity` → `ActivityResultCaller`; diverifikasi `javap` pada `flutter_embedding_release`), sehingga `registerForActivityResult` untuk Photo Picker multi-select + izin galeri tersedia tanpa mengubah alur. Verifikasi: `flutter analyze` bersih, `flutter test` 95/95, dan `:app:compileReleaseKotlin` **BUILD SUCCESSFUL** dalam 16 s. `flutter build apk --release --split-per-abi` **BERHASIL** dalam 157,9 s (log `~/tm-build-release-dngalery-v3.log`). Arm64 disalin ke `/sdcard/Download/DN-Galery-release-arm64.apk` dan `/root/tg-opencode/outbox/DN-Galery-v1.0.0-arm64-release.apk`: 18.182.573 byte, package `com.dn.galery` v1.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, label "DN Galery", SHA-256 `8eb9a097b33cdf06519b0f44a40503528f34df079672c70568b5c92e86bce156`. Varian lain: `app-armeabi-v7a-release.apk` 15.851.687 byte, SHA-256 `a43522a7ed1add26c4bb5ace1994a611216ad476a7b551d11227529c7b193f9e`; `app-x86_64-release.apk` 19.483.528 byte, SHA-256 `0a77f5567d42ee92302f329b72173e0a5bcc2c66a79c99787c3395e3008fed95`. Dependensi `activity-ktx:1.9.3` dan `documentfile:1.0.1` terpaket. Init script compileSdk 37, qemu aapt2 wrapper, dan shim tidak diubah. Install + uji HP belum bisa dari Termux (tanpa root/adb) — APK manual. Karena base Activity berubah ke `FlutterFragmentActivity`, WAJIB uji HP: aplikasi terbuka normal (tema default tetap dipakai), pilih banyak foto, izin galeri, daftar album galeri, lalu alur Susun/Tampilkan lagi/nav mengambang.

## Revisi 17 DN Maps — Jadwal Otomatis & Profil Bisa Mengambil dari Riwayat Rute (oleh DN, 2026-12-05 sore; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 18:24: "jadwal otomatis atau profil bisa mengambil dari hasil rute". Sebelumnya rute hanya bisa dijadikan jadwal/profil DARI layar Riwayat Rute (menu tiap entri) — dari layar Jadwal/Profil sendiri tidak bisa.

- **Perbaikan**: pemilih rute bersama baru `pickRouteDialog` (route_picker.dart) — menampilkan daftar Riwayat Rute (nama, jumlah titik, jarak), ketuk untuk memilih; bila riwayat kosong, beri tahu user untuk menjalankan rute dulu. Tombol "Tambah Jadwal" kini menanyakan sumbernya ("Cari lokasi" / "Ambil dari Riwayat Rute"); tombol "Tambah Profil" juga (nama profil terisi otomatis dari nama rute, bisa diubah). Profil rute tersimpan dengan routePoints/moveMode/speedKmh sehingga sekali tap langsung menjalankan rute (sudah didukung Revisi 9).
- **Verifikasi**: analyze bersih, test 62/62 (tes baru route_picker: riwayat kosong + pilih rute). WAJIB uji di HP asli: buat jadwal/profil dari Riwayat Rute lewat tombol Tambah.

## Revisi 18 DN Maps — Titik Bulat Biru Lokasi Terkini di Tab Banyak Rute (oleh DN, 2026-12-05 sore; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 18:26 (dengan screenshot tab Banyak Rute): "jika kita klik lokasi terkini, berikan tanda seperti di menu lokasi, titik bulat biru".

- **Perbaikan**: layar Banyak Rute kini menampilkan penanda lokasi asli yang sama seperti tab Lokasi (titik biru 20px berbingkai putih + halo biru muda 48px) begitu tombol Lokasi Terkini diketuk. Layar ini sebelumnya tidak mendengarkan perubahan mesin, jadi ditambahkan listener engine (initState/dispose) supaya titik muncul begitu `refreshRealPosition` selesai.
- **Verifikasi**: analyze bersih, test 62/62. WAJIB uji di HP asli: tab Banyak Rute → ketuk Lokasi Terkini → titik biru muncul di posisi HP.

## Revisi 19 DN Maps — Notifikasi Hanya "DN Maps aktif" (oleh DN, 2026-12-05 sore; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-05 18:27: "untuk notif dn maps jangan tampilkan lokasi palsu aktif, cukup DN map aktif itu saja".

- **Perbaikan**: notifikasi persisten (KeepRunningService) kini berjudul "DN Maps aktif" saja, tanpa teks isi koordinat dan tanpa kata "lokasi palsu". Deskripsi channel ikut diubah menjadi "Notifikasi DN Maps" (berlaku untuk instalasi baru; channel lama tidak bisa diubah Android). Aksi "Berhenti" tetap ada.
- **Verifikasi**: perubahan Kotlin (tidak terjangkau flutter test) — WAJIB uji di HP asli: Mulai → notifikasi menampilkan "DN Maps aktif".

**Catatan build DN Maps Revisi 17-19 (OpenCode, HEAD `e1df56b`):** `flutter build apk --release --split-per-abi` **BERHASIL** dalam 458,8 s (log `~/tm-build-release-dnmaps-r1719b.log`), tanpa kegagalan lint (perbaikan `tools:ignore="MockLocation"` tetap ada). Arm64 disalin ke `/sdcard/Download/DN-Maps-release-arm64.apk`: 19.773.869 byte, package `com.dn.fakegps` v2.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, SHA-256 `9ed9546e5a39df5cbddb1dd4cfb327a0f1faafb6365900e26f695a6d01e114ae`. Varian lain: `app-armeabi-v7a-release.apk` 17.557.673 byte, SHA-256 `a8dd53ee882cdd1c26282ad88bcb78a564761f4f43197e8224c5f9e1a6faf38c`; `app-x86_64-release.apk` 21.009.281 byte, SHA-256 `1bacff3f73cd7f10eb5f036e12ae68cc8815efbe0ce01f3b5d5d8389360449bc`. Build ini memuat Revisi 17 (jadwal/profil bisa mengambil dari Riwayat Rute), Revisi 18 (titik biru lokasi terkini di tab Banyak Rute), dan Revisi 19 (notifikasi hanya "DN Maps aktif"). Perubahan Kotlin Revisi 19 tidak terjangkau flutter test — wajib uji di HP asli. Tidak perlu debug fallback. Init script compileSdk 37, shim qemu, dan wrapper CMake/Ninja tidak diubah. Catatan: percobaan build pertama (log `~/tm-build-release-dnmaps-r1719.log`) mati diam-diam tanpa error saat sesi tool diinterupsi; build ulang berhasil penuh.

## Revisi 20 DN Maps — Peta Default Mengikuti Lokasi Saat Ini + Pencarian Urut Terdekat (oleh DN, 2026-12-06; SELESAI dikode, build release arm64 BERHASIL oleh OpenCode)

Permintaan user 2026-12-06: "untuk tampilan default nya map lokasinya menurut lokasi saat ini, terus untuk pencarian lokasinya seperti aplikasi maps ya, pencarian nya dari yang terdekat lokasi saat ini dulu baru ke cakupan yang jauh".

- **Peta default di lokasi saat ini**: tab Lokasi tidak lagi selalu membuka di Jakarta. Setelah izin lokasi didapat, `refreshRealPosition` memusatkan peta ke posisi asli HP (zoom 16). Bila posisi datang sebelum peta siap, titik disimpan dan dipusatkan di `onMapReady`; titik cadangan Jakarta hanya dipakai kalau izin/lokasi tidak tersedia.
- **Pencarian ala aplikasi peta**: `GeocodingService.search` menerima `near` (lokasi asli), mengirim bias `viewbox` ±0,75° dengan `bounded=0` (hasil jauh tetap ikut), lalu mengurutkan hasil dari jarak terdekat ke terjauh. Daftar hasil kini menampilkan jarak (mis. "3,2 km · -6.17540, 106.82720") + keterangan "Diurutkan dari yang terdekat dengan lokasi Anda". Pencarian dari tab Lokasi, Profil, dan Jadwal semuanya meneruskan lokasi asli.
- **Verifikasi**: analyze bersih; test 65/65 (3 tes baru `geocoding_test.dart`: urutan terdekat, tanpa `near` urutan server tetap, input koordinat dihitung jaraknya tanpa memanggil server). WAJIB uji di HP asli: buka aplikasi → peta mendarat di lokasi HP; cari nama tempat → hasil terdekat muncul paling atas dengan jarak.

**Catatan build DN Maps Revisi 20 (OpenCode, HEAD `c0bcbe2`):** `flutter build apk --release --split-per-abi` **BERHASIL** dalam 440,1 s (log `~/tm-build-release-dnmaps-r20.log`), tanpa kegagalan lint (perbaikan `tools:ignore="MockLocation"` tetap ada). Arm64 disalin ke `/sdcard/Download/DN-Maps-release-arm64.apk`: 19.773.909 byte, package `com.dn.fakegps` v2.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, SHA-256 `169865cf563de59dff5ede365de0454f6a30067b97f06e1c78da29bc6edee5ff`. Varian lain: `app-armeabi-v7a-release.apk` 17.557.713 byte, SHA-256 `9b1a4f86bd46cf99a80ea06f89c84ea704d69ab2423ccf5b66e9b56e6be7306e`; `app-x86_64-release.apk` 21.074.857 byte, SHA-256 `aa33599de1410c5e293e0a09e6718024a712e330cb91e0fc1566469bc879d672`. Build ini memuat Revisi 20 (peta default mengikuti lokasi asli HP + pencarian diurutkan dari yang terdekat). Verifikasi di HP asli wajib karena perilaku lokasi bergantung izin GPS: buka aplikasi → peta mendarat di lokasi HP; cari nama tempat → hasil terdekat muncul paling atas dengan jarak. Tidak perlu debug fallback. Init script compileSdk 37, shim qemu, dan wrapper CMake/Ninja tidak diubah.

## Revisi Admin-AD — Navigasi Bawah + Kolom Kotak + Tema Fintech & Pemilih 6 Tema + Marquee (oleh DN, 2026-12-03 malam; SELESAI dikerjakan atas aba-aba user 18:49)

Dicatat dulu 18:08–18:10, lalu user berkata "siap kerjakan" (18:49) dan DN mengerjakannya. flutter analyze bersih; flutter test 23/23 (17 lama + audit kontras + shell + pemilih tema + render 6 tema).

- **Navigasi bawah (Gaya A)**: kerangka baru AdminShell — tab Beranda | Buat Kode | Riwayat | Lainnya (IndexedStack). FAB "Buat kode" hilang; layar Buat Kode dipecah menjadi tab Buat Kode (formulir + hasil; "Selesai" kembali ke formulir) dan tab Riwayat (daftar kode). Tab Lainnya: kartu akun/server + baris Tema (membuka pemilih) + Ubah server + Keluar. Masuk/bootstrap kini mendarat di AdminShell.
- **Kolom KOTAK**: konstanta AdminRadius.r = 6 diterapkan ke semua kartu, spanduk, baris, kotak Device ID, tombol, keping status, dialog, kolom isian, snackbar, contoh warna pemilih tema.
- **Tema seperti TM**: arsitektur palet meniru Revisi AI TM — enum AdminThemeChoice (6 gaya TM, nilai warna sama dengan palet TM; hijau Fintech/Pastel digelapkan sedikit demi audit), AdminColors menjadi getter runtime, MaterialApp mendengarkan adminTheme. **Bawaan: Fintech Terang.** Pilihan disimpan di secure storage (tm_admin_theme), dimuat saat bootstrap. Jaminan anti-bug sama seperti TM: **audit kontras WCAG** atas 11 pasangan warna kritis × 6 palet + uji render berasap tiap tema pada lebar 360 — semua lulus.
- **Teks berjalan**: AdminMarqueeStrip "TM DESIGN BY DN" di bawah judul Beranda (meniru MarqueeStrip TM); mengetuknya membuka pemilih tema → OK → diterapkan seketika + popup "Tema diterapkan". Pemilih tema juga tersedia di tab Lainnya.
- Build ini menggabungkan AC + AD (build AC terpisah tidak perlu lagi). Menunggu build oleh OpenCode. Fitur Kirim Excel TIDAK termasuk — tetap beku menunggu izin khusus user.

## Revisi BC (TM) — Kirim Excel Lebih Cepat + Kiriman Admin Terlindungi & Bisa Dipulihkan (oleh DN, 2026-12-03 malam; permintaan user 22:25 + 22:30)

Tes TM 105/105, analyze bersih. DB v8→v9.

- **Lebih cepat**: pemeriksaan kiriman di layar Pelanggan kini tiap **30 detik** selama aplikasi terbuka (timer khusus, terpisah dari heartbeat 2 menit) + **seketika saat aplikasi kembali ke depan** (WidgetsBindingObserver resumed) + tombol **"Periksa kiriman dari admin"** (ikon awan-unduh) di layar Riwayat Import untuk penarikan manual saat itu juga. Batas jujur tetap: TM tertutup total baru mengambil saat dibuka (tanpa push Firebase).
- **Kiriman admin terlindungi** (akar masalahnya perilaku Revisi X: deleteSourceGroup menghapus pelanggan + tagihan kelompok DAN entri Riwayat Import bernama sama): catatan Riwayat Import kini punya asal (DB v9: import_history.origin 'local'/'admin' + payload_path + mapping_json + period). deleteSourceGroup kini mengecualikan catatan origin='admin' — menghapus kelompok berkas kiriman admin di Pilih File TIDAK lagi menghapus catatannya di Riwayat Import (catatan lokal tetap seperti X).
- **Cadangan + pulihkan**: pemroses kiriman menyimpan berkas .xlsx asli di documents/admin_imports/<id-server>.xlsx + pemetaan + periode pada catatannya. Di Riwayat Import, catatan admin berlabel "Dari admin •" dan punya tombol **pulihkan (Tambahkan ke daftar file)**: impor ulang dari cadangan dengan pemetaan asli (updateDuplicates) → kelompok + data tampil lagi di Pilih File. Penghapusan SENGAJA tetap bisa: geser kiri catatan admin (atau Hapus semua) menghapus catatan + berkas cadangannya (pelanggan tidak disentuh, konsisten Revisi Z).
- Uji siklus penuh di db_source_group_test.dart (bcTests): impor dari cadangan → hapus kelompok → catatan admin bertahan (lokal hilang) → pulihkan → 2 pelanggan kembali utuh.

**Catatan build TM BB+BC (OpenCode):** release `--split-per-abi` sukses dari commit `c6a5d67` dalam 852,0 s (log `~/tm-build-release-bc.log`); arm64 disalin ke `/sdcard/Download/TM-release-arm64.apk` (34.919.501 byte, package `com.tm.customermanager` v1.0.0, targetSdk 36/compileSdk 37), SHA-256 `3a034ee1c1337385df6303d93c460d6d61a0d6aaa857b1d740f34d49d6fa9e4a`. Varian lain: `app-armeabi-v7a-release.apk` 28.605.291 byte, SHA-256 `81134ba280099eb2260be9461a92267a199e94af8bdf9e3e6965144fcb1e6040`; `app-x86_64-release.apk` 36.775.406 byte, SHA-256 `f0bc0093576cef505515e75ffbff34a87e67fec0102aa64af30247f090c76c00`. `aapt2 dump permissions` menunjukkan `android.permission.INTERNET` (izin Bluetooth/lokasi tetap seperti build TM sebelumnya). Kode, pubspec, dan penandatanganan TIDAK diubah; init script compileSdk 37, shim qemu `gen_snapshot`, serta wrapper CMake/Ninja tidak disentuh.

## Revisi BB (TM) + Perbaikan Fungsi Fetch Kirim Excel (oleh DN, 2026-12-03 malam)

- **Bug fetch DITEMUKAN + DIPERBAIKI LIVE (22:15)**: fungsi tm_fetch_pending_imports versi pertama memuat kesalahan SQL di agregasi (`jsonb_agg(x ORDER BY x.created_at)` — notasi kolom pada jsonb; plpgsql tidak memvalidasi isi fungsi saat CREATE, jadi lolos pg_proc tetapi MELEDAK setiap dipanggil → TM selalu menerima galat dan kiriman tidak pernah terambil walau perangkat tujuan online + heartbeat sehat). Diperbaiki via CREATE OR REPLACE (agregasi memakai alias subquery s.x / s.created_at) + NOTIFY reload. Tanpa build ulang aplikasi.
- **Revisi BB — model Android terlapor** (permintaan user 22:15: daftar perangkat kebanyakan "Perangkat Android" tanpa model/nama sehingga takut salah kirim): backend LIVE — RPC baru `tm_set_device_model(p_device_id, p_token, p_device_model)` bergerbang token (pola digest heartbeat), memperbarui tm_devices.device_model (maks 80 char, hanya bila berubah). TM: ActivationService membaca model via device_info_plus (label "OPPO CPH2631" / "Samsung SM-A155F" — buildDeviceModelLabel) dan melaporkannya sekali setelah heartbeat sukses (penanda secure storage plncm.activation.model_sent; terkirim ulang hanya bila model berubah). TM Admin TIDAK berubah — daftar/detail sudah menampilkan device_model bila ada (baris "Diar • OPPO CPH2631" adalah buktinya). Baris lama terisi sendiri begitu TM penggunanya diperbarui ke BB + dibuka. Tes TM 104/104.
- Catatan uji Kirim Excel perdana (user, 22:07–22:13): 3 kiriman tercatat di server (Buku (32) Rbm aking New.xlsx → 8CC25578…; RBM 1 bln yogi.xlsx ×2 → 7F43D2246…); daftar Kiriman Excel di Admin tampil setelah muat ulang; perangkat 7F43D2246 online + heartbeat tiap ±2 menit.

## Fitur Kirim Excel — DIBANGUN: Revisi Admin-AE + TM BA + Backend Live (oleh DN, 2026-12-03 malam; izin user 20:08 "sekarang coba build")

Status: SELESAI dikode + backend LIVE + tes lulus (TM 103/103, Admin 29/29, analyze bersih keduanya). Build OpenCode **TM Admin (Revisi Admin-AE) BERHASIL** dari commit `9cd0311` (log `~/tm-build-release-admin6.log`, 534,8 s); **TM (Revisi BA) juga BERHASIL** dari commit `d513b18` (log `~/tm-build-release-ba.log`, 543,4 s). Penyimpangan teknis dari skema awal (lebih sederhana, sama amannya): **tanpa bucket Storage** — isi berkas disimpan sebagai base64 di kolom `file_b64` tabel tm_imports (berkas RBM ±100 KB; RPC fetch mengembalikan isinya langsung, jadi tidak perlu URL bertanda tangan). Batas kirim 2 MB di aplikasi admin.

**Catatan build Admin-AE (OpenCode):** release `--split-per-abi` sukses; arm64 disalin ke `/sdcard/Download/TM-Admin-release-arm64.apk` (19.591.296 byte, package `com.tm.tmadminbaru` v1.0.0, minSdk 24/targetSdk 36/compileSdk 37), SHA-256 `94c14a56053a7520758d134910fb38699c78cb108582800a0b90530f8ea8ae0a`. Varian lain: `app-armeabi-v7a-release.apk` 17.375.094 byte, SHA-256 `9c4d15059941991b5820fc21f7f0386c6449fbfc26dfd27c0e4f41f8f847100f`; `app-x86_64-release.apk` 20.892.243 byte, SHA-256 `5437f16e51bfbaa4493f11b1e5b9af5a28db1d81c942d2442e25c67450e242e1`. `aapt2 dump permissions` tetap menunjukkan `android.permission.INTERNET`. Kode, pubspec, dan penandatanganan TIDAK diubah; init script compileSdk 37, shim qemu `gen_snapshot`, serta wrapper CMake/Ninja tidak disentuh.

**Catatan build TM BA (OpenCode):** release `--split-per-abi` sukses dari HEAD `d513b18` (kode aplikasi identik dengan `9cd0311`; commit `d513b18` hanya menambah catatan `STATUS.md`); arm64 disalin ke `/sdcard/Download/TM-release-arm64.apk` (34.853.877 byte, package `com.tm.customermanager` v1.0.0, targetSdk 36/compileSdk 37), SHA-256 `f838025747be16bc1c535f106aa4388982a787201c31b1b52eb34ffd6ee8abc8`. Varian lain: `app-armeabi-v7a-release.apk` 28.572.435 byte, SHA-256 `d0c169dc1f1424276f26c97a24d646a4bba21a1144544bc374cbb8f574916131`; `app-x86_64-release.apk` 36.775.318 byte, SHA-256 `5065d912d0ea4aea9634b49b0349490c65c9e82fb5aca5de441ee017a34dd605`. `aapt2 dump permissions` menunjukkan `android.permission.INTERNET` (serta izin Bluetooth/lokasi seperti build TM sebelumnya). Kode, pubspec, dan penandatanganan TIDAK diubah; init script compileSdk 37, shim qemu `gen_snapshot`, serta wrapper CMake/Ninja tidak disentuh.

- **Backend (LIVE 20:12, via SQL Editor oleh DN dengan izin user)**: tabel `tm_imports` (id, device_id, file_name, file_b64, mapping jsonb, period, status pending/delivered/failed, result, created_at, ack_at) + RLS policy `tm_imports_admin_all` (semua operasi hanya admin tm_is_admin()) + 2 RPC SECURITY DEFINER bergerbang token perangkat (pola digest sha256 tm_heartbeat): `tm_fetch_pending_imports` (maks 5 kiriman pending, hanya untuk perangkat aktif) dan `tm_ack_import` (delivered/failed + hasil; hanya baris pending milik perangkat itu). Terverifikasi ada di pg_tables/pg_proc; fungsi TIDAK pernah dipanggil selama penyiapan.
- **TM Admin (Revisi Admin-AE)**: tombol "Kirim Excel ke perangkat ini" di Detail Perangkat → SendExcelScreen: pilih .xlsx (file_picker, maks 2 MB) → baca kepala di isolate latar (compute; decodeExcelGrids disalin persis dari TM) → pemetaan otomatis kepala standar PLN (aturan _matchesField TM disalin ke lib/excel_import.dart) dan BISA diubah per kolom (dropdown) → pilih bulan tagihan → Kirim (insert tm_imports). Layar "Kiriman Excel" di tab Lainnya: status Menunggu/Terkirim/Gagal + ringkasan hasil dari TM tujuan. Demo mode didukung penuh.
- **TM (Revisi BA)**: lib/admin_import.dart — AdminImportProcessor dipanggil saat aplikasi dibuka + tiap detak heartbeat: ambil kiriman pending → base64 → decode di isolate (decodeExcelGrids AX) → bangun baris dari PEMETAAN ADMIN persis (buildAdminImportRows meniru _parseRows: nama+idpel wajib, tarif/daya pecah '/', jumlah digit saja, periode dari admin; ada pencarian baris kepala cadangan bila indeks meleset) → AppDb.importBatch SATU transaksi (AW) dengan updateDuplicates=true, nama berkas asli sebagai sourceFile → catat di Riwayat Import → snackbar sekali tampil "Data baru dari admin: …" di layar Pelanggan → ack delivered + ringkasan; kegagalan → ack failed + alasan. Keputusan terbuka lama terjawab oleh desain ini: impor OTOMATIS penuh (pemetaan dari admin; tidak ada ketuk konfirmasi di TM) dan impor lokal TM tetap seperti biasa.
- Uji: TM test/admin_import_test.dart (3 uji uraian murni); Admin +6 uji (pemetaan otomatis, cari kepala, demo kirim→daftar, label status, render 2 layar baru) + perbaikan uji AC (gulir ke tombol Hapus karena detail bertambah panjang).

## Rencana Fitur — Kirim/Inject Excel dari TM Admin ke TM (skema oleh DN, 2026-12-03 malam; diminta user 18:11) — SUDAH DIBANGUN, lihat bagian Admin-AE/BA di atas

Status: SUDAH DIBANGUN 2026-12-03 malam (Admin-AE + TM BA + backend live) — bagian ini dipertahankan sebagai catatan skema awal; implementasi final memakai base64 di tabel (tanpa bucket Storage).

- **Backend (Supabase)**: (1) bucket Storage privat `tm-imports` untuk berkas .xlsx; (2) tabel `tm_imports` (id, device_id tujuan, file_name nama Excel asli, storage_path, status pending/delivered/failed, created_at, ack_at, pesan hasil dari TM); (3) RLS: tulis hanya admin (tm_is_admin()); (4) dua RPC SECURITY DEFINER bergerbang TOKEN perangkat (pola tm_heartbeat): `tm_fetch_pending_imports` (mengembalikan URL unduh bertanda tangan berumur pendek + id + nama berkas) dan `tm_ack_import` (menandai delivered/failed + ringkasan hasil impor).
- **TM Admin**: aksi "Kirim Excel" dari Detail Perangkat (pilih berkas .xlsx dari HP → unggah ke Storage + sisipkan baris tm_imports status pending) + daftar status kiriman (Menunggu / Terkirim ✓ / Gagal + alasan) di layar Riwayat/Lainnya.
- **TM (aplikasi pengguna)**: saat heartbeat (2 menit) / aplikasi dibuka, TM menanyakan kiriman pending miliknya → unduh .xlsx → jalankan lewat PIPELINE IMPOR YANG SUDAH ADA (berkas muncul di Pilih File dengan nama Excel aslinya, persis impor lokal) → lapor balik lewat tm_ack_import. Idempoten: tiap id kiriman diproses tepat satu kali (TM menyimpan id yang sudah diproses).
- **Keamanan**: bucket privat; hanya admin bisa mengunggah; TM hanya bisa mengambil kiriman untuk Device ID-nya sendiri (token aktivasi yang sudah ada); URL unduh kedaluwarsa dalam menit; hanya .xlsx, batas ±5 MB.
- **Keputusan user yang masih terbuka**: (a) impor di sisi TM otomatis penuh vs ada ketuk konfirmasi dulu di TM (usul DN: pemberitahuan "Ada kiriman data dari admin" + satu ketuk proses, pemetaan kolom otomatis standar, layar pemetaan hanya bila kepala kolom berbeda); (b) impor Excel lokal di TM tetap boleh untuk pengguna akhir, atau dimatikan menjadi khusus admin; (c) satu berkas per kirim atau antrean banyak berkas (skema mendukung antrean).

## Revisi Admin-AC — Daftar Minimalis + Hapus Perangkat (oleh DN, 2026-12-03 malam)

Permintaan user 2026-12-03 17:57: (1) tampilan daftar pengguna/perangkat dibuat minimalis; (2) fungsi hapus user; (3) tema tetap Midnight Neon seperti TM. flutter analyze bersih; flutter test 17/17 (15 lama + hapus demo + widget daftar→detail).

- **Backend**: fungsi server BARU `admin_delete_device(p_device_id)` dibuat DN lewat SQL Editor dashboard Supabase atas izin user (gerbang tm_is_admin, menghapus baris tm_devices + riwayat tm_activation_codes perangkat itu, 'Perangkat tidak ditemukan' bila tidak ada; NOTIFY reload schema; terverifikasi ada di pg_proc; fungsi TIDAK pernah dipanggil selama pembuatan — tidak ada data terhapus). Backend kini punya 7 fungsi SECURITY DEFINER.
- **Daftar minimalis**: kartu perangkat lengkap diganti baris ringkas (titik status + nama + satu baris model • terakhir aktif • versi + lencana status + chevron). Semua rincian (kotak Device ID + salin, lokasi + Maps, versi, terdaftar) dan aksi (Ubah nama, Kunci) pindah ke layar baru **Detail Perangkat**.
- **Hapus perangkat**: tombol "Hapus perangkat" di zona bahaya layar detail + geser kiri pada baris daftar; keduanya lewat dialog konfirmasi yang menjelaskan akibatnya (permanen, TM pengguna nonaktif), lalu RPC admin_delete_device; baris hanya hilang setelah server mengonfirmasi.
- Build ini sekaligus membawa Revisi Admin-AB (batas waktu 20 detik) yang build-nya ditunda user 17:52. Menunggu build oleh OpenCode.

## Revisi Admin-AB — Batas Waktu Panggilan Server (oleh DN, 2026-12-03 sore)

Laporan user 2026-12-03 17:41 (build Admin-AA sudah terpasang): menekan Masuk membuat tombol berputar lama tanpa hasil; bilah status HP menunjukkan 0 B/s — jaringan menggantung. Perbaikan izin AA terbukti bekerja (tidak lagi gagal seketika), tetapi panggilan http DN tidak punya batas waktu sehingga putaran bisa selamanya. Kini semua panggilan SupabaseAdminApi dibatasi 20 detik (TimeoutException → pesan ramah "Server terlalu lama menjawab…"). flutter analyze bersih; flutter test 15/15. Menunggu build ulang oleh OpenCode; build AA sendiri tetap bisa masuk begitu jaringan normal.

## Revisi Admin-AA — Izin Internet Hilang di Build Release (oleh DN, 2026-12-03 sore)

Uji langsung user 2026-12-03 16:39–16:51: TM Admin v1 terpasang dan penyiapan server tersimpan, tetapi masuk selalu gagal "Failed host lookup: knydukyocpwqeuobudzv.supabase.co" — padahal peramban + TM lama di HP yang sama menjangkau server dengan baik, dan kata sandi admin berhasil direset lewat email pemulihan Supabase (dikirim dari dashboard oleh browser DN atas izin user). **Akar masalah (kesalahan DN)**: manifes utama tm_admin_app TIDAK menyatakan izin INTERNET — di TM izin itu ikut terbawa manifes plugin (permission_handler dkk.), sedangkan TM Admin tidak memakai plugin semacam itu, jadi build release-nya tidak bisa menjangkau jaringan sama sekali. flutter analyze bersih; flutter test 15/15 (14 + uji regresi manifes).

- **AA-1**: `android.permission.INTERNET` dinyatakan eksplisit di manifes utama tm_admin_app + uji regresi yang membaca manifes dan memastikan izin itu ada.
- **AA-2**: galat jaringan di SupabaseAdminApi kini dibungkus menjadi pesan ramah "Tidak dapat terhubung ke server. Periksa koneksi internet lalu coba lagi." — bukan teks ClientException mentah yang membingungkan user di tangkapan layarnya.
- Menunggu build ulang TM Admin oleh OpenCode; setelah itu masuk admin diuji lagi (daftar perangkat tampil), lalu uji end-to-end buat kode.

## TM Admin v1 — Rebuild Selesai (oleh DN, 2026-12-03 sore)

Keputusan user 2026-12-03 15:52: tema disamakan dengan TM (Midnight Neon); dua tangkapan layar aplikasi lama dikirim user sebagai acuan utama (tersimpan di ~/workspace/tm-admin/referensi-ui/): layar utama = dasbor (kepala + kartu ringkasan Perangkat/Online/Offline + spanduk info hijau + kartu perangkat lengkap: chip status, kotak Device ID salin, baris terakhir aktif/lokasi/versi, aksi Ubah nama + Kunci di kartu, tombol melayang "Buat kode"); layar Buat Kode Aktivasi = spanduk petunjuk + kartu formulir (Device ID ikon sidik jari + tempel, masa berlaku DROPDOWN bawaan 72 jam, tombol hijau "Buat Kode") + Riwayat kode DI LAYAR YANG SAMA (chip "Terpakai"). User memberi tahu tampilan menu akan banyak direvisi setelah ini — v1 dibuat setia acuan dulu. flutter analyze bersih; flutter test 14/14.

- **Proyek**: `tm_admin_app/` di repo yang sama; paket **com.tm.tmadminbaru** (berdampingan dengan admin lama); nama tampil "TM Admin"; ikon cincin ganda cyan + TM/ADMIN di atas navy; font Inter; lokalisasi id_ID.
- **Backend**: http polos ke proyek Supabase yang sama — Auth email+kata sandi (POST /auth/v1/token), gerbang admin = baris tm_admins milik sendiri (RLS self-select), baca tm_devices/tm_activation_codes lewat PostgREST, tulis lewat RPC admin_create_activation_code (balikan {id, code, device_id, expires_at} — kode polos satu kali) / admin_rename_device / admin_lock_device. Pesan galat server diteruskan apa adanya.
- **Layar**: Penyiapan server (isian awal = proyek TM; peringatan service_role; tempel dari clipboard) → Masuk (ingat saya = sesi token tersimpan; tautan Ubah server; mode demo admin@tm.local/admin123 dengan data contoh) → Dasbor (online = terlihat < 5 menit, sesuai acuan: 4 menit Online, 5 menit Offline; lokasi membuka Google Maps) → Buat Kode + hasil kode satu kali (Salin kode/Salin detail) + riwayat sehalaman → Keluar.
- **Menunggu**: build release oleh OpenCode (berkas TM-Admin-release-arm64.apk), lalu uji langsung: masuk dengan akun admin user, dan uji end-to-end kode dari Admin baru mengaktifkan TM — termasuk alur perangkat benar-benar baru (device harus sudah ada di tm_devices sebelum kode dibuat; bagaimana baris pertamanya terbentuk diverifikasi di uji ini).

## Revisi AZ — Cetak Epson Selalu ke Tengah (oleh DN, 2026-12-03 sore)

Laporan user 2026-12-03 15:28: pada printer merk Epson hasil cetak tidak sejajar — selalu ke tengah. flutter analyze bersih; flutter test 100/100 (99 + AZ 1; uji AV disesuaikan).

- **AZ — rata kiri ditegaskan lewat perintah**: muatan cetak AV diawali ESC @ (inisialisasi), tetapi sebagian printer — dilaporkan pada Epson — keadaan perataannya rata tengah (bawaan atau sisa aplikasi lain) dan ESC @ saja tidak selalu mengembalikannya ke kiri. Kini `buildReceiptPrintBytes` menyisipkan **ESC a 0 (rata kiri)** tepat setelah ESC @, sebelum perintah font/ukuran/jarak baris — semua printer dipaksa mulai dari rata kiri yang sama. Perintah ini tidak berpengaruh pada printer yang sudah rata kiri. Bila sesudah ini masih ada printer yang menyimpang, langkah terakhir tetap cetak raster (gambar) seperti dicatat di AV.

## Revisi AX+AY — Baca Excel di Latar + Pilih Bluetooth Ringan (oleh DN, 2026-12-03 sore)

Laporan user 2026-12-03 15:02: Yogi SUDAH memakai APK terbaru (AV+AW) dan MASIH FC — tepat setelah memilih berkas Excel, saat loading, sebelum layar pemetaan; berkas kecil lancar. Ditambah keluhan pemilih perangkat Bluetooth terasa lama loadingnya, dan tuntutan umum user: aplikasi harus ringan untuk HP spek rendah-menengah. flutter analyze bersih; flutter test 99/99 (98 + AX 1).

- **AX — akar FC import ditemukan & diperbaiki**: dengan fase penulisan sudah dibetulkan AW dan berkas terbukti bersih, titik bekunya adalah fase MEMBACA: `Excel.decodeBytes` + urai baris berjalan sinkron di isolate utama; pada berkas ribuan baris di HP lemah, UI membeku lama sampai Android menutup paksa aplikasi (berkas kecil lolos karena bacanya sekejap). Kini penguraian berjalan di isolate latar lewat `compute` (`decodeExcelGrids` di import_screen.dart) dan hasilnya KISI TEKS per sheet (string saja — jauh lebih ringan daripada objek workbook yang dulu dipertahankan selama layar import terbuka; ganti sheet/baris header kini mengolah kisi, sekejap). Kartu berkas menampilkan "Membaca berkas…" dengan indikator selama dibaca, berkas banyak diproses satu per satu, dan tombol Import menunggu sampai semua berkas selesai dibaca.
- **AY — pilih perangkat Bluetooth ringan**: daftar perangkat terpasang tampil seketika seperti sebelumnya, tetapi indikator memutar pada tombol kini HANYA menyala selama daftar terpasang dibaca (sekejap); pemindaian perangkat baru berjalan di latar dengan keterangan kecil "Memindai perangkat baru di sekitar…", daftar tetap bisa dipilih selama memindai, dan pemindaian berhenti sendiri setelah 15 detik (Timer; juga berhenti saat dialog ditutup). Dulu indikator ikut berputar selama seluruh pemindaian (belasan detik) sehingga terasa loading lama walau daftarnya sudah tampil.

## Revisi AV+AW — Cetak Baku Semua Printer + Import Data Besar (oleh DN, 2026-12-03 siang)

Lanjutan laporan user 2026-12-03 14:18–14:26: struk di printer orang lain tidak sejajar (di RPP02N user rapi) + permintaan "buat semua hasil printer mengikuti arahan template" dan "data mampu menampung banyak data Excel". flutter analyze bersih; flutter test 98/98 (95 + AV 2 + AW 1).

- **AV — cetak mengikuti template di semua printer**: AQ memformat baris di aplikasi, tetapi printer masih bisa menyimpang bila keadaan font/ukuran/jarak barisnya tertinggal beda (bawaan pabrik atau aplikasi lain). Kini `PrinterService.printText` mengirim `buildReceiptPrintBytes` (receipt.dart): perintah penyiapan ESC/POS di depan teks — ESC @ (inisialisasi), ESC M 0 (Font A), GS ! 0 (ukuran normal), ESC 2 (jarak baris bawaan) — memaksa semua printer ke keadaan baku yang sama sebelum mencetak teks terformat AQ. Ditambah `sanitizeReceiptText` di dalam formatReceiptForPrint: aksara non-ASCII dipetakan (–—→-, kutip lengkung→lurus, …→..., •→-, NBSP→spasi, lainnya→?) karena tabel aksara printer bisa mencetaknya sebagai aksara asing penggeser baris. Uji cetak di Pengaturan Printer melewati jalur yang sama. Bila masih ada printer yang menyimpang setelah ini, langkah terakhir yang tersisa adalah cetak raster (gambar) — belum dikerjakan, menunggu bukti lapangan.
- **AW — import kuat untuk data besar**: kasus FC import berkas yogi (1.268 baris) di HP teman — berkasnya terbukti bersih (terdekode sempurna memakai paket excel aplikasi dalam tes selidik) dan error baca sudah tertangkap sebagai pesan, jadi titik rapuhnya adalah fase PENULISAN lama: ±3 transaksi DB terpisah per baris (ribuan transaksi kecil, lambat di penyimpanan lambat) TANPA penanganan error di _runImport. Kini: `AppDb.importBatch` menulis satu berkas dalam SATU transaksi (semantik per baris sama persis: lewati/perbarui duplikat, kolom kosong tidak menghapus data lama, RPTAG membentuk tagihan, penanda sumber diperbarui), dan _runImport dibungkus try/catch — kegagalan menjadi pesan jelas + anjuran melanjutkan dengan "Lewati duplikat", bukan FC/putar selamanya. Satu berkas kini berhasil utuh atau tidak sama sekali.

## Revisi AP–AU — Batch Siang: Detail, Cetak Rapi, Rekap, Grafik Harian, Gaya Catatan, Bagikan Struk (oleh DN, 2026-12-03 siang)

Permintaan user 2026-12-03 12:43–13:15 (dicatat dulu, lalu "buatkan perintahnya" + satu pertanyaan fitur Admin + "tambahan terakhir" AU). flutter analyze bersih (0 error/warning); flutter test 95/95 lulus (88 lama + 7 baru/ubahan bersih: AQ +1, AP +1, AS +3, AU +1, AT 2→3).

- **AP — Detail Pelanggan**: nilai kolom (ID/KDDK/Tarif/Daya/Alamat) 17px w500, label 12.5 w600 berjarak huruf, nama tetap paling besar (21px), pemisah baris tipis antarbaris, kartu lebih lega (padding 18, avatar 56).
- **AQ — Cetak sejajar**: akar masalah = teks struk dikirim mentah; printer membungkus baris menurut lebar font bawaannya (patah di tengah token, tidak sama dengan template/pratinjau). Kini `formatReceiptForPrint(teks, mm)` di receipt.dart memformat di aplikasi: 58mm = 32 karakter, 80mm = 48; bungkus per kata, token lebih panjang dari selebar kertas dipotong keras, indentasi baris pertama dipertahankan. Pratinjau (ReceiptPaper) menampilkan teks terformat yang sama dan cetak mengirim teks yang sama — pratinjau == hasil cetak. Mengikuti tombol lebar kertas 58/80 yang dipilih. Teks tersimpan di DB tetap mentah.
- **AR — Cari Dokumen tab Detail**: tab Dokumen (daftar dokumen + geser-hapus AB + Hapus semua) DIHAPUS dari layar ini, diganti tab **Detail**: rekap tanggal terpilih (tanggal yang sama dengan tab Status) — kartu Total Kunjungan + 3 kartu angka (Sudah dikunjungi merah, Janji bayar amber, Lunas hijau) + batang proporsi. Data dokumen TIDAK dihapus — dokumen tetap dibuat dari Rincian Tagihan dan dibuka kembali lewat Riwayat Cetak (AS). Dialog hapus dokumen AB dipertahankan sebagai pembantu (masih diuji).
- **AS — Riwayat Cetak**: (1) isian daftar cetak (layar hari/bulan) bisa DITAPUK → membuka Rincian Tagihan dari nomor DOK-nya; dokumen hilang → pesan pemberitahuan. (2) Grafik pada layar Riwayat Cetak kini bisa dipilih **Per hari** (bawaan; batang per tanggal bulan berjalan, hari ini amber, ketuk batang membuka rincian hari itu) atau **Per bulan** (grafik lama). Judul layar hari selain hari ini menjadi "Dicetak <tanggal>".
- **AT — Catatan gaya menyeluruh**: bilah editor menjadi pengalih gaya seluruh catatan **Bebas | Ceklis | Nomor** (tombol "Teks" AJ dihilangkan, digantikan Bebas). Menulis baris polos di Bebas lalu memilih Ceklis mengubah SEMUA baris menjadi daftar centang berfungsi (status [x] dipertahankan); Nomor mengubah semua menjadi daftar bernomor; Bebas mengembalikan teks utuh. **Tombol Salin** (ikon salin di baris aksi editor) menyalin judul + isi dalam bentuk teks gaya berjalan ke clipboard. Penyimpanan tetap teks berpenanda, tanpa migrasi DB.
- **AU — Bagikan struk**: tombol bagikan (ikon share) di samping tombol Cetak Struk pada Rincian Tagihan → pilihan "Bagikan sebagai gambar" (PNG tangkapan pratinjau kertas, pixelRatio 3) atau "Bagikan sebagai teks" (isi struk terformat selebar kertas) lewat lembar berbagi Android (WhatsApp dsb.). Struk dirender ulang dulu seperti saat mencetak (tanggal/jam mutakhir).

## Revisi AO — Cari Dokumen: Dua Tab + Kalender Tanggal + Kartu Ringkas (oleh DN, 2026-12-03 siang)

Permintaan user dari tangkapan layar build AL+AM terpasang (13 kunjungan hari ini tampil benar dengan keterangan Excel 'DORI 3 BLN Desember.xlsx'): (1) bagian tanggal dibuat pilihannya seperti kalender — tanggal sekarang hasil kunjungannya terlihat, tanggal sebelumnya juga; (2) tampilan pelanggan jangan banyak menyusun ke bawah; (3) jangan buat dokumen rincian tagihan di bawahnya.

- **Dua tab terpisah**: SegmentedButton di bawah kolom cari — **Status Kunjungan | Dokumen**. Dokumen rincian tagihan pindah ke tabnya sendiri (geser-hapus AB tetap; tombol 'Hapus semua' kini hanya tampil di tab Dokumen). Keadaan kosong per tab.
- **Pemilih tanggal kalender**: baris tanggal di tab status — panah ‹ › berpindah hari (› nonaktif di hari ini), ketuk tanggal membuka showDatePicker (Bahasa Indonesia, 2020…hari ini). Yang tampil HANYA kunjungan tanggal terpilih (bawaan: hari ini), dengan hitungan '• N kunjungan' di baris yang sama. Kepala kelompok per hari AM digantikan mekanisme ini.
- **Kartu ringkas**: avatar 40→34, margin/padding dikecilkan, info digabung — nama + jam di baris pertama; label status + '• ID: … • nama Excel' sebaris (ellipsis) di baris kedua. Tinggi kartu turun ±sepertiga.
- Tes: 88/88 lulus (termasuk widget AO: bawaan hanya hari ini, panah kiri menampilkan kemarin, tab Dokumen bersih dari kartu kunjungan; tes AM disesuaikan ke kartu ringkas + catatan bertanggal hari berjalan), analyze 0 error/0 warning.

## Revisi AN — Editor Catatan: Mode Teks Bebas (oleh DN, 2026-12-03 siang)

Keluhan user: daftar penagihan yang DN kirim sebagai teks ditempel ke Catatan Baru malah menyambung per baris ('65.658[ ] SAMIN B MAIL — Rp41.649' dalam satu kolom) — kolom baris tunggal editor AJ membuang karakter baris-baru pada papan ketik Android, jadi tempelan banyak baris rusak. Minta user: kolom catatan jangan dibuat terpisah.

- Tombol **Bebas** di bilah format editor Catatan → seluruh isi menjadi SATU kolom teks utuh (multiline, expands) berisi teks catatan apa adanya (penanda [x]/[ ] tampil sebagai teks). Tempelan dari WhatsApp/aplikasi lain masuk persis.
- Tombol **Mode Baris** menguraikan teks bebas kembali menjadi baris-baris AJ (parseNoteBody): penanda [x]/[ ] dan 'N. ' dikenali — tempelan format ceklis berubah menjadi kotak centang sungguhan.
- Simpan bekerja dari kedua mode (mode bebas: teks disimpan apa adanya); _bodyText/_isEmpty sadar mode. Tanpa migrasi DB.
- Tes: 87/87 saat AN selesai (widget: tempel utuh di mode Bebas → kembali ke baris menjadi 2 Checkbox dengan status centang benar; simpan dari mode Bebas menyimpan teks persis).

## Revisi AM — Rekaman Status: Keterangan Excel, Saring Status, Per Hari, Jam Janji (oleh DN, 2026-12-03 siang)

Permintaan user dari tangkapan layar Cari Dokumen (build AK terpasang, 2 catatan tampil benar): (1) semua kartu status diberi keterangan berkas Excel asal pelanggan (tergantung nama Excel yang diimpor); (2) tombol filter menurut status (sudah dikunjungi / janji bayar / lunas); (3) kolom kunjungan per hari; lalu tambahan: (4) janji bayar memakai tanggal + JAM, bukan tanggal saja.

- **Keterangan Excel (DB v8)**: VisitRecord.sourceFile = potret `customers.source_file` saat status dicatat (kolom visit_status.source_file, migrasi v7). Catatan lama tanpa potret dilengkapi saat tampil dari AppDb.customerSourceByIdpel() (peta idpel→source_file). Kartu catatan menampilkan ikon tabel + nama berkas ('' → 'Import awal').
- **Tombol saring**: ChoiceChip Semua / Sudah dikunjungi / Janji bayar / Lunas di bawah kepala seksi status — menyaring seksi catatan saja (dokumen tidak ikut); keadaan kosong berfilter diberi teks penjelas.
- **Kunjungan per hari**: catatan dikelompokkan per tanggal dicatat (groupVisitRecordsByDay di models.dart) dengan kepala hari 'Hari ini • Kamis, 3 Desember 2026 • 2 kunjungan' (visitDayLabel: awalan Hari ini/Kemarin, nama hari Indonesia).
- **Jam janji bayar**: setelah pemilih tanggal, alur geser-kanan membuka showTimePicker (Batal di langkah jam = batal seluruhnya, tidak dicatat). Kolom visit_status.promise_time (migrasi v8 — dipisah dari v7 karena definisi v7 sempat berubah selama pengembangan; HP user naik v6→v8 menjalankan kedua langkah). Label menjadi 'Janji bayar: 7 Desember 2026, 14.30'; catatan lama tanpa jam tetap tampil tanggal saja.
- Tes: 85/85 lulus (kelompok/label hari, potret sumber, label jam, widget Cari Dokumen: saring Lunas menyembunyikan catatan janji + keterangan Excel tampil; catatan pengujian: layar yang _load-nya berantai banyak query harus di-pump di dalam runAsync agar I/O ffi selesai), analyze 0 error/0 warning.

## Revisi AL — Kalender & Widget Material Berbahasa Indonesia (oleh DN, 2026-12-03 pagi)

Keluhan user dari tangkapan layar pemilih tanggal janji bayar (build AK sudah terpasang): kepala kalender masih Inggris ("Sun, Dec 6", "December 2026"). Akar masalah: MaterialApp belum punya lokalisasi Indonesia, jadi widget Material memakai bawaan Inggris.

- pubspec: tambah `flutter_localizations` (sdk: flutter).
- main.dart: konstanta `tmLocale` = Locale('id', 'ID'), `tmSupportedLocales`, `tmLocalizationsDelegates` (Material/Widgets/Cupertino) dipasang ke MaterialApp — locale DIPATOK Indonesia agar tampil Indonesia di HP mana pun, bukan mengikuti bahasa sistem. Efeknya menyeluruh: kalender (nama hari/bulan Indonesia, mis. "Min, 6 Des", "Desember 2026"), dialog, dan teks Material lain ikut berbahasa Indonesia.
- Tes: 81/81 lulus, termasuk tes widget yang membuka showDatePicker dengan konfigurasi terkirim dan memeriksa "Desember 2026" tampil dan "December 2026" tidak; analyze 0 error/0 warning.

## Revisi AK — Status Kunjungan/Pembayaran: Geser Kanan Kartu Pelanggan (oleh DN, 2026-12-03 pagi)

Fitur user 2026-12-03: pelanggan digeser ke KANAN → popup status; pilihan Janji bayar membuka pemilih tanggal janji bayar; kartu pelanggan berubah warna (merah bila sudah dikunjungi/janji bayar, hijau bila lunas); semua hasil pilihan terekam di menu Cari Dokumen dan bisa dihapus di sana dengan geser.

- **Popup 3 pilihan** (membaca "dua pilihan" user sebagai dua kelompok hasil — belum lunas vs lunas — karena Janji bayar butuh tanggal sendiri): Sudah dikunjungi / Janji bayar / Lunas; bila pelanggan sudah berstatus, ada pilihan tambahan "Hapus status terakhir" (status mundur ke catatan sebelumnya). Janji bayar → showDatePicker (hari ini s.d. +365 hari, awal +3 hari); batal memilih tanggal = tidak dicatat apa pun.
- **Data (DB v6)**: tabel baru `visit_status` (id, customer_key = idpel UNIQUE pelanggan, customer_name potret, status 'dikunjungi'/'janji'/'lunas', promise_date, created_at); onUpgrade <6 membuatnya; deleteAllData ikut membersihkan. AppDb: insertVisitStatus/visitStatuses/latestVisitStatusByCustomer (terbaru per idpel)/deleteVisitStatus. Model VisitRecord + visitStatusLabel + formatDateId (tanggal Indonesia) di models.dart. Menghapus pelanggan TIDAK menghapus catatan statusnya (konsisten dokumen/print_log Revisi K).
- **Kartu Pelanggan**: Dismissible kini dua arah — kanan = latar aksen "Status" (confirmDismiss menjalankan popup lalu mengembalikan false, baris tak pernah terlepas), kiri = hapus seperti sebelumnya. Warna kartu dari TmColors baru: statusUnpaidBg (= dangerBg tema, merah lembut) / statusPaidBg (hijau tema 18% di atas warna kartu — teks tetap terbaca di semua tema, sejalan audit AI). Baris label status di bawah baris ID (ikon + label; janji menyertakan tanggalnya) agar dua status merah bisa dibedakan. Snackbar konfirmasi menyebut catatan masuk Cari Dokumen.
- **Cari Dokumen**: seksi baru "STATUS KUNJUNGAN & PEMBAYARAN" di atas dokumen (tersaring ikut kolom pencarian menurut nama/idpel): kartu catatan (avatar inisial, nama, label status berwarna, ID + waktu dicatat), geser kiri = hapus dengan dialog yang menjelaskan status pelanggan akan mengikuti catatan sebelumnya/hilang. Kepala "DOKUMEN RINCIAN TAGIHAN" tampil bila kedua seksi ada. Pulang dari Cari Dokumen, daftar Pelanggan sudah memuat ulang (pola _open lama) jadi warna kartu langsung menyesuaikan.
- Tes: 80/80 lulus (label/tanggal, DB terbaru-per-pelanggan + hapus-mundur + deleteAllData, popup mengembalikan pilihan), analyze 0 error/0 warning.

## Revisi AJ — Editor Catatan: Format Ceklis & Daftar Bernomor (oleh DN, 2026-12-03 pagi)

Permintaan user (dengan tangkapan layar editor Catatan di tema Fintech Terang — build AF+AG+AI sudah terpasang): isi catatan bisa berformat kolom ceklis (yang dicentang tampil dicoret) dan format list dengan nomor urut di sampingnya.

- **Model tanpa migrasi DB**: isi tetap satu kolom teks berpenanda — "[ ] " ceklis belum, "[x] " ceklis selesai, "N. " daftar bernomor, selain itu teks biasa. Helper murni di models.dart: `parseNoteBody` (urai), `serializeNoteBody` (rangkai + nomor urut ditulis ulang 1,2,3 per kelompok berurutan), `noteLineDisplayText` (penanda ceklis dibuang untuk judul/cuplikan daftar catatan; nomor dipertahankan). Ekspor .txt memakai teks tersimpan apa adanya (penanda terbaca di aplikasi teks mana pun).
- **Editor ditulis ulang per baris** (notes_screen.dart): bilah format tiga tombol kecil — Teks / Ceklis / Nomor — menambah baris sejenis; tiap baris = kotak centang (ceklis) atau nomor urut otomatis (bernomor) atau polos (teks) + kolom teks satu baris + tombol × hapus baris (baris terakhir tidak bisa dihapus, dikosongkan saja). Enter menambah baris sejenis di bawahnya; tempelan multi-baris dipecah menjadi baris-baris; baris tercentang tampil dicoret + redup. Judul, Simpan, bagikan .txt, dan hapus catatan tidak berubah.
- Tes: 77/77 lulus (urai/rangkai + nomor ditulis ulang, judul/cuplikan bebas penanda, tes widget editor: tambah ceklis → ketik → centang → teks dicoret; tambah baris bernomor → "1." tampil), analyze 0 error/0 warning.

## Revisi AI — Pemilih Tema Manual: 6 Gaya via Ketuk Teks Berjalan (oleh DN, 2026-12-03 pagi)

Koreksi user atas AH (2026-12-03): JANGAN skema mode siang/malam — tema dipilih MANUAL dengan mengetuk teks berjalan "TM design by DN", dan pilihannya adalah 6 gaya yang ditawarkan DN semalam (2026-12-02): 1 Emerald Glass, 2 Fintech Terang, 3 Midnight Neon (bawaan, yang sedang dipakai), 4 Pastel Estetik, 5 Royal Hitam-Emas, 6 Cyber Terminal. Keputusan alur (user 2026-12-03): pilih → OK → tema diterapkan LANGSUNG (tanpa restart — restart proses akan memaksa memasukkan password admin lagi karena sesi kunci di memori) → popup konfirmasi "Tema diterapkan".

- **Arsitektur AH dipertahankan**: TmPalette kini punya 6 palet statis (midnightNeon = palet malam AH persis; emeraldGlass/fintechTerang/pastelEstetik/royalHitamEmas/cyberTerminal baru; "Kertas Langit" AH gugur — slot tema terang diisi Fintech Terang) + kolom `brightness` per palet; `tmPaletteFor(choice)` + getter `tmPalette`; TmColors tetap getter runtime.
- **enum TmThemeChoice** menggantikan TmThemeMode; notifier `tmTheme` (bawaan midnightNeon); `tmThemeLabel` = nama gaya asli; `tmThemeTagline` = deskripsi satu baris; settings 'theme_mode' kini menyimpan nama enum (mis. 'royalHitamEmas'); main.dart memuat dengan mencocokkan nama (tak dikenal → bawaan).
- **Pemilih**: `showTmThemePicker` di theme.dart (dialog: contoh warna lingkaran per tema — latar + bingkai aksen + titik warna uang — nama + tagline, tanda centang pada pilihan, tombol Batal/OK). MarqueeStrip dapat `onTap` (GestureDetector opak); layar Pelanggan memasang `_pickTheme`: terapkan notifier → simpan settings → popup konfirmasi. Entri Tema di Pengaturan DIHAPUS (AH).
- **Syarat user: tak ada bug per tema** (nama tertutup/tak terbaca dll.): (1) tes audit kontras WCAG atas pasangan kritis di SETIAP palet — teks ≥4,5 di atas latar/kartu/kartu-lembut; teks redup ≥4,5; teks samar ≥3,0; aksen & uang ≥3,0; teks-di-aksen ≥4,5; bahaya & info ≥4,5; huruf avatar ≥3,0. Audit awal menemukan 17 pelanggaran, SEMUA di dua tema terang — diperbaiki dengan mengetatkan warna Fintech Terang (textDim #4A617C, textFaint #6B88A6, money #B45309, avatar amber #D97706 + hijau #0E9F6E) dan Pastel Estetik (accent #8B52D6, textDim #6F6191, textFaint #8F81A8, dangerText #B02A52, infoText #4B4BC4, palet avatar diganti versi pekat #EC4899/#A855F7/#3B82F6/#0E9F6E) — rona keluarga temanya tetap. (2) tes asap merender elemen kunci (judul, MenuRowCard, kartu pelanggan contoh dengan avatar+nama, PillButton, InfoCard) di lebar 360 untuk SETIAP tema: tanpa error/overflow.
- Tes: 75/75 lulus (audit kontras + render 6 tema + pemilih + ketuk marquee + tema berganti), analyze 0 error/0 warning.

## Revisi AH — Dua Tema: Mode Malam & Mode Siang (oleh DN, 2026-12-03 pagi)

Permintaan user: tema dibuat dua — mode siang dan mode malam
yang BERBEDA rasa, dipilih manual.

- **Arsitektur palet**: `TmPalette` (malam/siang) di theme.dart;
  `TmColors` kini getter ke palet aktif (bukan konstanta lagi —
  157 ekspresi const di seluruh lib disesuaikan). Mode dipegang
  notifier global `tmThemeMode`; MaterialApp (main.dart)
  mendengarkannya dan membangun ulang seluruh aplikasi.
  `buildTmTheme()` dibangun dari palet aktif (kecerahan, aksen,
  permukaan, tepian mengikuti mode).
- **Mode malam** = Midnight Neon yang sudah ada, tidak berubah.
  **Mode siang** = "Kertas Langit": kertas terang kebiruan
  (#F2F5F9), kartu putih, aksen biru langit pekat (#0284C7),
  amber uang digelapkan (#B45309), teks navy pekat (#10233F),
  palet avatar versi pekat.
- **Pilih manual**: Pengaturan → baris "Tema" (paling atas,
  ikon bulan/matahari, subjudul mode aktif) → dialog dua
  pilihan → ketuk langsung diterapkan se-aplikasi dan disimpan
  (settings 'theme_mode', dimuat saat aplikasi mulai; bawaan
  mode malam). Pratinjau struk tetap kertas putih di kedua
  mode; teks di atas tombol merah tetap putih.
- Tes 71/71 hijau (dari 70; +1 AH: palet berganti per mode +
  ThemeData terang/gelap + persistensi pilihan). flutter
  analyze 0 error/0 warning.

## Revisi AF + AG — Riwayat Cetak Ringkas, Catatan, Menu Ringkas (oleh DN, 2026-12-03 pagi)

Permintaan user 2026-12-03 pagi (setelah build AE terpasang dan
printer terkonfirmasi jalan):

- **AF — Riwayat Cetak**: daftar cetakan hari ini tidak lagi
  berderet panjang di layar utama; diganti satu baris "Lihat
  pelanggan yang dicetak" (jumlah lembar + total rupiah +
  chevron) yang membuka layar rincian — pola sama dengan baris
  bulan Rekap Bulanan. Layar rincian kini satu kelas bersama
  `PrintEntryListScreen` untuk cakupan hari ini dan per bulan
  (menggantikan rincian bulan statis). Setiap catatan bisa
  digeser kiri untuk dihapus (dialog menegaskan catatan tidak
  lagi dihitung dalam total rupiah dan lembar) — untuk cetakan
  percobaan/tester. `AppDb.deletePrintLogEntry(id)`; semua total
  dihitung dari print_log sehingga otomatis berubah; layar
  utama memuat ulang setelah kembali dari rincian.
- **AG — Catatan + menu ringkas**: Menu utama bertambah
  "Catatan" (di bawah Riwayat Cetak): catatan teks bebas
  (tabel notes baru, DB v5) — daftar simple, ketuk untuk
  mengubah, geser kiri hapus, FAB + kecil; editor punya tombol
  simpan sebagai berkas .txt ke HP lewat share sheet (pola
  Revisi T) dan hapus. `MenuRowCard` dipampatkan (kotak ikon
  42→34, ikon 22→19, judul 15, subjudul 12,5) — berlaku juga
  untuk baris Pengaturan.
- Tes 70/70 hijau (dari 64): +3 AF (DB hapus catatan, dialog,
  layar ringkas — tes layarnya wajib membungkus sentuhan DB
  dalam runAsync, kalau tidak menggantung di zona async palsu)
  dan +3 AG (CRUD catatan, nama/isi berkas ekspor, dialog).
  flutter analyze 0 error/0 warning.

## Revisi AE — Pustaka Printer Diganti ke bluetooth_classic (oleh DN, 2026-12-03 dini hari)

Laporan user: uji cetak selalu gagal di kedua MAC "RPP02N",
dengan keterangan **"Gagal mengirim cetak uji"** (tahap B) —
sambungan terbuka, pengiriman data yang gagal. Bedah string APK
lama (`libapp.so`) membuktikan aplikasi lama TIDAK memakai
print_bluetooth_thermal sama sekali: jalur Classic-nya memakai
plugin **bluetooth_classic** (channel
`com.matteogassend/bluetooth_classic`, metode initPermissions/
getDevices/scan/connect) dan jalur LE memakai flutter_blue_plus;
string error lamanya pun khas ("Koneksi Bluetooth Classic
gagal.", "Data gagal dikirim ke printer Bluetooth Classic.",
"Pemindaian Bluetooth gagal. Coba lagi."). UUID SPP tetap
00001101 standar — yang berbeda adalah pustaka pengelola
sambungannya, dan pustaka rebuild (print_bluetooth_thermal)
terbukti tidak bisa mengirim ke RPP02N user.

- **PrinterService ditulis ulang** (`receipt.dart`) di atas
  `bluetooth_classic: ^0.0.4` (SDK >=3.0.6 — aman untuk Flutter
  3.50.1 HP): connect(address, UUID SPP), writeBytes, getPairedDevices,
  initPermissions (izin runtime Revisi AC kini lewat plugin),
  startScan/stopScan + aliran temuan yang dibungkus broadcast
  (`deviceDiscoveries`). Model lokal baru `PrinterDevice`
  (name/address) menggantikan `BluetoothInfo` milik plugin lama
  di semua layar. `print_bluetooth_thermal` DIHAPUS dari
  dependensi. Gerbang `isEnabled()` lama dibuang (plugin Classic
  tidak menyediakan status adaptor; pesan gagal sambung kini
  menyebut semua kemungkinannya: Bluetooth mati/printer
  mati/sedang tersambung ke aplikasi lain).
- **Pemilih printer kini memindai** (`printer_screen.dart`):
  setelah daftar terpasang tampil, pemindaian berjalan dan
  temuan baru mengalir masuk ke daftar yang sama (digabung,
  deduplikasi per alamat) — menepati janji teks InfoCard dan
  perilaku aplikasi lama; langganan dibatalkan + scan dihentikan
  saat dialog ditutup (dispose baru). Tile Revisi AD tidak
  berubah selain tipe datanya.
- Jalur LE (flutter_blue_plus di aplikasi lama) TIDAK ikut
  diganti ronde ini: dropdown "Bluetooth LE" tetap label
  tersimpan seperti sebelumnya; printer user adalah Classic SPP.
- **Verifikasi**: analyze 0 error/0 warning, test **64/64**
  lulus (tes yang ada disesuaikan tipenya; tidak ada tes yang
  hilang). Bukti akhir tetap uji fisik setelah build: uji cetak
  RPP02N harus keluar kertas.

## Revisi AD — Form Printer: Kotak Perangkat Rapi + Penanda Terpilih (oleh DN, 2026-12-03 dini hari)

Laporan user dari uji fisik lanjutan: daftar hasil "Pilih
perangkat Bluetooth" tampil samar polos sehingga tidak bisa
dibedakan mana yang sudah diklik — terbukti membingungkan karena
di HP user ada DUA entri bernama sama "RPP02N" dengan MAC berbeda
(86:67:7A:D2:CC:84 dan 66:32:75:6A:AA:16); ia terlanjur memilih
66:32… lalu cetak uji gagal tersambung (dugaan: MAC itu bukan
identitas Classic SPP printer — jalur cetak plugin adalah
RFCOMM/Classic). Permintaan user: kolom hasil pilih dibuat kecil
rapi seperti kolom Nama printer/ID perangkat, dan "Pilih
perangkat Bluetooth" dibuatkan kolom juga.

- **BondedDeviceTile** (`printer_screen.dart`, widget baru):
  setiap perangkat = kotak kecil (radius 10, tepian #26355A —
  sama dengan border kolom isian tema; nama 14px w600 + MAC 12px).
  Yang terpilih (MAC == isi kolom ID perangkat) menonjol: latar
  `TmColors.cardSoft`, tepian cyan 1.6px, ikon `check_circle`.
- **Tombol pilih kini berkotak**: InkWell + Container bertepian
  yang sama (ikon Bluetooth + label cyan + panah expand; saat
  memuat berubah menjadi spinner kecil di sisi kanan kotak).
- Perilaku lain tidak berubah (ketuk baris tetap mengisi kolom ID
  perangkat + nama bila kosong).
- **Verifikasi**: analyze 0 error/0 warning, test **64/64** lulus
  (1 tes widget baru di `printer_permission_test.dart`:
  centang hanya pada tile terpilih + onTap terpanggil).

## Revisi AC — Perbaikan Printer Bluetooth (oleh DN, 2026-12-03 dini hari)

Laporan user dari uji fisik: di dialog Tambah printer, tombol
"Pilih perangkat Bluetooth" tampak tidak menemukan apa pun
("tidak mau cari"). Setelah user memberi izin secara manual lewat
Pengaturan aplikasi, daftar perangkat langsung terbuka dan RPP02N
(86:67:7A:D2:CC:84) muncul — diagnosis terkonfirmasi di perangkat.

- **Akar masalah**: di Android 12+, BLUETOOTH_CONNECT/BLUETOOTH_SCAN
  adalah izin berbahaya yang wajib diminta saat runtime. Deklarasi
  manifest sudah lengkap dari plugin print_bluetooth_thermal 1.2.5,
  tetapi rebuild TIDAK PERNAH meminta izin runtime-nya (aplikasi
  lama memintanya), sehingga `pairedBluetooths` melempar
  SecurityException — dan `_loadDevices` menelannya diam-diam
  (`catch (_) { _devices = []; }`), tampak seperti pencarian kosong.
- **Perbaikan layanan** (`receipt.dart`): `PrinterService` kini
  punya `ensurePermissions()` (permission_handler: bluetoothConnect
  + bluetoothScan, best-effort — hasil tidak menghalangi percobaan
  berikutnya) yang dipanggil di awal `bondedDevices()` dan
  `connect()`, sehingga semua jalur (form printer, cetak uji, cetak
  struk) meminta izin pada saat yang tepat.
- **Perbaikan UI** (`printer_screen.dart`): `_loadDevices` tidak
  lagi menelan error — daftar kosong memberi pesan "Tidak ada
  perangkat Bluetooth yang terpasang. Pasangkan printer di
  Pengaturan Bluetooth HP dulu, lalu coba lagi." dan kegagalan
  membaca perangkat menampilkan pesan errornya.
- **Verifikasi**: analyze 0 error/0 warning, test **63/63** lulus
  (1 tes baru `printer_permission_test.dart`:
  ensurePermissions tidak pernah melempar).

## Revisi AB — Cari Dokumen Bisa Dihapus (oleh DN, 2026-12-03 dini hari)

Permintaan user (dari screenshot layar Cari Dokumen): tambahkan
fungsi hapus di Cari Dokumen yang sebelumnya hanya bisa membuka
dokumen — "tambahkan fungsi hapus semua dan hapus cara slide di
dalam cari dokumen". Pola persis Revisi Z (Riwayat Import) dan
Revisi K (daftar Pelanggan).

- **Geser kiri per dokumen** (`documents_screen.dart`): kartu
  dokumen dibungkus `Dismissible` (endToStart, latar merah +
  ikon tempat sampah `_DocumentDeleteBackground`), dialog
  konfirmasi `confirmDeleteDocumentDialog` menyebut nomor dokumen
  + nama pelanggan dan menegaskan hanya dokumennya yang dihapus —
  data pelanggan dan tagihannya TIDAK ikut terhapus; Batal
  mengembalikan baris ke posisi semula.
- **Tombol "Hapus semua"** di kanan judul (hanya tampil bila
  daftar tidak kosong, gaya sama dengan Riwayat Import): menghapus
  dokumen yang SEDANG TAMPIL — seluruh dokumen bila pencarian
  kosong, hanya hasil pencarian bila pencarian aktif; dialog
  `confirmDeleteAllDocumentsDialog` menyebut jumlah terformat
  ribuan (mis. "Seluruh 1.380 dokumen…") + penegasan yang sama.
- **Lapisan data** (`db.dart`): `AppDb.deleteDocument(id)` dan
  `AppDb.deleteDocuments(ids)` (transaksi, potong 500 id per
  pernyataan). Yang dihapus HANYA baris `documents`; pelanggan,
  tagihan, dan `print_log` (Riwayat Cetak) tidak disentuh — sejajar
  keputusan Revisi K/X bahwa catatan cetak adalah snapshot historis.
- **Verifikasi**: analyze 0 error/0 warning (29 info bawaan fork
  Flutter VM — baseline sama), test **62/62** lulus (4 tes baru di
  `db_source_group_test.dart`: hapus satu dokumen, hapus
  sekelompok by id + daftar kosong no-op, dialog satu dokumen,
  dialog hapus semua).

Permintaan user (dari screenshot daftar Pelanggan): tulisan detail
pada kartu pelanggan (alamat, ID, tarif, daya) dibuat agak lebih
kecil, supaya yang paling menonjol adalah NAMA pelanggan — baik
dari warna maupun ukurannya. Hanya kartu daftar pelanggan di
`home_screen.dart` (`_customerRow`) yang berubah; Detail Pelanggan
tidak disentuh.

- **Nama pelanggan**: bawaan ListTile (±16px, w600, putih) →
  **18.5px, w700 (bold), Colors.white** — paling terang dan paling
  besar di kartu.
- **Baris alamat** (ikon pin + teks): tanpa ukuran eksplisit
  (±14px, `TmColors.textDim`) → **12px**, warna konstanta baru
  **`TmColors.textFaint` (#71809F)** — abu kebiruan lebih redup
  dari textDim; ikon pin ikut memakai textFaint.
- **Baris "ID: … • Tarif: … • Daya: … VA"**: 12px textDim →
  **11.5px textFaint** (tidak lebih kecil dari itu agar angka ID
  tetap terbaca).
- Konstanta baru `TmColors.textFaint` ditambahkan di `theme.dart`.
- Fungsi, filter, dan perilaku lain tidak berubah; tema Midnight
  Neon tetap.
- **Verifikasi**: analyze 0 error/0 warning (29 info bawaan fork —
  sama persis baseline sebelumnya), test 58/58 lulus (tidak ada tes
  yang mengunci ukuran teks kartu, jadi tidak ada tes disesuaikan).

## Perbaikan Build Release — R8 Gagal karena Kelas ML Kit (oleh DN, 2026-12-03 dini hari)

Latar: build `flutter build apk --release --split-per-abi` oleh
Aluna GAGAL di `:app:minifyReleaseWithR8` — R8 mengeluh kelas
hilang `com.google.mlkit.vision.text.chinese/devanagari/
japanese/korean.*` (TextRecognizerOptions$Builder dsb.) yang
dirujuk plugin `google_mlkit_text_recognition`. Itu kelas opsi
skrip OCR opsional yang memang tidak dibundel (yang dipakai
hanya skrip Latin); cadangan debug terpasang sebagai gantinya.

- **Berkas baru `android/app/proguard-rules.pro`**: aturan
  `-dontwarn` untuk keempat paket skrip tersebut
  (`com.google.mlkit.vision.text.chinese.**`, `.devanagari.**`,
  `.japanese.**`, `.korean.**`) — perbaikan baku ML Kit untuk
  keluhan missing-class ini.
- **`android/app/build.gradle.kts`** (buildTypes.release):
  `proguardFiles` kini merujuk proguard-android-optimize.txt
  bawaan + `proguard-rules.pro`; `isMinifyEnabled = true`
  ditegaskan (minify TETAP aktif — masalah BUKAN diatasi dengan
  mematikan minify); `isShrinkResources = false` ditegaskan
  (menjaga aset model ML Kit yang dimuat dinamis). Signing
  TIDAK diubah sama sekali (tetap debug, seperti sebelumnya).
- **Verifikasi di sini**: analyze 0 error/0 warning (29 info
  bawaan fork), test 58/58 lulus. Build release-nya sendiri
  TIDAK dijalankan di VM DN (batasan RAM Gradle) — verifikasi
  lolos/tidaknya R8 dilakukan Aluna pada build release
  berikutnya di HP.

## Ikon Launcher TM — Konsep 6B Final (oleh DN, 2026-12-03 dini hari)

Permintaan user: ikon APK memakai logo pilihan konsep **6B** —
lencana dua cincin neon cyan + monogram TM italic gradasi
cyan-putih di atas navy-hitam. Versi final yang dipakai adalah
yang **TANPA titik amber/kuning** di atas huruf TM (user menilai
titik itu kurang bagus); berkas induk
`tm_app/assets/icon/tm-icon.png` (1024×1024) sudah diganti ke
versi itu SEBELUM generate, dan seluruh hasil generate di bawah
berasal dari berkas baru tersebut (terverifikasi: 0 piksel amber
pada ikon hasil generate).

- **Cara**: paket `flutter_launcher_icons` ^0.14.4 sebagai
  dev-dependency; konfigurasi `flutter_launcher_icons:` di
  `pubspec.yaml` (android saja, min_sdk_android 24), lalu
  `dart run flutter_launcher_icons`.
- **Adaptive icon**: latar `@color/ic_launcher_background` =
  **#050914** (navy tema, di `res/values/colors.xml`); latar
  depan dari `assets/icon/tm-icon-foreground.png` — induk
  diskalakan **78%** di atas kanvas navy #050914 yang sama
  (sudut presentasi induk dibaurkan dengan mask squircle
  berbulu) sehingga cincin + huruf utuh di dalam zona aman;
  terverifikasi simulasi mask lingkaran & squircle: tidak ada
  yang terpotong. Karena latar depan sudah diskalakan manual,
  `adaptive_icon_foreground_inset: 0` — inset bawaan generator
  (16%) akan mengecilkan dua kali (perbandingan simulasi
  terlampir saat pengerjaan: versi 16% tampak terlalu kecil).
- **Legacy**: `ic_launcher.png` di semua densitas mipmap
  (mdpi 48 s.d. xxxhdpi 192) dari induk yang sama.
- AndroidManifest tidak berubah: label tetap "TM", ikon tetap
  `@mipmap/ic_launcher` (kini menunjuk adaptive-icon XML di
  `mipmap-anydpi-v26`). Tidak ada perubahan fungsi/UI lain.
- **Verifikasi**: analyze 0 error/0 warning (29 info bawaan
  fork), test 58/58 lulus.

## Revisi lanjutan Z — Riwayat Import Bisa Dihapus (oleh DN, 2026-12-03 dini hari)

Permintaan user dari screenshot Riwayat Import: layar itu diberi
akses hapus — geser ke kiri seperti data pelanggan, atau tombol
hapus semua. Dikerjakan KEDUANYA. Yang dihapus HANYA catatan
riwayatnya; data pelanggan hasil import TIDAK ikut terhapus
(penghapusan DATA per berkas tetap jalur Revisi X di sheet Pilih
File — sengaja tidak dicampur).

- **Geser ke kiri per kartu** Riwayat Import: Dismissible pola
  yang sama dengan daftar Pelanggan Revisi K (latar merah ikon
  tempat sampah `_ImportDeleteBackground` di import_screen.dart,
  confirmDismiss lewat dialog). Dialog baru
  `confirmDeleteImportRecordDialog`: judul "Hapus riwayat import
  ini?", menyebut nama berkas, dan menegaskan "Hanya catatan
  riwayatnya yang dihapus. Data pelanggan hasil import ini TIDAK
  ikut terhapus."; Batal mengembalikan baris ke posisi semula.
- **Tombol "Hapus semua"** (TextButton.icon merah di baris judul,
  hanya tampil bila daftar tidak kosong) → dialog
  `confirmDeleteAllImportHistoryDialog` ("Hapus semua riwayat
  import?", penegasan yang sama) → seluruh catatan dihapus; daftar
  kosong menampilkan EmptyState yang sudah ada.
- **Metode AppDb baru**: `deleteImportRecord(id)` dan
  `deleteAllImportHistory()` — keduanya hanya menyentuh tabel
  import_history. `_deleteRecord` mengeluarkan baris dari daftar
  lebih dulu (syarat Dismissible) lalu menghapus + memuat ulang.
  Perilaku mengetuk kartu (membuka ringkasan Hasil Import) tidak
  berubah.
- **Tes**: +4 di test/db_source_group_test.dart (2 DB: hapus satu
  entri — entri lain + pelanggan utuh; hapus semua — riwayat
  kosong, pelanggan utuh; 2 widget dialog: nama berkas + kalimat
  penegasan, Batal → false). Tes DB Revisi Z SENGAJA digabung ke
  berkas tes DB Revisi X: dua berkas tes DB terpisah berjalan
  sejajar dan berebut berkas SQLite yang sama ("database is
  locked") — semua tes AppDb harus satu berkas/isolate.

Verifikasi: `flutter analyze` **0 error, 0 warning** (29 info
deprecated_member_use bawaan fork Flutter — sama persis baseline
Revisi Y); `flutter test` **58/58 lulus** (54 lama + 4 baru).

## Revisi lanjutan Y — Tombol Import/RBM + Pill File Lebih Kecil (oleh DN, 2026-12-03 dini hari)

Permintaan user dari screenshot halaman Pelanggan: tombol
"Import Excel", tombol "Pilih RBM", dan pill pemilih "File Excel
yang ditampilkan" terlihat terlalu besar; dibuat lebih
kecil/ringkas agar kepala layar rapi dan daftar pelanggan
mendapat ruang lebih. Fungsi tidak berubah sama sekali.

- **Mekanisme**: `PillButton` dan `OutlinePillButton` di
  theme.dart kini menerima parameter opsional `height`,
  `fontSize`, `iconSize` yang nilai bawaannya mempertahankan
  tampang lama (52 / 16 / 20) — layar lain yang memakai kedua
  widget ini (aktivasi, struk, import, pengaturan, dsb.) TIDAK
  berubah. Hanya tiga kontrol di halaman Pelanggan yang memakai
  varian ringkas.
- **Baris tombol Import Excel + Pilih RBM**: tinggi 52 → 44,
  teks 16 → 15.5, ikon 20 → 18; jarak antar tombol 12 → 10 dan
  jarak ke kolom pencarian 12 → 10.
- **Pill pemilih berkas**: tinggi 52 → 44, teks nama berkas
  16 → 14.5, ikon berkas + panah 20 → 18; keterangan "File Excel
  yang ditampilkan" 12 → 11.5 dan jarak-jarak di sekitarnya
  dirapatkan (12 → 10 di atas keterangan, 6 → 5 ke pill, 8 → 6
  ke daftar).
- Sasaran sentuh tetap 44px (nyaman untuk lapangan, di atas
  batas ±40 yang diminta). Kolom pencarian dan elemen lain tidak
  diubah; tema Midnight Neon tetap.

Verifikasi: `flutter analyze` **0 error, 0 warning** (29 info
deprecated_member_use bawaan fork Flutter — sama persis baseline
Revisi X); `flutter test` **54/54 lulus** (tidak ada tes yang
mengunci ukuran tombol, jadi tidak ada tes yang disesuaikan).

## Revisi lanjutan X — Hapus Data Per Berkas Excel (oleh DN, 2026-12-03 dini hari)

Permintaan user: di sheet "Pilih File" tambahkan tombol hapus per
berkas, supaya bila salah import satu berkas Excel datanya bisa
dihapus sendiri — tidak perlu menghapus SEMUA data import dari
Pengaturan seperti sebelumnya.

- **Ikon tempat sampah per kelompok** di sheet Pilih File, di
  samping ikon pensil ganti nama (Revisi P); berlaku untuk semua
  kelompok termasuk "Import awal" dan "Input manual", kecuali
  "Semua file".
- **Dialog konfirmasi** (`confirmDeleteSourceDialog` di
  home_screen.dart, pola sama dengan konfirmasi hapus pelanggan):
  menyebut nama berkas dan JUMLAH pelanggan di dalamnya (terformat
  ribuan, mis. "1.380 pelanggan beserta tagihannya akan dihapus.
  Dokumen struk dan riwayat cetak yang sudah tersimpan tidak ikut
  terhapus."), tombol "Hapus" merah.
- **Penghapusan satu transaksi** — metode baru
  `AppDb.deleteSourceGroup(raw)`: semua pelanggan dengan
  source_file kelompok itu (aktif maupun arsip) beserta seluruh
  tagihan mereka dihapus (tagihan dihapus lebih dulu lewat subquery
  id pelanggan); konsisten Revisi K — dokumen struk tersimpan dan
  print_log TETAP sebagai snapshot sejarah. Entri Riwayat Import
  yang nama berkasnya sama dengan kelompok itu (nilai mentah maupun
  label tampilnya) ikut dihapus agar konsisten.
- **Setelah hapus**: bila kelompok yang dihapus sedang menjadi
  filter aktif, filter kembali ke "Semua file"; daftar sumber di
  sheet, daftar pelanggan, dan angka kepala layar dimuat ulang;
  snackbar penanda "File '<nama>' beserta datanya dihapus."
- **Tes baru** `test/db_source_group_test.dart` (3 tes; dev
  dependency baru `sqflite_common_ffi` khusus tes agar AppDb bisa
  diuji di mesin): hapus kelompok bernama (pelanggan + tagihan
  sasaran hilang; kelompok lain, dokumen struk, print_log, dan
  riwayat import lain utuh; entri riwayat berkas sasaran ikut
  hilang), hapus kelompok lama '' ("Import awal"), dan tes widget
  dialog konfirmasi (nama berkas + "1.380 pelanggan").

Verifikasi: `flutter analyze` **0 error, 0 warning** (29 info —
28 bawaan fork Flutter + 1 info deprecated_member_use pada impor
material di berkas tes baru, sejenis yang sudah ada di
widget_test.dart); `flutter test` **54/54 lulus** (51 lama + 3
baru).

## Revisi lanjutan W — Pemisah Ribuan Saat Mengetik Nominal (oleh DN, 2026-12-03 dini hari)

Permintaan user dari screenshot dialog "Rupiah tagihan": ketikan
masih mentah (2000000) sehingga rawan kelebihan digit. Kini angka
otomatis diberi titik pemisah ribuan SELAMA mengetik (2000000 →
2.000.000).

- **Formatter bersama baru** `lib/rupiah_input.dart`:
  `RupiahInputFormatter` (hanya digit yang diterima; setiap perubahan
  diformat ulang berkelompok "." gaya Indonesia; kursor selalu di
  akhir teks; kosong tetap kosong; batas 15 digit) plus fungsi murni
  `formatRupiahInputText` / `groupThousands` / `parseRupiahInput`
  untuk uraian kembali ke angka murni saat simpan.
- **Diterapkan di semua kolom nominal rupiah aplikasi** (hanya dua
  yang ada): dialog edit "Rupiah tagihan" pada Rincian Tagihan
  (nilai awal yang sudah ada kini tampil terformat, mis. 680.000;
  mengosongkan tetap berarti nominal kosong — Revisi R tidak
  berubah) dan "Biaya admin global" pada Pengaturan. Formatter lokal
  lama di Pengaturan (yang memberi awalan "Rp ") DIHAPUS dan diganti
  formatter bersama ini, jadi tampilannya konsisten "3.000" tanpa
  awalan; uraian saat simpan Pengaturan tidak berubah (buang
  non-digit). Catatan: lembar menu TM di Rincian Tagihan tidak punya
  kolom Biaya admin tersendiri — biaya admin dokumen berasal dari
  biaya admin global Pengaturan.
- **Tes baru** `test/rupiah_input_test.dart` (11 tes): pengelompokan
  2000000 → 2.000.000 dan 680000 → 680.000, angka kecil tanpa titik,
  non-digit disaring, kosong tetap kosong, uraian kembali ke angka
  murni, dan perilaku formatter (kursor di akhir, hapus semua →
  kosong).

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
bawaan fork Flutter — sama seperti Revisi V); `flutter test`
**51/51 lulus** (40 lama + 11 baru).

## Revisi lanjutan V — Warna Total Bayar & Tombol TM (oleh DN, 2026-12-03 dini hari)

Dua penyesuaian warna dari screenshot Rincian Tagihan user:

- **Nilai "Total bayar"** di kartu ringkasan Rincian Tagihan kini
  berwarna **kuning tema** (`TmColors.money`, amber #FFB020), tetap
  tebal (w700). Label "Total bayar" tetap putih. Struk cetak tidak
  berubah (tetap hitam putih).
- **Tombol mengambang "TM"** tidak lagi hijau terang: kini mengikuti
  tema Midnight Neon seragam tombol Menu — latar navy gelap
  (`TmColors.card`), tepian cyan neon (`CircleBorder` +
  `BorderSide TmColors.accent` 1.4) plus cahaya cyan halus
  (BoxShadow lingkaran di belakang tombol), dan teks **"TM"
  berwarna kuning** (`TmColors.money`). Fungsi tombol tidak
  berubah: tetap membuka lembar edit Bulan/Rupiah tagihan/Biaya
  admin.

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
bawaan fork Flutter — sama seperti Revisi U); `flutter test`
**40/40 lulus**.

## Revisi lanjutan U — Hasil Import Hanya Ringkasan (oleh DN, 2026-12-02 malam)

Temuan user dari pemakaian nyata: import "RBM Diar.xlsx" berisi
1.380 baris membuat aplikasi terasa berat karena layar Hasil Import
merender satu kartu untuk SETIAP pelanggan yang berhasil diimport.
User meminta daftar itu dihilangkan.

- **Layar Hasil Import** (`ImportResultScreen`): bagian "Pelanggan
  berhasil diimport" (judul + kartu nama/tagihan per pelanggan)
  DIHAPUS seluruhnya. Yang tampil kini hanya: ikon centang, "Import
  selesai", nama berkas • nama sheet, angka ringkasan (Total baris,
  Ditambahkan, Diperbarui, Dilewati, Gagal), dan tombol Selesai.
  Berlaku juga saat layar ini dibuka dari Riwayat Import.
- **Dipotong di sumbernya**: proses import tidak lagi mengumpulkan
  daftar pelanggan terimpor (`imported`) dan tidak lagi menulisnya
  sebagai JSON. Field `detail` pada model `ImportRecord` DIHAPUS
  (konstruktor/fromMap/toMap dibersihkan). Kolom `detail` pada tabel
  `import_history` dibiarkan apa adanya (bawaan skema lama, tidak
  pernah ditulis/dibaca lagi; tidak perlu migrasi).
- Alur import lain tidak berubah: pemetaan ringkas, dialog
  konfirmasi, kebijakan duplikat Lewati/Perbarui, penanda sumber
  berkas (Revisi C), dan pembentukan tagihan dari RPTAG tetap sama.

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
bawaan fork Flutter — sama seperti Revisi T); `flutter test`
**40/40 lulus** (tidak ada tes yang menyentuh daftar hasil import).

## Revisi lanjutan T — Template Struk Bisa Dibagikan & Diimpor (oleh DN, 2026-12-02 malam, revisi susulan terakhir user)

User meminta template yang sudah dibuat bisa dibagikan ke
perangkat/install lain dan diimpor di sana, supaya tidak perlu
menyusun/menyesuaikan ulang template dari nol.

- **Tombol Bagikan** (ikon share) di setiap kartu template pada
  layar Template Struk, di samping chip Default dan ikon hapus.
  Template diekspor menjadi satu berkas JSON kecil
  (`template-tm-<slug>.json`; skema: penanda `app`/`kind`, `version`,
  `name`, `content` — logika murni di `lib/template_share.dart`),
  ditulis ke folder sementara, lalu dibagikan lewat share sheet
  Android memakai **share_plus yang SUDAH ada di pubspec**
  (`SharePlus.instance.share(ShareParams(files: [XFile(...)]))`) —
  terbundel, bekerja luring, tanpa dependensi baru dan tanpa
  unduhan runtime.
- **Tombol "Import Template"** sejajar tombol Buat Template dari
  Foto/Manual: membuka pemilih berkas `file_picker` (mekanisme yang
  sama dengan import Excel; ekstensi `json`/`txt`), membaca berkas,
  memvalidasi penanda/skema/versi/nama/isi, lalu menyimpan sebagai
  template BARU (tidak pernah menimpa; tidak otomatis menjadi
  Default). Nama yang bentrok diberi akhiran otomatis " (2)",
  " (3)", ... (helper `uniqueTemplateName`). Snackbar sukses/gagal
  berbahasa Indonesia.
- **Ketahanan tambahan**: berkas `.txt` polos diterima — isinya
  menjadi isi template, namanya diambil dari nama berkas. Berkas
  JSON rusak, tanpa penanda TM, versi format lebih baru, atau
  nama/isi kosong DITOLAK dengan pesan jelas.
- Template hasil impor adalah template biasa: bisa dijadikan
  Default, disunting, dihapus, dan dipakai mencetak.

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
deprecated_member_use bawaan fork Flutter — sama seperti Revisi S);
`flutter test` **40/40 lulus** (27 lama + 13 baru di
`test/template_share_test.dart`: roundtrip encode/decode, validasi
penanda/versi/nama/isi, penolakan berkas rusak & ekstensi asing,
fallback .txt, slug nama berkas, nama unik).

## Revisi lanjutan S — Font Tampilan Gaya iPhone: Inter (oleh DN, 2026-12-02 malam, revisi terakhir user)

User meminta font tampilan seperti yang dipakai iPhone. **SF Pro
asli adalah font milik Apple dan TIDAK boleh dibundel ke aplikasi
Android**, jadi dipakai **Inter** (lisensi OFL, bebas dibundel) —
font terbuka yang secara visual paling mirip SF Pro.

- **Berkas font**: TTF statis Inter 4.1 bobot 400/500/600/700/800
  dari rilis resmi rsms/inter di GitHub (v4.1, folder `extras/ttf`
  pada zip rilis), disimpan di `tm_app/assets/fonts/`
  (Inter-Regular/Medium/SemiBold/Bold/ExtraBold.ttf + salinan
  lisensi OFL). Terdaftar sebagai family "Inter" di pubspec.yaml —
  font TERBUNDEL dalam APK, bukan unduhan runtime (paket
  google_fonts sengaja tidak dipakai agar tetap bekerja luring di
  lapangan).
- **Penerapan**: `fontFamily: 'Inter'` pada ThemeData
  (`buildTmTheme`) menggantikan 'Roboto' — berlaku ke SEMUA layar
  termasuk kepala layar Pelanggan dan strip teks berjalan (keduanya
  mewarisi font tema; tidak ada penetapan font per-teks di sana).
- **Monospace TETAP dipertahankan** hanya di tempat lama: teks
  struk/pratinjau struk + isi editor template, nomor dokumen
  (Rincian Tagihan, Cari Dokumen, Riwayat Cetak), dan Device ID +
  kode aktivasi di layar Aktivasi.
- **Nilai tambah**: nominal uang di kartu ringkasan Rincian Tagihan
  (baris _billRow + nilai "Total bayar") kini memakai
  `FontFeature.tabularFigures()` agar digit sejajar.

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
deprecated_member_use bawaan fork Flutter — sama seperti Revisi R);
`flutter test` **27/27 lulus** (26 lama + 1 baru: font tema adalah
Inter).

## Revisi lanjutan R — Rincian Tagihan: Nominal Tidak Otomatis dari Tagihan (oleh DN, 2026-12-02 malam, lanjutan)

Temuan user dari screenshot Rincian Tagihan pelanggan KENCONG:
"rupiah tagihan langsung ada" — dokumen menampilkan Rp 13.330 (dari
RPTAG Excel) padahal belum pernah diisi lewat menu TM. Akar masalah:
pembuatan dokumen menyalin nominal dari tagihan terbaru pelanggan.
Perilaku yang benar menurut user:

- **Dokumen baru (termasuk hasil "Muat ulang") TIDAK PERNAH mengisi
  nominal dari data tagihan/Excel.** Nominal mulai kosong (null) dan
  HANYA terisi bila user memasukkannya lewat edit "Rupiah tagihan"
  pada menu TM (tombol hijau); mengosongkan isian mengembalikan
  dokumen ke keadaan kosong. Pembuatan dokumen kini lewat helper
  `blankReceiptDocument` (models.dart); `_init` dan `_reload` di
  receipt_screen.dart tidak lagi memanggil `AppDb.latestBill` untuk
  nominal. Dokumen lama yang sudah terlanjur punya nominal TIDAK
  diubah; print_log tetap mencatat total null untuk dokumen tanpa
  nominal.
- **Kartu ringkasan**: baris "Rupiah tagihan" SELALU tampil —
  nilainya "-" selama kosong, nominal Rp setelah diisi. "Admin
  global" tampil dengan nilainya sejak awal seperti sebelumnya.
  "Total bayar" "-" selama rupiah kosong; setelah terisi = rupiah +
  admin global.
- **Render struk**: {{billing_amount}} dirender "-" selama nominal
  kosong dan barisnya TETAP tampil; {{total_amount}} juga "-". Ini
  **MENGGANTIKAN aturan sembunyi-baris Revisi A** untuk nominal
  kosong (blok penyaring baris di renderReceipt dihapus).

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
deprecated_member_use bawaan fork Flutter — sama seperti Revisi Q);
`flutter test` **26/26 lulus** (25 sebelumnya dengan 2 tes Revisi A
ditulis ulang ke perilaku "-", + 1 tes baru: dokumen baru dari
pelanggan bertagihan Rp 13.330 tetap ber-nominal null, rendernya
menampilkan "-" dan bukan nominal tagihannya).

## Revisi lanjutan P — Ganti Nama Kelompok Sumber dari Sheet Pilih File (oleh DN, 2026-12-02 malam, lanjutan)

Dari screenshot user atas sheet "Pilih File": kelompok pelanggan lama
tampil sebagai "Import awal" (label cadangan untuk source_file kosong
— pelanggan yang diimport memakai build sebelum penanda sumber ada),
padahal nama yang tampil harus nama berkas Excel asalnya. Import baru
sudah otomatis bernama sesuai berkasnya (contoh benar di screenshot
yang sama: "RBM Diar.xlsx"); yang kurang adalah jalan memperbaiki
nama kelompok lama. Kini:

- **Ikon pensil di setiap baris kelompok sumber** pada bottom sheet
  "Pilih File" (termasuk "Import awal" dan "Input manual"; KECUALI
  "Semua file" yang bukan kelompok). Mengetuknya membuka dialog
  **"Ganti nama file"** (`RenameSourceDialog` di home_screen.dart,
  gaya dialog aplikasi: gelap, cyan) berisi field "Nama file" yang
  sudah terisi nama kelompok saat ini (label tampilnya).
- **Simpan = ganti nama massal**: metode baru
  `AppDb.renameSourceGroup(oldRaw, newName)` memperbarui source_file
  SEMUA pelanggan dalam kelompok itu dalam satu transaksi (kelompok
  "Import awal" = source_file '', kelompok "Input manual" = sentinel
  '__manual__' — diperlakukan sama seperti nama berkas biasa). Nama
  kosong/spasi saja TIDAK diterima (tombol Simpan nonaktif;
  normalisasi `normalizedSourceName` di models.dart memangkas spasi
  pinggir). Bila nama baru sama dengan kelompok lain yang sudah ada,
  kedua kelompok BERGABUNG — diterima apa adanya atas keputusan ini.
- **Setelah simpan**: sheet memakai StatefulBuilder sehingga daftar
  sumber dimuat ulang di tempat; bila kelompok yang diganti sedang
  menjadi filter aktif, filter mengikuti nama baru (label pill di
  halaman depan ikut berubah) dan daftar pelanggan dimuat ulang.

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
deprecated_member_use bawaan fork Flutter — sama seperti Revisi N/O);
`flutter test` **25/25 lulus** (23 lama + 2 baru: unit normalisasi
nama kelompok, dan widget dialog ganti nama — field terisi nama
kelompok saat ini, Simpan nonaktif saat kosong, Simpan mengembalikan
nama baru).

## Revisi lanjutan Q — Detail Pelanggan Disederhanakan Total (oleh DN, 2026-12-02 malam, lanjutan)

Revisi SUSULAN dari user (23:17, dari screenshot Detail Pelanggan).
**Menyimpang dari spesifikasi video §7** (aplikasi lama punya status
pelanggan + fungsi arsip): user memilih membuangnya. Isi
customers_screen.dart ditulis ulang:

- **Tombol pensil "Ubah data pelanggan" DIHAPUS** — tidak ada lagi
  pintu menyunting pelanggan dari aplikasi; data dianggap final dari
  Excel. `CustomerFormDialog` (form sunting) menjadi yatim dan
  DIHAPUS sebagai kode mati (satu-satunya pemanggilnya adalah tombol
  pensil itu).
- **Fungsi ARSIP dihilangkan dari UI**: ikon arsip/batal-arsip di
  kartu kepala dihapus (`_toggleArchive` dibuang); tidak ada lagi
  aksi arsip di UI mana pun. Kolom `archived` di database dan metode
  datanya tetap ada secara PASIF — keadaan arsip tidak lagi bisa
  dicapai dari UI (daftar utama memang selalu menampilkan pelanggan
  aktif sejak Revisi I).
- **Seluruh isi Detail Pelanggan kini SATU KOLOM dalam SATU KARTU**:
  avatar neon + nama di bagian atas kartu (tanpa ikon apa pun di sisi
  kanan), lalu baris-baris data di bawahnya di dalam kartu yang sama:
  ID pelanggan (ikon salin TETAP ada), KDDK, Tarif, Daya, Alamat.
- **Tulisan "Pelanggan aktif" (status hijau) DIHAPUS** dan baris
  **"Terakhir diperbarui" DIHAPUS**.
- Tombol "Cetak Struk Tagihan" + catatan "Rincian dibuat dari data
  tagihan terbaru." tetap di bawah kartu seperti sekarang.

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
deprecated_member_use bawaan fork Flutter — sama seperti Revisi P);
`flutter test` **25/25 lulus** (tidak ada tes yang terdampak).

## Revisi lanjutan N & O — Kepala Layar Dirapikan + Avatar Satu Huruf (oleh DN, 2026-12-02 malam, lanjutan)

Dua revisi susulan dari user (23:12) atas tema Midnight Neon:

- **Revisi N — kepala layar Pelanggan**: statistik "TOTAL TAGIHAN
  BULAN INI" DIHILANGKAN sepenuhnya dari kepala layar. Yang tampil
  hanya "TOTAL PELANGGAN / <n> pelanggan" (cyan neon) di samping
  judul + strip teks berjalan (tidak berubah). Angka <n> kini
  mengikuti BERKAS EXCEL YANG SEDANG DIPILIH pada pemilih file
  halaman depan: satu berkas dipilih -> hanya pelanggan bersumber
  berkas itu yang dihitung; "Semua file" -> seluruh pelanggan aktif.
  Pencarian teks dan filter RBM tetap menyaring DAFTAR di bawahnya
  seperti sekarang, tetapi TIDAK lagi memengaruhi angka kepala layar
  (sebelumnya angka mengikuti daftar yang tampil). Implementasi:
  field `_headerCount` di home_screen diisi dari
  `AppDb.customerCount(archived: false, sourceFile: _source)` —
  `customerCount` kini menerima parameter `sourceFile` opsional.
  Helper `AppDb.totalBilledForCustomers` dihapus (menjadi kode mati;
  hanya dipakai statistik tagihan yang hilang ini). Angka "<n>
  pelanggan" di kaki daftar tetap mengikuti daftar yang tampil.
- **Revisi O — avatar cukup SATU huruf awal**: `initialsForName`
  kini mengembalikan satu karakter saja — karakter alfabet pertama
  nama, huruf kapital ("A D I" -> "A", "A SATIBI B IYAS" -> "A",
  "KENCONG BINTI MAITAM" -> "K"; tanpa huruf -> "?"). Berlaku di
  daftar Pelanggan dan kartu kepala Detail Pelanggan (keduanya lewat
  `NeonAvatar`). Warna neon deterministik dari nama TIDAK berubah;
  ukuran huruf avatar disesuaikan (0.42 x ukuran) agar satu huruf
  tampil proporsional.

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
deprecated_member_use bawaan fork Flutter — sama seperti Revisi M);
`flutter test` **23/23 lulus** (tes inisial avatar ditulis ulang ke
satu huruf awal).

## Tema "Midnight Neon" + Revisi M — Teks Berjalan (oleh DN, 2026-12-02 malam, lanjutan)

Keputusan user: dari 6 mockup gaya yang dibuat DN, user memilih
**gaya 3 "Midnight Neon"** dan meminta grafik batang mini di kepala
layar mockup DIGANTI strip teks berjalan bertuliskan "TM design by DN".
**Ini MURNI ganti kulit** — keputusan user yang MENYIMPANG dari tampang
aplikasi lama (pengganti setia 1:1 secara visual); semua fungsi, alur,
teks, dan perilaku spesifikasi video + Revisi A–L TIDAK berubah.

- **Palet baru** (`TmColors` di theme.dart): background navy-hitam
  #050914; kartu navy gelap #0B1226 dengan tepian cyan tipis
  (TmColors.edge, kini juga di CardTheme global + kartu-kartu
  Container di Detail Pelanggan dan Riwayat Cetak); aksen cyan neon
  #00E5FF; **amber #FFB020 (TmColors.money) khusus angka uang**;
  textDim abu kebiruan #93A5C7; onAccent #02202B. Warna literal lama
  yang tersisa (toggle 58/80, segmented import, chip template, FAB
  printer) diselaraskan ke konstanta baru.
- **Avatar pelanggan = inisial berbingkai neon** (widget `NeonAvatar`):
  lingkaran berbingkai 2px + glow tipis, berisi inisial nama (hingga
  huruf pertama 3 kata; "A SATIBI B IYAS" -> "ASB") — menggantikan
  lingkaran teal berisi ikon orang. Warna bingkai deterministik dari
  nama, bergantian dari palet neon (cyan, amber, magenta, hijau neon)
  lewat helper `neonColorFor` / `initialsForName`. Dipakai di daftar
  Pelanggan (46px) dan kartu kepala Detail Pelanggan (54px).
- **Kepala layar Pelanggan**: di kanan judul kini ada baris statistik
  — "TOTAL PELANGGAN" + "<n> pelanggan" (cyan neon) dan "TOTAL
  TAGIHAN BULAN INI" + total ringkas (amber, `formatRupiahCompact`).
  Angka mengikuti daftar yang sedang ditampilkan (filter berkas/RBM/
  pencarian berlaku); total dihitung dari tagihan periode berjalan
  milik pelanggan yang tampil (helper baru
  `AppDb.totalBilledForCustomers`, SUM nominal + admin). Grafik batang
  mini di kepala layar mockup TIDAK dipakai (diganti teks berjalan).
- **Revisi M — teks berjalan**: widget `MarqueeStrip` di theme.dart
  (AnimationController bawaan, tanpa dependensi baru): strip ramping
  berbingkai cyan bercahaya halus di bawah judul Pelanggan, berisi
  "TM DESIGN BY DN • " yang bergeser terus-menerus (±42 px/detik,
  berulang mulus per unit teks). Animasi berhenti saat layar tertutup
  rute lain (ticker dibisukan TickerMode; dicek eksplisit).
- **Tombol Menu (FAB)**: pill navy gelap bertepian cyan neon dengan
  teks/ikon cyan (sebelumnya teal polos).
- **Riwayat Cetak diselaraskan**: batang grafik kini cyan neon
  (TmColors.accent baru), kartu ringkasan + grafik bertepian neon,
  dan "Total rupiah hari ini" tampil amber. Grafik batang DATA tetap
  ada dan berfungsi sama.
- Font tidak berubah (sans bawaan; monospace tetap untuk ID/kode/
  struk/angka dokumen); cahaya neon dibuat tipis agar kontras teks
  utama tetap tinggi.

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
deprecated_member_use bawaan fork Flutter — sama seperti Revisi L);
`flutter test` **23/23 lulus** (20 lama + 3 baru: inisial avatar,
warna neon deterministik, widget strip teks berjalan).

## Revisi lanjutan L — Detail Pelanggan Dibersihkan (oleh DN, 2026-12-02 malam, lanjutan)

Revisi SUSULAN dari user (22:40, setelah menyatakan rangkaian revisi
selesai): di layar Detail Pelanggan, dua seksi dihilangkan dari
tampilan.

- **Seksi "Riwayat Dokumen" DIHAPUS** dari Detail Pelanggan (judul,
  keadaan kosong, dan daftar kartu dokumen). Dokumen tetap tersimpan
  di database dan tetap bisa dicari/dibuka lewat menu **Cari Dokumen**
  — yang hilang hanya daftarnya di layar ini.
- **Seksi "Tagihan" DIHAPUS** dari Detail Pelanggan: daftar tagihan,
  tombol "Tambah Tagihan", dan tombol "Tandai Lunas"/"Batalkan Lunas"
  (kelola tagihan warisan rebuild v1) tidak lagi tampil; metode
  `_addBill` dan pemuatan `_docs`/`_bills` di layar ini dibersihkan
  sebagai kode mati.
- **Yang TETAP di Detail Pelanggan**: kartu kepala (avatar, nama,
  status aktif/arsip, tombol pensil "Ubah data pelanggan", ikon
  arsip), baris data (ID pelanggan + ikon salin, KDDK, Tarif, Daya,
  Alamat, Terakhir diperbarui), tombol "Cetak Struk Tagihan" + catatan
  "Rincian dibuat dari data tagihan terbaru."
- **Data TIDAK berubah perilakunya**: tagihan tetap terbentuk dari
  import Excel dan nominal struk tetap diambil dari tagihan terbaru
  (Rincian Tagihan membaca `latestBill` seperti sebelumnya) — yang
  dihapus murni seksi tampilan/pengelolaannya di layar ini.

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info bawaan
fork Flutter — sama seperti Revisi K; impor receipt.dart yang menjadi
yatim ikut dibersihkan); `flutter test` **20/20 lulus** (tidak ada tes
yang terdampak).

## Revisi lanjutan K — Hapus Pelanggan dengan Geser Kiri (oleh DN, 2026-12-02 malam, lanjutan)

Keputusan user (verbatim intinya): "untuk pelanggan yang tampil dari
hasil import bisa dihapus dari list-nya dengan cara slide ke kiri dan
akan timbul pop up konfirmasi hapus pelanggan." User menyebut ini
revisi TERAKHIR dari rangkaian revisi malam ini.

- **Geser kiri = hapus**: setiap baris di daftar Pelanggan kini
  `Dismissible` arah endToStart (geser ke kiri) dengan latar merah
  ikon tempat sampah (`CustomerDeleteBackground`) yang tersingkap
  selama menggeser. Melekat per baris, jadi bekerja apa pun filter
  yang aktif (pemilih berkas, RBM, pencarian teks).
- **Dialog konfirmasi** (`confirmDeleteCustomerDialog`, pola sama
  dengan dialog "Hapus semua pelanggan" di Pengaturan): judul "Hapus
  pelanggan?", isi menyebut nama pelanggan ("Pelanggan <nama> akan
  dihapus beserta seluruh tagihannya. Tindakan ini tidak dapat
  dibatalkan."), tombol "Batal" (teks) dan "Hapus" (merah). Terhubung
  lewat `confirmDismiss`: Batal / menutup dialog mengembalikan baris
  ke posisi semula — tidak terhapus, tidak hilang dari daftar.
- **Cakupan hapus** (`AppDb.deleteCustomer`, satu transaksi): baris
  pelanggan + seluruh tagihannya di `bills`. Dokumen struk tersimpan
  (`documents`) dan `print_log` TIDAK ikut dihapus — keduanya catatan
  historis berbentuk snapshot teks (nama/nomor/total tersimpan sebagai
  teks), mengikuti pola integritas data yang sudah ada. Setelah
  terhapus, daftar dimuat ulang (hitungan jumlah pelanggan dan daftar
  pemilih berkas ikut segar).

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
deprecated_member_use bawaan fork Flutter — sama seperti Revisi J);
`flutter test` **20/20 lulus** (19 lama + 1 tes widget baru: kerangka
uji kecil memakai latar + dialog ASLI — geser memunculkan dialog
berisi nama, Batal mempertahankan baris, Hapus menghilangkan baris;
HomeScreen utuh tidak dipompa karena butuh database/izin).

## Revisi lanjutan J — Tambah Pelanggan Manual DIHAPUS (oleh DN, 2026-12-02 malam, lanjutan)

Keputusan user (verbatim intinya): "hilangkan tambah pelanggan manual,
karena kita hanya memakai data dari excel yang akan kita pakai."

- **Item menu "Tambah Pelanggan" DIHAPUS** dari bottom sheet Menu.
  Menu kini tinggal 4 item: Cari Dokumen, Riwayat Import, Riwayat
  Cetak, Pengaturan.
- **Form pelanggan kini HANYA mode sunting**: `CustomerFormDialog`
  berubah dari tambah/ubah menjadi khusus ubah (`existing` kini wajib,
  judul selalu "Ubah Pelanggan"). Mode tambah tidak lagi bisa dibuka
  dari mana pun; cabang kode mode tambah (penanda "Input manual" untuk
  pelanggan baru dari form + pencarian penanda via IDPEL) dibersihkan.
  Suntingan mempertahankan id, status arsip, dan penanda sumber apa
  adanya. Supaya form sunting tetap terjangkau, Detail Pelanggan kini
  punya tombol pensil "Ubah data pelanggan" di kartu kepala (di atas
  tombol arsip) yang membuka form ini; sebelumnya form ubah tidak
  punya pintu masuk sama sekali.
- **Teks keadaan kosong layar Pelanggan berubah**: tidak lagi menyebut
  tambah manual — kini "Import file Excel untuk mulai mengisi daftar
  pelanggan." **Ini MENYIMPANG dari teks aplikasi lama** ("Import file
  Excel atau tambahkan pelanggan secara manual melalui menu.") atas
  keputusan user sendiri.
- **Pemilih file halaman depan TIDAK diubah**: daftar sumber tetap
  data-driven dari `AppDb.customerSources()`; pilihan "Input manual"
  hilang sendiri bila tidak ada pelanggan berpenanda itu. Pelanggan
  manual lama yang telanjur dibuat user saat uji coba TIDAK dihapus
  dan TIDAK dimigrasi.

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
deprecated_member_use bawaan fork Flutter — sama seperti Revisi I);
`flutter test` **19/19 lulus** (tidak ada tes yang terdampak).

## Revisi lanjutan I — Menu Arsip menjadi Riwayat Cetak (oleh DN, 2026-12-02 malam, lanjutan)

Permintaan user (dari screenshot Menu): "rubah fungsi tampilkan
pelanggan arsip menjadi hasil riwayat cetak struk di hari ini dan buat
juga ada tampilan rekap perbulannya, dan berikan juga jumlah total
rupiah dan lembarnya yang dicetak hari itu juga." Ditambah revisi
visual lanjutan dari user: Rekap Bulanan dilengkapi GRAFIK BATANG.

- **Pencatatan cetak (fondasi)**: tabel baru `print_log` (DB naik ke
  versi 4, migrasi onUpgrade; skema: id, printed_at ISO, document_number,
  customer_name, total INTEGER boleh NULL). Satu baris dicatat di
  `ReceiptScreen._print` HANYA saat `PrinterService.printText` berhasil
  terkirim (satu pengiriman = satu lembar; cetak ulang = baris baru,
  memakai nomor dokumen + total dokumen saat itu). "Cetak uji" di layar
  Printer TIDAK dicatat (tidak pernah memanggil insertPrintLog).
  `deleteAllData` kini ikut membersihkan print_log.
- **Menu berubah (keputusan user)**: item "Tampilkan Pelanggan Arsip"
  di bottom sheet Menu DIGANTI "Riwayat Cetak" (ikon print_outlined,
  subjudul "Struk yang dicetak hari ini dan rekap bulanan."). Toggle
  tampil-arsip HILANG dari layar Pelanggan (daftar selalu pelanggan
  aktif; field `_showArchived` dihapus). Fungsi arsip pelanggan sendiri
  TETAP ada di Detail Pelanggan — yang hilang hanya cara melihatnya
  dari menu. Ini menyimpang dari spesifikasi video §4 atas perintah
  user sendiri.
- **Layar Riwayat Cetak** (`print_history_screen.dart`, tema gelap
  aplikasi): bagian "Hari Ini" — kartu ringkasan TOTAL RUPIAH hari ini
  + JUMLAH LEMBAR hari ini, lalu daftar cetakan hari ini (jam HH:mm,
  nama, nomor dokumen monospace, total; terbaru dulu); kosong ->
  "Belum ada struk yang dicetak hari ini." Bagian "Rekap Bulanan" —
  **grafik batang** (`MonthlyPrintBarChart`, widget Flutter bawaan
  Container/Row/Column TANPA dependensi grafik baru): satu batang per
  bulan, tinggi sebanding total rupiah bulan itu (dinormalisasi ke
  total terbesar, tinggi plot 110px, minimum 4px), batang cyan
  (TmColors.accent) di atas kartu gelap, nilai `formatRupiahCompact`
  ("Rp 2,5 jt" / "Rp 850 rb") di atas batang, label bulan pendek
  ("Des 26", helper `periodShortLabel`) di bawah batang; grafik
  menampilkan maks 6 bulan terakhir, kronologis (terbaru di kanan).
  Di bawah grafik, daftar bulan (nama bulan + tahun, jumlah lembar,
  total rupiah). Mengetuk batang ATAU baris bulan membuka
  `PrintMonthDetailScreen` (daftar cetakan bulan itu: tanggal-jam,
  nama, nomor dokumen, total).
- **Agregasi** dihitung dengan helper murni di models.dart
  (`summarizePrintEntries`, `printEntriesForDay`,
  `summarizePrintMonths`, `printClockLabel`) di atas
  `AppDb.printLog()` — entri tanpa nominal tetap dihitung lembarnya,
  rupiahnya 0.

Verifikasi: `flutter analyze` **0 error, 0 warning** (28 info
deprecated_member_use bawaan fork Flutter — bertambah 1 dari berkas
layar baru); `flutter test` **19/19 lulus** (13 lama + 6 baru: agregasi
hari ini, agregasi per bulan, bolak-balik map PrintLogEntry + label
jam, formatRupiahCompact, periodShortLabel, widget grafik batang —
label tampil dan ketuk batang memanggil rincian bulan).

## Revisi lanjutan G/H (oleh DN, 2026-12-02 malam, lanjutan)

Dari screenshot user atas editor Template Baru (placeholder tanggal di
pratinjau masih menampilkan contoh lama 02/11/2026 dari data contoh,
dan chip placeholder dinilai terlalu besar):

- **Revisi G — Tanggal & jam dokumen = saat render/cetak**: ditemukan
  akar masalahnya — `renderReceipt` sendiri sudah benar (bawaan
  `DateTime.now()`, format dd/MM/yyyy dan HH:mm), tetapi PEMANGGILNYA
  mengoper waktu lain: Rincian Tagihan mengoper tanggal PEMBUATAN
  dokumen (`doc.createdAt`) dan pratinjau editor mengoper contoh tetap
  `DateTime(2026, 11, 2, 9, 30)`. Keduanya kini TIDAK mengoper `now`
  lagi, jadi {{document_date}} = tanggal hari ini (dd/MM/yyyy, contoh
  02/11/2026) dan {{document_time}} = jam saat itu juga (HH:mm 24 jam)
  di semua render. Selain itu tombol Cetak di Rincian Tagihan kini
  ME-RENDER ULANG struk tepat sebelum mengirim ke printer (hasil render
  segar disimpan ke dokumen + ditampilkan), supaya jam pada cetakan
  adalah jam mencetak dan pratinjau = cetakan. Nama placeholder tidak
  berubah; template lama/bawaan tetap berlaku. Tes baru: format persis
  "02/11/2026 19:05" + pola regex dd/MM/yyyy & HH:mm, dan nilai bawaan
  (tanpa argumen now) berasal dari waktu render.
- **Revisi H — Chip placeholder kecil dan rapi**: chip di editor
  template diganti dari ActionChip bawaan besar menjadi chip ringkas:
  teks 12.5px, labelPadding horizontal 5, padding horizontal 3,
  `MaterialTapTargetSize.shrinkWrap` + `VisualDensity.compact`, Wrap
  spacing/runSpacing 6. Semua 10 chip tetap ada dengan urutan sama
  ("Jam dokumen" terakhir). Tes widget baru memastikan 10 chip tampil
  dan tinggi chip < 36px.

Verifikasi: `flutter analyze` **0 error, 0 warning** (27 info
deprecated_member_use bawaan fork Flutter — bertambah 1 dari berkas
tes yang kini mengimpor material.dart); `flutter test` **13/13 lulus**
(10 lama + 2 tes Revisi G + 1 tes widget Revisi H).

## Revisi lanjutan D/E/F (oleh DN, 2026-12-02 malam, lanjutan)

Dari screenshot user atas layar import (build hasil Revisi A/B/C):

- **Revisi D — Pemetaan kolom ringkas**: bagian "3. Pemetaan kolom" tidak
  lagi 11 DropdownButtonFormField bertumpuk tinggi. Sekarang satu kartu
  gelap berisi 11 baris ramping: label field di kiri (13px, maks 2 baris)
  + DropdownButton ramping (isDense, tanpa garis bawah) di kanan; nilai
  terpetakan tampil cyan, belum terpetakan tampil redup. Tinggi per baris
  ±38px sehingga seluruh pemetaan ±420px (±satu tinggi layar). Semua 11
  field tetap ada; auto-pemetaan, peringatan merah kolom mirip ganda,
  teks penjelasan RP TAG, catatan mode perbarui, dan field manual "Bulan
  tagihan (YYYY-MM)" (kini isDense) tidak berubah. Tidak ada scroll
  bersarang — tetap di ListView utama layar.
- **Revisi E — Pratinjau import DIHILANGKAN**: chip statistik
  Total/Valid/Duplikat/Bermasalah dan daftar "Contoh 20 baris pertama"
  beserta peringatan per barisnya (termasuk peringatan "ID terbaca
  sebagai angka" — field `idNumeric` ikut dihapus sebagai kode mati)
  tidak lagi ditampilkan; langkah "4. Pratinjau dan import" hilang dari
  layar. Yang DIPERTAHANKAN: "Kebijakan duplikat" (Lewati/Perbarui)
  DIPINDAH ke panel bawah, tepat di atas tombol "Import <n> baris"
  (n = total baris terurai semua berkas), dan dialog konfirmasi
  "Jalankan import?" tetap menampilkan hitungan baris
  diproses/valid/bermasalah dari hasil uraian saat itu juga. Layar Hasil
  Import tidak berubah. **Ini MEMBATALKAN keputusan sebelumnya**
  (pertanyaan terbuka #2) yang mempertahankan pratinjau demi kesamaan
  dengan aplikasi lama — keputusan user terbaru yang berlaku: pratinjau
  dihapus karena isinya tergantung pemetaan yang dipilih.
- **Revisi F — Pemilih file halaman depan (penegasan user)**: implementasi
  Revisi C diverifikasi sudah sesuai — pill pemilih berkas memang berada
  di halaman depan Pelanggan sebagai pemilih berkas aktif ("Semua file"
  / nama berkas / "Input manual"). Diperjelas TANPA mengubah perilaku:
  keterangan "File Excel yang ditampilkan" di atas tombol + ikon panah
  pemilih (expand_more) di ujung kanan tombol (OutlinePillButton kini
  mendukung `trailingIcon` opsional; label panjang kini terpotong
  ellipsis agar tidak meluap).

Verifikasi: `flutter analyze` **0 error, 0 warning** (26 info
deprecated_member_use bawaan fork Flutter — satu berkurang dari
sebelumnya karena field pemetaan lama hilang); `flutter test` 10/10
lulus (tidak ada tes yang terdampak — tes hanya mencakup logika
model/struk).

## Aturan RBM asli diterapkan (oleh DN, 2026-12-02 malam, lanjutan)

User menjelaskan aturan RBM yang sebenarnya dan DN memverifikasinya
terhadap berkas asli user `Buku__26.xlsx` (25 baris data — cocok
sempurna, distribusi A=2, B=4, C=13, D=3, E=3):

- **RBM = huruf TERAKHIR dari rangkaian huruf sebelum angka di ujung
  KDDK.** Format KDDK: awalan huruf + satu huruf A–E + angka urut.
  Contoh nyata: TDCCCHA12700 -> A, TDCCCHB08000 -> B, TDCCCHC01100 -> C,
  TDCCCHD24600 -> D, TDCCCHE05200 -> E.
- **Angka di ujung KDDK adalah nomor urut pelanggan di dalam RBM-nya**
  (makin kecil makin awal); daftar tersaring satu RBM kini diurutkan
  berdasarkan nomor urut ini menaik.
- KDDK kosong / tidak berakhiran huruf+angka / huruf di luar A–E ->
  tidak masuk RBM mana pun (hanya tampil di "Semua RBM").

Penurunan sementara (mod 5) di `rbmFromKddk` DIGANTI aturan ini;
ditambah `kddkSeqNo` untuk pengurutan dan tes unit memakai contoh nyata
di atas. Pertanyaan terbuka #1 (aturan RBM) TERTUTUP. **KOREKSI catatan
lama: TDCCCHD24600 adalah RBM D — catatan sebelumnya yang menyebutnya
RBM A itu SALAH** (berasal dari tebakan saat bedah video).

Verifikasi: `flutter analyze` **0 error, 0 warning** (27 info
deprecated_member_use bawaan fork Flutter, sama seperti sebelumnya);
`flutter test` 10/10 lulus (tes RBM lama diganti tes aturan asli +
tes nomor urut baru).

## Revisi pasca-uji user (oleh DN, 2026-12-02 malam, lanjutan)

User memasang build penyelarasan 1:1 dan menyatakan "aplikasinya sudah
bagus", dengan 3 revisi (revisi pemilihan RBM belum dirinci user —
TIDAK diubah sama sekali):

- **Revisi A — Rupiah tagihan sembunyi sampai terisi**: kartu ringkasan
  Rincian Tagihan tidak lagi menampilkan baris "Rupiah tagihan" selama
  nominal kosong (muncul setelah diisi lewat dialog edit); "Total bayar"
  tetap tampil ("-" selama kosong). Di struk (pratinjau + cetak),
  `renderReceipt` kini MENGHILANGKAN baris template yang memuat
  {{billing_amount}} bila nominal kosong — isi template tersimpan user
  tidak diubah, ini murni aturan render.
- **Revisi B — Bulan selalu bulan berjalan**: import tidak lagi memakai
  kolom bulan dari Excel sama sekali (sebelumnya kolom bulan yang
  terbaca menimpa bawaan). Periode tagihan = bulan berjalan saat import,
  atau nilai field manual baru "Bulan tagihan (YYYY-MM)" per berkas di
  layar import — satu-satunya jalan mengganti bawaan. Dokumen Rincian
  Tagihan baru (dan Muat ulang) juga bawaan bulan berjalan; nominal tetap
  dari tagihan terbaru. Dropdown pemetaan "Bulan tagihan" dipertahankan
  untuk kesetaraan tampilan, tetapi nilainya tidak lagi dipakai.
- **Revisi C — Pemilih berkas di layar Pelanggan**: DB naik ke versi 3
  (kolom `customers.source_file`, migrasi onUpgrade). Import menandai
  pelanggan baru dengan nama berkas; mode Perbarui memindahkan penanda
  ke berkas terakhir yang mengimport; form manual berpenanda "Input
  manual"; pelanggan lama tanpa penanda tampil sebagai "Import awal".
  Layar Pelanggan: pill "Semua file"/nama berkas di bawah baris
  Import/RBM membuka sheet radio "Pilih File" (Semua file + berkas
  terbaru dulu + Input manual bila ada). Filter berkas berlaku BERSAMAAN
  dengan pencarian teks dan RBM; hitungan "<n> pelanggan" ikut tersaring.

Verifikasi: `flutter analyze` **0 error, 0 warning** (27 info
deprecated_member_use bawaan fork Flutter, termasuk 4 dari RadioListTile
sheet baru — pola sama dengan Pilih RBM); `flutter test` 9/9 lulus
(tes revisi A diperbarui dari perilaku "-" lama + 2 tes baru).

## Penyelarasan UI 1:1 dengan aplikasi lama (oleh DN, 2026-12-02 malam)

Patokan: `docs/referensi-ui/SPESIFIKASI-VIDEO-2026-12-02.md` (bedah rekaman
layar aplikasi lama v1.0.2) + CATATAN.md + screenshot 01–12. Standar user:
"harus sama persis". Mesin lama TIDAK diubah (aktivasi Supabase + heartbeat,
SQLite, parser Excel, logika struk, Bluetooth printing).

Sudah diselaraskan (tema gelap global: bg hitam kehijauan ±#0B1512, aksen
cyan muda ±#7ED6E8, teal gelap ±#0E4D4A, kartu gelap, field outline floating
label, tombol pill):

- **Aktivasi Perangkat**: ikon gembok cyan, kartu Device ID (fingerprint +
  UUID monospace + tombol salin), snackbar persis "Device ID disalin. Kirim
  ke admin.", field Kode aktivasi (ikon kunci, monospace berjarak), tombol
  "Aktifkan Perangkat", catatan kaki heartbeat.
- **Password admin lokal (BARU)**: Buat Password Administrator (min 3
  karakter, 2 field + ikon mata, teks persis spesifikasi), layar buka kunci
  sesi, Ganti Password (3 field, spesifikasi §13), "Keluar" mengunci sesi.
  Hash SHA-256 di secure storage.
- **Pelanggan**: judul besar, cari pill ("Cari nama, ID, alamat, atau KDDK"),
  pill cyan "Import Excel" + outline "Pilih RBM", baris pelanggan (avatar
  teal, pin alamat, "ID: … • Tarif: … • Daya: … VA", chevron), kaki
  "<n> pelanggan", tombol floating teal "Menu", keadaan kosong persis.
- **Menu bottom sheet** 5 item persis (Tambah Pelanggan, Cari Dokumen,
  Riwayat Import, Tampilkan Pelanggan Arsip [toggle aktif/arsip],
  Pengaturan) lengkap dengan subjudulnya.
- **Pilih RBM**: bottom sheet radio Semua RBM + RBM A–E; RBM diturunkan
  dari KDDK dengan aturan asli (huruf sebelum angka ujung; lihat seksi
  "Aturan RBM asli diterapkan").
- **Import 4 langkah** per berkas (multi-berkas revisi 2 tetap): teks format
  .xlsx, daftar berkas terlihat + hapus per berkas, dropdown Sheet + Baris
  header, teks hijau "Header terdeteksi pada baris N.", daftar kolom asli
  "A = IDPEL, …", peringatan merah kolom mirip (teks persis untuk
  RPTAG ganda), penjelasan RP TAG/RPTAG, pemetaan dropdown 11 field,
  catatan mode perbarui, chip Total/Valid/Duplikat/Bermasalah, kebijakan
  duplikat Lewati|Perbarui, "Contoh 20 baris pertama" + peringatan ID angka
  (teks persis), dialog konfirmasi "Jalankan import?", layar Hasil Import
  (centang cyan, statistik 5 baris, daftar berhasil) + Riwayat Import.
  Revisi 3: bulan bawaan selalu bulan berjalan.
- **Detail Pelanggan**: kartu kepala (avatar, "Pelanggan aktif", ikon
  arsip), baris ID pelanggan + ikon salin, KDDK, Tarif, Daya, Alamat,
  Terakhir diperbarui; tombol "Cetak Struk Tagihan" selalu aktif (revisi 1)
  + catatan "Rincian dibuat dari data tagihan terbaru."; Riwayat Dokumen
  (keadaan kosong persis). Di bawahnya tetap ada kelola Tagihan rebuild
  (tambah tagihan manual + tandai lunas) — fungsi v1 yang dipertahankan.
- **Rincian Tagihan**: dokumen tersimpan bernomor DOK-YYYYMMDD-XXXX +
  "Muat ulang" (nomor & isi diperbarui dari tagihan terbaru), kartu rincian
  (Bulan, Rupiah tagihan, Admin global bila ada, kotak teal "Total bayar",
  "-" tanpa nominal), pratinjau kertas putih 58/80, tombol floating hijau
  "TM" -> sheet edit Bulan (dialog format YYYY-MM persis) & Rupiah tagihan.
  **Cari Dokumen** mencari dokumen tersimpan.
- **Pengaturan**: Biaya admin global (teks penjelasan persis, field
  terformat "Rp 3.000" otomatis, helper persis, "Simpan Pengaturan" ->
  snackbar "Pengaturan disimpan."), baris Printer / Template Struk /
  Ganti Password / Keluar (subjudul persis), kartu merah "Hapus semua
  pelanggan" (menghapus pelanggan + tagihan + dokumen + riwayat import).
- **Printer**: kartu info biru (teks persis), keadaan kosong persis,
  tombol "+ Tambah printer", dialog lengkap (Nama printer + helper, ID
  perangkat, Pilih perangkat Bluetooth dari daftar bonded, Jenis koneksi,
  Lebar kertas, Jadikan printer default), cetak uji. Printer default
  dipakai langsung oleh Rincian Tagihan saat mencetak.
- **Template Struk**: daftar template bernama + chip Default, tombol
  "Buat Template dari Foto" (OCR ML Kit lokal, foto tidak diunggah) +
  "Buat Template Manual", kartu info OCR persis, keadaan kosong persis.
  **Editor**: Nama template (hint persis), sakelar default + subteks
  persis, isi template = template bawaan PERSIS teks spesifikasi §12,
  helper placeholder, 9 chip lama + chip BARU "Jam dokumen"
  {{document_time}} tepat setelah "Tanggal dokumen" (revisi 4),
  pratinjau 58/80 dengan data contoh spesifikasi (Rp 100.000 + admin
  Rp 2.500 = Rp 102.500, November 2026), Simpan Template / Kembali.

Verifikasi: `flutter analyze` **0 error, 0 warning** (23 info: 22
deprecated_member_use bawaan fork Flutter 3.50 + 1 saran gaya);
`flutter test` 7/7 lulus. DB naik ke versi 2 dengan migrasi onUpgrade
(kolom kddk/meter_no/note/updated_at + tabel documents, import_history,
templates, printers). APK TIDAK dibangun di VM (sesuai aturan) — build
berikutnya di HP user memakai konfigurasi compileSdk 37 yang sudah terbukti.

## Pertanyaan terbuka (perlu konfirmasi dari perilaku aplikasi lama)

1. ~~**Aturan RBM dari KDDK**~~ — **TERTUTUP (2026-12-02)**: aturan asli
   sudah diketahui dari user dan terverifikasi (lihat seksi "Aturan RBM
   asli diterapkan" di atas). Catatan lama di sini yang menyebut
   TDCCCHD24600 -> RBM A adalah SALAH; yang benar RBM D.
2. ~~**"Contoh 20 baris pertama"**~~ — **TERTUTUP (2026-12-02)**: user
   memutuskan pratinjau DIHAPUS (Revisi E) karena isinya tergantung
   pemetaan yang dipilih. Keputusan lama "pertahankan pratinjau demi
   kesamaan dengan aplikasi lama" DIBATALKAN; lihat seksi "Revisi
   lanjutan D/E/F" di atas.
3. **"Muat ulang" di Rincian Tagihan**: diasumsikan memperbarui dokumen
   yang sama (nomor diganti baru + isi dari tagihan terbaru), bukan
   membuat dokumen tambahan. Perilaku asli belum teramati.
4. **Layar buka kunci password**: teksnya tidak terekam (rekaman hanya
   memuat Buat Password). Judul "Password Administrator" + satu field
   "Password" + tombol "Masuk" dibuat mengikuti pola lama; teks sambutan
   karangan DN: "Masukkan password administrator untuk membuka aplikasi TM
   di perangkat ini."
5. **Helper dialog Rupiah tagihan** terpotong di video ("Kosongkan bila
   nominal tidak ter…"); dipakai "Kosongkan bila nominal tidak tersedia."
6. **Template bawaan**: CATATAN.md dan spesifikasi video beda spasi pada
   baris "Tanggal" dan "TOTAL BAYAR"; yang dipakai adalah versi
   spesifikasi video (sumber primer dari rekaman).

## Riwayat sebelumnya (ringkas)

- Kode v1 oleh DN (2026-12-02): fondasi aktivasi/heartbeat, SQLite,
  pelanggan, impor multi-berkas, struk + 4 revisi. `flutter analyze` 0
  error; diperiksa ulang OpenCode di HP (Flutter 3.50.1): 0 error.
- Build APK debug BERHASIL di HP user (OpenCode, build #9): 157 MB,
  package com.tm.customermanager, compileSdk 37/targetSdk 36/minSdk 24,
  SHA-256 ef7ffc3f…a6. Workaround ARM64 (qemu aapt2, CMake/Ninja native,
  shim clang) hanya di mesin HP, TIDAK di repo. Merge d934155 menyinkronkan
  repo dengan konfigurasi HP (compileSdk 37, tanpa pin plugin).
- Build APK debug BERHASIL di HP user (OpenCode, build #10, commit 7e218ec):
  `flutter build apk --debug` selesai dalam 331,3 s (log `~/tm-build10.log`).
  Hasil: 228.506.320 byte, package `com.tm.customermanager` versi 1.0.0
  (versionCode 1), minSdk 24/targetSdk 36/compileSdk 37, SHA-256
  `8fa871da34863d13c5e31453368fa44ff811875ab1b484eab99a8373231f1350`.
  Disalin ke `/sdcard/Download/TM-debug.apk` (SHA-256 identik). Catatan mesin:
  `flutter` tidak ada di PATH, build memakai biner absolut
  `/root/toolchain/flutter-3.50.1/bin/flutter`; tidak ada perubahan kode.
- Build APK debug BERHASIL di HP user (OpenCode, build #11, commit a449e79):
  build revisi lengkap A–L; `flutter build apk --debug` selesai dalam 125,1 s
  (log `~/tm-build11.log`). Hasil: 228.526.683 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 1), minSdk 24/targetSdk
  36/compileSdk 37, SHA-256
  `2dd1fe00b4b711d2722e87c3cf3161050448ff92b9de859b6b3515a454ca3e18`.
  Disalin ke `/sdcard/Download/TM-debug.apk` (SHA-256 identik). Tidak ada
  perubahan kode; build memakai biner absolut
  `/root/toolchain/flutter-3.50.1/bin/flutter` karena `flutter` tidak ada di
  PATH.
- Build APK debug BERHASIL di HP user (OpenCode, build #12 = build final,
  commit 0473f77): revisi A–T — fungsi lengkap + tema Midnight Neon + teks
  berjalan TM DESIGN BY DN + font Inter + bagikan/impor template.
  `flutter build apk --debug` selesai dalam 132,6 s (log
  `~/tm-build-final.log`). Hasil: 228.547.022 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 1), minSdk 24/targetSdk
  36/compileSdk 37, SHA-256
  `3fb7f6937a7dd3b16f81c008f48648e6072b642ae1e38d3bddaf3303648303b7`.
  Disalin ke `/sdcard/Download/TM-debug.apk` (SHA-256 identik). Tidak ada
  perubahan kode; build memakai biner absolut
  `/root/toolchain/flutter-3.50.1/bin/flutter` karena `flutter` tidak ada di
  PATH.
- Build RELEASE `--split-per-abi` GAGAL (OpenCode, commit 4b9eab4, revisi
  U+V+W+X+Y+Z) pada `:app:minifyReleaseWithR8`:
  `ERROR: R8: Missing class com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions$Builder`
  (juga devanagari/japanese/korean, direferensikan
  `google_mlkit_text_recognition.TextRecognizer.initialize`) →
  `Compilation failed to complete`, `BUILD FAILED in 4m 31s`. Bukan masalah
  signing; konfigurasi signing TIDAK diubah dan kode aplikasi TIDAK diubah.
  Log `~/tm-build-release.log`.
- Cadangan darurat APK debug BERHASIL (OpenCode, commit 4b9eab4, revisi
  U+V+W+X+Y+Z): `flutter build apk --debug` selesai dalam 151,3 s (log
  `~/tm-build-cadangan.log`). Hasil: 228.555.763 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 1), minSdk 24/targetSdk
  36/compileSdk 37, SHA-256
  `2228fcb502bfb4db6cf98aad0c4e0e7cb6911164a4c2e24ebd21f2d382bf1a49`.
  Disalin ke `/sdcard/Download/TM-debug.apk` (SHA-256 identik) — yang
  terpasang adalah hasil CADANGAN DEBUG, bukan release. Build memakai biner
  absolut `/root/toolchain/flutter-3.50.1/bin/flutter` karena `flutter` tidak
  ada di PATH.
- Build RELEASE `--split-per-abi` (OpenCode, commit 0ade80f) GAGAL pada
  `:app:compileFlutterBuildRelease` — perbaikan R8 ProGuard sudah lolos
  (tidak ada lagi error `minifyReleaseWithR8`), tetapi AOT gagal karena
  artefak engine release tidak ada:
  `Target android_aot_release_android-arm64 failed: ProcessException: Failed to find "/root/toolchain/flutter-3.50.1/bin/cache/artifacts/engine/android-arm64-release/linux-arm64/gen_snapshot" in the search path.`
  (arm/arm64/x64 semua sama), `BUILD FAILED in 5m 3s`. Bukan masalah
  signing; signing dan kode aplikasi TIDAK diubah. Log
  `~/tm-build-release2.log`.
- Build RELEASE `--split-per-abi` BERHASIL (OpenCode, commit 0ade80f: ikon
  launcher 6B tanpa titik + perbaikan R8 ProGuard + Revisi AA hierarki teks
  kartu pelanggan): `flutter build apk --release --split-per-abi` selesai
  dalam 762,9 s (log `~/tm-build-release4.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-release-arm64.apk`: 33.833.686 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 2001), minSdk 24/
  targetSdk 36/compileSdk 37, SHA-256
  `264e27c8463e13d6996a1fdf98b3a20a454754fd5e45591fc96816461e46b97f`.
  Varian lain: `app-armeabi-v7a-release.apk` 27.388.404 byte,
  `app-x86_64-release.apk` 35.755.127 byte. Signing dan kode aplikasi TIDAK
  diubah.
  **Workaround toolchain (di luar repo):** SDK hanya punya `gen_snapshot`
  Android versi linux-x64, sedangkan host aarch64. Dibuat shim
  `.../android-{arm,arm64,x64}-release/linux-arm64/gen_snapshot` yang
  menjalankan biner x64 via `qemu-x86_64 -L /usr/x86_64-linux-gnu`, dengan
  `LD_PRELOAD=/tmp/opencode/host_maps_shim.so` pada qemu dan `-U LD_PRELOAD`
  untuk guest. Shim host ini mencegah qemu crash saat membaca
  `/proc/self/maps` (bug qemu-user di proot). Tanpa shim: qemu SIGSEGV;
  rahasia build release di mesin ini ada pada shim tersebut.
- Cadangan darurat APK debug BERHASIL (OpenCode, commit 0ade80f: ikon
  launcher 6B tanpa titik + perbaikan R8 ProGuard + Revisi AA hierarki teks
  kartu pelanggan): `flutter build apk --debug` selesai dalam 151,1 s (log
  `~/tm-build-cadangan2.log`). Hasil: 228.556.322 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 1), minSdk 24/targetSdk
  36/compileSdk 37, SHA-256
  `9786b88faacbe363c9985e8863fb83a5dac392d2a541286b88d7fda5af4e7d0d`.
  Disalin ke `/sdcard/Download/TM-debug.apk` (SHA-256 identik) — yang
  terpasang adalah hasil CADANGAN DEBUG, bukan release. Build memakai biner
  absolut `/root/toolchain/flutter-3.50.1/bin/flutter` karena `flutter` tidak
  ada di PATH.
- Build RELEASE `--split-per-abi` BERHASIL untuk Revisi AB + AC + AD
  (OpenCode; kode aplikasi = commit b11d8b5, dibangun dari HEAD 2e36108 yang
  hanya menambah catatan ALUNA di STATUS.md): `flutter build apk --release
  --split-per-abi` selesai dalam 473,7 s (log `~/tm-build-release-ab.log`).
  Hasil arm64 disalin (menimpa yang lama) ke
  `/sdcard/Download/TM-release-arm64.apk`: 33.899.266 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 2001), minSdk 24/
  targetSdk 36/compileSdk 37, SHA-256
  `49575d4fe36d55761706332492ad154ed83d594547df7aa803e58d39ecaf2233`.
  Varian lain: `app-armeabi-v7a-release.apk` 27.404.832 byte,
  `app-x86_64-release.apk` 35.755.171 byte. Shim `gen_snapshot`, signing,
  dan kode aplikasi TIDAK diubah.
- Build RELEASE `--split-per-abi` (OpenCode, commit f43a41f, revisi
  AB+AC+AD+AE) GAGAL pada percobaan pertama di
  `:bluetooth_classic:checkReleaseAarMetadata`: `20 issues were found when
  checking AAR metadata`, dependensi seperti `androidx.fragment:fragment:1.7.1`
  dan `androidx.window:window:1.2.0` mensyaratkan compileSdk >= 34 sedangkan
  `:bluetooth_classic is currently compiled against android-31`;
  `BUILD FAILED in 971,6 s` (log `~/tm-build-release-ae.log`). Bukan masalah
  signing/AOT (AOT dan R8 sudah lewat); signing dan kode aplikasi TIDAK
  diubah.
- Cadangan darurat APK debug untuk commit f43a41f juga GAGAL dengan akar
  masalah sama (`:bluetooth_classic:checkDebugAarMetadata`,
  `BUILD FAILED in 3m 3s`, log `~/tm-build-cadangan-ae.log`) — APK debug lama
  di folder build tidak dipakai karena bukan hasil commit f43a41f.
- Build RELEASE `--split-per-abi` BERHASIL (OpenCode, commit f43a41f: revisi
  AB+AC+AD+AE — Cari Dokumen bisa dihapus, izin Bluetooth runtime, kotak
  perangkat printer, dan pustaka printer `bluetooth_classic`):
  `flutter build apk --release --split-per-abi` selesai dalam 361,9 s (log
  `~/tm-build-release-ae2.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-release-arm64.apk`: 33.738.405 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 2001), minSdk 24/
  targetSdk 36/compileSdk 37, SHA-256
  `f156ce451b5e97773f387176f5863cbce535954698d7afdf2c0f4fa31010628e`.
  Varian lain: `app-armeabi-v7a-release.apk` 27.260.355 byte,
  `app-x86_64-release.apk` 35.594.310 byte. Signing dan kode aplikasi TIDAK
  diubah.
  **Workaround toolchain (di luar repo):** plugin `bluetooth_classic-0.0.4`
  mematok `compileSdkVersion 31` di pub-cache. Dibuat init script Gradle
  `/root/.gradle/init.d/compile-sdk-37.gradle` yang menaikkan compileSdk
  semua subproject ke 37 pada `afterEvaluate` — tanpa mengubah kode aplikasi,
  plugin di pub-cache, signing, atau shim `gen_snapshot`.
- Build RELEASE `--split-per-abi` BERHASIL (OpenCode, commit ce78b73: revisi
  AF+AG+AI — Riwayat Cetak ringkas + hapus catatan cetak, menu Catatan baru +
  MenuRowCard ringkas, dan pemilih tema manual 6 gaya lewat mengetuk teks
  berjalan): `flutter build apk --release --split-per-abi` selesai dalam
  544,0 s (log `~/tm-build-release-afagai.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-release-arm64.apk`: 33.738.569 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 2001), minSdk 24/
  targetSdk 36/compileSdk 37, SHA-256
  `3a5855bfd87354b3c395a4eff3f49d4e0652be9e5d93970e54cb62956e49c477`.
  Varian lain: `app-armeabi-v7a-release.apk` 27.326.055 byte, SHA-256
  `2a3587c65b8dfec058c521d81198163bfbc1073f0c45cfbf0817b361cc12fac6`;
  `app-x86_64-release.apk` 35.660.010 byte, SHA-256
  `e0896665e8c8f4748972dd8d8d323c010e66cd51e9f83c924c0f659975110166`.
  Build memakai shim qemu `gen_snapshot` dan init script Gradle compileSdk 37
  yang sudah ada; signing, kode aplikasi, shim, dan init script TIDAK diubah.
- Build RELEASE `--split-per-abi` BERHASIL (OpenCode, commit e977fb4: revisi
  AJ — editor Catatan per baris dengan format Teks/Ceklis/Nomor, baris
  tercentang dicoret, nomor urut otomatis): `flutter build apk --release
  --split-per-abi` selesai dalam 229,1 s (log `~/tm-build-release-aj.log`).
  Hasil arm64 disalin ke `/sdcard/Download/TM-release-arm64.apk`:
  33.869.833 byte, package `com.tm.customermanager` versi 1.0.0
  (versionCode 2001), minSdk 24/targetSdk 36/compileSdk 37, SHA-256
  `38b23a632f8cd25d8b3aeb2f57ad5e7e333139d0526af030360da8067e096d03`.
  Varian lain: `app-armeabi-v7a-release.apk` 27.391.783 byte, SHA-256
  `0858b3b112ee536ed711e3630109e83d1ec03bc9cf618faafac748962730cbf5`;
  `app-x86_64-release.apk` 35.660.202 byte, SHA-256
  `8f81e82bfb52ac6f66df7e69bacf864fb59ac817a11c157dfdb632ee6891db62`.
  Build memakai shim qemu `gen_snapshot` dan init script Gradle compileSdk 37
  yang sudah ada; signing, kode aplikasi, shim, dan init script TIDAK diubah.
- Build RELEASE `--split-per-abi` BERHASIL (OpenCode, commit d2ab4bc: revisi
  AK — status kunjungan/pembayaran lewat geser kanan kartu pelanggan: Sudah
  dikunjungi / Janji bayar (pemilih tanggal) / Lunas, kartu merah lembut bila
  belum lunas dan hijau lembut bila lunas, tercatat di tabel visit_status
  DB v6 dan bisa digeser-hapus di Cari Dokumen): `flutter build apk
  --release --split-per-abi` selesai dalam 650,6 s (log
  `~/tm-build-release-ak.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-release-arm64.apk`: 34.066.909 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 2001), minSdk 24/
  targetSdk 36/compileSdk 37, SHA-256
  `92422b25bf394e7ba8387e325abdb7c97815c20490cdf5f34f4306555b390cf2`.
  Varian lain: `app-armeabi-v7a-release.apk` 27.638.011 byte, SHA-256
  `7c1d076c7e322e5affa68717cebc4292e9ceb34a0a5596554320752b75079206`;
  `app-x86_64-release.apk` 35.988.350 byte, SHA-256
  `a7b01b1135e997003861c7047bf86558a90d8dae388a407cd7fe37beba577fbc`.
  Build memakai shim qemu `gen_snapshot` dan init script Gradle compileSdk 37
  yang sudah ada; signing, kode aplikasi, shim, dan init script TIDAK diubah.
- Build RELEASE `--split-per-abi` BERHASIL (OpenCode, commit ae31131: revisi
  AL+AM — lokalisasi Indonesia `id_ID` + `flutter_localizations` untuk semua
  widget Material/kalender, dan seksi rekaman status di Cari Dokumen:
  keterangan berkas Excel asal, saring per status, kelompok per hari, serta
  janji bayar memakai tanggal + jam, DB v8): `flutter build apk --release
  --split-per-abi` selesai dalam 764,2 s (log `~/tm-build-release-am.log`).
  Hasil arm64 disalin ke `/sdcard/Download/TM-release-arm64.apk`:
  34.788.021 byte, package `com.tm.customermanager` versi 1.0.0
  (versionCode 2001), minSdk 24/targetSdk 36/compileSdk 37, SHA-256
  `14330c91b229fdae6e1994f367bb8d896ddb3d97cc59b0bd5108e91bf077f14d`.
  Varian lain: `app-armeabi-v7a-release.apk` 28.506.579 byte, SHA-256
  `64a441e0824caaff7c452a2002de40391fe3cb8253530d7735779c0c86e0b71e`;
  `app-x86_64-release.apk` 36.643.926 byte, SHA-256
  `9ad8273ca4c65085cf51c45fe59ef9b1078871d68967cbcac65015195fe74f06`.
  Build memakai shim qemu `gen_snapshot` dan init script Gradle compileSdk 37
  yang sudah ada; signing, kode aplikasi, shim, dan init script TIDAK diubah.
- Build RELEASE `--split-per-abi` BERHASIL (OpenCode, commit a8a0458: revisi
  AN+AO — Catatan mode teks Bebas bisa menempel utuh, dan Cari Dokumen
  dirombak menjadi dua tab Status Kunjungan | Dokumen dengan pemilih tanggal
  kalender serta kartu catatan ringkas): `flutter build apk --release
  --split-per-abi` selesai dalam 651,0 s (log
  `~/tm-build-release-ao.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-release-arm64.apk`: 34.788.225 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 2001), minSdk 24/
  targetSdk 36/compileSdk 37, SHA-256
  `450115c4a43f0a2be50321025270a96698ca88d8d02374e618e22ee80d0e1ddd`.
  Varian lain: `app-armeabi-v7a-release.apk` 28.523.167 byte, SHA-256
  `bac13f74bbc876a64a0c2d7b1409d0904a408552ebe71bb96f9d35cede4d8cb1`;
  `app-x86_64-release.apk` 36.644.130 byte, SHA-256
  `20c2338a81eee2bc2bf0e3d04afb8e92cf67991b95759c3f0b97163123bcf6e9`.
  Build memakai shim qemu `gen_snapshot` dan init script Gradle compileSdk 37
  yang sudah ada; signing, kode aplikasi, shim, dan init script TIDAK diubah.
- Build RELEASE `--split-per-abi` BERHASIL (OpenCode, commit 28c1804: revisi
  AP+AQ+AR+AS+AT+AU — Detail Pelanggan lebih lega, cetak struk sejajar lebar
  kertas, tab Detail berisi rekap kunjungan, Riwayat Cetak bisa diklik + grafik
  Per hari/Per bulan, gaya Catatan Bebas/Ceklis/Nomor + tombol Salin, dan
  bagikan struk sebagai gambar/teks): `flutter build apk --release
  --split-per-abi` selesai dalam 755,8 s (log
  `~/tm-build-release-apau.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-release-arm64.apk`: 34.853.877 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 2001), minSdk 24/
  targetSdk 36/compileSdk 37, SHA-256
  `e39ddaa07cb3f3e745c1900dee864174d36f26ba61df8d5882c8753be2246ad9`.
  Varian lain: `app-armeabi-v7a-release.apk` 28.539.667 byte, SHA-256
  `17e2f257cc5bd63a721fa74c84451cfe9579a4c93f5697b72b1861080dd6c423`;
  `app-x86_64-release.apk` 36.644.246 byte, SHA-256
  `5ee02e3666e2ae76b0b563b7e1aa1592e2d2abba3854dc35ffa3ea53b6e78dac`.
  Build memakai shim qemu `gen_snapshot` dan init script Gradle compileSdk 37
  yang sudah ada; signing, kode aplikasi, shim, dan init script TIDAK diubah.
  Build ulang dari HEAD `71759d5` (kode aplikasi identik dengan `28c1804`,
  beda hanya STATUS.md) juga sukses dalam 142,6 s memakai cache Gradle;
  ketiga APK identik byte-per-byte (SHA-256 sama seperti di atas).
- Build RELEASE `--split-per-abi` BERHASIL (OpenCode, merge commit 1dc1814:
  revisi AV+AW — cetak baku semua printer dengan penyiapan ESC/POS + sanitasi
  ASCII, dan import data besar per berkas dalam satu transaksi DB via
  `AppDb.importBatch` + penanganan error menyeluruh): `flutter build apk
  --release --split-per-abi` selesai dalam 605,9 s (log
  `~/tm-build-release-avaw.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-release-arm64.apk`: 34.853.877 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 2001), minSdk 24/
  targetSdk 36/compileSdk 37, SHA-256
  `7e1f9a6f05783afca2bc0789f2811b6431e745d240bc7ce5002f9d17a04e8fda`.
  Varian lain: `app-armeabi-v7a-release.apk` 28.556.051 byte, SHA-256
  `73394df191ed215d7a3dd1f42d4c0f270d04533deedc9dfe9c522800759154cf`;
  `app-x86_64-release.apk` 36.709.782 byte, SHA-256
  `7311fdc38abbfafdcab29fa1663fc7f3f25cdb409ca57fb47f42f6b10c74e24a`.
  Build memakai shim qemu `gen_snapshot` dan init script Gradle compileSdk 37
  yang sudah ada; signing, kode aplikasi, shim, dan init script TIDAK diubah.
- Build RELEASE `--split-per-abi` BERHASIL (OpenCode, commit 483f714: revisi
  AX+AY — penguraian Excel dipindah ke isolate latar (`compute`) menjadi kisi
  teks ringan + keadaan "Membaca berkas…", dan pemilih perangkat Bluetooth
  dibuat ringan: daftar terpasang tampil seketika, pemindaian di latar dan
  berhenti sendiri setelah 15 detik): `flutter build apk --release
  --split-per-abi` selesai dalam 528,9 s (log
  `~/tm-build-release-axay.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-release-arm64.apk`: 34.853.877 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 2001), minSdk 24/
  targetSdk 36/compileSdk 37, SHA-256
  `c861312b23e4fb0822d1924c53cf483e85031d52a49fb7900e85c3bd0dc909ad`.
  Varian lain: `app-armeabi-v7a-release.apk` 28.556.051 byte, SHA-256
  `5eeac8b1a0ce541ebce05531b55260f2fc7b3112039fb8b6c42ea9f0eeccd771`;
  `app-x86_64-release.apk` 36.709.782 byte, SHA-256
  `9fa62b41dba44823825c3162ebade64cf1c1186c6867f1d6b7af8bf3e9508a0a`.
  Build memakai shim qemu `gen_snapshot` dan init script Gradle compileSdk 37
  yang sudah ada; signing, kode aplikasi, shim, dan init script TIDAK diubah.
- Build RELEASE `--split-per-abi` BERHASIL (OpenCode, commit f9a03e7: revisi
  AZ — muatan cetak menyisipkan perintah rata kiri tegas ESC a 0 tepat setelah
  inisialisasi ESC @ di `buildReceiptPrintBytes`, memperbaiki printer Epson
  yang selalu mencetak ke tengah): `flutter build apk --release
  --split-per-abi` selesai dalam 533,8 s (log
  `~/tm-build-release-az.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-release-arm64.apk`: 34.853.877 byte, package
  `com.tm.customermanager` versi 1.0.0 (versionCode 2001), minSdk 24/
  targetSdk 36/compileSdk 37, SHA-256
  `702cda06b819ac3edc8c1bf49ced279e79db5cc558abdd8d953e087796623e6b`.
  Varian lain: `app-armeabi-v7a-release.apk` 28.556.051 byte, SHA-256
  `bb0a1219338d64ab8c894daefe3e9ca602ecf8e237f3639581475f7c62f92906`;
  `app-x86_64-release.apk` 36.709.782 byte, SHA-256
  `39256ce353723ea80bd868898bdd59324d29f6fb64ac0bc9b3f879754345ef35`.
  Build memakai shim qemu `gen_snapshot` dan init script Gradle compileSdk 37
  yang sudah ada; signing, kode aplikasi, shim, dan init script TIDAK diubah.
- Build RELEASE `--split-per-abi` TM ADMIN v1 (OpenCode, commit 974d99d:
  proyek baru `tm_admin_app/`, paket `com.tm.tmadminbaru`) sempat GAGAL pada
  `:jni:configureCMakeRelWithDebInfo[arm64-v8a]`:
  `[CXX1428] exception while building Json A problem occurred starting process
  'command '/root/android-sdk/cmake/3.22.1/bin/cmake''` →
  `java.io.IOException: Cannot run program ".../cmake" ... Exec failed, error:
  2 (No such file or directory)`; `BUILD FAILED in 8m 22s` (log
  `~/tm-build-release-admin1-gagal-cmake.log`). Penyebab: biner CMake/Ninja
  bawaan SDK adalah x86_64 dan host-nya ARM64.
  **Workaround toolchain (di luar repo):** biner asli disimpan sebagai
  `cmake.x86_64`/`ninja.x86_64`, lalu `cmake`/`ninja` diganti wrapper qemu
  (pola sama seperti shim `gen_snapshot`/`aapt2`); NDK clang sudah berupa
  wrapper native Termux. Setelah itu build release BERHASIL dalam 114,6 s
  (log `~/tm-build-release-admin1.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-Admin-release-arm64.apk`: 18.970.722 byte, package
  `com.tm.tmadminbaru` versi 1.0.0, minSdk 24/targetSdk 36/compileSdk 37,
  SHA-256
  `85acd5c7be4151aa4c31f4b9c3c56f3a39beac5375a9b07416c42d51f0c58b79`.
  Varian lain: `app-armeabi-v7a-release.apk` 16.705.368 byte, SHA-256
  `b99da82f901380327636cab1579bfc43cc6fee76ee67da997ec520a2b02be609`;
  `app-x86_64-release.apk` 20.271.673 byte, SHA-256
  `0b1cce94b13b89355ad1d97f74fe1a7385c5998beb0194d30f8212718f7aa613`.
  Kode, pubspec, dan penandatanganan TIDAK diubah; init script compileSdk 37
  dan shim qemu `gen_snapshot` tidak disentuh.
- Build ULANG RELEASE `--split-per-abi` TM ADMIN (OpenCode, commit 0bcfa34:
  revisi Admin-AA — izin INTERNET eksplisit di manifes utama + pesan galat
  jaringan ramah): `flutter build apk --release --split-per-abi` selesai dalam
  418,6 s (log `~/tm-build-release-admin2.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-Admin-release-arm64.apk`: 18.970.750 byte, package
  `com.tm.tmadminbaru` versi 1.0.0, minSdk 24/targetSdk 36/compileSdk 37,
  SHA-256
  `f5d7d526f3803d8f54dd6275956d6a32cd55b1069d34eadcad9a8e0e5a2f2a7f`.
  Varian lain: `app-armeabi-v7a-release.apk` 16.705.400 byte, SHA-256
  `9c4b350a009e3d3da3961877cf9f8d01f79989a048c0a151b3264ee0a63fbecf`;
  `app-x86_64-release.apk` 20.271.701 byte, SHA-256
  `ffba55057e63a18fa17ffdc3cb96dce3007d8b8aad805d2a724b734acfe99c1b`.
  Verifikasi `aapt2 dump permissions` pada APK arm64 menunjukkan
  `uses-permission: name='android.permission.INTERNET'` — akar masalah
  "Failed host lookup" sudah tertutup. Kode, pubspec, dan penandatanganan
  TIDAK diubah; init script compileSdk 37, shim qemu, serta wrapper
  CMake/Ninja tidak disentuh.
- Build RELEASE `--split-per-abi` TM ADMIN (OpenCode, commit a8b8694: revisi
  Admin-AC+AD sekaligus — daftar minimalis + Detail Perangkat + hapus
  perangkat, navigasi bawah 4 tab, semua kolom berkotak, tema bawaan Fintech
  Terang + pemilih 6 tema lewat teks berjalan; sekaligus membawa Admin-AB
  batas waktu 20 detik): `flutter build apk --release --split-per-abi`
  selesai dalam 396,5 s (log `~/tm-build-release-admin5.log`). Hasil arm64
  disalin ke `/sdcard/Download/TM-Admin-release-arm64.apk`: 19.102.314 byte,
  package `com.tm.tmadminbaru` versi 1.0.0, minSdk 24/targetSdk 36/
  compileSdk 37, SHA-256
  `bee7bfc4b9de7fc9900b2c2a4fa618cb5e92b04a3f5c89ab1b744fa08ef7ddd5`.
  Varian lain: `app-armeabi-v7a-release.apk` 16.820.580 byte, SHA-256
  `6d0c3eec3e390de0a0054d1ee3f60609da8402db6be1b49686ba63d34b31af0a`;
  `app-x86_64-release.apk` 20.403.265 byte, SHA-256
  `6394badee0cc4016166b1642f2fc5f311a9a7bb14b46d287358907b14d1aec3e`.
  `aapt2 dump permissions` tetap menunjukkan `android.permission.INTERNET`.
  Kode, pubspec, dan penandatanganan TIDAK diubah; init script compileSdk 37,
  shim qemu, serta wrapper CMake/Ninja tidak disentuh.
- Build RELEASE `--split-per-abi` TM ADMIN (OpenCode, commit 9cd0311: revisi
  Admin-AE — Kirim Excel dari Detail Perangkat + layar "Kiriman Excel" di tab
  Lainnya): `flutter build apk --release --split-per-abi` selesai dalam 534,8 s
  (log `~/tm-build-release-admin6.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-Admin-release-arm64.apk`: 19.591.296 byte, package
  `com.tm.tmadminbaru` versi 1.0.0, minSdk 24/targetSdk 36/compileSdk 37,
  SHA-256
  `94c14a56053a7520758d134910fb38699c78cb108582800a0b90530f8ea8ae0a`.
  Varian lain: `app-armeabi-v7a-release.apk` 17.375.094 byte, SHA-256
  `9c4d15059941991b5820fc21f7f0386c6449fbfc26dfd27c0e4f41f8f847100f`;
  `app-x86_64-release.apk` 20.892.243 byte, SHA-256
  `5437f16e51bfbaa4493f11b1e5b9af5a28db1d81c942d2442e25c67450e242e1`.
  `aapt2 dump permissions` tetap menunjukkan `android.permission.INTERNET`.
  Kode, pubspec, dan penandatanganan TIDAK diubah; init script compileSdk 37,
  shim qemu, serta wrapper CMake/Ninja tidak disentuh.
- Build RELEASE `--split-per-abi` TM (OpenCode, commit d513b18: revisi BA —
  penerima Kirim Excel + impor otomatis dari admin): `flutter build apk
  --release --split-per-abi` selesai dalam 543,4 s (log
  `~/tm-build-release-ba.log`). Hasil arm64 disalin ke
  `/sdcard/Download/TM-release-arm64.apk`: 34.853.877 byte, package
  `com.tm.customermanager` versi 1.0.0, targetSdk 36/compileSdk 37, SHA-256
  `f838025747be16bc1c535f106aa4388982a787201c31b1b52eb34ffd6ee8abc8`.
  Varian lain: `app-armeabi-v7a-release.apk` 28.572.435 byte, SHA-256
  `d0c169dc1f1424276f26c97a24d646a4bba21a1144544bc374cbb8f574916131`;
  `app-x86_64-release.apk` 36.775.318 byte, SHA-256
  `5065d912d0ea4aea9634b49b0349490c65c9e82fb5aca5de441ee017a34dd605`.
  `aapt2 dump permissions` menunjukkan `android.permission.INTERNET` beserta
  izin Bluetooth/lokasi seperti build TM sebelumnya. Kode, pubspec, dan
  penandatanganan TIDAK diubah; init script compileSdk 37, shim qemu, serta
  wrapper CMake/Ninja tidak disentuh.
- Build di VM DN tetap tidak bisa (RAM host penuh) — jangan dicoba lagi;
  jalur build = HP user.

## Berikutnya

1. APK **RELEASE arm64** sudah tersedia di
   `/sdcard/Download/TM-release-arm64.apk` (commit c6a5d67: revisi BB+BC —
   model perangkat terlapor + Kirim Excel cepat/terlindungi). Pasangkan
   dengan APK Admin-AE di `/sdcard/Download/TM-Admin-release-arm64.apk`
   untuk uji kirim → impor otomatis → status Terkirim.
2. Uji nyata: aktivasi kode asli, impor berkas WO asli, cetak RPP02N,
   OCR template dari foto struk asli.
3. Jawab pertanyaan terbuka yang tersisa di atas lalu sesuaikan
   (aturan RBM dan pratinjau sudah tertutup — lihat seksi teratas).
4. Kirim Excel: APK release TM Admin terbaru (Admin-AE — Kirim Excel + status
   kiriman) sudah ada di `/sdcard/Download/TM-Admin-release-arm64.apk`;
   pasangannya TM revisi BB+BC ada di
   `/sdcard/Download/TM-release-arm64.apk` (kiriman diperiksa tiap 30 detik,
   saat aplikasi kembali ke depan, atau lewat tombol periksa). Ekspor Excel
   menyusul.
5. DN Maps v2.0.0 Revisi 1-4: APK **RELEASE arm64** sudah tersedia di
   `/sdcard/Download/DN-Maps-release-arm64.apk` (19.643.073 byte, SHA-256
   `e5a42da5433e89146e7fc602c381310fcbefeab7bbbc0ad1a96296373cfb3575`).
   Memuat pilihan peta Biasa/Satelit, Banyak Rute garis lurus + kelola titik
   lewat tap pin, tab Menu + tema bawaan Fintech Terang tanpa PIN, dan tanpa
   mode Navigasi (bottom nav 3 tab). Cadangan debug lama tetap ada di
   `/sdcard/Download/DN-Maps-debug.apk` jika diperlukan.

**Hapus Tulisan — magic eraser (2026-12-06, SELESAI dikode, BELUM
di-build ulang — analyze bersih, test 119/119)**: user (10:29,
dengan screenshot foto kerja) bertanya apakah watermark/stempel
yang menempel di foto bisa dihapus — fotonya membawa stempel
kamera GPS (koordinat + alamat, mis. "Waringinkarya, Kecamatan
Lemahabang, Karawang, Jawa Barat") dan JARANG kotak logo solid
"PLN Haleyora Power" di bawah. Jawaban jujur: bisa, dua cara —
crop (cepat, bersih, foto jadi lebih pendek) atau hapus+inpaint
(foto utuh). User memilih yang BERSIH (10:31), lalu memutuskan
GRATIS tanpa API key (10:34) — jadi inpainting on-device, bukan
Gemini API. Penempatan (10:35, user: "nah sip"): DUA tempat —
(1) di DALAM foto yang dibuka (viewer): kuas coret tulisan →
pratinjau → terapkan; (2) di LUAR, level album: "Hapus Watermark
Album" → pilih satu foto contoh → coret masker SEKALI → masker
yang sama dipakai ke semua foto di album (stempel selalu di
tempat yang sama). Foto hasil edit MENGGANTIKAN yang asli di
album, dan yang asli masuk tong sampah aplikasi (bisa dipulihkan
30 hari) — tidak pernah dihancurkan diam-diam. **Rute inpainting
yang DIPILIH: Dart murni + paket `image` 4.13.1, isi diffusion
BFS (wavefront dari tepi masker, rata-rata tetangga-4)** —
opencv_dart/dartcv4 DITOLAK (hook build-nya compile OpenCV dari
source saat build: download ~100 MB + CMake, build HP via Aluna
hampir pasti gagal/kelewat lama); model TFLite LaMa DITOLAK (jalan
di 256/512 px lalu di-upscale — melanggar syarat resolusi penuh —
+ aset model 15-40 MB). Dampak APK: NOL dependensi native, NOL
tambahan ukuran APK (hanya paket Dart `image`). Inpaint resolusi
penuh, di isolate baru per foto (UI tidak beku; isolate dibuang
sesudahnya). **Bug gerigi kapsul — ditemukan & diperbaiki lewat
visual QA (2026-12-06)**: rasterisasi lama menggambar coretan
sebagai lingkaran-lingkaran berjarak r/2 sehingga tepi kapsul
bergerigi 1-2 px; satu piksel putih tulisan di celah gerigi
((801,839) pada foto 1200x900) tak bermasker, BFS menganggapnya
"diketahui" dan menyebarkan putih ke seluruh isian (13.469 piksel
terisi putih, pita putih baris 748-839). Perbaikan:
`EraseMask.rasterize` kini menggambar kapsul EKSAK (jarak
titik-ke-segmen <= radius + 3 px margin, pengganti dilasi — sama
hasilnya untuk kapsul, tanpa pass dilasi O(w*h*r²)).
**Diukur di VM (foto sintetis 4000x3000, masker 5,6%)**: decode
~1,8 dtk, rasterize ~0,25 dtk, erase total ~4,2 dtk/foto (JIT; HP
AOT biasanya lebih cepat) — **batch 400 foto ≈ 25-40 menit**,
dialog progres menampilkan "Foto ke-n/total — nama" dan bisa
dibatalkan antar foto. **Batas jujur**: tulisan tipis di atas
rumput/langit/dinding keluar bersih; kotak logo besar yang solid
akan jadi bercak halus (kasus jarang — diterima user); foto HEIC
gagal (paket `image` tidak bisa decode HEIC) dan dihitung gagal
dengan aslinya utuh; area isian di atas rumput sangat ber-noise
terlihat sedikit lebih halus dari sekitarnya. **File**: baru
`lib/erase_mask.dart` (model coretan + rasterisasi kapsul +
pemetaan layar->foto BoxFit.contain), `lib/erase_engine.dart`
(BFS + isolate + JPEG 92/PNG), `lib/screens/erase_screen.dart`
(UI coret: kuas 8-64 px, undo/hapus, pratinjau, mode template
untuk batch); diubah `lib/gallery_store.dart`
(`saveErasedPhoto`, `eraseAlbumWatermarks` + `_replaceWithErased`
— asli ke tong sampah dulu baru tulis hasil, urutan foto
dipertahankan bila nama sama), `lib/media_store_backend.dart` +
`lib/vault_backend.dart` (`writePhoto`), `lib/widgets.dart`
(`runCancellableBatch`), `lib/screens/viewer_screen.dart` (aksi
"Hapus Tulisan"), `lib/screens/albums_screen.dart` (sheet "Hapus
Watermark Album" + pemilih foto contoh), `android/.../GalleryBridge.kt`
(`writePhotoBytes`, cerminan copyOnePhoto: IS_PENDING + tulis +
verifikasi baris) + `MainActivity.kt` (channel
`writeEditedPhoto`). `pubspec.yaml`: `image: ^4.13.1` (WebP
encode lewat `WebPEncoder().encode`, bukan `encodeWebp`).
Verifikasi: analyze bersih, test 119/119 (baru: mask 10 —
termasuk regresi kapsul eksak; engine 7 — JPEG asli, isolate,
PNG, WebP->jpg, masker kosong, byte rusak; store 4 — simpan +
tong sampah, batch 3 foto, batch foto rusak, batch dibatalkan;
visual 3 — foto sintetis 1200x900: stempel+logo hilang, putih
tersisa 0, piksel terputih di area stempel 98 dari ~245).
**WAJIB uji di HP asli setelah Aluna build**: (1) buka foto
kerja → Hapus Tulisan → coret stempel koordinat/tanggal →
pratinjau → Simpan → tulisan hilang bersih, foto asli ada di Tong
Sampah; (2) kotak logo besar (kasus jarang) → hasil bercak halus
yang masih bisa diterima; (3) batch di album kecil dulu → "N
berhasil, M gagal", batal di tengah jalan → foto yang sudah
diproses tersimpan, sisanya utuh; (4) album 400 foto: batch
berjalan tanpa FC/OOM (satu foto dalam satu waktu); (5) Kotlin
`writeEditedPhoto` — kompilasi pertama di build Aluna (analyze
tidak mengetik Kotlin).

**Catatan build Hapus Tulisan + cubit zoom (OpenCode, HEAD `55565a8`):** `flutter build apk --release --split-per-abi` **BERHASIL** dalam 553,3 s (log `~/tm-build-release-dngalery-erase.log`). HEAD diverifikasi `55565a8`; blok lama `a5d19f6` tidak di-build, langsung build HEAD ini. Dependensi baru pure-Dart `image: ^4.13.1` terpaket. Kotlin baru (`GalleryBridge.writePhotoBytes` + channel `writeEditedPhoto` di MainActivity) **berhasil dikompilasi** — ini bukti kompilasi pertamanya. `MainActivity` tetap `FlutterFragmentActivity` (perbaikan `93a834e`), tidak dikembalikan ke `FlutterActivity`. Arm64 disalin ke `/sdcard/Download/DN-Galery-release-arm64.apk` dan `/root/tg-opencode/outbox/DN-Galery-v1.0.0-arm64-release.apk`: 19.493.725 byte, package `com.dn.galery` v1.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, label "DN Galery", SHA-256 `c8c8047360d24ee7adbfd8e6950a14860fa9eeebe29768ed6e5cee283849f9fe`. Varian lain: `app-armeabi-v7a-release.apk` 17.457.751 byte, SHA-256 `bf13341890aba71b2f2b40fe4cb740b9490cb16a1a1245c1c97df8f41c3ca795`; `app-x86_64-release.apk` 20.794.676 byte, SHA-256 `e2225641beab014232f459613a5d7c63f2bd0ba337b93de0c11e1bb673365ed6`. Catatan ukuran: arm64 naik 1.310.848 byte dari build `93a834e` (18.182.573 → 19.493.725) — faktual dari artefak, bukan kegagalan build. Debug fallback tidak perlu. Init script compileSdk 37, qemu aapt2 wrapper, dan shim tidak diubah. Install + uji di HP belum bisa dari Termux (tanpa root/adb) — APK manual; jalankan 5 uji WAJIB di atas (Hapus Tulisan viewer + batch, cubit zoom maks 4x, geser saat zoom, ketuk 2x 2.5x).

**Perbaikan cubit zoom viewer — kunci halaman saat 2 jari (DN, 2026-12-06):** laporan user 12:58 — saat mencubit, foto kadang ikut geser ke kiri/kanan (pindah foto), tidak seperti galeri bawaan. Penyebab: kunci halaman lama (`_zoomed`) baru aktif setelah skala > 1.01, jadi di awal cubit PageView sempat merebut gerakan horizontal jari. Perbaikan di `dn_galery/lib/screens/viewer_screen.dart`: `Listener` menghitung jari yang menyentuh layar (`_pointersDown`); halaman terkunci (`NeverScrollableScrollPhysics`) segera saat jari ke-2 menyentuh layar — sebelum gerakan apa pun — dan tetap terkunci selama zoom; kunci lepas saat kembali ke skala 1x dan jari terangkat. Tes baru `viewer: dua jari di layar mengunci pindah foto` (2 foto asli): fisika PageView = `NeverScrollableScrollPhysics` saat 2 jari, kembali `PageScrollPhysics` setelah zoom direset, kontrol fling satu jari tetap pindah foto. Sensitivitas dibuktikan: tes GAGAL di kode lama (fisika tetap `PageScrollPhysics` saat jari ke-2). Catatan: file fixture tes `/tmp/exif-test/landscape-noexif.jpg` sempat hilang (folder /tmp dibersihkan saat VM diganti) — dibuat ulang dengan PIL; kedua tes viewer bergantung padanya. Analyze bersih, tes 121/121.

**Catatan build kunci halaman viewer saat 2 jari (OpenCode, HEAD `bb639b8`):** `flutter build apk --release --split-per-abi` **BERHASIL** dalam 472,9 s (log `~/tm-build-release-dngalery-bb639b8.log`). HEAD diverifikasi persis `bb639b8`. Tidak ada dependensi baru dan tidak ada perubahan Kotlin; `MainActivity` tetap `FlutterFragmentActivity` (tidak dikembalikan ke `FlutterActivity`). Arm64 disalin ke `/sdcard/Download/DN-Galery-release-arm64.apk` dan `/root/tg-opencode/outbox/DN-Galery-v1.0.0-arm64-release.apk`: 19.493.725 byte, package `com.dn.galery` v1.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, label "DN Galery", SHA-256 `d7493ea2514e781c6e5af3308ee68824f229b02114d7b57c77cd0a6508bec0c9`. Varian lain: `app-armeabi-v7a-release.apk` 17.457.751 byte, SHA-256 `a47e610790da13ee1966aad88ef3a647f648e67462b14e5cf94b7efca7c867bc`; `app-x86_64-release.apk` 20.794.676 byte, SHA-256 `11741d07538ba3c60ac5a6d518c91392b23c7903572005bf370e249301603e07`. Debug fallback tidak perlu. Init script compileSdk 37, qemu aapt2 wrapper, dan shim tidak diubah. Install + uji di HP belum bisa dari Termux (tanpa root/adb) — APK manual; uji: buka foto → cubit 2 jari untuk zoom (maks 4x), geser saat zoom menggerakkan foto (bukan pindah foto), ketuk 2x zoom 2.5x / kembali 1x.

**Revisi Hapus Tulisan — dua mode (Kuas + Blok/Kolom) & isian tidak blur (OpenCode, 2026-12-07):** keluhan user: hasil hapus tulisan "sangat kasar"/kabur dan minta bisa memilih area dengan blok/kolom yang dapat digeser. Perubahan: (1) `dn_galery/lib/erase_mask.dart` — model baru `EraseBlock` (rect relatif 0..1); `EraseMask` menerima `blocks` dan merasterisasikannya dengan margin 3 px seperti kapsul kuas, jadi blok dan coretan bisa dipakai bersamaan. (2) `dn_galery/lib/screens/erase_screen.dart` — pemilih mode **Kuas | Blok**: mode Kuas tetap seperti dulu (slider 8-64 px, undo, hapus semua); mode Blok membuat kotak dengan menyeret di area kosong, memindahkan blok dengan menyeret di dalamnya, mengubah ukuran lewat 4 pegangan sudut (putih/biru), plus tombol Tambah Blok dan Hapus Blok; undo/hapus semua mengikuti mode aktif; pratinjau dan mode template batch tetap sama. (3) `dn_galery/lib/erase_engine.dart` — `_inpaint` TIDAK lagi merata-ratakan 4 tetangga (akar penyebab blur): tiap piksel bermasker menyalin warna piksel **ASLI** terdekat dari tepi masker (multi-source BFS), sehingga noise/tekstur foto di sekitar tulisan tetap tajam dan hasil lebih menyatu; antrean memakai dua list paralel `queue`/`sources` supaya memori sebanding area masker (bukan seluruh foto — foto 12 MP tidak berisiko OOM), dan kualitas JPEG dinaikkan 92 → 95 agar detail di luar area hapus tidak ikut kabur. Struktur blok besar yang solid tetap bisa terlihat seperti garis/bercak halus (batas jujur algoritma tanpa model AI) — tekstur sekitar tetap dipertahankan. Tes baru di `erase_engine_test.dart` (blok menghapus teks tanpa merusak area lain; isian mempertahankan pola kotak-kotak sebagai bukti tidak blur + tidak ada sisa putih) dan `erase_mask_test.dart` (blok termasker dengan margin, blok nol diabaikan). Analyze bersih, tes **125/125**.

**Catatan build Hapus Tulisan dua mode (OpenCode, HEAD `f099b85`):** `git pull --ff-only` → sudah terbaru; HEAD diverifikasi persis `f099b85`. `flutter build apk --release --split-per-abi` **BERHASIL** dalam 584,3 s (log `~/tm-build-release-dngalery-f099b85.log`). Tidak ada dependensi baru dan tidak ada perubahan Kotlin; `MainActivity` tetap `FlutterFragmentActivity` (tidak dikembalikan ke `FlutterActivity`). Arm64 disalin ke `/sdcard/Download/DN-Galery-release-arm64.apk` dan `/root/tg-opencode/outbox/DN-Galery-v1.0.0-arm64-release.apk`: 19.493.781 byte, package `com.dn.galery` v1.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, label "DN Galery", SHA-256 `fb302f7658434cdab7a1f6fd35f94ba09f173a0087546c2a38661300155e771d`. Varian lain: `app-armeabi-v7a-release.apk` 17.490.575 byte, SHA-256 `acd1484bbaadcc4d14770f49fc81280853016280d035d4601717616d03454db5`; `app-x86_64-release.apk` 20.794.732 byte, SHA-256 `b4a7dfad95071125b6913005ab708138b4773a45a67260e75ca33e53d9c7fccb`. Debug fallback tidak perlu. Init script compileSdk 37, qemu aapt2 wrapper, dan shim tidak diubah. Install + uji di HP belum bisa dari Termux (tanpa root/adb) — APK manual; uji: buka foto → Hapus Tulisan → mode **Blok** (seret untuk membuat kotak di stempel, geser blok, tarik sudut untuk ubah ukuran) dan mode **Kuas** → Terapkan → Simpan; pastikan tulisan hilang dan latar mengikuti tekstur foto asli (tidak blur); lalu coba batch album di album kecil.

**Fitur Ganti Angka/Teks (OpenCode, 2026-12-07):** permintaan user — setelah tulisan/angka lama dihapus, angka baru bisa ditempel rapi di foto. Alur di layar **Hapus / Ganti Tulisan**: tandai angka lama (mode Kuas/Blok) → **Terapkan** → tombol **Tambah Angka / Teks** → isi teks (mis. `37.06`) → teks tampil di atas pratinjau, bisa **digeser dengan jari**, diatur **ukuran** (slider 1–15% tinggi foto, nilai awal mengikuti tinggi area yang ditandai ×0,55), **warna** (putih/hitam/kuning/merah/hijau), dan **tebal**. Teks terang otomatis diberi bayangan gelap (dan sebaliknya) agar terbaca seperti angka asli. File baru `dn_galery/lib/text_stamp.dart` (model `TextStamp`, gaya teks bersama pratinjau/hasil, render teks ke PNG transparan resolusi penuh via Flutter Canvas + font Inter); `dn_galery/lib/erase_engine.dart` tambah `addTextInIsolate` (tempel PNG teks ke foto di isolate lewat `compositeImage`, aturan encode PNG/JPEG sama seperti inpaint) + `_encode` dipakai bersama; `dn_galery/lib/screens/erase_screen.dart` menampilkan overlay teks yang bisa digeser, kontrol warna/ukuran/tebal/edit/hapus, dan menempel teks saat Simpan. Teks hanya untuk mode satu foto (mode template batch tidak menempel teks karena angka tiap foto bisa beda). Tes baru `dn_galery/test/text_stamp_test.dart` (render PNG transparan, teks kosong, gaya teks, penempelan di posisi yang diminta) — analyze bersih, tes **129/129**. Batas jujur: pemilihan area angka masih manual (belum OCR otomatis); ukuran/font didekati dari tinggi area + Inter, bisa disesuaikan user.

**Catatan build Ganti Angka/Teks (OpenCode, HEAD `05b16e4`):** `git pull --ff-only` → sudah terbaru; HEAD diverifikasi persis `05b16e4`. `flutter build apk --release --split-per-abi` **BERHASIL** dalam 511,6 s (log `~/tm-build-release-dngalery-05b16e4.log`). Tidak ada dependensi baru (render teks memakai Flutter Canvas + font Inter yang sudah terbundel) dan tidak ada perubahan Kotlin; `MainActivity` tetap `FlutterFragmentActivity`. Arm64 disalin ke `/sdcard/Download/DN-Galery-release-arm64.apk` dan `/root/tg-opencode/outbox/DN-Galery-v1.0.0-arm64-release.apk`: 19.494.017 byte, package `com.dn.galery` v1.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, label "DN Galery", SHA-256 `205758f8df2a6ba8c57bb345cef2d25a342ddff20e0255ecdb1aa9762dbd3d2d`. Varian lain: `app-armeabi-v7a-release.apk` 17.523.579 byte, SHA-256 `4cde5c918d0aeba83bbe218630f280a5603cfe72fa5725f454b983c6cdf39000`; `app-x86_64-release.apk` 20.860.508 byte, SHA-256 `0fbe6a77e40cb1c60ce56e4de1d60b4f664fe390959d678e736658fa1d689add`. Debug fallback tidak perlu. Init script compileSdk 37, qemu aapt2 wrapper, dan shim tidak diubah. Install + uji HP belum bisa dari Termux (tanpa root/adb) — APK manual; uji: buka foto → **Hapus / Ganti Tulisan** → mode Blok → kotak pas di angka lama → Terapkan → **Tambah Angka / Teks** → isi angka baru → geser teks di foto, atur ukuran/warna/tebal → Simpan; periksa angka baru tajam dan posisinya rapi. Pemilihan area angka masih manual (belum OCR otomatis).

**Revisi Ganti Angka "mirip asli" (OpenCode, 2026-12-07):** keluhan user — hasil ganti angka sebelumnya masih terlihat seperti tempelan manual. Perbaikan mengikuti cara kerja pemindai dokumen (CamScanner): (1) **deteksi angka otomatis** memakai ML Kit Text Recognition on-device/offline (`dn_galery/lib/text_scanner.dart`, dependensi `google_mlkit_text_recognition`); tombol **Deteksi Angka Otomatis** menampilkan daftar angka, dan memilih salah satu langsung membuat blok tepat di kotak angka itu (margin 6% tinggi huruf). (2) **Transplant glyph** (`dn_galery/lib/digit_transplant.dart`): setelah area dihapus, foto asli dibandingkan dengan hasil inpaint di kotak yang sama; selisih luminansi = tinta, alpha tiap piksel dihitung lalu warna di-unpremultiply, piksel dikelompokkan jadi huruf (connected component), dan digit yang karakternya sama **disalin piksel demi piksel** (bentuk, ketebalan, anti-alias, warna, glow asli). Hanya karakter yang tidak ada di angka lama yang digambar dari glyph font (PNG Canvas, tanpa bayangan) lalu diskalakan ke tinggi digit asli. Tata letak memakai pitch dan baseline asli, jadi spasi dan ketinggian angka mengikuti foto. (3) UI: mode **"mirip asli"** aktif otomatis bila angka dideteksi; teks bisa digeser untuk posisi, tombol **Atur manual** kembali ke teks biasa (warna/ukuran/tebal). `EraseEngine.replaceNumberInIsolate` mengembalikan null bila segmentasi gagal (mis. jumlah huruf tidak cocok) dan UI otomatis jatuh ke teks biasa. `erase_engine.dart` juga menerapkan rotasi EXIF (`bakeOrientation`) sebelum memproses supaya koordinat tampilan = koordinat piksel. Tes baru `dn_galery/test/digit_transplant_test.dart` (normalisasi, ekstraksi glyph + metrik, penolakan jumlah huruf tidak cocok, penempelan digit lama + glyph font baru, latar luar area tetap gelap) — analyze bersih, tes **137/137**. Batas jujur: kualitas transplant bergantung pada ketepatan OCR/kotak dan jumlah karakter asli; foto miring/GLARE ekstrem bisa jatuh ke teks biasa; angka yang bentuknya berbeda antardigit (bukan font seragam) tetap disalin apa adanya sehingga hasil paling mirip bila karakter yang dipakai ulang memang ada di foto.

**Catatan build Ganti Angka mirip asli (OpenCode, HEAD `ceaa95b`):** `git pull --ff-only` → sudah terbaru; HEAD diverifikasi persis `ceaa95b`. Build pertama (semua ABI) **GAGAL** di R8 dengan pesan utama: `Missing class com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions$Builder` (juga Devanagari/Japanese/Korean) — kelas aksara itu `compileOnly` di plugin OCR, jadi ditambahkan `dn_galery/android/app/proguard-rules.pro` berisi `-dontwarn` untuk keempat paket dan didaftarkan di `buildTypes.release.proguardFiles` (commit `76a741a`). Build percobaan berikutnya terhenti karena **mesin build restart** (RAM container ~7 GB vs `org.gradle.jvmargs=-Xmx8G`); heap diturunkan ke **3 GB**, metaspace 1 GB, `org.gradle.workers.max=2`, Kotlin daemon 1 GB (commit `ceaa95b`) dan tidak ada masalah memori lagi. Build arm64 lebih dulu BERHASIL 732,5 s (log `~/tm-build-release-dngalery-ceaa95b.log`), lalu build semua ABI BERHASIL 272,9 s (log `~/tm-build-release-dngalery-ceaa95b-all.log`). Arm64 final disalin ke `/sdcard/Download/DN-Galery-release-arm64.apk` dan `/root/tg-opencode/outbox/DN-Galery-v1.0.0-arm64-release.apk`: 32.797.169 byte, SHA-256 `6c876aaa2dd275f28960e72fa04612661519d7e77cc4e7666cd9c045d1351188`, package `com.dn.galery` v1.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, label "DN Galery". Ukuran naik dari 19,5 MB ke 32,8 MB karena model OCR ML Kit kini dibundel di APK (offline). Varian lain: armeabi-v7a 26.581.261 byte SHA-256 `d6bf78faa581c7799938d16828d3ca1bbbd5b7b926b55fc40e58dc68feb662ae`; x86_64 34.653.077 byte SHA-256 `6831d76b8a8c75ceac9ccf0d899c1de75ab2b69b72e20cd9bd97deaf55013d90`. Debug fallback tidak perlu. Init script compileSdk 37 + qemu aapt2 wrapper tidak diubah. Uji di HP: buka foto → Hapus/Ganti Tulisan → Deteksi Angka Otomatis → pilih angka → Terapkan → Tambah Angka/Teks → tulis angka baru → Simpan; periksa apakah digit lama yang dipakai ulang benar-benar menyatu dan digit baru (yang digambar font) cocok tinggi/posisinya. Bila hasil transplant kurang pas (mis. OCR salah baca atau bentuk digit tidak seragam), tombol "Atur manual" tersedia.

## CATAT DULU — Revisi TM

**2026-12-10 — Bluetooth printer tidak menyambung otomatis (laporan teman-teman pengguna TM): ✅ SUDAH DIKERJAKAN (Revisi BD, commit `bbf7a8b`)**
Setelah pindah ke aplikasi PPOB yang juga memakai Bluetooth lalu kembali ke TM untuk cetak struk, koneksi Bluetooth ke printer yang sudah ditetapkan TIDAK tersambung otomatis — pengguna harus mengaktifkan/menyambungkan manual lagi dari HP. Harapan: TM menyambung ulang otomatis ke printer tersimpan saat aplikasi dibuka kembali / saat akan mencetak, tanpa langkah manual.
  - Pelaksanaan (DN, 2026-12-10): PrinterService kini melacak alamat printer terhubung (status plugin 0 = terputus menghapus ingatan) + `ensureConnected` (melewati penyambungan bila koneksi masih hidup, menggabungkan percobaan yang bersamaan) + `autoReconnect` best-effort. GateScreen (main.dart) memasang WidgetsBindingObserver: setiap lifecycle `resumed`, alamat printer DEFAULT dari pengaturan (`AppDb.defaultPrinter()`, tanpa MAC hardcode) disambung ulang di latar — gagal pun tidak menghalangi UI. Jalur cetak (Rincian Tagihan + cetak uji Printer) memakai `ensureConnected` tepat sebelum mencetak; pengiriman pertama yang gagal memicu satu kali `reconnect` paksa (putus → sambung) untuk memulihkan koneksi basi. Menunggu build Aluna + uji di HP asli.

**2026-12-10 — Klik nama pelanggan menyalin ID (layar Cari Dokumen → tab Status Kunjungan): ✅ SUDAH DIKERJAKAN (Revisi BD, commit `bbf7a8b`)**
Di daftar status kunjungan (contoh screenshot user 2026-12-10: daftar Lunas / Janji bayar), jika nama pelanggan diklik maka ID pelanggan orang tersebut otomatis tersalin ke clipboard — supaya gampang ditempel ke aplikasi PPOB. (Detail pelaksanaan — klik nama saja vs seluruh baris, plus snackbar konfirmasi "ID disalin" — diselaraskan saat dikerjakan.)
  - Tambahan user 2026-12-10 15:10: selain disalin, ID pelanggan di tampilan status ini juga bisa DIKIRIM/dibagikan (share) untuk setiap statusnya — jadi dari daftar status ada pilihan salin ID dan kirim ID (mis. lewat WhatsApp/share sheet).
  - Format kirim (user 2026-12-10 15:14): yang dikirim berupa TEKS biasa — ID-ID tersusun rapi per kelompok status, satu ID per baris, diawali baris judul status + tanggalnya. Contoh:
      Janji Bayar 11 Desember 2026
      53468xxxxxxxxx
      53468xxxxxxxxx
    (Pola sama untuk kelompok status lain, mis. "Lunas 10 Desember 2026" + daftar ID di bawahnya.)
  - Pelaksanaan (DN, 2026-12-10): ketuk NAMA pelanggan pada kartu status menyalin idpel-nya ke clipboard + snackbar "ID pelanggan disalin." (gaya sama dengan Detail Pelanggan). Tombol "Kirim ID" di tab Status Kunjungan (di bawah pemilih tanggal, kanan) menyusun teks dari daftar yang sedang tampil/terfilter lewat fungsi murni `visitIdShareText` (models.dart) lalu membagikannya via share sheet (share_plus, sudah dependensi lama — tanpa paket baru): kelompok per status+tanggal, janji bayar dikelompokkan menurut TANGGAL JANJI-nya, status lain menurut tanggal catatan; satu ID per baris, ID ganda dalam satu kelompok ditulis sekali, kelompok dipisah baris kosong. Tes BD: format teks + widget (ketuk nama → clipboard; Kirim ID → muatan share) hijau; total suite 110/110, analyze 0 error/0 warning. Menunggu build Aluna + uji di HP asli.

**Catatan build Revisi BD TM (OpenCode, HEAD `2b80724`):** `git pull origin main` → HEAD `2b80724` (commit STATUS di atas `bbf7a8b`), diverifikasi `bbf7a8b` "[DN] TM Revisi BD..." adalah ancestor HEAD. `flutter build apk --release --split-per-abi` **BERHASIL** dalam 1123,3 s (log `~/tm-build-tm-bbf7a8b.log`); semua ABI terbangun (arm64-v8a 34,9 MB, armeabi-v7a 28,6 MB, x86_64 36,8 MB). Tidak ada perubahan toolchain: init script compileSdk 37, qemu aapt2 wrapper (`/root/toolchain/qemu-aapt2/aapt2`), dan shim tidak diubah; `/root/.gradle` tidak dibersihkan. Arm64 disalin ke `/sdcard/Download/TM-release-arm64.apk` dan `/root/tg-opencode/outbox/TM-release-arm64.apk`: 34.919.501 byte, SHA-256 `5c1dec48f721d277fdccbb56cf0da0402227736dc7d68973af4688828784d9d4`, package `com.tm.customermanager` v1.0.0 (split versionCode 2001), targetSdk 36/compileSdk 37, label "TM", native-code `arm64-v8a`. Varian lain: `app-armeabi-v7a-release.apk` 28.638.059 byte SHA-256 `37e7e74448ecf28dc04ad83ce9f8141b59fedffa86030903e85183ae4a8b19f5`; `app-x86_64-release.apk` 36.775.406 byte SHA-256 `5f22fe52914db521e061ee7bb8449d904d0d3923ab2aac54593c919f0b64dbba`. Debug fallback tidak perlu. Install + uji di HP belum bisa dari Termux (tanpa root/adb) — APK manual; uji wajib: (A) Bluetooth — sambung printer dari TM → cetak struk (harus bisa), buka aplikasi PPOB yang memakai Bluetooth, kembali ke TM → langsung cetak struk TANPA sambung manual, harus tercetak; (B) Status Kunjungan — Cari Dokumen → tab Status Kunjungan → ketuk nama pelanggan → snackbar "ID pelanggan disalin." + ID bisa ditempel di aplikasi lain; ketuk "Kirim ID" → share sheet berisi teks per kelompok status (judul status + tanggal, satu ID per baris); (C) umum — aplikasi tidak crash/FC saat dibuka dan pindah menu normal.
