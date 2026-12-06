// Layar lihat foto penuh: swipe antar foto, pinch zoom, bagikan,
// hapus, pindah antar album.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../gallery_store.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'erase_screen.dart';

class ViewerScreen extends StatefulWidget {
  final GalleryStore store;
  final String albumName;
  final int initialIndex;

  const ViewerScreen({
    super.key,
    required this.store,
    required this.albumName,
    required this.initialIndex,
  });

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  late final PageController _controller;
  late int _index;
  final _transformationController = TransformationController();

  /// True saat foto sedang di-zoom (skala > 1): geser halaman
  /// dimatikan supaya geser jari menggerakkan foto, bukan pindah
  /// foto — tanpa ini PageView bisa merebut gestur cubit.
  bool _zoomed = false;

  /// Jumlah jari yang sedang menyentuh layar. Selama >= 2 jari
  /// (cubit), halaman juga dikunci — ini yang menutup celah
  /// balapan lama: di awal cubit skala masih ~1.0 sehingga
  /// PageView sempat merebut gerakan horizontal jari dan pindah
  /// foto padahal pengguna sedang mencubit. Galeri bawaan
  /// berperilaku sama: dua jari di layar = tidak ada pindah foto.
  int _pointersDown = 0;

  /// Status kunci terakhir yang dipakai build. Disinkronkan dari
  /// [_zoomed] dan [_pointersDown] lewat [_syncLock].
  bool _locked = false;

  /// Halaman terkunci bila sedang zoom ATAU sedang dicubit.
  bool get _pageLocked => _zoomed || _pointersDown >= 2;

  void _onPointerDown(PointerDownEvent _) {
    _pointersDown++;
    _syncLock();
  }

  void _onPointerUpOrCancel(PointerEvent _) {
    if (_pointersDown > 0) _pointersDown--;
    _syncLock();
  }

  /// Rebuild hanya bila status kunci berubah, supaya tidak ada
  /// rebuild di setiap sentuhan jari.
  void _syncLock() {
    final locked = _pageLocked;
    if (locked != _locked) setState(() => _locked = locked);
  }
  TapDownDetails? _lastDoubleTapDown;

  GalleryStore get _store => widget.store;

  List<PhotoItem> get _photos =>
      _store.albumByName(widget.albumName)?.photos ?? [];

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
    _transformationController.addListener(_onTransform);
  }

  @override
  void dispose() {
    _transformationController.removeListener(_onTransform);
    _controller.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  void _onTransform() {
    final zoomed =
        _transformationController.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    _zoomed = zoomed;
    _syncLock();
  }

  /// Ketuk 2x: toggle zoom 2.5x di titik ketukan, atau kembali ke 1x.
  ///
  /// Titik ketukan dihitung dari posisi global dikurangi tinggi area
  /// di atas foto (status bar + AppBar) — tanpa RenderBox, karena
  /// context halaman di PageView render-nya sliver, bukan RenderBox.
  void _onDoubleTap() {
    final scale = _transformationController.value.getMaxScaleOnAxis();
    if (scale > 1.01) {
      _transformationController.value = Matrix4.identity();
      return;
    }
    final mq = MediaQuery.of(context);
    final top = mq.padding.top + kToolbarHeight;
    const footerHeight = 56.0;
    final tap = _lastDoubleTapDown?.globalPosition;
    final focal = tap == null
        ? Offset(
            mq.size.width / 2,
            top + (mq.size.height - top - footerHeight) / 2,
          )
        : Offset(tap.dx, tap.dy - top);
    _transformationController.value = Matrix4.identity()
      ..translateByDouble(focal.dx, focal.dy, 0, 1)
      ..scaleByDouble(2.5, 2.5, 2.5, 1)
      ..translateByDouble(-focal.dx, -focal.dy, 0, 1);
  }

  PhotoItem? get _current =>
      _photos.isEmpty || _index >= _photos.length ? null : _photos[_index];

  @override
  Widget build(BuildContext context) {
    final photos = _photos;
    if (photos.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
        ),
        body: const DnEmptyState(
          icon: Icons.photo_outlined,
          title: 'Tidak ada foto',
          subtitle: '',
        ),
      );
    }
    final current = _current;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          current?.name ?? '',
          style: const TextStyle(fontSize: 15),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_fix_high_outlined),
            tooltip: 'Hapus Tulisan',
            onPressed: current == null ? null : () => _erase(current),
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Bagikan',
            onPressed: current == null ? null : () => _share(current),
          ),
          IconButton(
            icon: const Icon(Icons.drive_file_move_outlined),
            tooltip: 'Pindah Album',
            onPressed: current == null ? null : () => _move(current),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Hapus',
            onPressed: current == null ? null : () => _delete(current),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Listener(
              onPointerDown: _onPointerDown,
              onPointerUp: _onPointerUpOrCancel,
              onPointerCancel: _onPointerUpOrCancel,
              child: PageView.builder(
                controller: _controller,
                physics: _locked
                    ? const NeverScrollableScrollPhysics()
                    : const PageScrollPhysics(),
              itemCount: photos.length,
              onPageChanged: (i) => setState(() {
                _index = i;
                _transformationController.value = Matrix4.identity();
              }),
              itemBuilder: (context, i) {
                return GestureDetector(
                  onDoubleTapDown: (d) => _lastDoubleTapDown = d,
                  onDoubleTap: _onDoubleTap,
                  child: InteractiveViewer(
                    transformationController: _transformationController,
                    minScale: 1,
                    maxScale: 4,
                    child: Center(
                      child: Image.file(
                        File(photos[i].path),
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white54,
                          size: 56,
                        ),
                      ),
                    ),
                  ),
                );
              },
              ),
            ),
          ),
          if (current != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
              child: Text(
                '${_index + 1} dari ${photos.length}  •  '
                '${formatSize(current.sizeBytes)}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: Colors.white70,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Buka layar "Hapus Tulisan" untuk foto ini. Bila disimpan,
  /// kembali ke grid album (foto sudah berubah; cache gambar
  /// diusir supaya grid menampilkan hasil edit, bukan foto lama).
  Future<void> _erase(PhotoItem photo) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => EraseScreen(
          store: _store,
          albumName: widget.albumName,
          photo: photo,
        ),
      ),
    );
    if (saved != true || !mounted) return;
    await FileImage(File(photo.path)).evict();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _share(PhotoItem photo) async {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(photo.path)]),
    );
  }

  Future<void> _move(PhotoItem photo) async {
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
      title: 'Pindahkan foto ke',
      items:
          targets.map((t) => DnActionSheetItem(label: t, value: t)).toList(),
    );
    if (choice == null || !mounted) return;
    await _store.movePhoto(widget.albumName, photo.name, choice);
    if (!mounted) return;
    showDnSnackBar(context, 'Foto dipindah ke "$choice"');
    Navigator.of(context).pop();
  }

  Future<void> _delete(PhotoItem photo) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: DnColors.card,
        title: const Text('Hapus foto ini?'),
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
    await _store.deletePhoto(widget.albumName, photo.name);
    if (!mounted) return;
    showDnSnackBar(context, 'Foto masuk tong sampah');
    Navigator.of(context).pop();
  }
}
