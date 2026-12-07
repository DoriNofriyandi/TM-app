// Layar "Hapus Tulisan": tandai tulisan/watermark dengan kuas atau
// blok, lalu aplikasi mengisi ulang bagian itu (inpaint, gratis,
// offline).
//
// Dua cara menandai (Revisi 2026-12-07):
//  - Kuas: coret bebas dengan jari (seperti sebelumnya).
//  - Blok/Kolom: buat kotak, geser untuk memindah, tarik sudutnya
//    untuk mengubah ukuran — lebih rapi untuk teks lurus/kolom.
//
// Dua mode pemakaian:
//  - Satu foto: tandai -> Terapkan (pratinjau hasil) -> Simpan.
//    Foto asli masuk tong sampah (bisa dikembalikan 30 hari).
//  - Template (batch album): tandai sekali di foto contoh -> Terapkan
//    (pratinjau di foto contoh) -> "Pakai Masker Ini" mengembalikan
//    masker ke pemanggil; masker yang sama diterapkan ke semua foto
//    album (koordinat relatif, jadi berlaku walau resolusi beda).
//
// Foto ditampilkan fit-to-screen TANPA zoom — supaya pemetaan titik
// layar ke koordinat relatif foto selalu sederhana dan benar
// (lihat erase_mask.dart).
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../erase_engine.dart';
import '../erase_mask.dart';
import '../gallery_store.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// Mode penandaan area yang mau dihapus.
enum _EraseMode { brush, block }

class EraseScreen extends StatefulWidget {
  final GalleryStore store;
  final String albumName;
  final PhotoItem photo;

  /// Mode template (batch): kembalikan masker, jangan simpan foto.
  final bool templateMode;

  const EraseScreen({
    super.key,
    required this.store,
    required this.albumName,
    required this.photo,
    this.templateMode = false,
  });

  @override
  State<EraseScreen> createState() => _EraseScreenState();
}

class _EraseScreenState extends State<EraseScreen> {
  GalleryStore get _store => widget.store;

  /// Coretan yang sudah selesai — titik RELATIF foto (0..1).
  final List<List<ui.Offset>> _strokes = [];

  /// Coretan yang sedang digambar.
  List<ui.Offset>? _currentStroke;

  /// Mode aktif: kuas bebas atau blok/kolom.
  _EraseMode _mode = _EraseMode.brush;

  /// Blok/kolom yang sudah dibuat — rect RELATIF foto (0..1).
  final List<ui.Rect> _blocks = [];

  /// Indeks blok yang sedang dipegang/dipilih, null bila tidak ada.
  int? _activeBlock;

  /// Jenis seret blok: 0 diam, 1 pindah, 2-5 sudut, 6 blok baru.
  int _dragKind = 0;

  /// Titik mulai seret + rect awal blok (relatif foto).
  ui.Offset _dragStart = ui.Offset.zero;
  ui.Rect? _dragStartRect;

  double _brushPx = 24;
  ui.Size? _imageSize;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;

  /// Byte foto asli (dibaca sekali, saat pertama Terapkan).
  Uint8List? _originalBytes;

  /// Hasil inpaint (pratinjau) — null selama masih mencoret.
  EraseResult? _result;

  bool _working = false;

  @override
  void initState() {
    super.initState();
    final provider = FileImage(File(widget.photo.path));
    _imageStream = provider.resolve(ImageConfiguration.empty);
    _imageListener = ImageStreamListener((info, _) {
      if (mounted) {
        setState(() {
          _imageSize = ui.Size(
            info.image.width.toDouble(),
            info.image.height.toDouble(),
          );
        });
      }
    });
    _imageStream!.addListener(_imageListener!);
  }

  @override
  void dispose() {
    if (_imageStream != null && _imageListener != null) {
      _imageStream!.removeListener(_imageListener!);
    }
    super.dispose();
  }

  /// Masker dari coretan yang sudah selesai. Radius tiap coretan
  /// disimpan di [_strokeRadii] sejajar [_strokes] (relatif terhadap
  /// lebar foto — lihat [_endStroke]).
  final List<double> _strokeRadii = [];

  EraseMask get _mask {
    final strokes = <EraseStroke>[];
    for (var i = 0; i < _strokes.length; i++) {
      final s = _strokes[i];
      if (s.length < 2) continue;
      strokes.add(
        EraseStroke(
          s.expand((p) => <double>[p.dx, p.dy]).toList(growable: false),
          i < _strokeRadii.length ? _strokeRadii[i] : 0.01,
        ),
      );
    }
    final blocks = <EraseBlock>[
      for (final r in _blocks)
        if (r.width > 0 && r.height > 0)
          EraseBlock(r.left, r.top, r.width, r.height),
    ];
    return EraseMask(strokes, blocks: blocks);
  }

  bool get _hasMask => _strokes.isNotEmpty || _blocks.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final previewing = _result != null;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.templateMode ? 'Coret watermark contoh' : 'Hapus Tulisan',
          style: const TextStyle(fontSize: 17),
        ),
        actions: [
          if (!previewing) ...[
            IconButton(
              icon: const Icon(Icons.undo),
              tooltip: _mode == _EraseMode.brush
                  ? 'Urungkan coretan terakhir'
                  : 'Hapus blok terakhir',
              onPressed: _mode == _EraseMode.brush
                  ? (_strokes.isEmpty ? null : _undoStroke)
                  : (_blocks.isEmpty ? null : _undoBlock),
            ),
            IconButton(
              icon: const Icon(Icons.clear_all),
              tooltip: 'Hapus semua tanda',
              onPressed: !_hasMask ? null : _clearMarks,
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _working
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  )
                : previewing
                ? _previewArea()
                : _paintArea(),
          ),
          _bottomBar(previewing),
        ],
      ),
    );
  }

  /// Area pratinjau hasil inpaint.
  Widget _previewArea() {
    final result = _result!;
    return Center(
      child: Image.memory(
        result.bytes,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const Icon(
          Icons.broken_image_outlined,
          color: Colors.white54,
          size: 56,
        ),
      ),
    );
  }

  /// Area coret: foto + overlay coretan + deteksi gestur.
  Widget _paintArea() {
    final imageSize = _imageSize;
    if (imageSize == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final container = ui.Size(constraints.maxWidth, constraints.maxHeight);
        final rect = displayedRect(container, imageSize);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (details) => _onPanStart(details.localPosition, rect),
          onPanUpdate: (details) => _onPanUpdate(details.localPosition, rect),
          onPanEnd: (_) => _onPanEnd(rect),
          child: Stack(
            children: [
              Center(
                child: Image.file(File(widget.photo.path), fit: BoxFit.contain),
              ),
              CustomPaint(
                size: container,
                painter: _OverlayPainter(
                  strokes: [
                    for (final s in _strokes) [...s],
                  ],
                  current: _currentStroke == null ? null : [..._currentStroke!],
                  brushPx: _brushPx,
                  displayed: rect,
                  blocks: [..._blocks],
                  activeBlock: _activeBlock,
                  blockMode: _mode == _EraseMode.block,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------------
  // Gestur: kuas (coret bebas) atau blok (pindah/ubah ukuran/buat baru)
  // ------------------------------------------------------------------

  void _onPanStart(ui.Offset local, ui.Rect displayed) {
    if (_mode == _EraseMode.brush) {
      final relative = screenToRelative(local, displayed);
      setState(() => _currentStroke = [relative]);
      return;
    }
    final p = screenToRelative(local, displayed);
    // Sudut blok lebih dulu (supaya bisa diubah ukurannya).
    final corner = _hitBlockCorner(p, displayed);
    if (corner != null) {
      _activeBlock = corner.$1;
      _dragKind = corner.$2;
      _dragStart = p;
      _dragStartRect = _blocks[corner.$1];
      setState(() {});
      return;
    }
    // Dalam blok -> pindah.
    final inside = _hitBlock(p);
    if (inside != null) {
      _activeBlock = inside;
      _dragKind = 1;
      _dragStart = p;
      _dragStartRect = _blocks[inside];
      setState(() {});
      return;
    }
    // Area kosong -> gambar blok baru dari titik ini.
    setState(() {
      _blocks.add(ui.Rect.fromPoints(p, p));
      _activeBlock = _blocks.length - 1;
      _dragKind = 6;
      _dragStart = p;
      _dragStartRect = null;
    });
  }

  void _onPanUpdate(ui.Offset local, ui.Rect displayed) {
    if (_mode == _EraseMode.brush) {
      final relative = screenToRelative(local, displayed);
      setState(() {
        if (_currentStroke == null) {
          _currentStroke = [relative];
        } else {
          _currentStroke!.add(relative);
        }
      });
      return;
    }
    final idx = _activeBlock;
    final start = _dragStartRect;
    if (idx == null || idx >= _blocks.length) return;
    final p = screenToRelative(local, displayed);
    final ui.Rect next;
    if (_dragKind == 6) {
      next = ui.Rect.fromPoints(_dragStart, p);
    } else {
      final base = start;
      if (base == null) return;
      switch (_dragKind) {
        case 1: // pindah blok
          var dx = p.dx - _dragStart.dx;
          var dy = p.dy - _dragStart.dy;
          dx = dx.clamp(-base.left, 1 - base.right).toDouble();
          dy = dy.clamp(-base.top, 1 - base.bottom).toDouble();
          next = base.shift(ui.Offset(dx, dy));
          break;
        case 2: // sudut kiri atas
          next = ui.Rect.fromLTRB(p.dx, p.dy, base.right, base.bottom);
          break;
        case 3: // sudut kanan atas
          next = ui.Rect.fromLTRB(base.left, p.dy, p.dx, base.bottom);
          break;
        case 4: // sudut kiri bawah
          next = ui.Rect.fromLTRB(p.dx, base.top, base.right, p.dy);
          break;
        case 5: // sudut kanan bawah
          next = ui.Rect.fromLTRB(base.left, base.top, p.dx, p.dy);
          break;
        default:
          return;
      }
    }
    setState(() => _blocks[idx] = _normalized(next));
  }

  void _onPanEnd(ui.Rect displayed) {
    if (_mode == _EraseMode.brush) {
      _endStroke(displayed);
      return;
    }
    final idx = _activeBlock;
    if (idx != null && idx < _blocks.length) {
      final r = _blocks[idx];
      // Ketuk tanpa geser -> beri ukuran blok bawaan yang wajar.
      if (r.width < 0.02 || r.height < 0.02) {
        _blocks[idx] = _normalized(
          ui.Rect.fromCenter(center: r.center, width: 0.5, height: 0.12),
        );
      }
    }
    setState(() {
      _activeBlock = null;
      _dragKind = 0;
      _dragStartRect = null;
    });
  }

  void _endStroke(ui.Rect displayed) {
    final stroke = _currentStroke;
    _currentStroke = null;
    if (stroke == null || stroke.length < 2) {
      setState(() {});
      return;
    }
    setState(() {
      _strokes.add(stroke);
      // Radius relatif = lebar kuas (px layar) / lebar foto tampil.
      _strokeRadii.add(_brushPx / displayed.width);
    });
  }

  /// Jaga rect tetap di dalam foto dan tidak terbalik.
  ui.Rect _normalized(ui.Rect r) {
    var l = r.left.clamp(0.0, 1.0).toDouble();
    var t = r.top.clamp(0.0, 1.0).toDouble();
    var rr = r.right.clamp(0.0, 1.0).toDouble();
    var b = r.bottom.clamp(0.0, 1.0).toDouble();
    if (rr < l) {
      final tmp = l;
      l = rr;
      rr = tmp;
    }
    if (b < t) {
      final tmp = t;
      t = b;
      b = tmp;
    }
    return ui.Rect.fromLTRB(l, t, rr, b);
  }

  int? _hitBlock(ui.Offset p) {
    for (var i = _blocks.length - 1; i >= 0; i--) {
      if (_blocks[i].contains(p)) return i;
    }
    return null;
  }

  /// Cari sudut blok terdekat dalam jarak sentuh ±24 px layar.
  (int, int)? _hitBlockCorner(ui.Offset p, ui.Rect displayed) {
    final hx = 24 / displayed.width;
    final hy = 24 / displayed.height;
    bool near(ui.Offset c) =>
        (p.dx - c.dx).abs() <= hx && (p.dy - c.dy).abs() <= hy;
    for (var i = _blocks.length - 1; i >= 0; i--) {
      final r = _blocks[i];
      if (near(r.topLeft)) return (i, 2);
      if (near(r.topRight)) return (i, 3);
      if (near(r.bottomLeft)) return (i, 4);
      if (near(r.bottomRight)) return (i, 5);
    }
    return null;
  }

  void _undoStroke() {
    setState(() {
      _strokes.removeLast();
      if (_strokeRadii.isNotEmpty) _strokeRadii.removeLast();
    });
  }

  void _undoBlock() {
    setState(() {
      _blocks.removeLast();
      _activeBlock = null;
    });
  }

  void _clearMarks() {
    setState(() {
      _strokes.clear();
      _strokeRadii.clear();
      _blocks.clear();
      _activeBlock = null;
      _currentStroke = null;
    });
  }

  void _addBlock() {
    setState(() {
      _blocks.add(
        _normalized(
          ui.Rect.fromCenter(
            center: const ui.Offset(0.5, 0.5),
            width: 0.55,
            height: 0.12,
          ),
        ),
      );
      _activeBlock = _blocks.length - 1;
    });
  }

  void _deleteActiveBlock() {
    setState(() {
      if (_blocks.isEmpty) return;
      final idx = _activeBlock;
      if (idx != null && idx < _blocks.length) {
        _blocks.removeAt(idx);
      } else {
        _blocks.removeLast();
      }
      _activeBlock = null;
    });
  }

  ButtonStyle get _barOutlineStyle => OutlinedButton.styleFrom(
    foregroundColor: Colors.white,
    side: const BorderSide(color: Colors.white54),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(dnCorner),
    ),
  );

  Widget _modeTab(String label, IconData icon, _EraseMode mode) {
    final active = _mode == mode;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _mode = mode;
          _currentStroke = null;
          _activeBlock = null;
          _dragKind = 0;
        }),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? DnColors.accent : Colors.white10,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? DnColors.accent : Colors.white24,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: active ? Colors.white : Colors.white70,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : Colors.white70,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Bar bawah: pilihan mode + kontrol kuas/blok + tombol aksi.
  Widget _bottomBar(bool previewing) {
    return Container(
      color: Colors.black,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!previewing) ...[
            Row(
              children: [
                _modeTab('Kuas', Icons.brush, _EraseMode.brush),
                const SizedBox(width: 8),
                _modeTab('Blok', Icons.crop_free, _EraseMode.block),
              ],
            ),
            const SizedBox(height: 10),
            if (_mode == _EraseMode.brush) ...[
              Row(
                children: [
                  const Icon(Icons.brush, color: Colors.white70, size: 20),
                  Expanded(
                    child: Slider(
                      value: _brushPx,
                      min: 8,
                      max: 64,
                      divisions: 14,
                      label: '${_brushPx.round()}',
                      onChanged: (v) => setState(() => _brushPx = v),
                    ),
                  ),
                  Text(
                    'Kuas ${_brushPx.round()}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                widget.templateMode
                    ? 'Coret tulisan/watermark di foto contoh ini. '
                          'Masker yang sama dipakai untuk semua foto album.'
                    : 'Coret tulisan yang mau dihapus, lalu ketuk Terapkan.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ] else ...[
              Text(
                widget.templateMode
                    ? 'Seret di foto untuk membuat blok/kolom pada '
                          'watermark contoh. Geser blok untuk memindah, '
                          'tarik sudutnya untuk mengubah ukuran.'
                    : 'Seret di foto untuk membuat blok/kolom. Geser '
                          'blok untuk memindah, tarik sudutnya untuk '
                          'mengubah ukuran.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _addBlock,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Tambah Blok'),
                      style: _barOutlineStyle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _blocks.isEmpty ? null : _deleteActiveBlock,
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Hapus Blok'),
                      style: _barOutlineStyle,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            DnPrimaryButton(
              label: 'Terapkan',
              onPressed: _hasMask ? _apply : null,
            ),
          ] else ...[
            Text(
              widget.templateMode
                  ? 'Pratinjau di foto contoh — bila tulisannya sudah '
                        'hilang, masker ini siap dipakai untuk album.'
                  : 'Pratinjau hasil — foto asli masuk tong sampah '
                        'bila disimpan.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 12),
            DnPrimaryButton(
              label: widget.templateMode ? 'Pakai Masker Ini' : 'Simpan',
              onPressed: _working ? null : _confirm,
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: _working
                    ? null
                    : () => setState(() => _result = null),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(dnCorner),
                  ),
                ),
                child: const Text('Ubah Tanda'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Jalankan inpaint di isolate, tampilkan pratinjau.
  Future<void> _apply() async {
    final mask = _mask;
    if (mask.isEmpty) {
      showDnSnackBar(context, 'Tandai dulu tulisan yang mau dihapus');
      return;
    }
    setState(() => _working = true);
    try {
      _originalBytes ??= await File(widget.photo.path).readAsBytes();
      final result = await EraseEngine.eraseInIsolate(
        _originalBytes!,
        widget.photo.name,
        mask,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _working = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _working = false);
      showDnSnackBar(context, 'Gagal menghapus: $e');
    }
  }

  /// Konfirmasi pratinjau: simpan (satu foto) atau kembalikan masker
  /// (mode template).
  Future<void> _confirm() async {
    if (widget.templateMode) {
      Navigator.of(context).pop<EraseMask>(_mask);
      return;
    }
    final result = _result;
    if (result == null) return;
    setState(() => _working = true);
    final ok = await _store.saveErasedPhoto(
      widget.albumName,
      widget.photo,
      result,
    );
    if (!mounted) return;
    setState(() => _working = false);
    if (ok) {
      showDnSnackBar(context, 'Tulisan dihapus — foto asli ada di tong sampah');
      Navigator.of(context).pop(true);
    } else {
      showDnSnackBar(context, _store.lastError ?? 'Gagal menyimpan hasil');
    }
  }
}

/// Pelukis overlay tanda: garis tebal merah tembus pandang untuk
/// coretan kuas + kotak blok/kolom (dengan pegangan sudut) untuk mode
/// blok, dipetakan ke layar lewat [displayed].
class _OverlayPainter extends CustomPainter {
  final List<List<ui.Offset>> strokes;
  final List<ui.Offset>? current;
  final double brushPx;
  final ui.Rect displayed;
  final List<ui.Rect> blocks;
  final int? activeBlock;
  final bool blockMode;

  const _OverlayPainter({
    required this.strokes,
    required this.current,
    required this.brushPx,
    required this.displayed,
    required this.blocks,
    this.activeBlock,
    this.blockMode = false,
  });

  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    final strokePaint = ui.Paint()
      ..color = const ui.Color(0xB3FF3B30)
      ..style = ui.PaintingStyle.stroke
      ..strokeCap = ui.StrokeCap.round
      ..strokeJoin = ui.StrokeJoin.round
      ..strokeWidth = brushPx;
    void draw(List<ui.Offset> stroke) {
      if (stroke.length < 2) return;
      final path = ui.Path()
        ..moveTo(
          displayed.left + stroke.first.dx * displayed.width,
          displayed.top + stroke.first.dy * displayed.height,
        );
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(
          displayed.left + stroke[i].dx * displayed.width,
          displayed.top + stroke[i].dy * displayed.height,
        );
      }
      canvas.drawPath(path, strokePaint);
    }

    for (final stroke in strokes) {
      draw(stroke);
    }
    final cur = current;
    if (cur != null) draw(cur);

    if (!blockMode) return;
    final fill = ui.Paint()..color = const ui.Color(0x33FF3B30);
    final border = ui.Paint()
      ..color = const ui.Color(0xE6FF3B30)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2;
    final activeBorder = ui.Paint()
      ..color = const ui.Color(0xFFFFFFFF)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2;
    final handleFill = ui.Paint()..color = const ui.Color(0xFFFFFFFF);
    final handleEdge = ui.Paint()
      ..color = const ui.Color(0xFF007AFF)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var i = 0; i < blocks.length; i++) {
      final r = blocks[i];
      final rect = ui.Rect.fromLTWH(
        displayed.left + r.left * displayed.width,
        displayed.top + r.top * displayed.height,
        r.width * displayed.width,
        r.height * displayed.height,
      );
      canvas.drawRect(rect, fill);
      canvas.drawRect(rect, i == activeBlock ? activeBorder : border);
      for (final c in [
        rect.topLeft,
        rect.topRight,
        rect.bottomLeft,
        rect.bottomRight,
      ]) {
        final h = ui.Rect.fromCenter(center: c, width: 14, height: 14);
        canvas.drawRect(h, handleFill);
        canvas.drawRect(h, handleEdge);
      }
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.strokes != strokes ||
      old.current != current ||
      old.brushPx != brushPx ||
      old.displayed != displayed ||
      old.blocks != blocks ||
      old.activeBlock != activeBlock ||
      old.blockMode != blockMode;
}
