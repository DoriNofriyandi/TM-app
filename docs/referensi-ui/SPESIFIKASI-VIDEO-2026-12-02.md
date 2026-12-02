# Spesifikasi Aplikasi TM Lama — Hasil Bedah Rekaman Layar (2 Des 2026)

Sumber: `rekaman-aplikasi-lama-2026-12-02.mp4` (rekaman user menjalankan aplikasi TM LAMA v1.0.2, dibedah frame per frame oleh DN). Ini patokan WAJIB untuk penyelarasan 1:1 — target user: "harus sama persis". Melengkapi/mengoreksi CATATAN.md: **tema aplikasi lama adalah GELAP**, bukan terang.

## Tema & bahasa desain global
- Background: hitam kehijauan sangat gelap (± #0B1512). Kartu: abu-hijau gelap (± #182420) sudut membulat besar.
- Aksen utama: **cyan muda** (± #7ED6E8) — tombol pill primer full-width, ikon kunci/logo, border fokus field, teks link.
- Teal gelap (± #0E4D4A): lingkaran avatar pelanggan (ikon orang putih), tombol floating "Menu", kotak "Total bayar".
- Field input: outline tipis dengan floating label; label & border berubah cyan saat fokus. Teks monospace untuk Device ID, kode aktivasi, dan pratinjau struk.
- Judul layar: teks putih besar rata kiri di atas (bukan AppBar). Snackbar gelap di bawah.
- Dialog & bottom sheet: permukaan gelap sama seperti kartu.

## 1. Aktivasi Perangkat
- Ikon gembok cyan besar di tengah atas.
- Judul tengah: "Aktivasi Perangkat". Teks di bawahnya (abu, tengah): "Masukkan kode aktivasi dari aplikasi TM Admin. Kode hanya dapat dipakai satu kali pada perangkat ini."
- Kartu "Device ID": ikon fingerprint cyan + label kecil "Device ID", nilai UUID monospace, **ikon salin di kanan**. Mengetuk salin → snackbar: "Device ID disalin. Kirim ke admin."
- Field "Kode aktivasi" (ikon kunci di kanan dalam field); kode tampil monospace berjarak huruf.
- Tombol pill cyan: "Aktifkan Perangkat". Saat proses: spinner di tengah layar.
- Catatan kaki (abu, kecil): "Setelah aktivasi, perangkat mengirim heartbeat dan lokasi (bila diizinkan) ke server agar admin dapat memantau statusnya."
- Kode aktivasi: 10 karakter heksadesimal huruf besar (contoh terlihat: D29051524A, CAA2E675DE), sekali pakai, masa berlaku default 72 jam (diatur dari TM Admin).

## 2. Buat Password Administrator (setelah aktivasi pertama)
- Ikon gembok cyan, judul tengah "Buat Password Administrator", teks: "Password ini dipakai untuk membuka menu administrator pada aplikasi TM di perangkat ini. Simpan baik-baik; password hanya tersimpan lokal."
- Dua field password (label "Password baru" & "Ulangi password"), masing-masing ikon mata (toggle tampil).
- Tombol pill cyan: "Buat Password".

## 3. Pelanggan (layar utama)
- Judul "Pelanggan". Kolom cari pill: ikon kaca pembesar + placeholder "Cari nama, ID, alamat, atau KDDK".
- Dua tombol sejajar: pill cyan "Import Excel" (ikon unggah) + pill outline "Pilih RBM" (ikon filter).
- Keadaan kosong: lingkaran ikon orang besar di tengah + "Belum ada pelanggan" + teks "Import file Excel atau tambahkan pelanggan secara manual melalui menu." Di bawah: teks kecil "0 pelanggan".
- Baris pelanggan: kartu gelap; lingkaran avatar teal (ikon orang); nama tebal; baris alamat dengan ikon pin (dipotong "…"); baris "ID: <id> • Tarif: R1M • Daya: 900 VA"; chevron kanan.
- Kaki daftar: "<n> pelanggan" (kecil, abu, kiri bawah).
- Tombol floating kanan bawah: pill teal gelap ikon grid + "Menu".
- Dialog izin lokasi sistem muncul saat pertama masuk ("Izinkan TM mengakses lokasi perangkat ini?" — Hanya kali ini / Saat aplikasi digunakan / Jangan izinkan).

## 4. Menu (bottom sheet dari tombol Menu)
Lima baris kartu (ikon cyan dalam kotak + judul + subjudul + chevron):
- Tambah Pelanggan — "Input pelanggan baru secara manual."
- Cari Dokumen — "Cari dokumen rincian tagihan yang sudah dibuat."
- Riwayat Import — "Lihat hasil import Excel sebelumnya."
- Tampilkan Pelanggan Arsip — "Sedang menampilkan pelanggan aktif." (toggle)
- Pengaturan — "Printer, template struk, password, dan data."

## 5. Pilih RBM (bottom sheet)
Judul "Pilih RBM" + radio: "Semua RBM", "RBM A", "RBM B", "RBM C", "RBM D", "RBM E". Radio terpilih cyan. RBM diturunkan dari KDDK (contoh: KDDK TDCCCHD24600 masuk RBM A; hasil saring menampilkan jumlah pelanggan sesuai).

## 6. Import Pelanggan (4 langkah dalam satu layar gulir)
Judul "Import Pelanggan", tombol kembali.
- **1. Pilih file** — teks: "Format .xlsx didukung. File .xls lama harus disimpan ulang sebagai .xlsx terlebih dahulu." Area pilih file menampilkan nama file terpilih (ikon dokumen).
- **2. Pilih sheet dan baris header** — dropdown "Sheet" (contoh: Lembar1); dropdown "Baris header" (contoh isi: "Baris 1: IDPEL | NAMA | ALAMAT"); teks hijau: "Header terdeteksi pada baris 1."
- Kolom asli terdeteksi ditampilkan: "A = IDPEL, B = NAMA, C = ALAMAT, D = TARIF, E = DAYA, F = RPTAG, G = RPBK, H = RPTAG, I = KDDK".
- **Peringatan merah** bila ada kolom mirip ganda: "Beberapa kolom mirip untuk: Rupiah tagihan (RP TAG/RPTAG). Pilih kolom yang benar secara manual."
- Teks penjelasan (abu): "RP TAG/RPTAG adalah kolom yang mengisi nominal Rupiah tagihan dan membentuk tagihan bulanan pelanggan. Bila kolom Bulan tagihan tidak dipetakan, bulan Desember 2026 dipakai." (bulan berjalan)
- **3. Pemetaan kolom** — dropdown per field: Nama pelanggan* (= B — NAMA), ID pelanggan/IDPEL (= A — IDPEL), KDDK (= I — KDDK), Tarif (= D — TARIF), Daya (VA) (= E — DAYA), Nomor meter (Tidak dipetakan), Alamat (= C — ALAMAT), Nomor telepon (Tidak dipetakan), Keterangan (Tidak dipetakan), Rupiah tagihan (RP TAG/RPTAG) (= F — RPTAG), Bulan tagihan (Tidak dipetakan). Opsi dropdown: "Tidak dipetakan" + "<huruf> — <nama kolom>".
- Catatan: "Field kosong pada file tidak menghapus data lama saat mode perbarui dipakai."
- **4. Pratinjau dan import** — chip statistik: Total / Valid / Duplikat / Bermasalah. "Kebijakan duplikat" segmented control: "Lewati | Perbarui" (Lewati terpilih).
- "Contoh 20 baris pertama": tiap baris kartu: ikon segitiga peringatan kuning + "Baris <n> • <NAMA>" + "ID: <id> • Daya: 900 VA" + "Tagihan: Rp <nominal> • <Bulan Tahun>" + peringatan abu: "ID pelanggan terbaca sebagai angka. Periksa apakah angka nol di depan sudah hilang; aplikasi tidak menebak panjang ID." Penutup: "…dan <n> baris lainnya."
- Tombol pill cyan bawah: "Import <n> baris".
- Dialog konfirmasi "Jalankan import?": "<n> baris akan diproses. <n> baris valid, 0 baris bermasalah. Duplikat: lewati duplikat." Tombol: Batal / Import.
- **Hasil Import**: lingkaran centang cyan besar, "Import selesai", "<file> • <sheet>", daftar statistik: Total baris / Ditambahkan / Diperbarui / Dilewati / Gagal. Seksi "Pelanggan berhasil diimport": baris nama + "Tagihan: Rp <nominal> • <Bulan Tahun>".

## 7. Detail Pelanggan
- Kartu kepala: avatar teal, nama besar, subjudul hijau "Pelanggan aktif"; ikon arsip di kanan atas kartu.
- Baris data (label abu kecil + nilai): ID pelanggan (ada **ikon salin** di kanan), KDDK, Tarif, Daya, Alamat, "Terakhir diperbarui 02/12/2026 20:05".
- Tombol pill cyan besar: "Cetak Struk Tagihan"; catatan di bawahnya: "Rincian dibuat dari data tagihan terbaru."
- Seksi "Riwayat Dokumen": kosong → ikon dokumen + "Belum ada dokumen." + "Riwayat rincian tagihan tampil di sini setelah dokumen disimpan."

## 8. Rincian Tagihan (dokumen struk)
- Baris: "Nomor dokumen: DOK-YYYYMMDD-XXXX" (acak 4 digit) + link cyan "Muat ulang" di kanan.
- Kartu "Rincian tagihan": baris Bulan (mis. "Desember 2026"), Rupiah tagihan, Admin global (bila ada), kotak teal gelap "Total bayar" (nilai "-" bila belum ada nominal).
- Toggle pratinjau: "Pratinjau 58mm" dengan segmented "58 | 80".
- Pratinjau kertas putih monospace, isi mengikuti template aktif; default terlihat:
  "RINCIAN TAGIHAN LISTRIK / ==== / Tanggal: 02/12/2026 / ---- / Nama: … / IDPEL: … / Tarif: … / Daya: … VA / Bulan: … / ---- / Rupiah tagihan … / Admin global … / ---- / TOTAL BAYAR …"
- Tombol floating hijau bulat logo "TM" di kanan bawah pratinjau → membuka sheet edit dokumen: baris "Bulan — <Bulan Tahun>" dan "Rupiah tagihan" (masing-masing ikon pensil).
  - Dialog Bulan: field teks nilai "2026-12", helper "Format YYYY-MM, contoh 2026-11.", tombol Batal / Simpan.
  - Dialog Rupiah tagihan: field angka, helper "Kosongkan bila nominal tidak ter…" (terpotong di video), Batal / Simpan.
- Tombol pill cyan bawah: "Cetak Struk".

## 9. Pengaturan
- Judul "Pengaturan".
- Seksi "Biaya admin global": teks "Nominal ini ditambahkan pada tampilan tagihan bulanan dan struk baru tanpa mengubah data tagihan sumber. Dokumen yang sudah tersimpan tetap memakai nilai snapshot-nya."
- Field "Nominal biaya admin global": nilai terformat "Rp 3.000" (pemisah ribuan otomatis saat mengetik); helper "Kosongkan atau isi 0 untuk menonaktifkan."
- Tombol pill cyan "Simpan Pengaturan" → snackbar "Pengaturan disimpan."
- Baris menu (kartu, ikon + judul + subjudul + chevron): Printer — "Kelola printer thermal dan cetak uji."; Template Struk — "Buat template manual atau dari foto struk (OCR)."; Ganti Password — "Ubah password administrator aplikasi."; Keluar — "Keluar dari akun administrator aplikasi."
- Kartu merah muda: "Hapus semua pelanggan" — "Hapus permanen seluruh pelanggan, tagihan, dan dokumen rincian."

## 10. Printer
- Judul "Printer". Kartu info biru: "Integrasi Bluetooth — Pilih perangkat yang sudah dipasangkan atau pindai perangkat baru. Kompatibilitas ESC/POS tetap harus diuji pada printer fisik; aplikasi hanya menyatakan perintah cetak dikirim."
- Kosong: ikon printer + "Belum ada printer" + "Tambahkan konfigurasi printer untuk menyiapkan lebar kertas dan pengujian payload."
- Tombol floating pill cyan kanan bawah: "+ Tambah printer".
- Dialog "Tambah printer": field "Nama printer" (helper "Contoh: Printer kasir 58 mm."); field "ID perangkat (opsional)" (helper alamat MAC); baris link ikon Bluetooth "Pilih perangkat Bluetooth"; dropdown "Jenis koneksi" = Bluetooth Classic (helper: bila terhubung tapi tidak mencetak, coba jenis koneksi lain); dropdown "Lebar kertas" = 58 mm; toggle "Jadikan printer default"; Batal / Simpan.

## 11. Template Struk (daftar)
- Judul "Template Struk". Tombol pill cyan "Buat Template dari Foto" (ikon kamera); tombol outline "Buat Template Manual".
- Kartu info biru: "Hasil OCR hanya saran teks; koreksi dulu sebelum disimpan. Foto tidak diunggah ke server."
- Kosong: ikon dokumen + "Belum ada template." + "Buat dari foto struk atau tulis manual."

## 12. Template Baru (editor)
- Judul "Template Baru". Field "Nama template" (hint "Contoh: Struk PLN 58 mm").
- Toggle "Jadikan template default" (ON) + subteks "Template default dipakai untuk rincian tagihan baru."
- "Isi template": area teks monospace berisi template bawaan PERSIS:
```
RINCIAN TAGIHAN LISTRIK
Tanggal     : {{document_date}}
----------------------------
Nama        : {{customer_name}}
IDPEL       : {{customer_number}}
Tarif       : {{tariff_code}}
Daya        : {{power_va}}
Bulan       : {{billing_period}}
----------------------------
Rupiah tagihan  : {{billing_amount}}
Admin global    : {{global_admin_fee}}
----------------------------
TOTAL BAYAR: {{total_amount}}
```
- Helper: "Gunakan {{placeholder}} untuk nilai otomatis."
- Chip placeholder (9): Nama pelanggan, ID pelanggan, Tarif, Daya, Bulan, Rupiah tagihan, Admin global, Total, Tanggal dokumen. — **CATATAN REVISI 4: chip "Jam dokumen" ({{document_time}}) TIDAK ada di aplikasi lama; ini fitur BARU yang ditambahkan.**
- Pratinjau 58mm (toggle 58/80) dengan data contoh: Contoh Pelanggan / 001234567890 / R1 / 1300 VA / November 2026 / Rp 100.000 / Admin Rp 2.500 / TOTAL BAYAR Rp 102.500.
- Tombol: pill cyan "Simpan Template", outline "Kembali".

## 13. Ganti Password
- Judul "Ganti Password". Teks: "Masukkan password saat ini dan password baru."
- Field: "Password saat ini", "Password baru", "Ulangi password baru" (semua dengan ikon mata).
- Tombol pill cyan "Simpan Password".

## 14. TM Admin (terekam juga — untuk pembangunan ulang TM Admin nanti)
- Tema gelap dengan aksen **HIJAU** (beda dari TM yang cyan). Judul "TM Admin", subjudul "Kelola perangkat dan kode aktivasi TM."
- Beranda: dua kartu statistik (Total Perangkat / Online) + kartu info biru tentang heartbeat 2 menit.
- "Perangkat Terdaftar": kartu per perangkat — nama, status Online (hijau)/Offline, model + "Android <versi>", Device ID monospace penuh + ikon salin, "Terakhir aktif:", "Lokasi terakhir:", "Versi TM: 1.0.2", "Aktif sejak:", tombol outline "Ubah nama" & "Kunci" (merah).
- "Buat Kode Aktivasi": field "Device ID perangkat" (ikon tempel di kanan), dropdown "Masa berlaku kode" (72 jam (3 hari)), tombol pill hijau "Buat Kode". Hasil: kartu kode besar monospace hijau + chip "Sekali pakai" + "Berlaku s.d. <tanggal jam>" + kartu peringatan oranye (hash SHA-256, kode tak bisa dilihat lagi) + tombol "Salin kode" & "Salin detail". "Riwayat kode": baris kode + chip status "Terpakai".

## Perbedaan mencolok vs rebuild v1 DN (yang dirasakan user "berbeda")
1. v1 bertema TERANG (background putih, tombol biru tua); lama bertema GELAP aksen cyan.
2. v1: Device ID teks polos tanpa kartu/tombol salin; lama: kartu + salin + snackbar.
3. v1: judul "Aktivasi TM", tombol "Aktifkan"; lama: "Aktivasi Perangkat", tombol "Aktifkan Perangkat", ada catatan kaki heartbeat.
4. v1 belum punya: password admin lokal, dokumen bernomor + riwayat dokumen, RBM, template bernama, editor dokumen struk (tombol TM hijau), layar Printer, Ganti Password — semua ada di lama dan terekam di sini.
