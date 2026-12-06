package com.dn.galery

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.DocumentsContract
import android.provider.MediaStore
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

/**
 * Platform channel DN Galery.
 *
 * Channel: 'dn_galery/media'
 *  - init({trashManifestPath?, safGrantUri?}) -> void
 *  - listVault() -> JSON {albums: [{name, photos: [{name, path,
 *    sizeBytes, modified}]}]}
 *  - listTrash() -> JSON [TrashItem...]
 *  - createAlbumFolder({name}) -> bool (SAF saja; tanpa izin = false,
 *    bukan error — registry Dart adalah sumber kebenaran album)
 *  - renameAlbum({oldName, newName}) / deleteAlbum({name}) -> void
 *  - pickImages() -> [{uri, displayName}] (Android Photo Picker
 *    multi-select; fallback ACTION_GET_CONTENT + EXTRA_ALLOW_MULTIPLE
 *    bila Photo Picker tidak tersedia di perangkat)
 *  - listGalleryAlbums() -> JSON {albums: [{id, name, count,
 *    coverUri, coverPath}]} (album galeri HP dari MediaStore bucket;
 *    butuh izin baca galeri — diminta di sini, error
 *    PERMISSION_DENIED bila user menolak)
 *  - importGalleryAlbum({bucketId, album}) -> JSON {added:
 *    [PhotoItem...], failed, sources} (salin SEMUA foto satu album
 *    galeri ke album tujuan)
 *  - addPhotos({album, uris}) -> JSON [PhotoItem...]
 *  - writeEditedPhoto({album, name, bytes}) -> JSON PhotoItem
 *    (tulis foto hasil "Hapus Tulisan" dari byte mentah — dipakai
 *    SETELAH foto asli masuk tong sampah)
 *  - deleteOriginals({uris}) -> void (Android 11+: dialog persetujuan
 *    sistem via MediaStore.createDeleteRequest; bila user menolak,
 *    error code DELETE_DECLINED)
 *  - movePhoto({fromAlbum, photoName, toAlbum}) / deletePhoto({album,
 *    photoName}) / restoreTrash({id}) / deleteTrashForever({id}) /
 *    emptyTrash() -> void
 *  - purgeExpiredTrash() -> int (jumlah item dibersihkan)
 *  - exportBackup({album?, albums?}) -> path file ZIP di folder Download
 *  - importBackup({zipPath}) -> JSON {albums, photos, names}
 *  - openSafTree() -> uri string izin SAF, atau null bila dibatalkan
 *    (error SAF_WRONG_FOLDER bila folder yang dipilih bukan di
 *    Pictures internal)
 *  - hasSafGrant() -> bool
 *  - applySafNomedia() -> int (jumlah file .nomedia yang dibuat)
 *  - listSafAlbums() -> [nama folder album di bawah vault SAF]
 *
 * Operasi berat (salin foto, ZIP) jalan di thread latar supaya UI
 * tidak macet; hasilnya dikembalikan lewat runOnUiThread.
 */
/**
 * FlutterFragmentActivity (bukan FlutterActivity) karena di fork Flutter
 * ini FlutterActivity extends android.app.Activity — tidak punya
 * ActivityResultCaller, sehingga registerForActivityResult (Photo Picker
 * multi-select + izin galeri) tidak bisa dipakai. FlutterFragmentActivity
 * extends FragmentActivity → ComponentActivity → ActivityResultCaller.
 */
class MainActivity : FlutterFragmentActivity() {

    companion object {
        const val CHANNEL = "dn_galery/media"
        private const val REQUEST_PICK_IMAGES = 101
        private const val REQUEST_DELETE_ORIGINALS = 102
        private const val REQUEST_OPEN_TREE = 103
    }

    private lateinit var bridge: GalleryBridge
    private var pendingPickResult: MethodChannel.Result? = null
    private var pendingDeleteResult: MethodChannel.Result? = null
    private var pendingSafResult: MethodChannel.Result? = null
    private var pendingGalleryAlbumsResult: MethodChannel.Result? = null

    /**
     * Android Photo Picker (multi-select bawaan sistem). Didaftarkan
     * di onCreate — Activity Result API wajib didaftarkan sebelum
     * activity masuk state STARTED.
     */
    private lateinit var pickImagesLauncher:
        ActivityResultLauncher<PickVisualMediaRequest>

    /**
     * Minta izin baca galeri (untuk daftar album galeri). Didaftarkan
     * di onCreate seperti launcher lain.
     */
    private lateinit var requestGalleryPermissionLauncher:
        ActivityResultLauncher<String>

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pickImagesLauncher = registerForActivityResult(
            ActivityResultContracts.PickMultipleVisualMedia(),
        ) { uris: List<Uri> ->
            val pending = pendingPickResult
            pendingPickResult = null
            if (pending == null) return@registerForActivityResult
            // Batal = daftar kosong (kontrak mengembalikan list kosong).
            pending.success(
                uris.map { uri ->
                    mapOf(
                        "uri" to uri.toString(),
                        "displayName" to displayNameOf(uri),
                    )
                },
            )
        }
        requestGalleryPermissionLauncher = registerForActivityResult(
            ActivityResultContracts.RequestPermission(),
        ) { granted: Boolean ->
            val pending = pendingGalleryAlbumsResult
            pendingGalleryAlbumsResult = null
            if (pending == null) return@registerForActivityResult
            if (!granted) {
                pending.error(
                    "PERMISSION_DENIED",
                    "Izin galeri diperlukan untuk melihat album",
                    null,
                )
                return@registerForActivityResult
            }
            runOnWorker(pending) { bridge.listGalleryAlbumsJson() }
        }
        bridge = GalleryBridge(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "init" -> runOnWorker(result) {
                    // Path manifest tong sampah (penyimpanan privat,
                    // dikirim dari Dart via path_provider). Kalau tidak
                    // dikirim, bridge memakai context.filesDir sendiri.
                    call.argument<String>("trashManifestPath")?.let {
                        bridge.setTrashManifestPath(it)
                    }
                    // Izin SAF yang tersimpan (dikirim dari Dart).
                    // Bila izin sudah dicabut di pengaturan sistem,
                    // bridge menolaknya (false) dan sisi Dart akan
                    // menghapus simpanan URI-nya.
                    call.argument<String>("safGrantUri")?.let {
                        bridge.setSafGrant(it)
                    }
                    bridge.init()
                    bridge.purgeExpiredTrash()
                    null
                }
                "listVault" -> runOnWorker(result) { bridge.listVaultJson() }
                "listTrash" -> runOnWorker(result) { bridge.listTrashJson() }
                "createAlbumFolder" -> runOnWorker(result) {
                    bridge.createAlbumFolder(
                        call.argument<String>("name") ?: "Album",
                    )
                }
                "hasSafGrant" -> runOnWorker(result) { bridge.hasSafGrant() }
                "applySafNomedia" -> runOnWorker(result) {
                    bridge.applySafNomedia()
                }
                "listSafAlbums" -> runOnWorker(result) {
                    bridge.listSafAlbums()
                }
                "openSafTree" -> openSafTree(result)
                "renameAlbum" -> runOnWorker(result) {
                    bridge.renameAlbum(
                        call.argument<String>("oldName") ?: "",
                        call.argument<String>("newName") ?: "Album",
                    )
                    null
                }
                "deleteAlbum" -> runOnWorker(result) {
                    bridge.deleteAlbum(call.argument<String>("name") ?: "")
                    null
                }
                "pickImages" -> pickImages(result)
                "listGalleryAlbums" -> listGalleryAlbums(result)
                "importGalleryAlbum" -> runOnWorker(result) {
                    bridge.importGalleryAlbum(
                        call.argument<String>("bucketId") ?: "",
                        call.argument<String>("album") ?: "Album",
                    )
                }
                "addPhotos" -> runOnWorker(result) {
                    val album = call.argument<String>("album") ?: "Album"
                    val uris = (call.argument<List<String>>("uris") ?: emptyList())
                        .map { Uri.parse(it) }
                    bridge.addPhotos(album, uris)
                }
                "writeEditedPhoto" -> runOnWorker(result) {
                    val album = call.argument<String>("album") ?: "Album"
                    val name = call.argument<String>("name") ?: "foto.jpg"
                    val bytes = call.argument<ByteArray>("bytes")
                        ?: throw IllegalArgumentException(
                            "Tidak ada data foto",
                        )
                    bridge.writePhotoBytes(album, name, bytes)
                        ?: throw IllegalStateException(
                            "Gagal menyimpan foto hasil edit",
                        )
                }
                "deleteOriginals" -> deleteOriginals(call, result)
                "movePhoto" -> runOnWorker(result) {
                    bridge.movePhoto(
                        call.argument<String>("fromAlbum") ?: "",
                        call.argument<String>("photoName") ?: "",
                        call.argument<String>("toAlbum") ?: "",
                    )
                    null
                }
                "restoreToGallery" -> runOnWorker(result) {
                    bridge.restoreToGallery(
                        call.argument<String>("album") ?: "",
                        call.argument<List<String>>("photoNames"),
                    )
                }
                "deletePhoto" -> runOnWorker(result) {
                    bridge.deletePhoto(
                        call.argument<String>("album") ?: "",
                        call.argument<String>("photoName") ?: "",
                    )
                    null
                }
                "restoreTrash" -> runOnWorker(result) {
                    bridge.restoreTrash(call.argument<String>("id") ?: "")
                    null
                }
                "deleteTrashForever" -> runOnWorker(result) {
                    bridge.deleteTrashForever(call.argument<String>("id") ?: "")
                    null
                }
                "emptyTrash" -> runOnWorker(result) {
                    bridge.emptyTrash()
                    null
                }
                "purgeExpiredTrash" -> runOnWorker(result) {
                    bridge.purgeExpiredTrash()
                }
                "exportBackup" -> runOnWorker(result) {
                    bridge.exportBackup(
                        call.argument<String>("album"),
                        call.argument<List<String>>("albums"),
                    )
                }
                "importBackup" -> runOnWorker(result) {
                    bridge.importBackup(call.argument<String>("zipPath") ?: "")
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Jalankan blok di thread latar, jawab result di UI thread. */
    private fun <T> runOnWorker(
        result: MethodChannel.Result,
        block: () -> T,
    ) {
        Thread {
            try {
                val value = block()
                runOnUiThread { result.success(value) }
            } catch (e: Exception) {
                runOnUiThread {
                    result.error("GALERY_ERROR", e.message, null)
                }
            }
        }.start()
    }

    // ------------------------------------------------------------------
    // Pilih foto dari galeri (photo picker sistem, banyak foto)
    // ------------------------------------------------------------------

    /**
     * Minta user memilih folder vault lewat Storage Access Framework
     * (sekali saja). Picker dibuka di Pictures/DN Galery bila folder
     * itu sudah ada — kalau belum ada, picker jatuh ke lokasi terdekat
     * dan user bisa memilih folder "DN Galery" (atau membuatnya) di
     * dalam Pictures.
     *
     * Hasil: string URI tree yang diberi izin persistable, atau null
     * bila user membatalkan. Error SAF_WRONG_FOLDER bila folder yang
     * dipilih bukan di Pictures internal (vault selalu di sana).
     */
    private fun openSafTree(result: MethodChannel.Result) {
        if (pendingSafResult != null) {
            result.error("BUSY", "Pemilihan folder sedang berjalan", null)
            return
        }
        pendingSafResult = result
        val initialUri = try {
            DocumentsContract.buildDocumentUri(
                "com.android.externalstorage.documents",
                "primary:Pictures/DN Galery",
            )
        } catch (_: Exception) {
            null
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            if (initialUri != null) {
                putExtra(DocumentsContract.EXTRA_INITIAL_URI, initialUri)
            }
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
            )
        }
        try {
            startActivityForResult(intent, REQUEST_OPEN_TREE)
        } catch (e: Exception) {
            pendingSafResult = null
            result.error("GALERY_ERROR", e.message, null)
        }
    }

    // ------------------------------------------------------------------
    // Daftar album galeri HP (untuk alur "Pilih 1 album galeri")
    // ------------------------------------------------------------------

    /**
     * Daftar album galeri HP dari MediaStore bucket.
     *
     * Query bucket LANGSUNG butuh izin baca galeri — READ_MEDIA_IMAGES
     * (Android 13+) atau READ_EXTERNAL_STORAGE (lebih lama); izin ini
     * sudah dideklarasikan di AndroidManifest. Bila belum diberi, izin
     * diminta di sini (sekali saja; bila user menolak, jawab error
     * PERMISSION_DENIED). Alur photo picker TIDAK butuh izin ini dan
     * tetap jalan tanpa izin. Bila izin sudah ada, query jalan di
     * thread latar seperti operasi berat lain.
     */
    private fun listGalleryAlbums(result: MethodChannel.Result) {
        if (pendingGalleryAlbumsResult != null) {
            result.error("BUSY", "Daftar album sedang dimuat", null)
            return
        }
        val permission = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_IMAGES
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }
        if (ContextCompat.checkSelfPermission(this, permission) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            runOnWorker(result) { bridge.listGalleryAlbumsJson() }
            return
        }
        pendingGalleryAlbumsResult = result
        try {
            requestGalleryPermissionLauncher.launch(permission)
        } catch (e: Exception) {
            pendingGalleryAlbumsResult = null
            result.error("GALERY_ERROR", e.message, null)
        }
    }

    /**
     * Pilih banyak foto sekaligus.
     *
     * Jalur utama: Android Photo Picker
     * (`ActivityResultContracts.PickMultipleVisualMedia`) — UI
     * multi-select bawaan sistem: ketuk beberapa foto, konfirmasi
     * sekali. Tanpa batas kecil (kontrak tanpa argumen = batas
     * maksimum sistem). Kontrak channel `pickImages` ->
     * [{uri, displayName}] TIDAK berubah, jadi sisi Dart tidak perlu
     * diubah sama sekali.
     *
     * Fallback: ACTION_GET_CONTENT + EXTRA_ALLOW_MULTIPLE (kode lama)
     * bila Photo Picker tidak tersedia di perangkat ini
     * (`PickVisualMedia.isPhotoPickerAvailable` false — perangkat
     * lama tanpa backport) atau launch-nya gagal. Dulu picker ini
     * satu-satunya jalur, dan di HP user aplikasi galeri/file-manager
     * yang menanganinya ternyata hanya mengizinkan pilih satu foto.
     */
    private fun pickImages(result: MethodChannel.Result) {
        if (pendingPickResult != null) {
            result.error("BUSY", "Pemilihan foto sedang berjalan", null)
            return
        }
        pendingPickResult = result
        if (::pickImagesLauncher.isInitialized &&
            ActivityResultContracts.PickVisualMedia.isPhotoPickerAvailable(this)
        ) {
            try {
                pickImagesLauncher.launch(
                    PickVisualMediaRequest(
                        ActivityResultContracts.PickVisualMedia.ImageOnly,
                    ),
                )
                return
            } catch (e: Exception) {
                // Jatuh ke fallback ACTION_GET_CONTENT di bawah;
                // pendingPickResult tetap terpasang supaya jawabannya
                // dikirim dari onActivityResult.
            }
        }
        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
            type = "image/*"
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
            addCategory(Intent.CATEGORY_OPENABLE)
        }
        try {
            startActivityForResult(
                Intent.createChooser(intent, "Pilih Foto"),
                REQUEST_PICK_IMAGES,
            )
        } catch (e: Exception) {
            pendingPickResult = null
            result.error("GALERY_ERROR", e.message, null)
        }
    }

    // ------------------------------------------------------------------
    // Hapus foto asli dari galeri (butuh persetujuan sistem Android 11+)
    // ------------------------------------------------------------------

    private fun deleteOriginals(
        call: io.flutter.plugin.common.MethodCall,
        result: MethodChannel.Result,
    ) {
        val uris = (call.argument<List<String>>("uris") ?: emptyList())
            .map { Uri.parse(it) }
        if (uris.isEmpty()) {
            result.success(null)
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            // Satu dialog persetujuan sistem untuk semua foto sekaligus.
            val pendingIntent = MediaStore.createDeleteRequest(
                contentResolver,
                uris,
            )
            pendingDeleteResult = result
            try {
                startIntentSenderForResult(
                    pendingIntent.intentSender,
                    REQUEST_DELETE_ORIGINALS,
                    null,
                    0,
                    0,
                    0,
                    null,
                )
            } catch (e: Exception) {
                pendingDeleteResult = null
                result.error("GALERY_ERROR", e.message, null)
            }
        } else {
            // Android 10 ke bawah: hapus langsung.
            runOnWorker(result) {
                var deleted = 0
                for (uri in uris) {
                    try {
                        deleted += contentResolver.delete(uri, null, null)
                    } catch (e: Exception) {
                        // Lanjutkan foto berikutnya.
                    }
                }
                deleted
            }
        }
    }

    // ------------------------------------------------------------------
    // Hasil activity
    // ------------------------------------------------------------------

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ) {
        super.onActivityResult(requestCode, resultCode, data)
        when (requestCode) {
            REQUEST_PICK_IMAGES -> {
                val pending = pendingPickResult
                pendingPickResult = null
                if (pending == null) return
                if (resultCode != Activity.RESULT_OK || data == null) {
                    pending.success(emptyList<Map<String, String>>())
                    return
                }
                val picked = mutableListOf<Map<String, String>>()
                val clip = data.clipData
                if (clip != null) {
                    for (i in 0 until clip.itemCount) {
                        val uri = clip.getItemAt(i).uri
                        picked.add(
                            mapOf(
                                "uri" to uri.toString(),
                                "displayName" to displayNameOf(uri),
                            ),
                        )
                    }
                } else if (data.data != null) {
                    val uri = data.data!!
                    picked.add(
                        mapOf(
                            "uri" to uri.toString(),
                            "displayName" to displayNameOf(uri),
                        ),
                    )
                }
                pending.success(picked)
            }
            REQUEST_DELETE_ORIGINALS -> {
                val pending = pendingDeleteResult
                pendingDeleteResult = null
                if (pending == null) return
                if (resultCode == Activity.RESULT_OK) {
                    pending.success(null)
                } else {
                    pending.error(
                        "DELETE_DECLINED",
                        "Penghapusan foto asli ditolak pengguna",
                        null,
                    )
                }
            }
            REQUEST_OPEN_TREE -> {
                val pending = pendingSafResult
                pendingSafResult = null
                if (pending == null) return
                if (resultCode != Activity.RESULT_OK || data?.data == null) {
                    // User membatalkan — bukan error.
                    pending.success(null)
                    return
                }
                val uri = data.data!!
                try {
                    contentResolver.takePersistableUriPermission(
                        uri,
                        Intent.FLAG_GRANT_READ_URI_PERMISSION or
                            Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
                    )
                } catch (e: Exception) {
                    pending.error("GALERY_ERROR", e.message, null)
                    return
                }
                if (!bridge.setSafGrant(uri.toString())) {
                    pending.error(
                        "SAF_WRONG_FOLDER",
                        "Pilih folder Pictures/DN Galery",
                        null,
                    )
                    return
                }
                pending.success(uri.toString())
            }
        }
    }

    private fun displayNameOf(uri: Uri): String {
        return try {
            contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                if (!cursor.moveToFirst()) return "foto.jpg"
                val col = cursor.getColumnIndex(
                    android.provider.OpenableColumns.DISPLAY_NAME,
                )
                if (col < 0) "foto.jpg" else cursor.getString(col) ?: "foto.jpg"
            } ?: "foto.jpg"
        } catch (e: Exception) {
            "foto.jpg"
        }
    }
}
