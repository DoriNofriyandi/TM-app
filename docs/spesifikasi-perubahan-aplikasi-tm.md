# Spesifikasi Perubahan — Aplikasi TM (PLN Customer Manager) v1.0.2
Diminta oleh: Dori Nofriyandi — 1 Desember 2026
Package: com.plncm.pln_customer_manager (Flutter)

## 1. Tombol Cetak Struk selalu aktif
**Kondisi sekarang:** Pada pelanggan yang tidak memiliki tagihan/RPTAG (mis. hasil import file tanpa kolom RPTAG), tombol Cetak Struk berwarna abu-abu dan tidak bisa ditekan.

**Yang diminta:**
- Tombol Cetak Struk harus selalu bisa ditekan, walaupun pelanggan belum punya tagihan/RPTAG.
- Bila belum ada tagihan, struk tetap dibuat dari data pelanggan yang ada; nominal tagihan ditampilkan kosong/"-" (atau Rp0) — tidak boleh menghalangi pencetakan.
- Alur cetak (pilih printer Bluetooth → kirim) berjalan seperti biasa.

## 2. Desain ulang menu Import Excel
**Kondisi sekarang:** Setelah memilih file, halaman menampilkan bagian "Contoh 20 baris pertama" yang panjang — halaman jadi penuh dan harus banyak scroll. Import hanya satu file dalam satu proses.

**Yang diminta:**
- Bagian **"Contoh 20 baris pertama" dihapus** dari halaman import.
- Halaman import menampilkan **daftar file Excel yang akan dipakai**: nama file, nama sheet, jumlah baris, dan tombol hapus (X) per file.
- Bisa **menambah lebih dari satu file Excel** dalam satu proses import (tombol "+ Tambah File Excel"), dengan ringkasan total: jumlah file dan total baris.
- Pemetaan kolom dan kebijakan duplikat (Lewati/Perbarui) tetap ada, ditampilkan ringkas.
- Semua file dalam daftar diproses dalam satu kali import (transaksional per file), dan hasil import menampilkan ringkasan per file.

## 3. Bulan tagihan import selalu default bulan berjalan (ditambahkan 1 Des 2026, 18.44 WIB)
**Kondisi sekarang:** Bulan tagihan dapat mengikuti nilai bulan dari file Excel.

**Yang diminta:**
- Saat import, bulan tagihan yang dipakai dan yang tampil (di rincian tagihan maupun struk) adalah **default bulan berjalan (bulan sekarang, format YYYY-MM)**.
- Walaupun data pada file Excel adalah data bulan sebelumnya, bulan yang tampil tetap bulan sekarang — nilai bulan dari file tidak mengalahkan default ini.
- (Field bulan bawaan tetap boleh diubah manual oleh pengguna bila memang perlu.)

## 4. Placeholder jam pada template struk (ditambahkan 1 Des 2026, 18.49 WIB)
**Kondisi sekarang:** Placeholder template yang tersedia: document_date, customer_name, customer_number, tariff_code, power_va, billing_period, billing_amount, global_admin_fee, total_amount. Belum ada placeholder jam.

**Yang diminta:**
- Tambahkan placeholder **`{{document_time}}`** yang terisi jam saat dokumen dibuat/dicetak, format **24 jam `HH:mm`** (contoh: 18:00).
- Tambahkan tombol sisip **"Jam dokumen"** pada daftar "Sisipkan placeholder" di editor template, di samping tombol "Tanggal dokumen".

## Catatan teknis
- Perubahan ini adalah perubahan logika & UI aplikasi Flutter; hanya bisa dikerjakan dari **source code proyek** (folder proyek berisi pubspec.yaml), bukan dari file APK.
- Setelah source code tersedia: implementasi → build APK release baru (naikkan versi, mis. 1.0.3) → uji dengan file contoh WO_KHUSUS_BELUM_LUNAS (termasuk sheet tanpa RPTAG dan import 2–3 file sekaligus).
