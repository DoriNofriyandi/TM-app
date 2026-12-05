package com.dn.galery

import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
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
 * (root vault). Item lebih dari 30 hari dibersihkan otomatis.
 */
class GalleryBridge(private val context: Context) {

    companion object {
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

    private fun queryImages(relativePath: String?): List<MediaItem> {
        val uri = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Images.Media._ID,
            MediaStore.Images.Media.DISPLAY_NAME,
            MediaStore.Images.Media.RELATIVE_PATH,
            MediaStore.Images.Media.SIZE,
            MediaStore.Images.Media.DATE_MODIFIED,
            MediaStore.Images.Media.DATA,
        )
        val (selection, args) = if (relativePath == null) {
            MediaStore.Images.Media.RELATIVE_PATH + " LIKE ?" to
                arrayOf("$VAULT_PATH/%")
        } else {
            MediaStore.Images.Media.RELATIVE_PATH + " = ?" to
                arrayOf(relativePath)
        }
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

    private fun queryFiles(
        displayName: String,
        relativePath: String,
    ): List<MediaItem> {
        val uri = MediaStore.Files.getContentUri("external")
        val projection = arrayOf(
            MediaStore.Files.FileColumns._ID,
            MediaStore.Files.FileColumns.DISPLAY_NAME,
            MediaStore.Files.FileColumns.RELATIVE_PATH,
            MediaStore.Files.FileColumns.SIZE,
            MediaStore.Files.FileColumns.DATE_MODIFIED,
            MediaStore.Files.FileColumns.DATA,
        )
        val selection = MediaStore.Files.FileColumns.DISPLAY_NAME + " = ? AND " +
            MediaStore.Files.FileColumns.RELATIVE_PATH + " = ?"
        val args = arrayOf(displayName, relativePath)
        val out = mutableListOf<MediaItem>()
        resolver.query(uri, projection, selection, args, null)?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns._ID)
            val nameCol =
                cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DISPLAY_NAME)
            val pathCol =
                cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.RELATIVE_PATH)
            val sizeCol =
                cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.SIZE)
            val modCol =
                cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATE_MODIFIED)
            val dataCol = cursor.getColumnIndex(MediaStore.Files.FileColumns.DATA)
            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                out.add(
                    MediaItem(
                        id = id,
                        uri = ContentUris.withAppendedId(uri, id),
                        displayName = cursor.getString(nameCol) ?: displayName,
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

    private fun itemToJson(item: MediaItem): JSONObject = JSONObject().apply {
        put("name", item.displayName)
        put("path", item.dataPath ?: item.uri.toString())
        put("sizeBytes", item.size)
        put("modified", item.modifiedMillis)
    }

    // ------------------------------------------------------------------
    // .nomedia + init
    // ------------------------------------------------------------------

    private fun ensureNomedia(relativePath: String) {
        if (queryFiles(".nomedia", relativePath).isNotEmpty()) return
        val values = ContentValues().apply {
            put(MediaStore.Files.FileColumns.DISPLAY_NAME, ".nomedia")
            put(MediaStore.Files.FileColumns.MIME_TYPE, "application/octet-stream")
            put(MediaStore.Files.FileColumns.RELATIVE_PATH, relativePath)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.Files.FileColumns.IS_PENDING, 1)
            }
        }
        val uri = resolver.insert(
            MediaStore.Files.getContentUri("external"),
            values,
        ) ?: return
        resolver.openOutputStream(uri)?.use { it.write(ByteArray(0)) }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val done = ContentValues().apply {
                put(MediaStore.Files.FileColumns.IS_PENDING, 0)
            }
            resolver.update(uri, done, null, null)
        }
    }

    fun init() {
        ensureNomedia("$VAULT_PATH/")
        ensureNomedia("$VAULT_PATH/$TRASH_DIR/")
    }

    // ------------------------------------------------------------------
    // Daftar album + tong sampah
    // ------------------------------------------------------------------

    fun listVaultJson(): String {
        val items = queryImages(null)
        val byAlbum = linkedMapOf<String, MutableList<MediaItem>>()
        for (item in items) {
            val rel = item.relativePath.trimEnd('/')
            val rest = rel.removePrefix(VAULT_PATH).trim('/')
            if (rest.isEmpty()) continue
            val first = rest.substringBefore('/')
            if (first == TRASH_DIR) continue
            byAlbum.getOrPut(first) { mutableListOf() }.add(item)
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
    // Manifest tong sampah (trash.json di root vault)
    // ------------------------------------------------------------------

    private fun readTrashManifest(): JSONArray {
        val found = queryFiles(TRASH_MANIFEST, "$VAULT_PATH/")
        if (found.isEmpty()) return JSONArray()
        return try {
            resolver.openInputStream(found.first().uri)?.use { stream ->
                val text = stream.bufferedReader().readText()
                if (text.isBlank()) JSONArray() else JSONArray(text)
            } ?: JSONArray()
        } catch (e: Exception) {
            JSONArray()
        }
    }

    private fun writeTrashManifest(arr: JSONArray) {
        val found = queryFiles(TRASH_MANIFEST, "$VAULT_PATH/")
        val bytes = arr.toString().toByteArray(Charsets.UTF_8)
        if (found.isNotEmpty()) {
            val uri = found.first().uri
            resolver.openOutputStream(uri, "wt")?.use { it.write(bytes) }
            return
        }
        val values = ContentValues().apply {
            put(MediaStore.Files.FileColumns.DISPLAY_NAME, TRASH_MANIFEST)
            put(MediaStore.Files.FileColumns.MIME_TYPE, "application/json")
            put(MediaStore.Files.FileColumns.RELATIVE_PATH, "$VAULT_PATH/")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.Files.FileColumns.IS_PENDING, 1)
            }
        }
        val uri = resolver.insert(
            MediaStore.Files.getContentUri("external"),
            values,
        ) ?: return
        resolver.openOutputStream(uri)?.use { it.write(bytes) }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val done = ContentValues().apply {
                put(MediaStore.Files.FileColumns.IS_PENDING, 0)
            }
            resolver.update(uri, done, null, null)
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

    fun createAlbum(name: String) {
        ensureNomedia(albumRelativePath(name))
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
        for (item in queryFiles(".nomedia", oldPath)) {
            updateRelativePath(item.uri, newPath)
        }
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
        for (item in queryFiles(".nomedia", path)) {
            resolver.delete(item.uri, null, null)
        }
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

    fun purgeExpiredTrash(): Int {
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
                if (item != null) resolver.delete(item.uri, null, null)
                manifest.remove(i)
                purged++
            }
            i--
        }
        if (purged > 0) writeTrashManifest(manifest)
        return purged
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
            val all = queryImages(null)
            for (item in all) {
                val rel = item.relativePath.trimEnd('/')
                val rest = rel.removePrefix(VAULT_PATH).trim('/')
                if (rest.isEmpty()) continue
                val first = rest.substringBefore('/')
                if (first == TRASH_DIR) continue
                if (!albums.contains(first)) albums.add(first)
                photos.add(item)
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
