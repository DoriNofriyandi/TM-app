// Layar isi album: grid foto, tambah foto (alur pindah dari galeri),
// mode pilih (pindah antar album / bagikan / hapus / tampilkan ke
// galeri), mode Susun (list lazy yang bisa digeser).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../gallery_store.dart';
import '../models.dart';
import '../photo_order.dart';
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

  /// Mode "Susun": grid bisa digeser (tahan & geser) + ketuk foto
  /// lalu "Ke awal"/"Ke akhir". Urutan disimpan tiap perubahan.
  bool _reordering = false;

  /// Foto-foto yang dipilih di mode Susun (untuk drag kelompok dan
  /// "Ke awal"/"Ke akhir"). Ketuk foto = pilih/batal-pilih.
  final Set<String> _reorderSelected = {};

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
          else if (_reordering)
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: 'Selesai',
              onPressed: _exitReorderMode,
            )
          else ...[
            IconButton(
              icon: const Icon(Icons.reorder),
              tooltip: 'Susun urutan',
              onPressed: _enterReorderMode,
            ),
            IconButton(
              icon: const Icon(Icons.add_a_photo_outlined),
              tooltip: 'Tambah Foto',
              onPressed: _showAddChoice,
            ),
          ],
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
              if (_reordering)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Mode susun: ketuk baris foto untuk memilih (bisa '
                      'beberapa), tahan & geser barisnya untuk memindah — '
                      'foto terpilih ikut pindah bersama; atau pakai '
                      '"Ke awal" / "Ke akhir".',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: DnColors.accent),
                    ),
                  ),
                ),
              Expanded(
                child: _reordering
                    ? _reorderList(album)
                    : GridView.builder(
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
              if (_reordering) _reorderBar(),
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
            Icons.vertical_align_top,
            'Ke awal',
            _moveSelectedToEdgeStart,
          ),
          _barAction(
            Icons.vertical_align_bottom,
            'Ke akhir',
            _moveSelectedToEdgeEnd,
          ),
          _barAction(
            Icons.drive_file_move_outlined,
            'Pindah',
            _moveSelected,
          ),
          _barAction(
            Icons.share_outlined,
            'Bagikan',
            _shareSelected,
          ),
          _barAction(
            Icons.photo_library_outlined,
            'Ke Galeri',
            _restoreSelectedToGallery,
          ),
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
    bool enabled = true,
  }) {
    final color = !enabled
        ? DnColors.placeholder
        : destructive
            ? DnColors.destructive
            : DnColors.accent;
    return InkWell(
      onTap: enabled ? onTap : null,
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

  /// Daftar mode Susun: LAZY — ReorderableListView.builder
  /// (material_ui, fork) hanya membangun baris yang terlihat di
  /// layar, bukan seluruh album. ReorderableWrap (paket reorderables)
  /// sengaja TIDAK dipakai lagi: Wrap membangun SEMUA anak sekaligus,
  /// jadi album 400 foto akan men-decode ~400 thumbnail sekaligus dan
  /// berisiko OOM/FC. List ini memakai thumbnail kecil (56 px,
  /// cacheWidth 120) per baris.
  ///
  /// onReorderItem memakai semantik "posisi sisip setelah item
  /// digeser dikeluarkan" — sama persis dengan kontrak
  /// PhotoOrder.moveBlock, jadi indeks diteruskan apa adanya.
  /// Drag kelompok ditangani moveBlock (lihat _onReorder).
  Widget _reorderList(Album album) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
      itemCount: album.photos.length,
      onReorderItem: _onReorderItem,
      itemBuilder: (context, i) {
        final photo = album.photos[i];
        return _ReorderRow(
          key: ValueKey(photo.name),
          photo: photo,
          index: i,
          selected: _reorderSelected.contains(photo.name),
          onTap: () => _onReorderTileTap(photo),
        );
      },
    );
  }

  /// Bar bawah mode Susun: pindah foto-foto yang dipilih ke ujung
  /// album (sebagai satu blok, urutan relatif tetap).
  Widget _reorderBar() {
    final hasSelection = _reorderSelected.isNotEmpty;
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
            Icons.vertical_align_top,
            'Ke awal',
            () => _moveReorderSelectedToEdge(true),
            enabled: hasSelection,
          ),
          _barAction(
            Icons.vertical_align_bottom,
            'Ke akhir',
            () => _moveReorderSelectedToEdge(false),
            enabled: hasSelection,
          ),
        ],
      ),
    );
  }

  void _enterReorderMode() {
    setState(() {
      _selected.clear();
      _reorderSelected.clear();
      _reordering = true;
    });
  }

  void _exitReorderMode() {
    setState(() {
      _reordering = false;
      _reorderSelected.clear();
    });
  }

  /// Geser selesai: ReorderableListView memanggil onReorderItem
  /// dengan indeks lama & baru (posisi sisip dalam daftar setelah
  /// foto yang digeser dikeluarkan). Bila foto yang digeser termasuk
  /// dalam pilihan, SELURUH kelompok terpilih pindah bersama sebagai
  /// satu blok (logika di PhotoOrder.moveBlock); bila bukan, hanya
  /// foto itu yang pindah. Urutan langsung disimpan.
  ///
  /// Sengaja TANPA snackbar "Urutan disimpan": baris yang pindah
  /// sudah terlihat langsung, dan snackbar mengambang (4 detik)
  /// menutupi bar bawah "Ke awal"/"Ke akhir" sehingga ketukan
  /// berikutnya tidak mengenai tombolnya.
  Future<void> _onReorderItem(int oldIndex, int newIndex) async {
    final album = _album;
    if (album == null) return;
    final names = album.photos.map((p) => p.name).toList();
    final moved = PhotoOrder.moveBlock(
      names,
      _reorderSelected,
      oldIndex,
      newIndex,
    );
    await _store.setPhotoOrder(widget.albumName, moved);
  }

  void _onReorderTileTap(PhotoItem photo) {
    setState(() {
      if (_reorderSelected.contains(photo.name)) {
        _reorderSelected.remove(photo.name);
      } else {
        _reorderSelected.add(photo.name);
      }
    });
  }

  Future<void> _moveReorderSelectedToEdge(bool toStart) async {
    if (_reorderSelected.isEmpty) return;
    final album = _album;
    if (album == null) return;
    final names = album.photos.map((p) => p.name).toList();
    final block = names.where(_reorderSelected.contains).toList();
    names.removeWhere(_reorderSelected.contains);
    if (toStart) {
      names.insertAll(0, block);
    } else {
      names.addAll(block);
    }
    await _store.setPhotoOrder(widget.albumName, names);
    // Pilihan dibersihkan setelah aksi cepat — sama seperti mode
    // pilih biasa. Tanpa ini, ketukan berikutnya pada lencana nomor
    // yang sama justru MEMBATALKAN pilihan foto yang baru dipindah
    // (bug yang membuat tes "Ke akhir" gagal).
    //
    // Sengaja TANPA snackbar "Urutan disimpan" (lihat _onReorderItem):
    // snackbar mengambang menutupi bar bawah ini selama 4 detik dan
    // ketukan "Ke awal"/"Ke akhir" berikutnya tidak mengenai tombol.
    if (!mounted) return;
    setState(_reorderSelected.clear);
  }

  /// Pindahkan foto-foto yang dipilih ke ujung album (blok pilihan
  /// tetap dalam urutan yang sama).
  Future<void> _moveSelectedToEdge(bool toStart) async {
    if (_selected.isEmpty) return;
    final album = _album;
    if (album == null) return;
    final names = album.photos.map((p) => p.name).toList();
    final block = names.where((n) => _selected.contains(n)).toList();
    names.removeWhere((n) => _selected.contains(n));
    if (toStart) {
      names.insertAll(0, block);
    } else {
      names.addAll(block);
    }
    await _store.setPhotoOrder(widget.albumName, names);
    if (!mounted) return;
    setState(_selected.clear);
    showDnSnackBar(context, 'Urutan disimpan');
  }

  void _moveSelectedToEdgeStart() => _moveSelectedToEdge(true);

  void _moveSelectedToEdgeEnd() => _moveSelectedToEdge(false);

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

  /// Tombol + : pilih cara menambah foto — centang beberapa foto
  /// (Photo Picker) atau impor 1 album galeri sekaligus.
  Future<void> _showAddChoice() async {
    final choice = await showDnActionSheet<String>(
      context: context,
      title: 'Tambah foto',
      items: const [
        DnActionSheetItem(label: 'Pilih foto', value: 'pick'),
        DnActionSheetItem(label: 'Pilih 1 album galeri', value: 'album'),
      ],
    );
    if (choice == null || !mounted) return;
    if (choice == 'album') {
      await _addFromGalleryAlbum();
    } else {
      await _addPhotos();
    }
  }

  /// Alur "Pilih 1 album galeri": daftar album galeri HP -> ketuk
  /// satu -> konfirmasi -> semua fotonya dipindahkan ke album ini
  /// (langkah hapus yang asli sama seperti [_addPhotos]).
  Future<void> _addFromGalleryAlbum() async {
    List<GalleryAlbum> albums;
    try {
      albums = await _store.listGalleryAlbums();
    } on PlatformException catch (e) {
      if (!mounted) return;
      showDnSnackBar(
        context,
        e.message ?? 'Izin galeri diperlukan untuk melihat album',
      );
      return;
    } catch (e) {
      if (!mounted) return;
      showDnSnackBar(context, 'Tidak bisa membaca album galeri: $e');
      return;
    }
    if (!mounted) return;
    if (albums.isEmpty) {
      showDnSnackBar(context, 'Tidak ada album di galeri HP');
      return;
    }
    final picked = await showDialog<GalleryAlbum>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Pilih 1 album galeri'),
        children: albums
            .map(
              (a) => SimpleDialogOption(
                onPressed: () => Navigator.of(context).pop(a),
                child: Row(
                  children: [
                    _GalleryAlbumCover(album: a),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.name,
                            style:
                                Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${a.count} foto',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
    if (picked == null || !mounted) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          "Pindahkan ${picked.count} foto dari album "
          "'${picked.name}'?",
        ),
        content: const Text(
          'Foto akan disalin ke album ini, lalu foto aslinya dihapus '
          'dari galeri HP. Foto yang dihapus masuk tong sampah HP dan '
          'masih bisa dikembalikan selama sekitar 30 hari.\n\nSetelah '
          'ini, Android mungkin menampilkan dialog persetujuan '
          'penghapusan — ketuk "Izinkan" supaya foto asli ikut '
          'terhapus.',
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
      // Impor album besar (ratusan foto) butuh waktu — dialog
      // progres supaya UI tidak diam tanpa umpan balik. Salin
      // per-foto tetap jalan di thread latar bridge.
      final result = await runWithProgress(
        context,
        'Memindahkan ${picked.count} foto dari album '
        "'${picked.name}'…",
        () => _store.moveGalleryAlbum(picked.id, widget.albumName),
      );
      if (!mounted) return;
      var text = '${result.added} foto dipindahkan ke album '
          '"${widget.albumName}"';
      if (result.failed > 0) {
        text += '. ${result.failed} foto gagal disalin';
      }
      if (result.originalsDeleteDeclined) {
        text += '. Penghapusan foto asli ditolak — foto asli tetap '
            'ada di galeri.';
      }
      showDnSnackBar(context, text);
    } catch (e) {
      if (!mounted) return;
      showDnSnackBar(context, 'Gagal memindahkan album: $e');
    }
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

  /// Kembalikan foto-foto terpilih ke galeri sistem
  /// (`Pictures/<nama album>`). Hanya foto terpilih yang keluar dari
  /// album; sisanya tetap di DN Galery.
  Future<void> _restoreSelectedToGallery() async {
    final count = _selected.length;
    if (count == 0) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Tampilkan $count foto ke galeri sistem?'),
        content: Text(
          '$count foto terpilih akan dipindah ke galeri sistem '
          '(Pictures/${widget.albumName}) dan tidak ada lagi di album '
          'ini.',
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
    final names = _selected.toList();
    try {
      final result = await runWithProgress(
        context,
        'Memindahkan $count foto ke galeri sistem…',
        () => _store.restorePhotosToGallery(widget.albumName, names),
      );
      if (!mounted) return;
      setState(_selected.clear);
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

/// Cover album galeri HP: foto terbaru album itu (path file bila
/// ada), atau ikon foto bila tidak ada.
class _GalleryAlbumCover extends StatelessWidget {
  final GalleryAlbum album;

  const _GalleryAlbumCover({required this.album});

  @override
  Widget build(BuildContext context) {
    final path = album.coverPath;
    if (path.isEmpty) return _fallback();
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.file(
        File(path),
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(),
      ),
    );
  }

  Widget _fallback() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: DnColors.groupedBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.photo_outlined, color: DnColors.secondaryText),
    );
  }
}

/// Baris foto di mode Susun (list lazy): thumbnail kecil + nomor
/// urut + nama/ukuran + centang bila dipilih + gagang geser.
/// Ketuk baris = pilih/batal-pilih; tahan & geser baris = pindah
/// (ditangani ReorderableListView.builder).
class _ReorderRow extends StatelessWidget {
  final PhotoItem photo;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  const _ReorderRow({
    super.key,
    required this.photo,
    required this.index,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 72,
        margin: const EdgeInsets.symmetric(vertical: 3),
        decoration: BoxDecoration(
          color: selected
              ? DnColors.accent.withValues(alpha: 0.12)
              : DnColors.groupedBackground,
          borderRadius: BorderRadius.circular(12),
          border: selected
              ? Border.all(color: DnColors.accent, width: 1.5)
              : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(photo.path),
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                cacheWidth: 120,
                cacheHeight: 120,
                errorBuilder: (_, _, _) => Container(
                  width: 56,
                  height: 56,
                  color: DnColors.groupedBackground,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    color: DnColors.placeholder,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Nomor urut tampil (dipakai tes widget untuk mengetuk
            // baris ke-N).
            Text(
              '${index + 1}',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: selected ? DnColors.accent : DnColors.secondaryText,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    photo.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatSize(photo.sizeBytes),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (selected)
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: DnColors.accent,
                ),
                child: const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            const SizedBox(width: 4),
            const Icon(
              Icons.drag_handle,
              color: DnColors.secondaryText,
              size: 22,
            ),
          ],
        ),
      ),
    );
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
