# Protokol Kolaborasi DN ↔ OpenCode

Dua agen bergantian mengerjakan proyek ini (aplikasi TM). Repo GitHub ini adalah
satu-satunya sumber kebenaran. Aturannya sederhana:

## Aturan main

1. **Sebelum mulai kerja: `git pull` dulu.** Jangan pernah mulai dari salinan lama.
2. **Satu agen dalam satu waktu.** Jangan mengerjakan berkas yang sama bersamaan.
3. **Selesai kerja: commit + `git push`.** Kerja yang belum di-push dianggap belum ada.
4. **Awali pesan commit dengan nama agen:** `[DN] ...` atau `[OpenCode] ...`,
   contoh: `[DN] feat: halaman daftar pelanggan`.
5. **Selalu perbarui `STATUS.md`** sebelum push terakhir: apa yang dikerjakan,
   apa berikutnya, ada hambatan apa. Agen berikutnya membaca `STATUS.md` dan
   berkas ini PERTAMA sebelum menyentuh kode.
6. Konflik atau ragu: berhenti, tulis di `STATUS.md`, jangan menimpa kerja agen lain.

## Fakta proyek (jangan diubah tanpa kesepakatan)

- Aplikasi: **TM** (manajer pelanggan + tagihan bulanan + cetak struk Bluetooth).
- Package: `com.tm.customermanager` — SENGAJA beda dari aplikasi lama
  (`com.plncm.pln_customer_manager`) supaya bisa terpasang berdampingan.
- Proyek Flutter ada di folder `tm_app/`.
- Spesifikasi 4 revisi wajib ada di `docs/spesifikasi-perubahan-aplikasi-tm.md`:
  (1) tombol Cetak Struk selalu aktif, nominal kosong bila belum ada tagihan;
  (2) impor Excel multi-berkas dengan daftar berkas, tanpa pratinjau 20 baris;
  (3) bulan tagihan bawaan = bulan berjalan, tidak ditimpa bulan dari Excel;
  (4) placeholder struk `{{document_time}}` (format HH:mm) + tombol "Jam dokumen".

## Aktivasi (kontrak backend Supabase yang sudah berjalan — WAJIB kompatibel)

- RPC `tm_activate_device(p_device_id, p_code)`
- RPC `tm_heartbeat(p_accuracy, p_app_version, p_device_id, p_lat, p_lng, p_token)`
- Kunci flutter_secure_storage: `plncm.activation.device_id`, `.token`,
  `.last_verified_at`, `.grace_days`
- Device ID = UUID v4 acak; masa tenggang luring 7 hari; jam mundur > 1 jam
  memaksa verifikasi daring; heartbeat tiap 2 menit saat aplikasi di depan.

## Build

```
flutter build apk --release --target-platform android-arm64
```

Catatan mesin DN (Muse): `gradle-wrapper.properties` di mesin DN diarahkan ke
berkas zip lokal (`file:///home/hatch/toolchain/...`) karena proxy — itu perubahan
LOKAL, jangan di-commit. Di repo, distributionUrl tetap alamat https resmi.
Mesin DN juga kekurangan RAM untuk Gradle; build di mesin DN memakai heap 1 GB
(lihat `~/.gradle/gradle.properties`, lokal).
