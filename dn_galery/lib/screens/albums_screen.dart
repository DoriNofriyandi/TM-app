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
      ],
    );
    if (choice == null || !mounted) return;
    switch (choice) {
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
