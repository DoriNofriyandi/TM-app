package com.dn.galery

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

/**
 * Platform channel DN Galery.
 *
 * Channel: 'dn_galery/media'
 *  - init() -> void
 *  - listVault() -> JSON {albums: [{name, photos: [{name, path,
 *    sizeBytes, modified}]}]}
 *  - listTrash() -> JSON [TrashItem...]
 *  - createAlbum({name}) / renameAlbum({oldName, newName}) /
 *    deleteAlbum({name}) -> void
 *  - pickImages() -> [{uri, displayName}] (photo picker sistem)
 *  - addPhotos({album, uris}) -> JSON [PhotoItem...]
 *  - deleteOriginals({uris}) -> void (Android 11+: dialog persetujuan
 *    sistem via MediaStore.createDeleteRequest; bila user menolak,
 *    error code DELETE_DECLINED)
 *  - movePhoto({fromAlbum, photoName, toAlbum}) / deletePhoto({album,
 *    photoName}) / restoreTrash({id}) / deleteTrashForever({id}) /
 *    emptyTrash() -> void
 *  - purgeExpiredTrash() -> int (jumlah item dibersihkan)
 *  - exportBackup({album?}) -> path file ZIP di folder Download
 *  - importBackup({zipPath}) -> JSON {albums, photos}
 *
 * Operasi berat (salin foto, ZIP) jalan di thread latar supaya UI
 * tidak macet; hasilnya dikembalikan lewat runOnUiThread.
 */
class MainActivity : FlutterActivity() {

    companion object {
        const val CHANNEL = "dn_galery/media"
        private const val REQUEST_PICK_IMAGES = 101
        private const val REQUEST_DELETE_ORIGINALS = 102
    }

    private lateinit var bridge: GalleryBridge
    private var pendingPickResult: MethodChannel.Result? = null
    private var pendingDeleteResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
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
                    bridge.init()
                    bridge.purgeExpiredTrash()
                    null
                }
                "listVault" -> runOnWorker(result) { bridge.listVaultJson() }
                "listTrash" -> runOnWorker(result) { bridge.listTrashJson() }
                "createAlbum" -> runOnWorker(result) {
                    bridge.createAlbum(call.argument<String>("name") ?: "Album")
                    null
                }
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
                "addPhotos" -> runOnWorker(result) {
                    val album = call.argument<String>("album") ?: "Album"
                    val uris = (call.argument<List<String>>("uris") ?: emptyList())
                        .map { Uri.parse(it) }
                    bridge.addPhotos(album, uris)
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
                    bridge.exportBackup(call.argument<String>("album"))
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

    private fun pickImages(result: MethodChannel.Result) {
        if (pendingPickResult != null) {
            result.error("BUSY", "Pemilihan foto sedang berjalan", null)
            return
        }
        pendingPickResult = result
        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
            type = "image/*"
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
            addCategory(Intent.CATEGORY_OPENABLE)
        }
        startActivityForResult(
            Intent.createChooser(intent, "Pilih Foto"),
            REQUEST_PICK_IMAGES,
        )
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
