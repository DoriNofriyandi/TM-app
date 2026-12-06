// Layar utama DN Galery: daftar album (grid gaya iOS Photos).
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../gallery_store.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'album_screen.dart';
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
          IconButton(
            icon: const Icon(Icons.more_horiz),
            tooltip: 'Lainnya',
            onPressed: _showMoreSheet,
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Album Baru',
            onPressed: _createAlbum,
          ),
        ],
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
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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

  Future<void> _showMoreSheet() async {
    final choice = await showDnActionSheet<String>(
      context: context,
      title: 'DN Galery',
      items: [
        const DnActionSheetItem(
          label: 'Backup Semua Album',
          value: 'backup_all',
        ),
        const DnActionSheetItem(
          label: 'Restore dari ZIP',
          value: 'restore',
        ),
        DnActionSheetItem(
          label: _store.trash.isEmpty
              ? 'Tong Sampah'
              : 'Tong Sampah (${_store.trash.length})',
          value: 'trash',
        ),
        // Kartu setup SAF bisa dibuka lagi dari sini bila user
        // sebelumnya menekan "Nanti saja" atau menolak.
        if (!(_store.safSetup?.isGranted ?? true))
          const DnActionSheetItem(
            label: 'Sembunyikan dari galeri sistem',
            value: 'hide_photos',
          ),
      ],
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case 'hide_photos':
        await _store.reopenSafSetup();
      case 'backup_all':
        try {
          final path = await _store.exportBackup();
          if (!mounted) return;
          showDnSnackBar(context, 'Backup tersimpan: $path');
        } catch (e) {
          if (!mounted) return;
          showDnSnackBar(context, 'Backup gagal: $e');
        }
      case 'restore':
        await _restoreFromZip();
      case 'trash':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TrashScreen(store: _store),
          ),
        );
        await _store.refresh();
    }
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
