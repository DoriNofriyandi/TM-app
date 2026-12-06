// Layar "Hapus Tulisan": coret tulisan/watermark dengan jari, lalu
// aplikasi mengisi ulang bagian itu (inpaint, gratis, offline).
//
// Dua mode:
//  - Satu foto: coret -> Terapkan (pratinjau hasil) -> Simpan.
//    Foto asli masuk tong sampah (bisa dikembalikan 30 hari).
//  - Template (batch album): coret sekali di foto contoh -> Terapkan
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
          s
              .expand((p) => <double>[p.dx, p.dy])
              .toList(growable: false),
          i < _strokeRadii.length ? _strokeRadii[i] : 0.01,
        ),
      );
    }
    return EraseMask(strokes);
  }

  @override
  Widget build(BuildContext context) {
    final previewing = _result != null;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.templateMode
              ? 'Coret watermark contoh'
              : 'Hapus Tulisan',
          style: const TextStyle(fontSize: 17),
        ),
        actions: [
          if (!previewing) ...[
            IconButton(
              icon: const Icon(Icons.undo),
              tooltip: 'Urungkan coretan terakhir',
              onPressed: _strokes.isEmpty
                  ? null
                  : () => setState(() {
                      _strokes.removeLast();
                      if (_strokeRadii.isNotEmpty) {
                        _strokeRadii.removeLast();
                      }
                    }),
            ),
            IconButton(
              icon: const Icon(Icons.clear_all),
              tooltip: 'Hapus semua coretan',
              onPressed: _strokes.isEmpty
                  ? null
                  : () => setState(() {
                      _strokes.clear();
                      _strokeRadii.clear();
                    }),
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
        final container = ui.Size(
          constraints.maxWidth,
          constraints.maxHeight,
        );
        final rect = displayedRect(container, imageSize);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (details) =>
              _onPan(details.localPosition, rect, start: true),
          onPanUpdate: (details) =>
              _onPan(details.localPosition, rect),
          onPanEnd: (_) => _endStroke(rect),
          child: Stack(
            children: [
              Center(
                child: Image.file(
                  File(widget.photo.path),
                  fit: BoxFit.contain,
                ),
              ),
              CustomPaint(
                size: container,
                painter: _StrokePainter(
                  strokes: _strokes,
                  current: _currentStroke,
                  brushPx: _brushPx,
                  displayed: rect,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _onPan(ui.Offset local, ui.Rect displayed, {bool start = false}) {
    final relative = screenToRelative(local, displayed);
    setState(() {
      if (start || _currentStroke == null) {
        _currentStroke = [relative];
      } else {
        _currentStroke!.add(relative);
      }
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

  /// Bar bawah: slider kuas + tombol aksi.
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
            const SizedBox(height: 12),
            DnPrimaryButton(
              label: 'Terapkan',
              onPressed: _strokes.isEmpty ? null : _apply,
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
                child: const Text('Ubah Coretan'),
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
      showDnSnackBar(context, 'Coret dulu tulisan yang mau dihapus');
      return;
    }
    setState(() => _working = true);
    try {
      _originalBytes ??=
          await File(widget.photo.path).readAsBytes();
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
      showDnSnackBar(
        context,
        'Tulisan dihapus — foto asli ada di tong sampah',
      );
      Navigator.of(context).pop(true);
    } else {
      showDnSnackBar(
        context,
        _store.lastError ?? 'Gagal menyimpan hasil',
      );
    }
  }
}

/// Pelukis overlay coretan: garis tebal merah tembus pandang mengikuti
/// titik-titik relatif coretan, dipetakan ke layar lewat [displayed].
class _StrokePainter extends CustomPainter {
  final List<List<ui.Offset>> strokes;
  final List<ui.Offset>? current;
  final double brushPx;
  final ui.Rect displayed;

  const _StrokePainter({
    required this.strokes,
    required this.current,
    required this.brushPx,
    required this.displayed,
  });

  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    final paint = ui.Paint()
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
      canvas.drawPath(path, paint);
    }

    for (final stroke in strokes) {
      draw(stroke);
    }
    final cur = current;
    if (cur != null) draw(cur);
  }

  @override
  bool shouldRepaint(_StrokePainter old) =>
      old.strokes != strokes ||
      old.current != current ||
      old.brushPx != brushPx ||
      old.displayed != displayed;
}
