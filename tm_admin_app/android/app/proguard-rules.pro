# Aturan ProGuard/R8 untuk TM.
#
# Plugin google_mlkit_text_recognition merujuk kelas opsi pengenal teks
# ML Kit untuk skrip Tionghoa, Devanagari, Jepang, dan Korea
# (com.google.mlkit.vision.text.<skrip>.TextRecognizerOptions$Builder
# dsb.). Kelas-kelas itu bagian dari pustaka skrip OPSIONAL yang memang
# TIDAK dibundel aplikasi ini (OCR yang dipakai hanya skrip Latin,
# yang kelasnya terbundel penuh). Tanpa aturan -dontwarn ini, R8
# menggagalkan build release di :app:minifyReleaseWithR8 dengan
# keluhan "missing class" (terbukti pada build release --split-per-abi
# oleh Aluna, 2026-12-03). Ini perbaikan baku yang juga dipakai
# dokumentasi ML Kit: abaikan peringatan untuk kelas yang memang
# tidak pernah dipakai saat runtime.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
