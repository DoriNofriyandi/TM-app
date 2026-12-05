# RENCANA — Aplikasi Fake GPS (Flutter)

> **Status:** BUILD PENUH v1 — keputusan final bos 2026-12-05 (lihat bagian 9).
> Dibuat: 2026-12-05. Contoh referensi: `~/workspace/user/files/DN_Maps.apk`.

## 1. Ringkasan

Aplikasi Fake GPS Android untuk bos, meniru contoh **"DN maps"**
(`com.mobile.fakelocation` v1.7.0) yang sudah dibedah. Pengguna memilih titik
di peta, lalu aplikasi "memalsukan" lokasi HP ke titik itu sehingga aplikasi
lain (peta, game, absensi, dll) membaca lokasi palsu tersebut.

- **Platform:** Android saja (mock location adalah API Android; iOS tidak bisa).
- **Framework:** Flutter + Kotlin (platform channel) — satu codebase, UI cepat.
- **Peta:** `flutter_map` + OpenStreetMap — **tanpa API key Google** (contoh
  memakai Google Maps + API key; OSM gratis dan cukup untuk kebutuhan ini).
- **Package (usulan):** `com.dn.fakegps` — label: **"DN Fake GPS"**.
- **Scaffold saat ini:** Flutter 3.50.1, `flutter_map` 8.4.0, `latlong2` 0.10.1.

## 2. Hasil bedah contoh "DN maps" (v1.7.0)

| Aspek | Temuan |
|---|---|
| Bahasa | Native Kotlin, AndroidX, coroutines, RxJava |
| minSdk / targetSdk | 22 / 35 (compileSdk 36) |
| Peta | Google Play Services Maps + API key |
| Analitik | Firebase Analytics |
| Monetisasi | Play Billing (premium) |
| Mekanisme mock | `LocationManager.addTestProvider` + `setTestProviderLocation` (GPS_PROVIDER & NETWORK_PROVIDER) **dan** `FusedLocationProviderClient.setMockMode` / `setMockLocation` |
| Overlay | EasyFloat (floating joystick) + `SYSTEM_ALERT_WINDOW` |
| Tetap jalan | Foreground service (`KeepRunningService`, `FOREGROUND_SERVICE_LOCATION`) + notifikasi + bebas battery optimization |
| Izin | `ACCESS_MOCK_LOCATION`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `ACCESS_LOCATION_EXTRA_COMMANDS`, `FOREGROUND_SERVICE`, `SYSTEM_ALERT_WINDOW`, `POST_NOTIFICATIONS`, `WAKE_LOCK`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, `BILLING`, `INTERNET` |

Fitur contoh (dari manifest + dex):

- Home/peta — pilih titik, TabLocationFragment
- Teleport / Jump + riwayat (`JumpActivity`, `JumpHistoryActivity`)
- Joystick mengambang (`JoystickActivity`, EasyFloat)
- Rute jalan (`MoveNavActivity`, `RouteHistoryActivity`)
- Rute multi-titik (`MultipleLocationActivity`, `MulRouteHistoryActivity`)
- Favorit (`LocationStarActivity`)
- Cari alamat (`AddressSearchActivity`)
- PIN lock (`PinCodeActivity`, `BlockPinActivity`)
- Riwayat lokasi (`HistoryLocationCache`)
- Premium (Play Billing)

## 2b. Tampilan referensi (dari 5 screenshot bos, 2026-12-05)

Bos mengirim 5 screenshot halaman DN Maps. Struktur UI referensi:

**Bottom nav — 4 tab:** Lokasi | Navigasi | Banyak Rute | Tambang.
**Tema:** merah gelap (dark red) + hitam; teks merah di panel bawah.

### Tab Lokasi (Home)

- Kolom cari di atas: "Alamat atau GPS koordinat".
- Peta: pin merah (target) + titik biru (lokasi asli HP).
- Teks Lat/Lng + Jarak (mis. "Jarak: 12,3km").
- Tombol di kanan peta: lokasi saya, favorit (bintang), joystick, rute,
  pengaturan, keranjang.
- Panel bawah dua kartu:
  - **Lokasi Saat Ini** — alamat + Plus Code (mis. `HFV3+F6F`) + tombol Ubah.
  - **Lokasi Target** — Plus Code + alamat.

### Tab Navigasi

- Dua kolom alamat: awal + tujuan.
- Pilihan mode: Berjalan kaki / Bersepeda / Mengemudi.
- Tombol "Sebagai titik awal", ikon riwayat (jam), teks Lat/Lng.

### Tab Banyak Rute

- Kolom cari di atas; penanda titik bernomor di peta.
- Panel bawah: slider kecepatan (mis. "5 km/h") + ikon mode
  jalan/sepeda/mobil; tombol Hapus dan Pindah.

### Tab Tambang (menu)

- Header merah: "DN Maps - VIP" + logo.
- Menu: Beli Sekarang, Pin, Pengaturan, Opsi Pengembang, Umpan Balik,
  Tentang, Kebijakan Privasi.

### Halaman Pengaturan

- Ketinggian (slider, nilai 100), Akurasi (slider, nilai 7).
- Koordinat potong (7 desimal), Satuan jarak (Kilometer).
- Acak posisi di sekitar lokasi (toggle + slider 20).
- Berhenti tanpa buka Emulator GPS (toggle).
- Hapus semua data.

## 3. Daftar fitur

> Tag: **[REF]** = meniru referensi DN Maps; **[BARU]** = ide baru DN,
> belum ada di referensi.

### Wajib (v1)

1. **[REF] Peta + pilih titik** — tap peta untuk menaruh marker; tampilkan
   koordinat; pin merah target + titik biru lokasi asli.
2. **[REF] Kolom cari "Alamat atau GPS koordinat"** — di atas peta.
3. **[REF] Panel Lokasi Saat Ini & Lokasi Target** — alamat + Plus Code,
   tombol Ubah; teks Lat/Lng + Jarak.
4. **[REF] Mulai / berhenti mock location** — tombol utama; status terlihat
   jelas (lokasi palsu aktif / tidak).
5. **[REF] Cek & pandu Developer Options** — aplikasi harus dipilih sebagai
   "mock location app" di Developer Options; aplikasi mendeteksi statusnya
   dan membuka pengaturannya bila belum aktif.
6. **[REF] Teleport (jump)** — pindah instan ke titik yang dipilih.
7. **[REF] Cari alamat** — ketik nama tempat → pindah peta ke sana.
   (Referensi pakai geocoding Google; kita pakai Nominatim OSM — gratis,
   tanpa API key.)
8. **[REF] Favorit** — simpan titik favorit (bintang), satu tap untuk teleport.
9. **[REF] Riwayat** — daftar lokasi yang pernah dipakai (ikon jam).
10. **[REF] Foreground service keep-running** — lokasi palsu tetap terkirim
    berkala (1 detik) walau aplikasi di background; notifikasi persisten.
11. **[REF] Izin runtime** — lokasi presisi + notifikasi (Android 13+).
12. **[REF] Halaman Pengaturan** — Ketinggian (slider), Akurasi (slider),
    Koordinat potong (desimal), Satuan jarak, Acak posisi di sekitar lokasi
    (toggle + slider), Berhenti tanpa buka Emulator GPS (toggle),
    Hapus semua data.
13. **[REF] Bottom nav 4 tab** — Lokasi, Navigasi, Banyak Rute, Tambang;
    tema merah gelap + hitam.

### Opsional (v2, bila bos setuju)

14. **[REF] Joystick mengambang** — overlay joystick untuk "berjalan" virtual
    ke segala arah (butuh `SYSTEM_ALERT_WINDOW`).
15. **[REF] Navigasi (awal → tujuan)** — dua kolom alamat + pilihan mode
    Berjalan kaki / Bersepeda / Mengemudi + tombol "Sebagai titik awal".
16. **[REF] Banyak Rute (multi-titik)** — titik bernomor di peta, slider
    kecepatan + ikon mode jalan/sepeda/mobil, tombol Hapus dan Pindah.
17. **[REF] PIN lock** — kunci aplikasi dengan PIN.
18. **[REF] Premium / VIP (Play Billing)** — seperti header "DN Maps - VIP",
    menu Beli Sekarang.
19. **[REF] Menu Tambang** — Opsi Pengembang, Umpan Balik, Tentang,
    Kebijakan Privasi.
20. **[BARU] Import GPX** — rekam rute asli sekali, putar ulang kapan saja.
21. **[BARU] Peta OpenStreetMap** — tanpa API key Google (nol biaya).
22. **[BARU] Widget home screen** — satu tap teleport ke favorit.
23. **[BARU] Jadwal otomatis lokasi** — mis. jam 8 pagi otomatis di kantor,
    jam 5 sore di rumah.
24. **[BARU] Profil lokasi** — Kerja / Rumah / Liburan, sekali tap ganti
    profil.
25. **[BARU] Gerakan natural** — kecepatan acak + jeda acak di tengah rute,
    meniru manusia (lokasi loncat-loncat mudah ketahuan aplikasi lain).
26. **[BARU] Jeda otomatis di tiap titik rute** — berhenti sejenak di setiap
    titik sebelum lanjut.
27. **[BARU] Rekam rute asli (GPX)** — jalan beneran sekali, simpan sebagai
    rute yang bisa diputar ulang.
28. **[BARU] Notifikasi saat sampai tujuan** — beritahu bos begitu titik
    tujuan tercapai.
29. **[BARU] Peta offline** — unduh peta wilayah, tetap bisa dipakai tanpa
    internet.
30. **[BARU] Statistik perjalanan** — jarak & kecepatan selama mock aktif.

### Catatan perbandingan (penting — jangan salah klaim)

- **Kecepatan + mode jalan SUDAH ADA di referensi** (slider kecepatan di
  Banyak Rute + pilihan Berjalan kaki / Bersepeda / Mengemudi di Navigasi) —
  itu fitur [REF], **bukan** ide baru DN.
- **Yang BELUM ada di referensi (ide baru DN):** import GPX, peta
  OpenStreetMap, widget home screen, jadwal otomatis, profil lokasi,
  gerakan natural, jeda otomatis per titik, rekam rute asli, notifikasi
  sampai tujuan, peta offline, statistik perjalanan.
- **Yang meniru referensi tapi diganti implementasinya:** geocoding
  (Nominatim OSM, bukan Google), peta (OSM, bukan Google Maps) — alasannya
  nol API key / nol biaya.

## 4. Struktur layar (meniru referensi)

Bottom nav 4 tab (seperti referensi): **Lokasi | Navigasi | Banyak Rute |
Tambang**. Tema: **merah gelap + hitam**, teks merah di panel bawah.

```
Lokasi (Home)
├── Kolom cari: "Alamat atau GPS koordinat"
├── Peta OSM + pin merah target + titik biru lokasi asli
├── Teks Lat/Lng + Jarak
├── Tombol kanan peta: lokasi saya, favorit (bintang), joystick,
│   rute, pengaturan, keranjang
├── Panel bawah:
│   ├── Lokasi Saat Ini (alamat + Plus Code + tombol Ubah)
│   └── Lokasi Target (Plus Code + alamat)
└── Tombol: ▶ Mulai  /  ■ Berhenti mock location + status

Navigasi
├── Kolom alamat awal + kolom alamat tujuan
├── Mode: Berjalan kaki / Bersepeda / Mengemudi
├── Tombol "Sebagai titik awal", ikon riwayat (jam), teks Lat/Lng
└── Tombol mulai navigasi

Banyak Rute
├── Kolom cari
├── Peta + penanda titik bernomor
└── Panel bawah: slider kecepatan + ikon mode jalan/sepeda/mobil,
    tombol Hapus dan Pindah

Tambang (menu)
├── Header merah: "DN Fake GPS - VIP" + logo
└── Menu: Beli Sekarang, Pin, Pengaturan, Opsi Pengembang,
    Umpan Balik, Tentang, Kebijakan Privasi

Pengaturan
├── Status mock location app (Developer Options)
├── Ketinggian (slider), Akurasi (slider)
├── Koordinat potong (desimal), Satuan jarak
├── Acak posisi di sekitar lokasi (toggle + slider)
├── Berhenti tanpa buka Emulator GPS (toggle)
└── Hapus semua data

Scaffold saat ini: baru layar Lokasi (peta + marker + mulai/berhenti).
Tab Navigasi, Banyak Rute, Tambang, dan Pengaturan dibangun di tahap
berikutnya setelah persetujuan bos.
```

## 5. Arsitektur

```
lib/
├── main.dart            — entry, MaterialApp → HomeScreen
├── home_screen.dart     — peta OSM, marker, tombol mulai/berhenti
├── mock_location.dart   — wrapper Dart untuk MethodChannel
└── (rencana) services/, screens/, models/, widgets/

android/app/src/main/kotlin/com/dn/fakegps/
├── MainActivity.kt      — MethodChannel 'dn_fake_gps/mock_location'
└── (rencana) MockLocationService.kt — foreground service (v1)
```

**Platform channel** — `MethodChannel('dn_fake_gps/mock_location')`:

| Method Dart → Kotlin | Fungsi |
|---|---|
| `setMockLocation({lat, lng})` | Pasang test provider GPS+Network, kirim lokasi palsu berkala (1 dtk), aktifkan Fused mock mode |
| `stopMockLocation()` | Hentikan pengiriman berkala, hapus test provider, matikan Fused mock mode |
| `isMockLocationEnabled()` | Cek apakah aplikasi sudah dipilih sebagai mock location app (AppOpsManager) |
| `openDeveloperSettings()` | Buka halaman Developer Options |

**Alur mock location (Android):**

1. Pengguna aktifkan Developer Options di HP.
2. Pilih aplikasi ini di "Select mock location app".
3. Aplikasi cek status via `AppOpsManager.OPSTR_MOCK_LOCATION`.
4. `setMockLocation`: `LocationManager.addTestProvider(GPS_PROVIDER)` +
   `addTestProvider(NETWORK_PROVIDER)` → `setTestProviderEnabled(true)` →
   `setTestProviderLocation(...)` setiap 1 detik (Handler) → plus
   `FusedLocationProviderClient.setMockMode(true)` + `setMockLocation(...)`
   agar aplikasi yang pakai Fused Location ikut tertipu.
5. `stopMockLocation`: hapus provider, `setMockMode(false)`.

**State management (scaffold):** `StatefulWidget` + service class sederhana.
Bila fitur bertambah (rute, joystick), pindah ke `provider`/`riverpod` —
keputusan saat build penuh.

## 6. Izin (AndroidManifest)

`ACCESS_MOCK_LOCATION`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`,
`ACCESS_LOCATION_EXTRA_COMMANDS`, `INTERNET`, `ACCESS_NETWORK_STATE`,
`FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `SYSTEM_ALERT_WINDOW`
(v2 joystick), `POST_NOTIFICATIONS`, `WAKE_LOCK`,
`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`.

## 7. Tahapan build (setelah persetujuan bos)

1. **Scaffold** ✅ (proyek Flutter, channel Kotlin, home screen peta) — selesai.
2. **Inti v1** — cari alamat (Nominatim), favorit + riwayat (local storage),
   foreground service keep-running, halaman pengaturan + deteksi mock app.
3. **Uji di HP** — install debug APK, uji teleport di Google Maps & aplikasi lain.
4. **v2** — joystick, rute, GPX, PIN, widget (pilih sesuai persetujuan bos).
5. **Polish** — ikon, nama final, tema, release APK.

## 8. Yang masih butuh keputusan / bahan dari bos

- [x] **Screenshot halaman contoh DN Maps** — ✅ diterima 2026-12-05
      (5 halaman: Lokasi, Navigasi, Banyak Rute, Tambang, Pengaturan).
      Detailnya sudah masuk ke bagian 2b di atas.
- [x] **Nama aplikasi final** — ✅ "DN Maps" (new version, v2.0.0+1).
- [x] **Package id final** — ✅ `com.dn.fakegps`.
- [x] **Fitur v1 vs v2** — ✅ SEMUA ide baru masuk v1 (lihat bagian 9).
- [x] **Warna / tema** — ✅ model tema TM: 6 tema (Emerald Glass, Fintech
      Terang, Midnight Neon, Pastel Estetik, Royal Hitam-Emas, Cyber Terminal)
      + pemilih tema manual; gaya UI kotak/boxy (sudut siku).
- [ ] **Ikon aplikasi** — pakai ikon contoh atau buat baru (tertunda, v1
      memakai ikon bawaan Flutter dulu).
- [ ] **Monetisasi** — TERBUKA (belum diputuskan): JANGAN implementasikan
      pembayaran/premium dulu; beri placeholder "VIP (segera hadir)" saja.
- [ ] **Jadwal check-in** — sudah dijadwalkan: Minggu 6 Des 2026 07:00 WIB
      (cron `follow-up-fake-gps-6des`).

## 9. KEPUTUSAN FINAL BOS (2026-12-05 10:56 WIB)

Bos menyetujui semua ide baru DN ("idenya bagus ini harus dimasukan ke apk
project saya") dan memberi keputusan berikut — **build penuh v1 jalan**:

| Keputusan | Isi |
|---|---|
| Nama aplikasi | **DN Maps** — jelas ini new version, v2.0.0+1 |
| Package id | `com.dn.fakegps` (dipertahankan) |
| Tema warna | **Model tema TM**: 6 tema persis aplikasi TM bos (Emerald Glass, Fintech Terang, Midnight Neon, Pastel Estetik, Royal Hitam-Emas, Cyber Terminal), pemilih tema manual di Pengaturan. Palet disalin dari `~/workspace/tm-rebuild/tm_app/lib/theme.dart` (hex sama). Tema default: Midnight Neon (sama seperti TM). |
| Gaya UI | **Kotak/boxy**: sudut siku (radius 4) di semua kartu, tombol, tab, dialog — seperti TM Admin. Bukan rounded besar. |
| Ide baru (SEMUA masuk v1) | Import/ekspor GPX, peta OpenStreetMap, widget home screen, jadwal otomatis lokasi, gerakan natural (kecepatan acak + jeda), jeda otomatis di tiap titik rute, rekam rute asli (GPX), profil lokasi (Kerja/Rumah/Liburan), notifikasi saat sampai tujuan, peta offline. |
| Fitur inti v1 (meniru referensi) | Tab Lokasi, Navigasi, Banyak Rute, Tambang; cari alamat (Nominatim); favorit + riwayat; teleport; joystick mengambang (overlay); Pengaturan lengkap; PIN lock; foreground service keep-running. |
| Monetisasi | TERBUKA — jangan implementasikan pembayaran/premium; placeholder saja. |
| Tetap ringan | Aplikasi harus ringan seperti TM; tanpa Firebase/analitik. |

### Catatan implementasi v1

- Notifikasi (sampai tujuan) memakai NotificationManager native via platform
  channel (tanpa plugin `flutter_local_notifications`) — lebih ringan.
- Widget home screen dibuat native (AppWidgetProvider Kotlin + layout XML,
  tanpa package `home_widget`) — tombol widget membuka aplikasi dengan intent
  action (teleport ke favorit / berhenti); Dart membaca aksi via channel
  `getLaunchAction()`.
- Jadwal otomatis: timer Dart 30 detik + foreground service menjaga proses
  tetap hidup saat mock aktif. Batas v1: jadwal tidak jalan bila aplikasi
  sudah dimatikan total (perlu WorkManager — v2).
- Rute mengikuti jalan memakai OSRM demo server
  (`router.project-osrm.org`, tanpa API key); bila gagal, fallback garis
  lurus (interpolasi great-circle).
- Geocoding memakai Nominatim OSM (tanpa API key), User-Agent `DN Maps`.

> **Aturan bos (tetap berlaku):** build APK di HP bos via Aluna; JANGAN push
> ke GitHub sebelum repo dibuat (repo belum ada).

## 10. STATUS BUILD v1 (2026-12-05 ~11:20 WIB)

**SELESAI — kode v1 lengkap, terverifikasi di VM:**

- `flutter analyze`: **No issues found.**
- `flutter test`: **36 tes lolos** (geo, GPX, storage, + smoke test shell 4 tab).
- Semua layar + mesin gerak + native Kotlin selesai (lihat §5 & daftar file di
  bawah). Channel mock location tidak diubah — hanya dipakai.
- File lama `lib/home_screen.dart` (scaffold awal) dihapus; digantikan
  `lib/screens/home_screen.dart`.

**Yang BELUM / butuh HP bos:**

- Build APK belum dijalankan (VM tidak bisa build) — build di HP via Aluna.
- Kompilasi Kotlin belum terverifikasi (Gradle tidak dijalankan di VM);
  yang paling rawan: `Notification.Action.Builder(null, …)` di
  `KeepRunningService` dan `stopForeground(STOP_FOREGROUND_REMOVE)`.
- Perilaku runtime belum teruji di HP: teleport widget, tombol Berhenti di
  notifikasi, overlay joystick, unduh tile offline.
- Repo GitHub belum dibuat — JANGAN push sebelum repo ada.

**Langkah berikut:** (1) buat repo GitHub `DN Maps` + push; (2) build di HP
via Aluna (`flutter build apk --split-per-abi` / release arm64); (3) uji di HP:
pilih mock location app, teleport, navigasi, joystick, jadwal, widget.

## 10. REVISI 1 — Pilihan tampilan peta: Biasa / Satelit (2026-12-05 13:26 WIB)

Bos menginstal APK v1 dari Aluna, suka tampilannya, dan meminta pilihan
tampilan peta: Satelit atau Biasa.

- `AppSettings.mapType` baru ('standard' bawaan | 'satellite'), tersimpan
  otomatis lewat `onSettingsChanged` seperti pengaturan lain; JSON lama
  tanpa field ini tetap terbaca sebagai Biasa.
- `lib/map_style.dart` baru: Biasa = ubin OpenStreetMap, Satelit = citra
  Esri World Imagery (gratis, tanpa API key).
- Tombol baru di kolom kanan peta (ikon layers) pada tab Lokasi — ketuk
  untuk beralih Biasa ↔ Satelit, dengan snackbar penanda; pilihan juga ada
  di Pengaturan → Jenis peta (Biasa/Satelit).
- Pilihan berlaku di semua peta: Lokasi, Navigasi, Banyak Rute.
- Verifikasi: `flutter analyze` bersih; `flutter test` 43/43 (36 lama + 7
  baru di `test/map_style_test.dart`).
- Push: repo TM-app, folder `dn_maps/`, commit `[DN] Revisi 1 DN Maps`.
  Build APK berikutnya oleh Aluna dari HEAD baru.

## 11. REVISI 2 — Banyak Rute: garis lurus antar titik + kelola titik lewat tap pin (SELESAI dikode 2026-12-05 siang — verifikasi: analyze bersih, test 43/43)

Permintaan user (dengan screenshot 15 titik): di menu Banyak Rute, jalur
gerak jangan mengikuti jalan, tapi mengikuti pola titik yang ditentukan
(garis lurus titik-ke-titik sesuai urutan tap). Baris chip "Titik 1 ×,
Titik 2 ×, ..." di bawah slider dihapus (banyak titik = banyak scroll ke
kanan). Sebagai gantinya, mengetuk pin titik di peta memunculkan pilihan:
"Hapus titik" atau "Mulai dari titik ini". Tab Navigasi tetap mengikuti
jalan. Tanda tanya TERJAWAB oleh contoh screenshot referensi (user,
13:34): pin di peta TETAP bernomor + label jarak kecil ("XX m" = jarak ke
titik berikutnya); panel bawah: total jarak, ikon mode, slider kecepatan,
tombol Hapus + Pindah saja — tanpa baris chip.

Implementasi (selesai): `routes_screen.dart` — `_updateRoute()` untuk
multi-rute memakai garis lurus (`interpolateRoute` ~10 m) ganti OSRM;
baris chip titik dihapus; tap marker membuka dialog Hapus titik / Mulai
dari titik ini; hapus titik memperbarui jalur; "Mulai dari titik ini"
memangkas titik-titik sebelumnya lalu memulai gerakan dari titik itu.
Pin tetap bernomor + label jarak kecil. `routing.dart` (OSRM) dihapus.
Tes: jalur lurus antar titik (urutan tap dipertahankan, lewati titik
tengah) di `geo_test.dart`.

## 12. REVISI 3 — "Tambang" jadi "Menu", tema bawaan Fintech Terang, hapus kunci aplikasi + Umpan Balik + Kebijakan Privasi (SELESAI dikode 2026-12-05 siang — verifikasi: analyze bersih, test 43/43)

Dikerjakan: (1) label tab bawah ke-4 "Tambang" → "Menu"; (2) tema
bawaan aplikasi Fintech Terang (bawaan Midnight Neon diganti di
`AppSettings`, `dnTheme`, dan reset Hapus semua data — pemilih 6 tema
tetap); (3) fungsi kunci aplikasi (Kunci PIN) dihapus seluruhnya: seksi
di Pengaturan, layar PIN, gerbang PIN di `main.dart`, `pin_lock.dart`,
`keyPinHash` + entri "Pin" di tab Menu; (4) entri "Umpan Balik" dan
"Kebijakan Privasi" dihapus dari tab Menu (entri lain tetap: Beli
Sekarang (VIP), Pengaturan, Opsi Pengembang, Tentang).

## 13. REVISI 4 — Hapus mode Navigasi (SELESAI dikode 2026-12-05 siang — verifikasi: analyze bersih, test 43/43)

Dikerjakan: tab Navigasi dihapus, bottom nav tinggal 3 tab (Lokasi,
Banyak Rute, Menu). `NavigationScreen` dihapus; `main.dart` tanpa entri
nav (juga `onOpenRoutes` kini ke tab 1); fungsi rute engine yang dipakai
Banyak Rute + replay GPX tetap dipertahankan.

**Aba-aba build (user, 13:40): "oke itu saja dulu build"** — Revisi
1–4 selesai dikode dan terverifikasi; tinggal rebase ke HEAD terbaru,
push, lalu Aluna build ulang.

## 14. REVISI 5 — Perombakan UI: peta lega, satu FAB, gaya peta modern (IDE diusulkan 2026-12-05 15:01 WIB — MENUNGGU pilihan user)

Permintaan user: peta terlihat penuh/sesak (kolom tombol mengambang di
kanan) dan tampilan kota-kota ubin OSM bawaan terasa kaku/klasik.
Ide DN: (1) satu FAB di peta — diketuk baru muncul panel aksi (Lokasi
saya / Favorit / Joystick / Rute / Jenis peta / Pengaturan); (2) ubin
modern CartoDB Positron (terang) / Dark Matter (gelap), gratis tanpa API
key, mengikuti tema aplikasi — Satelit (Esri) tetap ada; (3) bilah cari
mengambang di atas peta; (4) panel bawah bisa dilipat (bottom sheet);
(5) pin modern + halo berdenyut untuk lokasi asli. Implementasi setelah
user memilih ide yang disukai. Bos menyetujui mockup 2 (15:06) +
tambahan 15:08: TANPA pemilih tema — satu tema tetap ala Google Maps
(terang, bersih, aksen biru #1a73e8); pemilih 6 tema + entri Tema di
Pengaturan + marquee pemilih tema dihapus; ubin "Biasa" cukup Positron.
Penegasan user 15:14: model peta ALA GOOGLE MAPS — Positron (terang,
bersih, jalan putih, taman hijau lembut, air biru), bukan krem klasik OSM.

**SELESAI dikode (subagen DN, 2026-12-05 sore)** — tema tetap Google
Maps (biru #1a73e8) tanpa pemilih tema; ubin "Biasa" = CartoDB Positron
saja, Satelit Esri tetap; home_screen ditulis ulang (bilah cari
mengambang + marquee statis, satu FAB layers → panel aksi 6 aksi,
DraggableScrollableSheet dengan gagang tarik, pin merah + titik asli
biru berhalo, tombol bintang simpan favorit di baris target). Verifikasi:
`flutter analyze` bersih; `flutter test` 47/47 lolos (perbaikan: import
services.dart di widget_test + panel aksi dibungkus SingleChildScrollView
agar tidak meluber di layar pendek). Menunggu push + build Aluna.

## 15. REVISI 6 — Tombol Lokasi Terkini di tab Banyak Rute (DICATAT 2026-12-05 15:13 WIB — dikerjakan bareng Revisi 5)

Permintaan user (screenshot build Revisi 1–4 terinstal): tombol kotak
ikon my_location di peta tab Banyak Rute (kanan atas); diketuk → peta
pindah ke lokasi asli saat ini (`refreshRealPosition` + zoom 16).
Dikerjakan bareng Revisi 5 dalam satu paket kirim berikutnya.
SELESAI dikode: helper `_goToRealLocation` + tombol kotak my_location
kanan atas peta; tes widget baru (ikon ada, diketuk tanpa crash);
verifikasi bareng Revisi 5: analyze bersih, test 47/47 lolos.

## 16. REVISI 7 — Peta default OSM Klasik + Satelit saja (DICATAT 2026-12-05 15:39 WIB — menunggu aba-aba user untuk dikode)

Permintaan user (screenshot aplikasi referensi): peta default seperti
contoh — berwarna ala Google Maps. TEMUAN 15:41: ketiga gaya CartoDB
(Voyager/Positron/Dark Matter) ternyata minta API key — ubin asli
yang diunduh berisi watermark "API KEY REQUIRED", jadi tidak bisa
dipakai tanpa daftar key gratis. Perbandingan visual dibuat dari ubin
asli 6 gaya yang berfungsi (dn_maps/docs/perbandingan-gaya-peta.jpg,
Karawang): CyclOSM, Esri Jalan, OSM Humanitarian, Topografi
(OpenTopoMap), OSM Klasik, Satelit (Esri). KEPUTUSAN FINAL user
15:46: default = OSM Klasik
(https://tile.openstreetmap.org/{z}/{x}/{y}.png), pilihan hanya 2:
Biasa (OSM Klasik) + Satelit (Esri) — tanpa gaya tambahan. Kode
Voyager yang sempat dibuat 15:39 DIBATALKAN dan dikembalikan (belum
di-push). SELESAI dikode (DN, 2026-12-05 sore) saat user meminta APK
revisi: template Biasa Positron → OSM Klasik (map_style.dart + tes);
analyze bersih, test 56/56; ikut di-push bersama Revisi 9–12.

## 17. REVISI 8 — Perbaiki mock location tidak berjalan + FAB kecil
dengan aksi mengambang (DICATAT + DIKERJAKAN 2026-12-05 15:53 WIB)

Laporan user (screenshot build bed8b46): (a) mock location TIDAK
berjalan padahal DN Maps sudah dipilih sebagai mock location app;
(b) FAB lapisan dibuat kecil, saat diklik aksinya mengambang saja di
sisi kanan peta (area yang ditandai), tidak membuka menu lagi.
Perbaikan mock: `MockEngine.addTestProvider` — hapus penjaga
`getProvider == null` (di HP asli provider selalu ada sehingga
addTestProvider tidak pernah dipanggil, lalu setTestProviderEnabled
pada provider asli gagal); panggil addTestProvider tanpa syarat
(bila sudah ada sebagai test provider, hapus dulu lalu tambah lagi);
`_toggleMock` menyegarkan status mock app tepat sebelum mengecek.
FAB: tombol kecil ~40px; keenam aksi (Lokasi saya, Favorit,
Joystick, Rute, Jenis peta, Pengaturan) muncul sebagai kolom tombol
kecil mengambang di kanan peta di atas tombol (speed-dial), ketuk
lagi untuk menyembunyikan; `_showActionPanel` (bottom sheet)
dihapus. Build berikutnya menunggu aba-aba user.
SELESAI dikode (subagen DN, 2026-12-05 sore) — `MockEngine.kt`:
`addTestProvider` tanpa syarat + retry hapus-pasang bila
IllegalArgumentException (helper `addTestProviderRaw`);
`removeTestProvider`/`stop()`/kirim 1 detik/Fused tak berubah; API
MethodChannel tak berubah. `home_screen.dart`: `_toggleMock`
refresh status mock app tepat sebelum cek; FAB
`FloatingActionButton.small` 40px (ikon layers 22, kotak) +
speed-dial 6 tombol kecil (ikon + tooltip; Joystick aktif berlatar
hijau); `_showActionPanel` dihapus; panel bawah + Mulai tak berubah.
`main.dart`: bug laten diperbaiki — `onOpenSettings` memakai
context State (di atas MaterialApp, tanpa Navigator) sehingga tap
'Pengaturan' selalu gagal sejak Revisi 5; HomeScreen kini dibungkus
`Builder`. Verifikasi: analyze bersih, test 48/48 lolos (2 tes baru:
buka/tutup speed-dial + keenam aksi jalan; viewport tes 800×900).
Perbaikan Kotlin wajib diuji di HP asli (Mulai → lokasi palsu
aktif). Menunggu push + build Aluna.

## 18. REVISI 9 — Lokasi Terkini ke bawah + ikon Riwayat Rute
(DICATAT 2026-12-05 16:05 WIB — implementasi DITAHAN atas
permintaan user 16:09, menunggu revisi lanjutan)

Permintaan user (screenshot tab Banyak Rute): ikon Lokasi Terkini
pindah ke BAWAH (saat ini kanan atas peta, `Positioned right: 12,
top: 12`); di atasnya ikon Riwayat. Fungsi Riwayat: merekam hasil
rute yang dibuat sebelumnya, bisa disimpan di Profil atau dijadikan
Jadwal Otomatis. Perlu model baru untuk satu rute tersimpan (daftar
titik + mode + kecepatan + nama + tanggal + jarak) — HistoryEntry,
LocationProfile, ScheduleEntry yang ada semuanya satu titik. Rute
yang selesai dijalankan otomatis tersimpan; daftar riwayat bisa
dimuat kembali ke peta, dihapus, dan dari tiap entri bisa "Simpan ke
Profil" dan "Jadikan Jadwal" (penjadwal saat ini hanya teleport ke
satu titik — perlu diperluas ke rute multi-titik). Dikerjakan
setelah Revisi 8 selesai.
SELESAI dikode (subagen DN, 2026-12-05 sore; commit 1607490;
analyze bersih, test 54/54): Lokasi Terkini kanan bawah peta, ikon
Riwayat di atasnya; model `SavedRoute` + kunci `route_history`;
rute selesai tersimpan otomatis via `onMultiRouteFinished`;
`LocationProfile`/`ScheduleEntry` menyimpan daftar titik opsional
(`routePoints` + mode + kecepatan; `lat`/`lng` tetap titik awal);
Profil rute diketuk → rutenya jalan; jadwal rute dijalankan
penjadwal; layar `route_history_screen.dart` (muat kembali, Simpan
ke Profil, Jadikan Jadwal, Hapus).

## 19. REVISI 10 — Navigasi ala iPhone (pill mengambang) + semua
bentuk jadi bulat (DICATAT 2026-12-05 16:06 WIB — implementasi
DITAHAN atas permintaan user 16:09, menunggu revisi lanjutan)

Permintaan user (screenshot contoh nav iPhone ala WhatsApp): UI
navigasi seperti contoh — bar pill mengambang — dan semua bentuk
tab diubah, jangan kotak lagi, serasi dengan gaya ini. Nav bawah
baru: pill mengambang (margin bawah + samping, bayangan lembut,
latar semi-transparan/blur bila bisa), 3 tab (Lokasi, Banyak Rute,
Menu), ikon + label, tab aktif ber-highlight pill abu-abu;
menggantikan BottomNavigationBar biasa di main.dart. Semua bentuk
jadi bulat: gaya kotak/boxy (Revisi 3, dnCorner = 4) dicabut untuk
DN Maps — dnCorner dinaikkan (kisaran 20) sehingga kartu, tombol,
panel bawah lipat, tombol peta, dan FAB ikut membulat; sudut kotak
yang di-hardcode ikut diseragamkan. Tombol lingkaran terpisah di
contoh TIDAK ditambahkan (peta sudah punya search bar). Dikerjakan
bareng Revisi 9 oleh satu agen berurutan (Revisi 9 dulu, lalu
Revisi 10); verifikasi gabungan, lalu push.
SELESAI dikode (subagen DN, 2026-12-05 sore; commit f56d45e;
analyze bersih, test 56/56): nav pill mengambang ala iPhone
(kapsul 64px, margin 16/12, bayangan, latar 88% + blur, tab aktif
highlight pill abu-abu) di slot bottomNavigationBar agar tidak
menutupi panel bawah; `dnCorner` 4 → 20 dan semua sudut kotak
tersisa diseragamkan; `bottomNavigationBarTheme` dihapus.

## 20. REVISI 11 — Hapus FAB, tampilkan langsung 4 ikon kecil
tanpa background di bawah peta (DICATAT 2026-12-05 16:14 WIB —
implementasi DITAHAN, menunggu aba-aba user)

Permintaan user (screenshot tab Lokasi): hilangkan fungsi FAB yang
kalau diklik baru muncul; langsung tampilkan di paling bawah ikon
Lokasi Terkini, Joystick, Favorit, dan Jenis Peta. Ikon jangan
terlalu besar — hanya ikon saja, tanpa background. FAB/speed-dial
Revisi 8 DIBATALKAN (kode sudah di-push tapi belum pernah di-build).
Baris 4 ikon kecil (kisaran 24px) tampil permanen di paling bawah
peta (di atas panel bawah lipat, posisi FAB lama): Lokasi Terkini
(my_location), Joystick (gamepad), Favorit (star), Jenis Peta
(layers). Rute dan Pengaturan tidak masuk baris ini (sudah ada di
tab bawah). DICATAT dulu saja; implementasi menunggu aba-aba user
bersama Revisi 9+10.
SELESAI dikode (subagen DN, 2026-12-05 sore; commit b3fbcdc;
analyze bersih, test 55/55): FAB + speed-dial Revisi 8 dihapus
total; baris permanen 4 ikon kecil 24px tanpa background di paling
bawah peta (Lokasi Terkini, Joystick hijau bila aktif, Favorit,
Jenis Peta); callback onOpenRoutes/onOpenSettings dihapus, Builder
di main.dart tetap dipertahankan; perbaikan mock Revisi 8 tidak
disentuh.

## 21. REVISI 12 — Hapus badge VIP di header Menu + hapus baris
"Beli Sekarang (VIP)" (DICATAT 2026-12-05 16:15 WIB —
implementasi DITAHAN, menunggu aba-aba user)

Permintaan user (screenshot tab Menu): hilangkan tulisan VIP, terus
tampilkan Beli Sekarang VIP — lalu dikoreksi 16:16: "beli sekarang
juga hapus". Lencana hijau "VIP" di kanan header "DN Maps -
v2.0.0" (more_screen.dart ~baris 83) dihapus. Baris "Beli Sekarang
(VIP)" JUGA dihapus seluruhnya — tidak ada lagi jejak VIP/Beli
Sekarang di Menu. DICATAT dulu saja; implementasi menunggu aba-aba
user bersama Revisi 9–11.

## 22. REVISI 13 — Perbaiki force close saat tap Mulai (channel
notifikasi belum dibuat) (DIKERJAKAN LANGSUNG 2026-12-05 16:50 WIB)

Laporan user: FC pas tentukan titik terus tap Mulai (APK baru
Revisi 7–12). Penyebab: KeepRunningService.onStartCommand memanggil
startForeground dengan notifikasi channel 'dn_maps', tapi channel
itu belum pernah dibuat saat pertama kali Mulai (hanya dibuat di
MockEngine.notify()/buildNotification(), yang tidak terpanggil di
jalur teleport) → RemoteServiceException "invalid channel" → FC.
Baru muncul setelah perbaikan mock Revisi 8, karena sebelumnya
teleport selalu gagal sebelum sampai ke service. Perbaikan:
ensureNotificationChannel(this) dipanggil SEBELUM startForeground di
onStartCommand. WAJIB uji di HP asli setelah build (Mulai → tidak FC
+ notifikasi persisten muncul).

## 23. REVISI 14 — 4 ikon kecil menu awal disusun ke ATAS
(SELESAI dikode 2026-12-05 17:32 WIB)

Permintaan user: ikon di menu awal (Lokasi Terkini, Joystick,
Favorit, Jenis Peta — Revisi 11) jangan menyamping, buat ke atas.
Perubahan: Row → Column di home_screen.dart (posisi tetap kanan
bawah peta, di atas panel bawah lipat); ikon tetap 24px tanpa
background. Analyze bersih, test 56/56.

## 24. REVISI 15 — Perbaiki pilihan Satelit tidak mengubah peta
(SELESAI dikode 2026-12-05 18:15 WIB)

Laporan user: pilih tampilan Satelit, peta tidak berubah. Penyebab:
CachedTileProvider mengabaikan TileLayer.urlTemplate — provider
memakai template bawaannya (OSM) sehingga pilihan Biasa/Satelit
tidak pernah berpengaruh (peta selalu OSM sejak v1). Perbaikan:
template diteruskan ke provider (home + routes), cache dipisah per
gaya (osm/esri), fallback sekali ke OSM bila ubin utama gagal,
unduhan offline ke folder osm. Gaya tetap Revisi 7 (Biasa OSM
Klasik, Satelit Esri). Analyze bersih, test 60/60. Wajib uji di HP:
Satelit → citra satelit; Biasa → peta jalan.

## 25. REVISI 16 — Kembalikan bintang di Lokasi Target + Berhenti
dari notifikasi benar-benar berhenti (SELESAI dikode 2026-12-05
18:20 WIB)

Permintaan user: (a) balikin tombol bintang di baris Lokasi Target;
(b) beri notif saat fake GPS mulai dan bisa diberhentikan dari
notif. (a) _toggleFavorite + _askName + onStar dipulihkan persis
seperti sebelum e88f011. (b) Notifikasi persisten + aksi "Berhenti"
sudah ada sejak v1, tapi ditemukan celah: stop dari notifikasi hanya
di sisi native — timer Dart (1 detik) menyalakan lagi mock dan UI
tetap aktif. Perbaikan: _DnMapsAppState jadi WidgetsBindingObserver,
baca ulang aksi peluncur setiap resumed → _engine.stop(). Analyze
bersih, test 60/60. Wajib uji di HP: bintang → tersimpan di Favorit;
Mulai → notif muncul → "Berhenti" di notif → mock berhenti, notif
hilang, UI tidak aktif.

## 26. REVISI 17 — Jadwal & Profil bisa ambil dari Riwayat Rute
(SELESAI dikode 2026-12-05 18:24 WIB)

Permintaan user: jadwal otomatis atau profil bisa mengambil dari
hasil rute. Sebelumnya hanya dari layar Riwayat (menu tiap entri).
Perbaikan: pemilih rute bersama pickRouteDialog (route_picker.dart);
tombol Tambah Jadwal & Tambah Profil menanyakan sumber ("Cari
lokasi" / "Ambil dari Riwayat Rute"); nama profil terisi dari nama
rute. Analyze bersih, test 62/62 (tes baru route_picker).

## 27. REVISI 18 — Titik biru lokasi terkini di tab Banyak Rute
(SELESAI dikode 2026-12-05 18:26 WIB)

Permintaan user: ketuk Lokasi Terkini di Banyak Rute → beri tanda
titik bulat biru seperti tab Lokasi. Perbaikan: penanda biru yang
sama (halo + titik berbingkai putih) + listener engine di
routes_screen supaya muncul begitu refreshRealPosition selesai.
Analyze bersih, test 62/62.

## 28. REVISI 19 — Notifikasi hanya "DN Maps aktif" (SELESAI dikode
2026-12-05 18:27 WIB)

Permintaan user: notif jangan tampilkan "lokasi palsu aktif", cukup
"DN Maps aktif". Perbaikan: judul notifikasi persisten jadi "DN
Maps aktif" saja (tanpa isi koordinat); deskripsi channel jadi
"Notifikasi DN Maps". Aksi "Berhenti" tetap ada. Perubahan Kotlin —
wajib uji di HP.
SELESAI dikode (subagen DN, 2026-12-05 sore; commit 9c7da0f;
analyze bersih, test 56/56): badge VIP + baris "Beli Sekarang
(VIP)" dihapus dari more_screen.dart; tidak ada lagi jejak
VIP/Beli Sekarang di Menu.
