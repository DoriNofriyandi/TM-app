// Layar utama DN Galery: daftar album (grid gaya iOS Photos).
import 'dart:io';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../erase_mask.dart';
import '../gallery_store.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'album_screen.dart';
import 'erase_screen.dart';
import 'trash_screen.dart';

class AlbumsScreen extends StatefulWidget {
  final GalleryStore store;

  const AlbumsScreen({super.key, required this.store});

  @override
  State<AlbumsScreen> createState() => _AlbumsScreenState();
}

class _AlbumsScreenState extends State<AlbumsScreen> {
  GalleryStore get _store => widget.store;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DnColors.background,
      appBar: AppBar(
        title: const Text('DN Galery'),
        actions: [
          // Menu ••• hanya untuk "Sembunyikan dari galeri sistem"
          // (SAF) — Backup/Restore/Tong Sampah sudah pindah ke nav
          // bawah. Tombol disembunyikan bila SAF sudah diberi (tidak
          // ada lagi isi menunya).
          AnimatedBuilder(
            animation: _store,
            builder: (context, _) {
              if (_store.safSetup?.isGranted ?? true) {
                return const SizedBox.shrink();
              }
              return IconButton(
                icon: const Icon(Icons.more_horiz),
                tooltip: 'Lainnya',
                onPressed: _showMoreSheet,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Album Baru',
            onPressed: _createAlbum,
          ),
        ],
      ),
      // Nav bawah mengambang (gaya DN Maps Revisi 10: kapsul, margin,
      // bayangan lembut, putih 88% + blur). Di slot bottomNavigationBar
      // (bukan menumpuk di atas body) supaya tidak menutupi grid.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: AnimatedBuilder(
            animation: _store,
            builder: (context, _) => _pillNav(),
          ),
        ),
      ),
      body: AnimatedBuilder(
        animation: _store,
        builder: (context, _) {
          if (_store.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final albums = _store.albums;
          final subtitle =
              '${albums.length} album • ${_store.totalPhotos} foto • '
              '${formatSize(_store.totalBytes)}';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DnLargeTitle(title: 'Album', subtitle: subtitle),
              if (_store.safCardVisible) ...[
                _SafSetupCard(
                  onPickFolder: _requestSafGrant,
                  onLater: () async {
                    await _store.dismissSafSetup();
                  },
                ),
                const SizedBox(height: 8),
              ],
              Expanded(
                child: albums.isEmpty
                    ? DnEmptyState(
                        icon: Icons.photo_library_outlined,
                        title: 'Belum ada album',
                        subtitle:
                            'Buat album pertama, lalu pindahkan foto dari '
                            'galeri HP ke sini.',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: albums.length,
                        itemBuilder: (context, i) =>
                            _AlbumCard(
                          album: albums[i],
                          onTap: () => _openAlbum(albums[i]),
                          onLongPress: () => _showAlbumSheet(albums[i]),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Bar pill navigasi bawah ala iPhone (gaya DN Maps Revisi 10):
  /// kapsul 4 item, bayangan lembut, latar semi-transparan blur.
  /// "Album" adalah layar saat ini (ditandai aksen biru); Backup /
  /// Restore / Tong Sampah menjalankan alur yang sama seperti item
  /// menu ••• sebelumnya.
  Widget _pillNav() {
    final trashCount = _store.trash.length;
    return Container(
      key: const Key('pill-nav'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: DnColors.card.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: DnColors.separator),
            ),
            child: Row(
              children: [
                _pillTab(
                  icon: Icons.photo_library_outlined,
                  label: 'Album',
                  selected: true,
                  onTap: () {},
                ),
                _pillTab(
                  icon: Icons.backup_outlined,
                  label: 'Backup',
                  selected: false,
                  onTap: _backupAll,
                ),
                _pillTab(
                  icon: Icons.restore_outlined,
                  label: 'Restore',
                  selected: false,
                  onTap: _restoreFromZip,
                ),
                _pillTab(
                  icon: Icons.delete_outline,
                  label: 'Tong Sampah',
                  selected: false,
                  badge: trashCount > 0 ? '$trashCount' : null,
                  onTap: _openTrash,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pillTab({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    String? badge,
  }) {
    final color = selected ? DnColors.accent : DnColors.secondaryText;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, color: color, size: 24),
                if (badge != null)
                  Positioned(
                    top: -6,
                    right: -10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: const BoxDecoration(
                        color: DnColors.destructive,
                        borderRadius: BorderRadius.all(
                          Radius.circular(8),
                        ),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight:
                    selected ? FontWeight.w600 : FontWeight.normal,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _backupAll() async {
    try {
      final path = await _store.exportBackup();
      if (!mounted) return;
      showDnSnackBar(context, 'Backup tersimpan: $path');
    } catch (e) {
      if (!mounted) return;
      showDnSnackBar(context, 'Backup gagal: $e');
    }
  }

  Future<void> _openTrash() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TrashScreen(store: _store),
      ),
    );
    await _store.refresh();
  }

  Future<void> _openAlbum(Album album) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AlbumScreen(store: _store, albumName: album.name),
      ),
    );
    await _store.refresh();
  }

  Future<void> _requestSafGrant() async {
    final granted = await _store.requestSafGrant();
    if (!mounted) return;
    final setup = _store.safSetup;
    showDnSnackBar(
      context,
      granted
          ? 'Foto di DN Galery disembunyikan dari galeri sistem'
          : (setup?.lastError ??
              'Akses folder dibatalkan — foto tetap terlihat di '
                  'galeri sistem'),
    );
  }

  Future<void> _createAlbum() async {
    final name = await showDnTextDialog(
      context: context,
      title: 'Album Baru',
      placeholder: 'Nama album',
      confirmLabel: 'Buat',
    );
    if (name == null) return;
    final ok = await _store.createAlbum(name);
    if (!mounted) return;
    showDnSnackBar(
      context,
      ok ? 'Album "$name" dibuat' : (_store.lastError ?? 'Gagal membuat album'),
    );
  }

  Future<void> _showAlbumSheet(Album album) async {
    final choice = await showDnActionSheet<String>(
      context: context,
      title: album.name,
      items: const [
        DnActionSheetItem(label: 'Ganti Nama', value: 'rename'),
        DnActionSheetItem(label: 'Backup Album Ini', value: 'backup'),
        DnActionSheetItem(
          label: 'Hapus Watermark Album',
          value: 'erase_watermarks',
        ),
        DnActionSheetItem(
          label: 'Tampilkan ke Galeri Sistem',
          value: 'restore_gallery',
        ),
        DnActionSheetItem(
          label: 'Hapus Album',
          value: 'delete',
          destructive: true,
        ),
      ],
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case 'rename':
        final name = await showDnTextDialog(
          context: context,
          title: 'Ganti Nama Album',
          initialValue: album.name,
          confirmLabel: 'Simpan',
        );
        if (name == null) return;
        final ok = await _store.renameAlbum(album.name, name);
        if (!mounted) return;
        showDnSnackBar(
          context,
          ok
              ? 'Album diganti menjadi "$name"'
              : (_store.lastError ?? 'Gagal mengganti nama'),
        );
      case 'backup':
        await _backupAlbum(album);
      case 'erase_watermarks':
        await _eraseAlbumWatermarks(album);
      case 'restore_gallery':
        await _restoreAlbumToGallery(album);
      case 'delete':
        final sure = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Hapus album "${album.name}"?'),
            content: Text(
              '${album.count} foto di dalamnya akan masuk ke tong sampah '
              'aplikasi dan bisa dikembalikan dalam 30 hari.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text(
                  'Hapus',
                  style: TextStyle(color: DnColors.destructive),
                ),
              ),
            ],
          ),
        );
        if (sure != true) return;
        await _store.deleteAlbum(album.name);
        if (!mounted) return;
        showDnSnackBar(context, 'Album "${album.name}" masuk tong sampah');
    }
  }

  Future<void> _backupAlbum(Album album) async {
    try {
      final path = await _store.exportBackup(album: album.name);
      if (!mounted) return;
      showDnSnackBar(context, 'Backup album tersimpan: $path');
    } catch (e) {
      if (!mounted) return;
      showDnSnackBar(context, 'Backup gagal: $e');
    }
  }

  /// Kembalikan SEMUA foto satu album ke galeri sistem
  /// (`Pictures/<nama album>`). Sesudahnya album hilang dari DN Galery.
  Future<void> _restoreAlbumToGallery(Album album) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Tampilkan album "${album.name}" ke galeri sistem?'),
        content: Text(
          '${album.count} foto akan dipindah ke galeri sistem '
          '(Pictures/${album.name}) dan tidak ada lagi di DN Galery.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Tampilkan',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    try {
      // Album besar (ratusan foto) butuh waktu — dialog progres
      // supaya UI tidak diam tanpa umpan balik. Pindah baris
      // MediaStore tetap jalan di thread latar bridge.
      final result = await runWithProgress(
        context,
        'Memindahkan ${album.count} foto ke galeri sistem…',
        () => _store.restoreAlbumToGallery(album.name),
      );
      if (!mounted) return;
      var text = '${result.moved} foto ditampilkan ke galeri sistem';
      if (result.failed > 0) {
        text += '. ${result.failed} foto gagal dipindah';
      }
      showDnSnackBar(context, text);
    } catch (e) {
      if (!mounted) return;
      showDnSnackBar(context, 'Gagal menampilkan ke galeri: $e');
    }
  }

  /// Menu ••• kini hanya berisi "Sembunyikan dari galeri sistem"
  /// (SAF) — Backup/Restore/Tong Sampah sudah pindah ke nav bawah.
  Future<void> _showMoreSheet() async {
    final choice = await showDnActionSheet<String>(
      context: context,
      title: 'DN Galery',
      items: const [
        // Kartu setup SAF bisa dibuka lagi dari sini bila user
        // sebelumnya menekan "Nanti saja" atau menolak.
        DnActionSheetItem(
          label: 'Sembunyikan dari galeri sistem',
          value: 'hide_photos',
        ),
      ],
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case 'hide_photos':
        await _store.reopenSafSetup();
    }
  }

  /// Hapus watermark SELURUH foto satu album: pilih foto contoh ->
  /// coret masker sekali di foto itu -> terapkan masker yang sama ke
  /// semua foto album (stempel kamera selalu di tempat yang sama).
  /// Foto asli masuk tong sampah (bisa dikembalikan 30 hari).
  Future<void> _eraseAlbumWatermarks(Album album) async {
    if (album.photos.isEmpty) {
      showDnSnackBar(context, 'Album "${album.name}" masih kosong');
      return;
    }
    final sample = await _pickSamplePhoto(album);
    if (sample == null || !mounted) return;
    final mask = await Navigator.of(context).push<EraseMask>(
      MaterialPageRoute<EraseMask>(
        builder: (_) => EraseScreen(
          store: _store,
          albumName: album.name,
          photo: sample,
          templateMode: true,
        ),
      ),
    );
    if (mask == null || mask.isEmpty || !mounted) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus watermark ${album.count} foto?'),
        content: const Text(
          'Masker yang sama diterapkan ke semua foto album ini. '
          'Foto asli masuk tong sampah aplikasi dan bisa dikembalikan '
          'dalam 30 hari.\n\nProses ini makan waktu (beberapa detik '
          'per foto) — biarkan berjalan sampai selesai.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Hapus Watermark',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    // Album besar (ratusan foto) butuh waktu — dialog progres dengan
    // label foto ke-berapa + tombol Batalkan (berhenti di antara foto).
    final label = ValueNotifier<String>('Memulai…');
    var cancelled = false;
    var processed = 0;
    try {
      final result = await runCancellableBatch(
        context,
        label,
        () => cancelled = true,
        () => _store.eraseAlbumWatermarks(
          album.name,
          mask,
          onProgress: (done, total, name) {
            processed = done;
            label.value = 'Foto $done/$total — $name';
          },
          isCancelled: () => cancelled,
        ),
      );
      if (!mounted) return;
      var text =
          '${result.succeeded} foto berhasil dihapus watermark-nya';
      if (result.failed > 0) {
        text += ', ${result.failed} foto gagal (aslinya tetap di album)';
      }
      if (processed < album.count) {
        text += ' — dibatalkan di foto ke-$processed';
      }
      showDnSnackBar(context, text);
    } catch (e) {
      if (!mounted) return;
      showDnSnackBar(context, 'Gagal menghapus watermark: $e');
    } finally {
      label.dispose();
    }
  }

  /// Pilih satu foto contoh dari album untuk mengecat masker.
  Future<PhotoItem?> _pickSamplePhoto(Album album) {
    return showDialog<PhotoItem>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pilih foto contoh'),
        content: SizedBox(
          width: double.maxFinite,
          height: 320,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 3,
              mainAxisSpacing: 3,
            ),
            itemCount: album.photos.length,
            itemBuilder: (context, i) {
              final photo = album.photos[i];
              return InkWell(
                onTap: () => Navigator.of(context).pop(photo),
                child: Image.file(
                  File(photo.path),
                  fit: BoxFit.cover,
                  cacheWidth: 300,
                  cacheHeight: 300,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.broken_image_outlined,
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
        ],
      ),
    );
  }

  Future<void> _restoreFromZip() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    final path = files.firstOrNull?.path;
    if (path == null) return;
    try {
      final restored = await _store.importBackup(path);
      if (!mounted) return;
      showDnSnackBar(
        context,
        'Restore selesai: ${restored.albums} album, '
        '${restored.photos} foto kembali',
      );
    } catch (e) {
      if (!mounted) return;
      showDnSnackBar(context, 'Restore gagal: $e');
    }
  }
}

/// Kartu setup SAF sekali saja: minta izin akses ke folder
/// Pictures/DN Galery supaya foto di DN Galery tidak muncul di galeri
/// sistem. Kartu tidak memblokir apa pun — "Nanti saja" menyembunyikan
/// kartu sampai dibuka lagi dari menu •••.
class _SafSetupCard extends StatelessWidget {
  final Future<void> Function() onPickFolder;
  final Future<void> Function() onLater;

  const _SafSetupCard({
    required this.onPickFolder,
    required this.onLater,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: DnColors.groupedBackground,
          borderRadius: BorderRadius.circular(dnCorner),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.visibility_off_outlined,
                  color: DnColors.accent,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sembunyikan foto dari galeri sistem',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Supaya foto di DN Galery tidak muncul di galeri sistem, '
              'izinkan akses ke folder Pictures/DN Galery — sekali saja.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DnPrimaryButton(
                    label: 'Pilih folder',
                    onPressed: () {
                      onPickFolder();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                TextButton(
                  onPressed: () {
                    onLater();
                  },
                  child: const Text(
                    'Nanti saja',
                    style: TextStyle(
                      color: DnColors.accent,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AlbumCard extends StatelessWidget {
  final Album album;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _AlbumCard({
    required this.album,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final cover = album.cover;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: DnColors.groupedBackground,
                borderRadius: BorderRadius.circular(dnCorner),
              ),
              clipBehavior: Clip.antiAlias,
              child: cover == null
                  ? const Center(
                      child: Icon(
                        Icons.photo_library_outlined,
                        size: 44,
                        color: DnColors.placeholder,
                      ),
                    )
                  : Image.file(
                      File(cover.path),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      cacheWidth: 400,
                      cacheHeight: 400,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 44,
                          color: DnColors.placeholder,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            album.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            '${album.count} foto • ${formatSize(album.totalBytes)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
