package com.dn.galery

import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.util.Log
import androidx.documentfile.provider.DocumentFile
import java.io.File
import java.io.FileInputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream
import org.json.JSONArray
import org.json.JSONObject

/**
 * Operasi vault DN Galery lewat MediaStore Android.
 *
 * Foto disimpan di folder publik Pictures/DN Galery/<Album>/ —
 * BUKAN penyimpanan privat aplikasi, jadi foto selamat walau aplikasi
 * di-uninstall. Android 11+ melarang tulis langsung (File API) ke
 * folder publik, jadi semua tulis/baca/daftar foto lewat MediaStore
 * di sini.
 *
 * Tong sampah: foto yang dihapus dipindah ke
 * Pictures/DN Galery/.trash/<Album>/ + entri di manifest trash.json
 * (penyimpanan privat aplikasi — BUKAN di vault publik, karena
 * MediaStore.Files menolak RELATIVE_PATH Pictures dan hanya
 * mengizinkan Download/Documents; insert seperti itu melempar
 * IllegalArgumentException dan dulu membuat aplikasi crash saat
 * startup). Item lebih dari 30 hari dibersihkan otomatis.
 *
 * Album kosong TIDAK punya folder di MediaStore — sumber kebenarannya
 * adalah registry `albums.json` di penyimpanan privat aplikasi
 * (ditulis sisi Dart). Daftar album = gabungan registry + discovery
 * MediaStore + daftar folder SAF.
 *
 * .nomedia (supaya galeri sistem tidak menampilkan foto vault) HANYA
 * bisa dibuat lewat SAF (Storage Access Framework): user memberi
 * akses ke folder Pictures/DN Galery sekali saja, lalu file .nomedia
 * dibuat sebagai file sungguhan lewat DocumentFile. JANGAN PERNAH
 * lagi membuat .nomedia lewat MediaStore.Images — trik itu TERBUKTI
 * GAGAL di HP user (2026-12-06, build 002330a: insert mengembalikan
 * null / baris tidak ada, createAlbum melempar "Album tidak bisa
 * dibuat di perangkat ini"). Tanpa izin SAF, aplikasi tetap jalan
 * penuh — foto hanya mungkin terlihat di galeri sistem.
 */
class GalleryBridge(private val context: Context) {

    companion object {
        private const val TAG = "GalleryBridge"
        const val VAULT_PATH = "Pictures/DN Galery"
        const val TRASH_DIR = ".trash"
        const val TRASH_MANIFEST = "trash.json"
        const val BACKUP_MANIFEST = "albums.json"
        const val TRASH_RETENTION_DAYS = 30L

        private val IMAGE_MIME = mapOf(
            "jpg" to "image/jpeg",
            "jpeg" to "image/jpeg",
            "png" to "image/png",
            "webp" to "image/webp",
            "gif" to "image/gif",
            "heic" to "image/heic",
            "heif" to "image/heif",
            "bmp" to "image/bmp",
        )
    }

    private val resolver get() = context.contentResolver

    // ------------------------------------------------------------------
    // Util
    // ------------------------------------------------------------------

    fun vaultRootPath(): String {
        val pictures = Environment.getExternalStoragePublicDirectory(
            Environment.DIRECTORY_PICTURES,
        )
        return File(pictures, "DN Galery").absolutePath
    }

    private fun sanitizeAlbum(name: String): String {
        var clean = name.trim().replace(Regex("[\\\\/:*?\"<>|]"), " ").trim()
        clean = clean.replace(Regex("\\s+"), " ")
        if (clean.isEmpty() || clean == TRASH_DIR) return "Album"
        if (clean.startsWith(".")) clean = "Album $clean"
        if (clean.length > 60) clean = clean.substring(0, 60).trim()
        return clean
    }

    private fun mimeFor(fileName: String): String {
        val ext = fileName.substringAfterLast('.', "").lowercase()
        return IMAGE_MIME[ext] ?: "image/jpeg"
    }

    private fun albumRelativePath(album: String) = "$VAULT_PATH/${sanitizeAlbum(album)}/"

    private fun trashRelativePath(album: String) =
        "$VAULT_PATH/$TRASH_DIR/${sanitizeAlbum(album)}/"

    // ------------------------------------------------------------------
    // Query MediaStore
    // ------------------------------------------------------------------

    private data class MediaItem(
        val id: Long,
        val uri: Uri,
        val displayName: String,
        val relativePath: String,
        val size: Long,
        val modifiedMillis: Long,
        val dataPath: String?,
    )

    /**
     * Query gambar di koleksi Images dengan seleksi bebas.
     * Satu-satunya tempat yang membaca cursor Images — dipakai
     * [queryImages] dan [queryAllVaultRows].
     */
    private fun queryImagesWhere(
        selection: String,
        args: Array<String>,
    ): List<MediaItem> {
        val uri = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Images.Media._ID,
            MediaStore.Images.Media.DISPLAY_NAME,
            MediaStore.Images.Media.RELATIVE_PATH,
            MediaStore.Images.Media.SIZE,
            MediaStore.Images.Media.DATE_MODIFIED,
            MediaStore.Images.Media.DATA,
        )
        val out = mutableListOf<MediaItem>()
        resolver.query(uri, projection, selection, args, null)?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media._ID)
            val nameCol =
                cursor.getColumnIndexOrThrow(MediaStore.Images.Media.DISPLAY_NAME)
            val pathCol =
                cursor.getColumnIndexOrThrow(MediaStore.Images.Media.RELATIVE_PATH)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.SIZE)
            val modCol =
                cursor.getColumnIndexOrThrow(MediaStore.Images.Media.DATE_MODIFIED)
            val dataCol = cursor.getColumnIndex(MediaStore.Images.Media.DATA)
            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                out.add(
                    MediaItem(
                        id = id,
                        uri = ContentUris.withAppendedId(uri, id),
                        displayName = cursor.getString(nameCol) ?: "foto.jpg",
                        relativePath = cursor.getString(pathCol) ?: "",
                        size = cursor.getLong(sizeCol),
                        modifiedMillis = cursor.getLong(modCol) * 1000,
                        dataPath = if (dataCol >= 0) cursor.getString(dataCol) else null,
                    ),
                )
            }
        }
        return out
    }

    /**
     * Daftar foto di satu folder vault (atau seluruh vault bila
     * [relativePath] null). File ".nomedia" SELALU disaring keluar —
     * baris .nomedia lama (dari build yang sempat membuatnya lewat
     * Images) tidak boleh muncul sebagai "foto" di album.
     */
    private fun queryImages(relativePath: String?): List<MediaItem> {
        val (selection, args) = if (relativePath == null) {
            MediaStore.Images.Media.RELATIVE_PATH + " LIKE ? AND " +
                MediaStore.Images.Media.DISPLAY_NAME + " != ?" to
                arrayOf("$VAULT_PATH/%", ".nomedia")
        } else {
            MediaStore.Images.Media.RELATIVE_PATH + " = ? AND " +
                MediaStore.Images.Media.DISPLAY_NAME + " != ?" to
                arrayOf(relativePath, ".nomedia")
        }
        return queryImagesWhere(selection, args)
    }

    /**
     * Semua baris vault (termasuk .nomedia lama) — untuk MENEMUKAN
     * album. Album kosong dari build lama hanya berisi baris .nomedia,
     * jadi discovery TIDAK boleh menyaringnya seperti [queryImages];
     * .nomedia disaring dari daftar foto oleh pemanggil. Album kosong
     * baru dicatat di registry (Dart) — discovery ini hanya menemukannya
     * bila sudah ada foto (atau baris .nomedia lama).
     */
    private fun queryAllVaultRows(): List<MediaItem> {
        return queryImagesWhere(
            MediaStore.Images.Media.RELATIVE_PATH + " LIKE ?",
            arrayOf("$VAULT_PATH/%"),
        )
    }

    private fun itemToJson(item: MediaItem): JSONObject = JSONObject().apply {
        put("name", item.displayName)
        put("path", item.dataPath ?: item.uri.toString())
        put("sizeBytes", item.size)
        put("modified", item.modifiedMillis)
    }

    // ------------------------------------------------------------------
    // .nomedia — HANYA lewat SAF (lihat bagian SAF di bawah)
    // ------------------------------------------------------------------
    //
    // DULU .nomedia dibuat lewat insert MediaStore.Images (DISPLAY_NAME
    // ".nomedia", MIME image/jpeg, file 0-byte). Trik itu TERBUKTI GAGAL
    // di HP user (2026-12-06, build 002330a): insert tidak menghasilkan
    // baris, createAlbum melempar "Album tidak bisa dibuat di perangkat
    // ini". Karena itu ensureNomedia/queryNomedia DIHAPUS total — jangan
    // pernah mengembalikannya. .nomedia kini dibuat sebagai file
    // sungguhan lewat DocumentFile, setelah user memberi izin SAF ke
    // folder Pictures/DN Galery (sekali saja). Tanpa izin SAF, aplikasi
    // tetap jalan penuh.
    //
    // Baris .nomedia lama (dari build 0aa0487/002330a) mungkin masih ada
    // di MediaStore di perangkat yang insert-nya sempat berhasil —
    // baris itu tidak berbahaya: queryImages tetap menyaringnya keluar
    // dari daftar foto, dan queryAllVaultRows memakainya sebagai jangkar
    // discovery album kosong. Tidak perlu dibersihkan.

    /**
     * Init vault: tidak ada lagi yang wajib dibuat di sini — album
     * kosong dicatat di registry (Dart), .nomedia dibuat lewat SAF.
     * Dipertahankan supaya channel 'init' tetap punya titik masuk.
     */
    fun init() {
        // Sengaja kosong: lihat komentar .nomedia di atas.
    }

    // ------------------------------------------------------------------
    // Daftar album + tong sampah
    // ------------------------------------------------------------------

    /**
     * Daftar album + foto dari discovery MediaStore. Album kosong dari
     * build lama (jangkar .nomedia) tetap muncul di sini; album kosong
     * baru dicatat di registry (Dart) dan digabungkan di sisi Dart
     * (loadAlbums) — bridge ini hanya mengembalikan yang ditemukan
     * MediaStore.
     */
    fun listVaultJson(): String {
        val items = queryAllVaultRows()
        val byAlbum = linkedMapOf<String, MutableList<MediaItem>>()
        for (item in items) {
            val rel = item.relativePath.trimEnd('/')
            val rest = rel.removePrefix(VAULT_PATH).trim('/')
            if (rest.isEmpty()) continue
            val first = rest.substringBefore('/')
            if (first == TRASH_DIR) continue
            val photos = byAlbum.getOrPut(first) { mutableListOf() }
            if (item.displayName != ".nomedia") photos.add(item)
        }
        val albums = JSONArray()
        for ((name, photos) in byAlbum) {
            val photosJson = JSONArray()
            photos.sortedByDescending { it.modifiedMillis }.forEach {
                photosJson.put(itemToJson(it))
            }
            albums.put(JSONObject().apply {
                put("name", name)
                put("photos", photosJson)
            })
        }
        return JSONObject().put("albums", albums).toString()
    }

    fun listTrashJson(): String = JSONArray().apply {
        readTrashManifest().let { arr ->
            for (i in 0 until arr.length()) put(arr.getJSONObject(i))
        }
    }.toString()

    // ------------------------------------------------------------------
    // Manifest tong sampah (trash.json di penyimpanan privat aplikasi)
    // ------------------------------------------------------------------
    //
    // DULU trash.json disimpan di root vault via MediaStore.Files —
    // itu yang melempar "Primary directory Pictures not allowed" dan
    // membuat aplikasi crash saat startup. Sekarang manifest tinggal
    // di penyimpanan privat aplikasi (File API biasa, tanpa MediaStore):
    // path-nya dikirim dari Dart (path_provider
    // getApplicationDocumentsDirectory) lewat setTrashManifestPath(),
    // atau jatuh ke context.filesDir bila tidak dikirim.
    //
    // Konsekuensi: kalau aplikasi di-uninstall, manifest ikut hilang,
    // tapi FOTO di .trash tetap ada di folder publik Pictures/DN
    // Galery/.trash/ (hanya entrinya yang hilang). Foto album tidak
    // terpengaruh sama sekali. Skema JSON tidak berubah.

    private var trashManifestFile: File? = null

    fun setTrashManifestPath(path: String) {
        trashManifestFile = File(path)
    }

    private fun trashManifest(): File =
        trashManifestFile ?: File(context.filesDir, TRASH_MANIFEST)

    private fun readTrashManifest(): JSONArray {
        val file = trashManifest()
        if (!file.exists()) return JSONArray()
        return try {
            val text = file.readText()
            if (text.isBlank()) JSONArray() else JSONArray(text)
        } catch (e: Exception) {
            Log.w(TAG, "baca trash.json gagal: ${e.message}")
            JSONArray()
        }
    }

    private fun writeTrashManifest(arr: JSONArray) {
        try {
            trashManifest().writeText(arr.toString())
        } catch (e: Exception) {
            Log.w(TAG, "tulis trash.json gagal: ${e.message}")
        }
    }

    private fun trashEntry(
        id: String,
        name: String,
        originalAlbum: String,
        path: String?,
        size: Long,
        deletedAt: Long,
    ): JSONObject = JSONObject().apply {
        put("id", id)
        put("name", name)
        put("originalAlbum", originalAlbum)
        put("path", path ?: "")
        put("sizeBytes", size)
        put("deletedAt", deletedAt)
    }

    // ------------------------------------------------------------------
    // Album
    // ------------------------------------------------------------------

    /**
     * Buat folder album + .nomedia di dalamnya — HANYA bila ada izin
     * SAF. Tanpa izin, kembalikan false (bukan error): sumber kebenaran
     * album kosong adalah registry di sisi Dart, jadi album tetap
     * dibuat dan muncul; folder fisiknya terbentuk saat foto pertama
     * ditambahkan (insert foto via MediaStore.Images membuat foldernya
     * sendiri). Tidak pernah melempar.
     */
    fun createAlbumFolder(name: String): Boolean {
        val clean = sanitizeAlbum(name)
        val vault = safVaultDir() ?: return false
        return try {
            val dir = vault.findFile(clean)?.takeIf { it.isDirectory }
                ?: vault.createDirectory(clean)
                ?: return false
            ensureSafNomedia(dir)
            true
        } catch (e: Exception) {
            Log.w(TAG, "createAlbumFolder gagal untuk $clean: ${e.message}")
            false
        }
    }

    fun renameAlbum(oldName: String, newName: String) {
        val cleanOld = sanitizeAlbum(oldName)
        val cleanNew = sanitizeAlbum(newName)
        if (cleanOld == cleanNew) return
        val oldPath = albumRelativePath(cleanOld)
        val newPath = albumRelativePath(cleanNew)
        for (item in queryImages(oldPath)) {
            updateRelativePath(item.uri, newPath)
        }
        // Folder fisik via SAF ikut ganti nama (best effort).
        renameSafFolder(cleanOld, cleanNew)
        // Entri tong sampah dari album lama ikut ganti nama.
        val manifest = readTrashManifest()
        var changed = false
        for (i in 0 until manifest.length()) {
            val obj = manifest.getJSONObject(i)
            if (obj.optString("originalAlbum") == cleanOld) {
                obj.put("originalAlbum", cleanNew)
                changed = true
            }
        }
        if (changed) writeTrashManifest(manifest)
    }

    private fun updateRelativePath(uri: Uri, newPath: String) {
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.RELATIVE_PATH, newPath)
        }
        resolver.update(uri, values, null, null)
    }

    private fun moveToTrash(item: MediaItem, originalAlbum: String) {
        val trashPath = trashRelativePath(originalAlbum)
        // Folder .trash terbentuk sendiri saat foto dipindah (update
        // RELATIVE_PATH). .nomedia di dalamnya dibuat via SAF bila ada
        // izin (best effort).
        ensureSafNomediaInTrashFolder(originalAlbum)
        // Nama unik di folder sampah.
        var destName = item.displayName
        var n = 2
        while (queryImages(trashPath).any { it.displayName == destName }) {
            val ext = destName.substringAfterLast('.', "")
            val stem = destName.substringBeforeLast('.', destName)
            destName = if (ext.isEmpty()) "$stem ($n)" else "$stem ($n).$ext"
            n++
        }
        val moveValues = ContentValues().apply {
            put(MediaStore.Images.Media.RELATIVE_PATH, trashPath)
            put(MediaStore.Images.Media.DISPLAY_NAME, destName)
        }
        resolver.update(item.uri, moveValues, null, null)
        // Cari ulang untuk dapat path baru.
        val moved = queryImages(trashPath)
            .firstOrNull { it.displayName == destName } ?: return
        val manifest = readTrashManifest()
        val deletedAt = System.currentTimeMillis()
        var id = "${deletedAt}_$destName"
        var m = 2
        while ((0 until manifest.length()).any {
                manifest.getJSONObject(it).optString("id") == id
            }) {
            id = "${deletedAt}_${m}_$destName"
            m++
        }
        manifest.put(
            trashEntry(
                id = id,
                name = destName,
                originalAlbum = sanitizeAlbum(originalAlbum),
                path = moved.dataPath,
                size = moved.size,
                deletedAt = deletedAt,
            ),
        )
        writeTrashManifest(manifest)
    }

    fun deleteAlbum(name: String) {
        val clean = sanitizeAlbum(name)
        val path = albumRelativePath(clean)
        for (item in queryImages(path)) {
            moveToTrash(item, clean)
        }
        // Folder fisik via SAF ikut dihapus (best effort).
        deleteSafFolder(clean)
    }

    // ------------------------------------------------------------------
    // Foto
    // ------------------------------------------------------------------

    private fun uniqueDisplayName(relativePath: String, base: String): String {
        val existing = queryImages(relativePath).map { it.displayName }.toSet()
        if (!existing.contains(base)) return base
        val ext = base.substringAfterLast('.', "")
        val stem = base.substringBeforeLast('.', base)
        var n = 2
        while (true) {
            val candidate =
                if (ext.isEmpty()) "$stem ($n)" else "$stem ($n).$ext"
            if (!existing.contains(candidate)) return candidate
            n++
        }
    }

    fun addPhotos(album: String, uris: List<Uri>): String {
        val clean = sanitizeAlbum(album)
        val relPath = albumRelativePath(clean)
        // Folder album terbentuk sendiri saat foto pertama di-insert
        // (MediaStore.Images membuat folder dari RELATIVE_PATH).
        // .nomedia di dalamnya dibuat via SAF bila ada izin.
        ensureSafNomediaInAlbumFolder(clean)
        val added = JSONArray()
        for (uri in uris) {
            val displayName = queryDisplayName(uri) ?: "foto.jpg"
            copyOnePhoto(relPath, uri, displayName)?.let { added.put(it) }
        }
        return added.toString()
    }

    /**
     * Salin SATU foto sumber ke folder album (insert IS_PENDING +
     * stream copy + verifikasi baris). Mengembalikan JSON foto bila
     * berhasil, null bila gagal (baris tujuan ikut dibersihkan).
     * Dipakai [addPhotos] dan [importGalleryAlbum] — satu-satunya
     * tempat logika salin foto berada.
     */
    private fun copyOnePhoto(
        relPath: String,
        sourceUri: Uri,
        displayName: String,
    ): JSONObject? {
        val name = uniqueDisplayName(relPath, displayName)
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, name)
            put(MediaStore.Images.Media.MIME_TYPE, mimeFor(name))
            put(MediaStore.Images.Media.RELATIVE_PATH, relPath)
            put(
                MediaStore.Images.Media.DATE_ADDED,
                System.currentTimeMillis() / 1000,
            )
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
        }
        val destUri = resolver.insert(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
            values,
        ) ?: return null
        try {
            resolver.openInputStream(sourceUri)?.use { input ->
                resolver.openOutputStream(destUri)?.use { output ->
                    input.copyTo(output)
                }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val done = ContentValues().apply {
                    put(MediaStore.Images.Media.IS_PENDING, 0)
                }
                resolver.update(destUri, done, null, null)
            }
            val created = queryImages(relPath)
                .firstOrNull { it.displayName == name }
            return if (created != null) itemToJson(created) else null
        } catch (e: Exception) {
            resolver.delete(destUri, null, null)
            return null
        }
    }

    /**
     * Tulis SATU foto hasil edit ("Hapus Tulisan") ke folder album
     * dari byte mentah (insert IS_PENDING + tulis byte + verifikasi
     * baris). Mengembalikan JSON foto bila berhasil, null bila gagal
     * (baris tujuan ikut dibersihkan). Dipakai SETELAH foto asli
     * masuk tong sampah, jadi nama yang diminta sudah kosong.
     */
    fun writePhotoBytes(
        album: String,
        name: String,
        bytes: ByteArray,
    ): String? {
        val clean = sanitizeAlbum(album)
        val relPath = albumRelativePath(clean)
        ensureSafNomediaInAlbumFolder(clean)
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, name)
            put(MediaStore.Images.Media.MIME_TYPE, mimeFor(name))
            put(MediaStore.Images.Media.RELATIVE_PATH, relPath)
            put(
                MediaStore.Images.Media.DATE_ADDED,
                System.currentTimeMillis() / 1000,
            )
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
        }
        val destUri = resolver.insert(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
            values,
        ) ?: return null
        try {
            val stream = resolver.openOutputStream(destUri)
                ?: throw IllegalStateException("Tidak bisa menulis foto")
            stream.use { it.write(bytes) }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val done = ContentValues().apply {
                    put(MediaStore.Images.Media.IS_PENDING, 0)
                }
                resolver.update(destUri, done, null, null)
            }
            val created = queryImages(relPath)
                .firstOrNull { it.displayName == name }
            return if (created != null) {
                itemToJson(created).toString()
            } else {
                null
            }
        } catch (e: Exception) {
            resolver.delete(destUri, null, null)
            return null
        }
    }

    // ------------------------------------------------------------------
    // Album galeri HP (MediaStore bucket)
    // ------------------------------------------------------------------
    //
    // User sudah mengatur galeri HP-nya per album — alur ini membiarkan
    // dia memilih SATU album galeri dan memindahkan SEMUA fotonya ke
    // album DN Galery dalam sekali jalan, tanpa pilih satu-satu.
    //
    // Daftar album dibaca langsung dari MediaStore (BUCKET_ID /
    // BUCKET_DISPLAY_NAME) — butuh izin READ_MEDIA_IMAGES (Android
    // 13+) atau READ_EXTERNAL_STORAGE (lebih lama). Izin diminta
    // MainActivity sebelum memanggil ke sini; tanpa izin, query hanya
    // mengembalikan file milik aplikasi sendiri (praktis kosong).

    private data class GalleryBucket(
        val id: String,
        val name: String,
        var count: Int,
        var coverUri: Uri?,
        var coverPath: String?,
    )

    /**
     * Daftar album galeri HP: {"albums": [{id, name, count, coverUri,
     * coverPath}]} — id = BUCKET_ID (unik walau dua folder beda jalur
     * bernama sama), cover = foto terbaru di bucket itu. Vault
     * sendiri (dan .trash di dalamnya) dikecualikan. Diurutkan foto
     * terbanyak dulu. Tidak pernah melempar — bila query gagal,
     * mengembalikan daftar kosong.
     */
    fun listGalleryAlbumsJson(): String {
        val albums = JSONArray()
        try {
            val uri = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
            val projection = arrayOf(
                MediaStore.Images.Media._ID,
                MediaStore.Images.Media.BUCKET_ID,
                MediaStore.Images.Media.BUCKET_DISPLAY_NAME,
                MediaStore.Images.Media.DATE_ADDED,
                MediaStore.Images.Media.RELATIVE_PATH,
                MediaStore.Images.Media.DATA,
            )
            // Terbaru dulu supaya baris pertama tiap bucket = cover.
            val buckets = linkedMapOf<String, GalleryBucket>()
            resolver.query(
                uri,
                projection,
                null,
                null,
                "${MediaStore.Images.Media.DATE_ADDED} DESC",
            )?.use { cursor ->
                val idCol =
                    cursor.getColumnIndexOrThrow(MediaStore.Images.Media._ID)
                val bucketCol = cursor.getColumnIndexOrThrow(
                    MediaStore.Images.Media.BUCKET_ID,
                )
                val nameCol = cursor.getColumnIndexOrThrow(
                    MediaStore.Images.Media.BUCKET_DISPLAY_NAME,
                )
                val relCol = cursor.getColumnIndex(
                    MediaStore.Images.Media.RELATIVE_PATH,
                )
                val dataCol = cursor.getColumnIndex(
                    MediaStore.Images.Media.DATA,
                )
                while (cursor.moveToNext()) {
                    val rel =
                        if (relCol >= 0) cursor.getString(relCol) ?: "" else ""
                    // Vault sendiri (dan .trash di dalamnya) bukan galeri.
                    if (rel.startsWith("$VAULT_PATH/")) continue
                    val bucketId = cursor.getString(bucketCol) ?: continue
                    val bucket = buckets.getOrPut(bucketId) {
                        GalleryBucket(
                            id = bucketId,
                            name = cursor.getString(nameCol)
                                ?.takeIf { it.isNotBlank() } ?: "Album",
                            count = 0,
                            coverUri = null,
                            coverPath = null,
                        )
                    }
                    bucket.count++
                    if (bucket.coverUri == null) {
                        val id = cursor.getLong(idCol)
                        bucket.coverUri =
                            ContentUris.withAppendedId(uri, id)
                        bucket.coverPath =
                            if (dataCol >= 0) cursor.getString(dataCol)
                                ?: "" else ""
                    }
                }
            }
            buckets.values
                .sortedByDescending { it.count }
                .forEach { b ->
                    albums.put(JSONObject().apply {
                        put("id", b.id)
                        put("name", b.name)
                        put("count", b.count)
                        put("coverUri", b.coverUri?.toString() ?: "")
                        put("coverPath", b.coverPath ?: "")
                    })
                }
        } catch (e: Exception) {
            Log.w(TAG, "daftar album galeri gagal: ${e.message}")
            return JSONObject().put("albums", JSONArray()).toString()
        }
        return JSONObject().put("albums", albums).toString()
    }

    /**
     * Salin SEMUA foto dari satu album galeri (bucket) ke album tujuan.
     * Satu foto diproses dalam satu waktu (stream copy lewat
     * [copyOnePhoto]) — album berisi ratusan foto tidak memuat semua
     * byte ke memori, dan panggilan ini sudah jalan di thread latar.
     * Mengembalikan {"added": [PhotoItem...], "failed": N, "sources":
     * [content URI foto yang berhasil disalin]} — "sources" dipakai
     * sisi Dart untuk menghapus yang asli dari galeri; foto yang gagal
     * disalin TIDAK ikut dihapus aslinya.
     */
    fun importGalleryAlbum(bucketId: String, album: String): String {
        val clean = sanitizeAlbum(album)
        val relPath = albumRelativePath(clean)
        ensureSafNomediaInAlbumFolder(clean)
        val added = JSONArray()
        val sources = JSONArray()
        var failed = 0
        val uri = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Images.Media._ID,
            MediaStore.Images.Media.DISPLAY_NAME,
        )
        // Kumpulkan dulu daftar (URI, nama) saja — byte foto TIDAK
        // dimuat ke memori; salin dilakukan satu per satu di bawah.
        val rows = mutableListOf<Pair<Uri, String>>()
        try {
            resolver.query(
                uri,
                projection,
                "${MediaStore.Images.Media.BUCKET_ID} = ?",
                arrayOf(bucketId),
                "${MediaStore.Images.Media.DATE_ADDED} ASC",
            )?.use { cursor ->
                val idCol =
                    cursor.getColumnIndexOrThrow(MediaStore.Images.Media._ID)
                val nameCol = cursor.getColumnIndexOrThrow(
                    MediaStore.Images.Media.DISPLAY_NAME,
                )
                while (cursor.moveToNext()) {
                    val id = cursor.getLong(idCol)
                    rows.add(
                        ContentUris.withAppendedId(uri, id) to
                            (cursor.getString(nameCol) ?: "foto.jpg"),
                    )
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "baca album galeri $bucketId gagal: ${e.message}")
            return JSONObject().apply {
                put("added", added)
                put("failed", 1)
                put("sources", sources)
            }.toString()
        }
        for ((sourceUri, displayName) in rows) {
            val copied = copyOnePhoto(relPath, sourceUri, displayName)
            if (copied != null) {
                added.put(copied)
                sources.put(sourceUri.toString())
            } else {
                failed++
            }
        }
        return JSONObject().apply {
            put("added", added)
            put("failed", failed)
            put("sources", sources)
        }.toString()
    }

    private fun queryDisplayName(uri: Uri): String? {
        return try {
            resolver.query(uri, null, null, null, null)?.use { cursor ->
                if (!cursor.moveToFirst()) return null
                val col = cursor.getColumnIndex(
                    android.provider.OpenableColumns.DISPLAY_NAME,
                )
                if (col < 0) null else cursor.getString(col)
            }
        } catch (e: Exception) {
            null
        }
    }

    fun movePhoto(fromAlbum: String, photoName: String, toAlbum: String) {
        val fromPath = albumRelativePath(fromAlbum)
        val item = queryImages(fromPath)
            .firstOrNull { it.displayName == photoName } ?: return
        val toPath = albumRelativePath(toAlbum)
        ensureSafNomediaInAlbumFolder(sanitizeAlbum(toAlbum))
        val destName = uniqueDisplayName(toPath, photoName)
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.RELATIVE_PATH, toPath)
            put(MediaStore.Images.Media.DISPLAY_NAME, destName)
        }
        resolver.update(item.uri, values, null, null)
    }

    fun deletePhoto(album: String, photoName: String) {
        val path = albumRelativePath(album)
        val item = queryImages(path)
            .firstOrNull { it.displayName == photoName } ?: return
        moveToTrash(item, album)
    }

    /**
     * Kembalikan foto ke galeri sistem ("Tampilkan ke Galeri
     * Sistem"): pindahkan baris foto dari
     * "Pictures/DN Galery/<album>/" ke "Pictures/<album>/" dengan
     * update RELATIVE_PATH (+ DISPLAY_NAME bila ada tabrakan nama di
     * tujuan). Setelah semua foto pindah, MediaScannerConnection
     * memindai file-file itu supaya galeri sistem langsung
     * menampilkannya tanpa reboot.
     *
     * [photoNames] = null berarti SEMUA foto di album. Mengembalikan
     * JSON {"moved": N, "failed": M}. Foto yang gagal tetap di vault.
     * Bila restore penuh berhasil semua, folder SAF album ikut
     * dihapus (album sudah tidak ada lagi di DN Galery).
     *
     * Byte foto TIDAK PERNAH dimuat ke memori: yang dibaca hanya
     * metadata (queryImages), yang dipindah hanya baris MediaStore.
     */
    fun restoreToGallery(album: String, photoNames: List<String>?): String {
        val clean = sanitizeAlbum(album)
        val srcPath = albumRelativePath(clean)
        val destPath = "Pictures/$clean/"
        val wanted = photoNames?.toSet()
        val items = queryImages(srcPath).filter {
            wanted == null || wanted.contains(it.displayName)
        }
        // Nama yang sudah ada di tujuan — dibaca SEKALI supaya 400
        // foto tidak berarti 400 query (lihat uniqueDisplayName).
        val taken = queryImages(destPath).map { it.displayName }.toMutableSet()
        var moved = 0
        var failed = 0
        val scanPaths = mutableListOf<String>()
        for (item in items) {
            var destName = item.displayName
            if (taken.contains(destName)) {
                val ext = destName.substringAfterLast('.', "")
                val stem = destName.substringBeforeLast('.', destName)
                var n = 2
                while (true) {
                    val candidate =
                        if (ext.isEmpty()) "$stem ($n)" else "$stem ($n).$ext"
                    if (!taken.contains(candidate)) {
                        destName = candidate
                        break
                    }
                    n++
                }
            }
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.RELATIVE_PATH, destPath)
                put(MediaStore.Images.Media.DISPLAY_NAME, destName)
            }
            val rows = try {
                resolver.update(item.uri, values, null, null)
            } catch (e: Exception) {
                Log.w(TAG, "restore ${item.displayName} gagal: ${e.message}")
                0
            }
            if (rows > 0) {
                taken.add(destName)
                moved++
                // Path BARU untuk scan (DATA lama masih menunjuk
                // folder vault): ".../Pictures/DN Galery/<album>/<nama>"
                // -> ".../Pictures/<album>/<namaBaru>".
                item.dataPath?.let { old ->
                    val marker = "/DN Galery/$clean/"
                    val idx = old.indexOf(marker)
                    if (idx >= 0) {
                        scanPaths.add(
                            old.substring(0, idx) + "/$clean/$destName",
                        )
                    }
                }
            } else {
                failed++
            }
        }
        if (scanPaths.isNotEmpty()) {
            try {
                MediaScannerConnection.scanFile(
                    context,
                    scanPaths.toTypedArray(),
                    null,
                    null,
                )
            } catch (e: Exception) {
                Log.w(TAG, "scan galeri gagal: ${e.message}")
            }
        }
        if (wanted == null && failed == 0) {
            // Restore penuh: folder album di vault sudah kosong.
            deleteSafFolder(clean)
        }
        return JSONObject().apply {
            put("moved", moved)
            put("failed", failed)
        }.toString()
    }

    fun restoreTrash(id: String) {
        val manifest = readTrashManifest()
        var entry: JSONObject? = null
        var entryIndex = -1
        for (i in 0 until manifest.length()) {
            if (manifest.getJSONObject(i).optString("id") == id) {
                entry = manifest.getJSONObject(i)
                entryIndex = i
                break
            }
        }
        if (entry == null) return
        val name = entry.optString("name")
        val originalAlbum = entry.optString("originalAlbum")
        val trashPath = trashRelativePath(originalAlbum)
        val item = queryImages(trashPath)
            .firstOrNull { it.displayName == name } ?: return
        val destPath = albumRelativePath(originalAlbum)
        ensureSafNomediaInAlbumFolder(sanitizeAlbum(originalAlbum))
        val destName = uniqueDisplayName(destPath, name)
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.RELATIVE_PATH, destPath)
            put(MediaStore.Images.Media.DISPLAY_NAME, destName)
        }
        resolver.update(item.uri, values, null, null)
        manifest.remove(entryIndex)
        writeTrashManifest(manifest)
    }

    fun deleteTrashForever(id: String) {
        val manifest = readTrashManifest()
        for (i in 0 until manifest.length()) {
            val obj = manifest.getJSONObject(i)
            if (obj.optString("id") == id) {
                val name = obj.optString("name")
                val album = obj.optString("originalAlbum")
                val item = queryImages(trashRelativePath(album))
                    .firstOrNull { it.displayName == name }
                if (item != null) resolver.delete(item.uri, null, null)
                manifest.remove(i)
                writeTrashManifest(manifest)
                return
            }
        }
    }

    fun emptyTrash() {
        val manifest = readTrashManifest()
        for (i in 0 until manifest.length()) {
            val obj = manifest.getJSONObject(i)
            val item = queryImages(trashRelativePath(obj.optString("originalAlbum")))
                .firstOrNull { it.displayName == obj.optString("name") }
            if (item != null) resolver.delete(item.uri, null, null)
        }
        writeTrashManifest(JSONArray())
    }

    /**
     * Hapus item tong sampah yang sudah lewat 30 hari. Tidak pernah
     * melempar — dipanggil saat init, jadi kegagalan di sini tidak
     * boleh menggagalkan layar album.
     */
    fun purgeExpiredTrash(): Int {
        return try {
            val manifest = readTrashManifest()
            val now = System.currentTimeMillis()
            var purged = 0
            var i = manifest.length() - 1
            while (i >= 0) {
                val obj = manifest.getJSONObject(i)
                val deletedAt = obj.optLong("deletedAt", 0)
                val ageDays = (now - deletedAt) / (24 * 60 * 60 * 1000)
                if (ageDays >= TRASH_RETENTION_DAYS) {
                    val item = queryImages(trashRelativePath(obj.optString("originalAlbum")))
                        .firstOrNull { it.displayName == obj.optString("name") }
                    if (item != null) {
                        try {
                            resolver.delete(item.uri, null, null)
                        } catch (e: Exception) {
                            Log.w(TAG, "hapus file sampah gagal: ${e.message}")
                        }
                    }
                    manifest.remove(i)
                    purged++
                }
                i--
            }
            if (purged > 0) writeTrashManifest(manifest)
            purged
        } catch (e: Exception) {
            Log.w(TAG, "purgeExpiredTrash gagal: ${e.message}")
            0
        }
    }

    // ------------------------------------------------------------------
    // Backup ZIP / restore
    // ------------------------------------------------------------------

    private fun backupFileName(album: String?): String {
        val stamp = java.text.SimpleDateFormat(
            "yyyyMMdd-HHmm",
            java.util.Locale.US,
        ).format(java.util.Date())
        val suffix = if (album == null) "" else "-${sanitizeAlbum(album)}"
        return "DN-Galery-Backup-$stamp$suffix.zip"
    }

    /**
     * Ekspor backup ZIP. [albums] = daftar gabungan nama album dari
     * sisi Dart (registry + discovery + SAF) — dipakai untuk manifest
     * supaya album kosong (registry saja) ikut tercatat; bila null,
     * manifest dibangun dari discovery MediaStore saja.
     */
    fun exportBackup(album: String?, albums: List<String>? = null): String {
        val albumNames = mutableListOf<String>()
        val photos = mutableListOf<MediaItem>()
        if (album != null) {
            val clean = sanitizeAlbum(album)
            albumNames.add(clean)
            photos.addAll(queryImages(albumRelativePath(clean)))
        } else if (albums != null) {
            // Manifest dari daftar gabungan (termasuk album kosong).
            for (name in albums) {
                val clean = sanitizeAlbum(name)
                if (clean == TRASH_DIR) continue
                if (!albumNames.contains(clean)) albumNames.add(clean)
                photos.addAll(queryImages(albumRelativePath(clean)))
            }
        } else {
            // Fallback: discovery tanpa filter .nomedia supaya album
            // kosong ikut masuk manifest backup (dan kembali saat
            // restore).
            val all = queryAllVaultRows()
            for (item in all) {
                val rel = item.relativePath.trimEnd('/')
                val rest = rel.removePrefix(VAULT_PATH).trim('/')
                if (rest.isEmpty()) continue
                val first = rest.substringBefore('/')
                if (first == TRASH_DIR) continue
                if (!albumNames.contains(first)) albumNames.add(first)
                if (item.displayName != ".nomedia") photos.add(item)
            }
        }
        val tmpZip = File(context.cacheDir, "dn-galery-backup.zip")
        ZipOutputStream(tmpZip.outputStream().buffered()).use { zip ->
            for (item in photos) {
                val rel = item.relativePath.trimEnd('/')
                val folder = rel.removePrefix(VAULT_PATH).trim('/').substringBefore('/')
                val entryName = "$folder/${item.displayName}"
                zip.putNextEntry(ZipEntry(entryName))
                resolver.openInputStream(item.uri)?.use { input ->
                    input.copyTo(zip)
                }
                zip.closeEntry()
            }
            val manifest = JSONObject().apply {
                put("app", "DN Galery")
                put("version", 1)
                put("exportedAt", System.currentTimeMillis())
                put("albums", JSONArray(albumNames))
            }
            zip.putNextEntry(ZipEntry(BACKUP_MANIFEST))
            zip.write(manifest.toString().toByteArray(Charsets.UTF_8))
            zip.closeEntry()
        }
        // Pindah ZIP ke folder Download lewat MediaStore.
        val fileName = backupFileName(album)
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, fileName)
            put(MediaStore.Downloads.MIME_TYPE, "application/zip")
            put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
        }
        val destUri = resolver.insert(
            MediaStore.Downloads.EXTERNAL_CONTENT_URI,
            values,
        ) ?: throw IllegalStateException("Tidak bisa membuat file backup")
        resolver.openOutputStream(destUri)?.use { output ->
            FileInputStream(tmpZip).use { input -> input.copyTo(output) }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val done = ContentValues().apply {
                put(MediaStore.Downloads.IS_PENDING, 0)
            }
            resolver.update(destUri, done, null, null)
        }
        tmpZip.delete()
        val downloads = Environment.getExternalStoragePublicDirectory(
            Environment.DIRECTORY_DOWNLOADS,
        )
        return File(downloads, fileName).absolutePath
    }

    /**
     * Restore dari ZIP backup. Mengembalikan JSON {albums, photos,
     * names} — names = nama album yang kembali (dari manifest + folder
     * foto), supaya sisi Dart mencatatnya di registry album.
     * .nomedia di folder yang kembali dibuat via SAF bila ada izin.
     */
    fun importBackup(zipPath: String): String {
        val zipFile = File(zipPath)
        var albumsRestored = 0
        var photosRestored = 0
        val seenAlbums = mutableSetOf<String>()
        ZipInputStream(FileInputStream(zipFile).buffered()).use { zip ->
            var entry = zip.nextEntry
            while (entry != null) {
                if (!entry.isDirectory) {
                    if (entry.name == BACKUP_MANIFEST) {
                        val text = zip.readBytes().toString(Charsets.UTF_8)
                        try {
                            val manifest = JSONObject(text)
                            val names = manifest.optJSONArray("albums")
                            if (names != null) {
                                for (i in 0 until names.length()) {
                                    val album = sanitizeAlbum(names.optString(i))
                                    ensureSafNomediaInAlbumFolder(album)
                                    if (seenAlbums.add(album)) albumsRestored++
                                }
                            }
                        } catch (e: Exception) {
                            // Manifest rusak: lewati, foto tetap diimpor
                            // dari nama foldernya.
                        }
                    } else {
                        val parts = entry.name.split('/')
                        if (parts.size >= 2) {
                            val album = sanitizeAlbum(parts[0])
                            val fileName = parts.subList(1, parts.size)
                                .joinToString("_")
                                .replace(Regex("[\\\\/:*?\"<>|]"), "_")
                            val bytes = zip.readBytes()
                            if (bytes.isNotEmpty()) {
                                val relPath = albumRelativePath(album)
                                ensureSafNomediaInAlbumFolder(album)
                                val name = uniqueDisplayName(relPath, fileName)
                                val values = ContentValues().apply {
                                    put(MediaStore.Images.Media.DISPLAY_NAME, name)
                                    put(
                                        MediaStore.Images.Media.MIME_TYPE,
                                        mimeFor(name),
                                    )
                                    put(
                                        MediaStore.Images.Media.RELATIVE_PATH,
                                        relPath,
                                    )
                                    put(
                                        MediaStore.Images.Media.DATE_ADDED,
                                        System.currentTimeMillis() / 1000,
                                    )
                                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                        put(
                                            MediaStore.Images.Media.IS_PENDING,
                                            1,
                                        )
                                    }
                                }
                                val destUri = resolver.insert(
                                    MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                                    values,
                                )
                                if (destUri != null) {
                                    resolver.openOutputStream(destUri)?.use {
                                        it.write(bytes)
                                    }
                                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                        val done = ContentValues().apply {
                                            put(
                                                MediaStore.Images.Media.IS_PENDING,
                                                0,
                                            )
                                        }
                                        resolver.update(destUri, done, null, null)
                                    }
                                    photosRestored++
                                    if (seenAlbums.add(album)) albumsRestored++
                                }
                            }
                        }
                    }
                }
                entry = zip.nextEntry
            }
        }
        return JSONObject().apply {
            put("albums", albumsRestored)
            put("photos", photosRestored)
            put("names", JSONArray(seenAlbums.toList()))
        }.toString()
    }

    // ------------------------------------------------------------------
    // SAF — satu-satunya cara membuat .nomedia di HP user
    // ------------------------------------------------------------------
    //
    // MediaStore.Images insert untuk .nomedia TERBUKTI GAGAL di HP user
    // (2026-12-06, build 002330a) dan sudah dihapus total. Satu-satunya
    // cara yang diizinkan Android untuk membuat file non-foto di folder
    // Pictures adalah Storage Access Framework: user memilih folder
    // Pictures/DN Galery sekali saja (ACTION_OPEN_DOCUMENT_TREE),
    // aplikasi menyimpan izin persistable, lalu membuat file .nomedia
    // sungguhan lewat DocumentFile.
    //
    // Tanpa izin SAF, SEMUA fungsi di sini mengembalikan nilai kosong /
    // false dan aplikasi tetap jalan penuh — foto hanya mungkin terlihat
    // di galeri sistem. Tidak ada satu pun alur yang diblokir SAF.

    private var safTreeUri: Uri? = null

    /**
     * Pasang izin SAF dari string URI yang disimpan sisi Dart.
     * Mengembalikan true bila izin valid dan dipakai. Izin DITOLAK
     * (false) bila folder yang dipilih bukan di Pictures internal —
     * vault selalu di Pictures internal (MediaStore primary), jadi
     * .nomedia di folder lain tidak ada gunanya.
     */
    fun setSafGrant(uriString: String?): Boolean {
        safTreeUri = null
        if (uriString.isNullOrBlank()) return false
        val uri = try {
            Uri.parse(uriString)
        } catch (_: Exception) {
            return false
        }
        val treeId = try {
            DocumentsContract.getTreeDocumentId(uri)
        } catch (_: Exception) {
            null
        } ?: return false
        if (treeId != "primary:Pictures" &&
            treeId != "primary:Pictures/DN Galery"
        ) return false
        val hasPermission = resolver.persistedUriPermissions.any {
            it.uri == uri && it.isReadPermission && it.isWritePermission
        }
        if (!hasPermission) return false
        safTreeUri = uri
        return true
    }

    fun hasSafGrant(): Boolean = safTreeUri != null

    /**
     * Folder vault (Pictures/DN Galery) sebagai DocumentFile. Kalau
     * user memilih folder "DN Galery" itu sendiri, tree-nya langsung
     * dipakai; kalau memilih "Pictures", folder "DN Galery" dicari
     * atau dibuat di dalamnya.
     */
    private fun safVaultDir(): DocumentFile? {
        val treeUri = safTreeUri ?: return null
        return try {
            val tree = DocumentFile.fromTreeUri(context, treeUri)
                ?: return null
            if (tree.name == "DN Galery") return tree
            tree.findFile("DN Galery")?.takeIf { it.isDirectory }
                ?: tree.createDirectory("DN Galery")
        } catch (e: Exception) {
            Log.w(TAG, "safVaultDir gagal: ${e.message}")
            null
        }
    }

    /** Buat file .nomedia (0-byte) di [dir] bila belum ada. */
    private fun ensureSafNomedia(dir: DocumentFile): Boolean {
        return try {
            if (dir.findFile(".nomedia") != null) return false
            dir.createFile("application/octet-stream", ".nomedia") != null
        } catch (e: Exception) {
            Log.w(TAG, "buat .nomedia SAF gagal: ${e.message}")
            false
        }
    }

    /** .nomedia di folder satu album (best effort, tanpa izin = diam). */
    private fun ensureSafNomediaInAlbumFolder(album: String) {
        val vault = safVaultDir() ?: return
        try {
            val dir = vault.findFile(sanitizeAlbum(album))
                ?.takeIf { it.isDirectory }
                ?: vault.createDirectory(sanitizeAlbum(album))
                ?: return
            ensureSafNomedia(dir)
        } catch (e: Exception) {
            Log.w(TAG, "nomedia album $album gagal: ${e.message}")
        }
    }

    /** .nomedia di folder .trash/<album> (best effort). */
    private fun ensureSafNomediaInTrashFolder(album: String) {
        val vault = safVaultDir() ?: return
        try {
            val trash = vault.findFile(TRASH_DIR)?.takeIf { it.isDirectory }
                ?: vault.createDirectory(TRASH_DIR)
                ?: return
            val dir = trash.findFile(sanitizeAlbum(album))
                ?.takeIf { it.isDirectory }
                ?: trash.createDirectory(sanitizeAlbum(album))
                ?: return
            ensureSafNomedia(dir)
        } catch (e: Exception) {
            Log.w(TAG, "nomedia trash $album gagal: ${e.message}")
        }
    }

    /**
     * Buat .nomedia di root vault + semua folder album yang dikenal
     * (dari discovery MediaStore) + folder .trash. Dipanggil sekali
     * saat user memberi izin SAF. Mengembalikan jumlah file yang
     * dibuat. Tanpa izin mengembalikan 0.
     */
    fun applySafNomedia(): Int {
        val vault = safVaultDir() ?: return 0
        var created = 0
        try {
            if (ensureSafNomedia(vault)) created++
            val albumNames = linkedSetOf<String>()
            for (item in queryAllVaultRows()) {
                val rest = item.relativePath.trimEnd('/')
                    .removePrefix(VAULT_PATH).trim('/')
                if (rest.isEmpty()) continue
                albumNames.add(rest.substringBefore('/'))
            }
            albumNames.remove(TRASH_DIR)
            for (name in albumNames) {
                val dir = vault.findFile(name)?.takeIf { it.isDirectory }
                    ?: vault.createDirectory(name)
                    ?: continue
                if (ensureSafNomedia(dir)) created++
            }
            val trash = vault.findFile(TRASH_DIR)?.takeIf { it.isDirectory }
                ?: vault.createDirectory(TRASH_DIR)
            if (trash != null && ensureSafNomedia(trash)) created++
        } catch (e: Exception) {
            Log.w(TAG, "applySafNomedia gagal: ${e.message}")
        }
        return created
    }

    /** Nama folder album di bawah vault (SAF). Kosong bila tanpa izin. */
    fun listSafAlbums(): List<String> {
        val vault = safVaultDir() ?: return emptyList()
        return try {
            vault.listFiles()
                .filter { it.isDirectory && !(it.name ?: "").startsWith(".") }
                .mapNotNull { it.name }
                .sorted()
        } catch (e: Exception) {
            Log.w(TAG, "listSafAlbums gagal: ${e.message}")
            emptyList()
        }
    }

    /** Ganti nama folder album via SAF (best effort). */
    private fun renameSafFolder(oldName: String, newName: String) {
        val vault = safVaultDir() ?: return
        try {
            val dir = vault.findFile(oldName)?.takeIf { it.isDirectory }
                ?: return
            dir.renameTo(newName)
        } catch (e: Exception) {
            Log.w(TAG, "rename SAF $oldName gagal: ${e.message}")
        }
    }

    /** Hapus folder album via SAF (best effort). */
    private fun deleteSafFolder(name: String) {
        val vault = safVaultDir() ?: return
        try {
            vault.findFile(name)?.takeIf { it.isDirectory }?.delete()
        } catch (e: Exception) {
            Log.w(TAG, "hapus SAF $name gagal: ${e.message}")
        }
    }
}
