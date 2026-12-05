// Layar isi album: grid foto, tambah foto (alur pindah dari galeri),
// mode pilih (pindah antar album / bagikan / hapus).
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../gallery_store.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'viewer_screen.dart';

class AlbumScreen extends StatefulWidget {
  final GalleryStore store;
  final String albumName;

  const AlbumScreen({
    super.key,
    required this.store,
    required this.albumName,
  });

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen> {
  GalleryStore get _store => widget.store;
  final Set<String> _selected = {};

  bool get _selecting => _selected.isNotEmpty;

  Album? get _album => _store.albumByName(widget.albumName);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DnColors.background,
      appBar: AppBar(
        title: Text(widget.albumName),
        actions: [
          if (_selecting)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Batalkan pilihan',
              onPressed: () => setState(_selected.clear),
            )
          else
            IconButton(
              icon: const Icon(Icons.add_a_photo_outlined),
              tooltip: 'Tambah Foto',
              onPressed: _addPhotos,
            ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _store,
        builder: (context, _) {
          final album = _album;
          if (album == null) {
            return const DnEmptyState(
              icon: Icons.photo_library_outlined,
              title: 'Album tidak ditemukan',
              subtitle: 'Album ini mungkin sudah dihapus.',
            );
          }
          if (album.photos.isEmpty) {
            return DnEmptyState(
              icon: Icons.add_photo_alternate_outlined,
              title: 'Album ini masih kosong',
              subtitle:
                  'Ketuk tombol + di atas untuk memindahkan foto dari '
                  'galeri HP ke album ini.',
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${album.count} foto • ${formatSize(album.totalBytes)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 3,
                    mainAxisSpacing: 3,
                  ),
                  itemCount: album.photos.length,
                  itemBuilder: (context, i) {
                    final photo = album.photos[i];
                    final selected = _selected.contains(photo.name);
                    return _PhotoTile(
                      photo: photo,
                      selected: selected,
                      selecting: _selecting,
                      onTap: () => _onPhotoTap(i, photo),
                      onLongPress: () {
                        setState(() => _selected.add(photo.name));
                      },
                    );
                  },
                ),
              ),
              if (_selecting) _selectionBar(album),
            ],
          );
        },
      ),
    );
  }

  Widget _selectionBar(Album album) {
    return Container(
      decoration: const BoxDecoration(
        color: DnColors.groupedBackground,
        border: Border(top: BorderSide(color: DnColors.separator)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _barAction(
            Icons.drive_file_move_outlined,
            'Pindah',
            _moveSelected,
          ),
          _barAction(Icons.share_outlined, 'Bagikan', _shareSelected),
          _barAction(
            Icons.delete_outline,
            'Hapus',
            _deleteSelected,
            destructive: true,
          ),
        ],
      ),
    );
  }

  Widget _barAction(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool destructive = false,
  }) {
    final color = destructive ? DnColors.destructive : DnColors.accent;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onPhotoTap(int index, PhotoItem photo) {
    if (_selecting) {
      setState(() {
        if (_selected.contains(photo.name)) {
          _selected.remove(photo.name);
        } else {
          _selected.add(photo.name);
        }
      });
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ViewerScreen(
          store: _store,
          albumName: widget.albumName,
          initialIndex: index,
        ),
      ),
    );
  }

  /// Alur pindah: pilih foto dari galeri -> konfirmasi -> salin ke album
  /// -> hapus yang asli dari galeri.
  Future<void> _addPhotos() async {
    List<PickedPhoto> picked;
    try {
      picked = await _store.backend.pickPhotos();
    } catch (e) {
      if (!mounted) return;
      showDnSnackBar(context, 'Tidak bisa membuka galeri: $e');
      return;
    }
    if (picked.isEmpty || !mounted) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Pindahkan ${picked.length} foto?'),
        content: const Text(
          'Foto akan disalin ke album ini, lalu foto aslinya dihapus dari '
          'galeri HP. Foto yang dihapus masuk tong sampah HP dan masih '
          'bisa dikembalikan selama sekitar 30 hari.\n\nSetelah ini, '
          'Android mungkin menampilkan dialog persetujuan penghapusan — '
          'ketuk "Izinkan" supaya foto asli ikut terhapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Pindahkan',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    try {
      final result =
          await _store.movePickedPhotos(widget.albumName, picked);
      if (!mounted) return;
      if (result.originalsDeleteDeclined) {
        showDnSnackBar(
          context,
          '${result.added} foto masuk album. Penghapusan foto asli '
          'ditolak — foto asli tetap ada di galeri.',
        );
      } else {
        showDnSnackBar(
          context,
          '${result.added} foto dipindahkan ke album '
          '"${widget.albumName}"',
        );
      }
    } catch (e) {
      if (!mounted) return;
      showDnSnackBar(context, 'Gagal memindahkan foto: $e');
    }
  }

  Future<void> _moveSelected() async {
    final album = _album;
    if (album == null) return;
    final targets = _store.albums
        .where((a) => a.name != widget.albumName)
        .map((a) => a.name)
        .toList();
    if (targets.isEmpty) {
      showDnSnackBar(context, 'Belum ada album lain sebagai tujuan');
      return;
    }
    final choice = await showDnActionSheet<String>(
      context: context,
      title: 'Pindahkan ${_selected.length} foto ke',
      items: targets
          .map((t) => DnActionSheetItem(label: t, value: t))
          .toList(),
    );
    if (choice == null || !mounted) return;
    final names = _selected.toList();
    for (final name in names) {
      await _store.movePhoto(widget.albumName, name, choice);
    }
    if (!mounted) return;
    setState(_selected.clear);
    showDnSnackBar(context, '${names.length} foto dipindah ke "$choice"');
  }

  Future<void> _shareSelected() async {
    final album = _album;
    if (album == null) return;
    final files = album.photos
        .where((p) => _selected.contains(p.name))
        .map((p) => XFile(p.path))
        .toList();
    if (files.isEmpty) return;
    await SharePlus.instance.share(
      ShareParams(files: files),
    );
  }

  Future<void> _deleteSelected() async {
    final count = _selected.length;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus $count foto?'),
        content: const Text(
          'Foto akan masuk ke tong sampah aplikasi dan bisa '
          'dikembalikan dalam 30 hari.',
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
    if (sure != true || !mounted) return;
    final names = _selected.toList();
    for (final name in names) {
      await _store.deletePhoto(widget.albumName, name);
    }
    if (!mounted) return;
    setState(_selected.clear);
    showDnSnackBar(context, '$count foto masuk tong sampah');
  }
}

class _PhotoTile extends StatelessWidget {
  final PhotoItem photo;
  final bool selected;
  final bool selecting;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _PhotoTile({
    required this.photo,
    required this.selected,
    required this.selecting,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            File(photo.path),
            fit: BoxFit.cover,
            cacheWidth: 300,
            cacheHeight: 300,
            errorBuilder: (_, _, _) => Container(
              color: DnColors.groupedBackground,
              child: const Icon(
                Icons.broken_image_outlined,
                color: DnColors.placeholder,
              ),
            ),
          ),
          if (selecting)
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? DnColors.accent
                      : Colors.white.withValues(alpha: 0.85),
                  border: Border.all(
                    color: selected ? DnColors.accent : Colors.white,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check, color: Colors.white, size: 16)
                    : null,
              ),
            ),
          if (selected)
            Container(color: DnColors.accent.withValues(alpha: 0.25)),
        ],
      ),
    );
  }
}
