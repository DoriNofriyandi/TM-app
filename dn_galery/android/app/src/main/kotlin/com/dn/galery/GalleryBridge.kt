package com.dn.galery

import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.util.Log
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
 * Foto disimpan di folder publik Pictures/DN Galery/<Album>/ + .nomedia —
 * BUKAN penyimpanan privat aplikasi, jadi foto selamat walau aplikasi
 * di-uninstall dan tersembunyi dari galeri sistem. Android 11+
 * melarang tulis langsung (File API) ke folder publik, jadi semua
 * tulis/baca/daftar file lewat MediaStore di sini.
 *
 * Tong sampah: foto yang dihapus dipindah ke
 * Pictures/DN Galery/.trash/<Album>/ + entri di manifest trash.json
 * (penyimpanan privat aplikasi — BUKAN di vault publik, karena
 * MediaStore.Files menolak RELATIVE_PATH Pictures dan hanya
 * mengizinkan Download/Documents; insert seperti itu melempar
 * IllegalArgumentException dan dulu membuat aplikasi crash saat
 * startup). Item lebih dari 30 hari dibersihkan otomatis.
 *
 * .nomedia dibuat lewat MediaStore.Images dengan alasan yang sama;
 * kalau pembuatannya gagal di suatu perangkat, init tetap jalan —
 * foto hanya mungkin terlihat di galeri sistem.
 */
class GalleryBridge(private val context: Context) {

    companion object {
        private const val TAG = "GalleryBridge"
        const val VAULT_PATH = "Pictures/DN Galery"
        const val TRASH_DIR = ".trash"
        const val TRASH_MANIFEST = "trash.json"
        const val BACKUP_MANIFEST = "albums.json"
        const val ALBUM_REGISTRY = "album_registry.json"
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
     * [queryImages] dan [queryNomedia].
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
     * sejak .nomedia dibuat lewat koleksi Images, tanpa filter ini
     * ia akan muncul sebagai "foto" di album.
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

    /** Cari file .nomedia di satu folder vault (koleksi Images). */
    private fun queryNomedia(relativePath: String): List<MediaItem> {
        return queryImagesWhere(
            MediaStore.Images.Media.DISPLAY_NAME + " = ? AND " +
                MediaStore.Images.Media.RELATIVE_PATH + " = ?",
            arrayOf(".nomedia", relativePath),
        )
    }

    /**
     * Semua baris vault (termasuk .nomedia) — untuk MENEMUKAN album.
     * Album kosong hanya berisi baris .nomedia, jadi discovery TIDAK
     * boleh menyaringnya seperti [queryImages]; .nomedia disaring
     * dari daftar foto oleh pemanggil.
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
    // .nomedia + init
    // ------------------------------------------------------------------

    /**
     * Pastikan ada file .nomedia di [relativePath] supaya galeri sistem
     * tidak menampilkan foto vault.
     *
     * PENTING: dibuat lewat koleksi MediaStore.Images, BUKAN Files —
     * koleksi Files hanya mengizinkan Download/Documents sebagai
     * direktori utama, dan insert dengan RELATIVE_PATH Pictures
     * melempar IllegalArgumentException ("Primary directory Pictures
     * not allowed...") yang dulu membuat aplikasi crash saat startup.
     *
     * Fungsi ini TIDAK PERNAH melempar: kalau insert gagal di suatu
     * perangkat, kesalahan dicatat dan init tetap jalan — .nomedia
     * yang gagal hanya berarti foto mungkin terlihat di galeri sistem,
     * bukan alasan memblokir aplikasi.
     *
     * @return true bila baris .nomedia ada/dibuat. Pemeriksaan memakai
     *   URI hasil insert, BUKAN query ulang: di sebagian perangkat
     *   MediaStore menyembunyikan baris berawalan titik dari query,
     *   padahal insert-nya berhasil (dulu ini membuat createAlbum
     *   selalu dianggap gagal).
     */
    private fun ensureNomedia(relativePath: String): Boolean {
        try {
            if (queryNomedia(relativePath).isNotEmpty()) return true
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, ".nomedia")
                put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
                put(MediaStore.Images.Media.RELATIVE_PATH, relativePath)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
            }
            val uri = resolver.insert(
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                values,
            ) ?: return false
            try {
                // File 0-byte: cukup buka lalu tutup stream-nya.
                resolver.openOutputStream(uri)?.use { it.write(ByteArray(0)) }
            } catch (e: Exception) {
                Log.w(TAG, "tulis .nomedia gagal di $relativePath: ${e.message}")
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val done = ContentValues().apply {
                    put(MediaStore.Images.Media.IS_PENDING, 0)
                }
                resolver.update(uri, done, null, null)
            }
            // Insert sukses = jangkar ada, walau query tidak melihatnya.
            return true
        } catch (e: Exception) {
            Log.w(TAG, "ensureNomedia gagal di $relativePath: ${e.message}")
            return false
        }
    }

    /**
     * Init vault: .nomedia di root + folder .trash. Tidak pernah
     * melempar — [ensureNomedia] menelan kegagalannya sendiri.
     */
    fun init() {
        ensureNomedia("$VAULT_PATH/")
        ensureNomedia("$VAULT_PATH/$TRASH_DIR/")
    }

    // ------------------------------------------------------------------
    // Registry album (penyimpanan privat aplikasi)
    // ------------------------------------------------------------------
    //
    // MediaStore TIDAK selalu mengembalikan baris berawalan titik
    // (mis. .nomedia) saat di-query, walau insert-nya berhasil. Kalau
    // daftar album hanya bersandar pada baris MediaStore, album kosong
    // bisa hilang selamanya di perangkat seperti itu. Registry kecil
    // ini menyimpan nama album yang dibuat/di-rename/di-restore user,
    // jadi album kosong tetap tampil; foto tetap ditemukan lewat
    // MediaStore dan registry hanya MENAMBAH album yang belum terlihat.
    //
    // Registry sengaja di penyimpanan privat (context.filesDir), bukan
    // di vault publik: MediaStore.Files menolak RELATIVE_PATH Pictures,
    // dan file tersembunyi di vault justru ikut kena masalah query yang
    // sama. Kalau aplikasi di-uninstall, registry hilang; foto dan
    // .nomedia tetap ada, jadi album berisi foto tetap ditemukan lagi.

    private fun albumRegistryFile(): File = File(context.filesDir, ALBUM_REGISTRY)

    private fun readAlbumRegistry(): MutableList<String> {
        val file = albumRegistryFile()
        if (!file.exists()) return mutableListOf()
        return try {
            val text = file.readText()
            if (text.isBlank()) return mutableListOf()
            val arr = JSONArray(text)
            val out = mutableListOf<String>()
            for (i in 0 until arr.length()) {
                val name = sanitizeAlbum(arr.optString(i))
                if (name != TRASH_DIR && !out.contains(name)) out.add(name)
            }
            out
        } catch (e: Exception) {
            Log.w(TAG, "baca registry album gagal: ${e.message}")
            mutableListOf()
        }
    }

    private fun writeAlbumRegistry(names: List<String>): Boolean {
        return try {
            val arr = JSONArray()
            names.distinct().forEach { arr.put(it) }
            albumRegistryFile().writeText(arr.toString())
            true
        } catch (e: Exception) {
            Log.w(TAG, "tulis registry album gagal: ${e.message}")
            false
        }
    }

    /** Daftarkan album; true bila album sudah/berhasil tersimpan. */
    private fun registerAlbum(name: String): Boolean {
        val clean = sanitizeAlbum(name)
        if (clean == TRASH_DIR) return false
        val names = readAlbumRegistry()
        if (names.contains(clean)) return true
        names.add(clean)
        return writeAlbumRegistry(names)
    }

    private fun unregisterAlbum(name: String) {
        val clean = sanitizeAlbum(name)
        val names = readAlbumRegistry()
        if (names.remove(clean)) writeAlbumRegistry(names)
    }

    private fun renameAlbumInRegistry(oldName: String, newName: String) {
        val cleanOld = sanitizeAlbum(oldName)
        val cleanNew = sanitizeAlbum(newName)
        if (cleanOld == cleanNew) return
        val names = readAlbumRegistry()
        var changed = false
        for (i in names.indices) {
            if (names[i] == cleanOld) {
                names[i] = cleanNew
                changed = true
            }
        }
        if (changed) writeAlbumRegistry(names)
    }

    // ------------------------------------------------------------------
    // Daftar album + tong sampah
    // ------------------------------------------------------------------

    /**
     * Daftar album + foto. Album kosong tetap muncul dari dua sumber:
     * (1) SEMUA baris vault (termasuk jangkar .nomedia), dan
     * (2) registry album privat yang diisi createAlbum/rename/restore.
     * Sumber (2) penting karena MediaStore bisa menyembunyikan baris
     * berawalan titik dari query, sehingga album kosong hanya terlihat
     * lewat registry. .nomedia selalu disaring keluar dari daftar foto.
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
        // Album dari registry tetap tampil walau baris .nomedia-nya
        // tidak dikembalikan MediaStore (lihat catatan registry).
        for (name in readAlbumRegistry()) {
            val clean = sanitizeAlbum(name)
            if (clean == TRASH_DIR) continue
            byAlbum.getOrPut(clean) { mutableListOf() }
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
     * Buat album baru: daftarkan namanya + pasang jangkar .nomedia.
     *
     * Verifikasi jangkar memakai hasil insert [ensureNomedia], BUKAN
     * query ulang. Di perangkat yang menyembunyikan baris berawalan
     * titik dari query, query ulang selalu kosong sehingga album
     * kosong dulu tidak pernah bisa dibuat. Album tetap didaftarkan
     * di registry supaya langsung muncul (0 foto) walau jangkarnya
     * tak terlihat; foto yang nanti dipindah ke dalamnya tetap
     * membuat baris MediaStore biasa.
     *
     * Error hanya dilempar kalau jangkar gagal DAN registry gagal
     * ditulis (mis. penyimpanan privat penuh) — kegagalan nyata,
     * bukan sekadar baris tersembunyi. MainActivity meneruskannya
     * sebagai GALERY_ERROR; GalleryStore menampilkannya di lastError.
     */
    fun createAlbum(name: String) {
        val clean = sanitizeAlbum(name)
        val path = albumRelativePath(clean)
        val anchored = ensureNomedia(path)
        val registered = registerAlbum(clean)
        if (!anchored && !registered) {
            throw IllegalStateException(
                "Album tidak bisa dibuat di perangkat ini",
            )
        }
        if (!anchored) {
            Log.w(
                TAG,
                "jangkar .nomedia tidak terlihat untuk $clean; " +
                    "album tetap terdaftar",
            )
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
        for (item in queryNomedia(oldPath)) {
            updateRelativePath(item.uri, newPath)
        }
        // Album kosong hanya hidup di registry — ikut ganti nama.
        renameAlbumInRegistry(cleanOld, cleanNew)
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
        ensureNomedia(trashPath)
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
        for (item in queryNomedia(path)) {
            resolver.delete(item.uri, null, null)
        }
        // Album kosong hanya hidup di registry — hapus juga.
        unregisterAlbum(clean)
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
        ensureNomedia(relPath)
        val added = JSONArray()
        for (uri in uris) {
            val displayName = queryDisplayName(uri) ?: "foto.jpg"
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
            ) ?: continue
            try {
                resolver.openInputStream(uri)?.use { input ->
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
                if (created != null) added.put(itemToJson(created))
            } catch (e: Exception) {
                resolver.delete(destUri, null, null)
            }
        }
        return added.toString()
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
        ensureNomedia(toPath)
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
        ensureNomedia(destPath)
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

    fun exportBackup(album: String?): String {
        val albums = mutableListOf<String>()
        val photos = mutableListOf<MediaItem>()
        if (album != null) {
            val clean = sanitizeAlbum(album)
            albums.add(clean)
            photos.addAll(queryImages(albumRelativePath(clean)))
        } else {
            // Discovery tanpa filter .nomedia supaya album kosong ikut
            // masuk manifest backup (dan kembali saat restore).
            val all = queryAllVaultRows()
            for (item in all) {
                val rel = item.relativePath.trimEnd('/')
                val rest = rel.removePrefix(VAULT_PATH).trim('/')
                if (rest.isEmpty()) continue
                val first = rest.substringBefore('/')
                if (first == TRASH_DIR) continue
                if (!albums.contains(first)) albums.add(first)
                if (item.displayName != ".nomedia") photos.add(item)
            }
            // Album kosong yang hanya ada di registry ikut di-backup.
            for (name in readAlbumRegistry()) {
                val clean = sanitizeAlbum(name)
                if (clean == TRASH_DIR) continue
                if (!albums.contains(clean)) albums.add(clean)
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
                put("albums", JSONArray(albums))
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
                                    ensureNomedia(albumRelativePath(album))
                                    registerAlbum(album)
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
                                ensureNomedia(relPath)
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
                                    registerAlbum(album)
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
        }.toString()
    }
}
