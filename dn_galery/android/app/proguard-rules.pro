# ML Kit Text Recognition: script Latin yang dipakai; opsi aksara lain
# (Chinese/Devanagari/Japanese/Korean) hanya compileOnly di plugin, jadi
# R8 tidak boleh gagal karena kelas opsional itu tidak ikut di APK.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
