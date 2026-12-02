# Catatan Referensi UI TM Lama (dari tangkapan layar user, 2026-12-02)

## Bahasa desain
- Warna utama teal gelap (tombol pill penuh), aksen cyan muda (avatar, tombol Menu melayang, kotak Total bayar).
- Latar terang keabu-abuan, kartu putih sudut membulat, judul layar besar di kiri atas.
- Tombol aksi utama selalu pill teal; tombol sekunder outline.
- Navigasi utama: tombol melayang "Menu" (kanan bawah) membuka bottom sheet: Tambah Pelanggan, Cari Dokumen, Riwayat Import, Tampilkan Pelanggan Arsip, Pengaturan.
- Bar bawah daftar pelanggan: "N pelanggan".

## Isi layar (ringkas)
- 01 Aktivasi: ikon gembok teal, kartu Device ID (ikon sidik jari + salin), kolom Kode aktivasi (huruf besar berjarak), tombol Aktifkan Perangkat, catatan satu perangkat.
- 02 Buat Password Administrator: password lokal aplikasi, minimal 3 karakter, dua kolom (baru + ulangi), ikon mata.
- 03/07 Pelanggan: cari "Cari nama atau ID pelanggan", tombol Import Excel (teal) + Pilih RBM (outline/filter), baris pelanggan: avatar cyan, nama tebal, alamat berikon pin, "ID: ... • Tarif: ... • Daya: ... VA", chevron.
- 05/06 Import: langkah 1 Pilih file (.xlsx saja) → 2 Pilih sheet + baris header (dropdown, deteksi header otomatis) → 3 Pemetaan kolom: daftar kolom asli "A=IDPEL • B=NAMA • ...", peringatan merah bila kolom mirip (RPTAG ganda F dan H), dropdown pemetaan per field (Nama*, IDPEL, KDDK, Tarif, dst). Teks kunci: "Kolom RP TAG/RPTAG mengisi Rupiah tagihan sekaligus membuat tagihan bulanan. Bila kolom Bulan tagihan tidak dipetakan, bulan Desember 2026 dipakai."
- 08 Detail Pelanggan: kartu identitas (ID + salin, KDDK, Tarif, Daya, Alamat, Terakhir diperbarui), ikon arsip kanan atas, tombol Cetak Struk Tagihan + catatan "Rincian dibuat dari data tagihan terbaru.", seksi Riwayat Dokumen.
- 09 Rincian Tagihan: Nomor dokumen DOK-YYYYMMDD-XXXX, Muat ulang, kartu Bulan + Rupiah tagihan, kotak Total bayar (cyan), Preview 58 mm dengan sakelar 58/80, tombol hijau simpan dokumen ($ TM), tombol Cetak Struk.
- 10 Pengaturan: kartu Biaya admin global (input + Simpan Pengaturan), menu Printer / Template Struk / Ganti Password / Keluar, kartu merah Hapus semua pelanggan.
- 11/12 Template Struk: banyak template bernama; buat dari Foto (OCR, catatan privasi) atau Manual; editor: Nama template, sakelar Jadikan template default, editor monospace, chip Sisipkan placeholder (Nama pelanggan, ID pelanggan, Tarif, Daya, Bulan, Rupiah tagihan, Admin global, Total, Tanggal dokumen), Preview 58 mm sakelar 58/80, Simpan Template.

## Template bawaan persis (dari editor lama)
```
RINCIAN TAGIHAN LISTRIK
Tanggal    : {{document_date}}
--------------------------------
Nama       : {{customer_name}}
IDPEL      : {{customer_number}}
Tarif      : {{tariff_code}}
Daya       : {{power_va}}
Bulan      : {{billing_period}}
--------------------------------
Rupiah tagihan : {{billing_amount}}
Admin global   : {{global_admin_fee}}
--------------------------------
TOTAL BAYAR    : {{total_amount}}
```

## Celah v1 DN yang harus ditutup pada penyelarasan v2
1. Password administrator lokal (buat password pertama kali, login, ganti password, keluar) — v1 belum punya.
2. Dokumen rincian tersimpan bernomor (DOK-...) + Riwayat Dokumen di detail + Cari Dokumen — v1 hanya pratinjau/cetak tanpa menyimpan.
3. Navigasi tombol Menu melayang + bottom sheet (termasuk Riwayat Import dan Pelanggan Arsip) — v1 memakai navigasi berbeda.
4. Template struk banyak + bernama + template default + pratinjau 58/80 + buat template dari foto (OCR) — v1 satu template tanpa nama.
5. Impor: pertahankan multi-berkas (revisi user) tetapi adopsi UX lama per berkas: pilih sheet, pilih baris header, pemetaan kolom dropdown per field, peringatan kolom mirip.
6. Filter Pilih RBM di daftar pelanggan — v1 belum punya.
7. Pengaturan: kartu Biaya admin global, menu Printer/Template/Ganti Password/Keluar, Hapus semua pelanggan — samakan susunannya.
8. Revisi 4 tetap ditambahkan di atas pola lama: chip "Jam dokumen" {{document_time}} (di lama belum ada).
