// Layar "Hapus Tulisan": tandai tulisan/watermark dengan kuas atau
// blok, lalu aplikasi mengisi ulang bagian itu (inpaint, gratis,
// offline).
//
// Dua cara menandai (Revisi 2026-12-07):
//  - Kuas: coret bebas dengan jari (seperti sebelumnya).
//  - Blok/Kolom: buat kotak, geser untuk memindah, tarik sudutnya
//    untuk mengubah ukuran — lebih rapi untuk teks lurus/kolom.
//
// Setelah pratinjau, angka/tulisan bisa DIGANTI (fitur Ganti Angka):
// tombol "Tambah Angka / Teks" menempel teks baru di atas foto —
// bisa digeser, diatur ukuran, warna, dan ketebalannya. Teks dirender
// pada resolusi penuh (lihat text_stamp.dart).
//
// Dua mode pemakaian:
//  - Satu foto: tandai -> Terapkan (pratinjau hasil) -> tambah teks
//    pengganti bila perlu -> Simpan. Foto asli masuk tong sampah
//    (bisa dikembalikan 30 hari).
//  - Template (batch album): tandai sekali di foto contoh -> Terapkan
//    (pratinjau di foto contoh) -> "Pakai Masker Ini" mengembalikan
//    masker ke pemanggil; masker yang sama diterapkan ke semua foto
//    album (koordinat relatif, jadi berlaku walau resolusi beda).
//    Mode template tidak menempel teks (angka tiap foto bisa beda).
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
import '../digit_transplant.dart';
import '../models.dart';
import '../text_scanner.dart';
import '../text_stamp.dart';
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

  /// Teks pengganti (fitur Ganti Angka) di atas pratinjau — null bila
  /// user tidak mengganti teks.
  TextStamp? _stamp;

  /// Teks angka hasil deteksi otomatis terakhir (untuk mengisi awal
  /// kolom teks pengganti).
  String? _detectedText;

  /// Kotak (relatif foto) angka yang dideteksi / ditandai — dipakai
  /// "transplant angka" supaya angka baru memakai glyph asli.
  ui.Rect? _detectedBox;

  /// Teks ASLI di area itu saat Terapkan ditekan (dari OCR).
  String? _originalText;

  /// Tempel otomatis memakai glyph asli (mirip asli). False = teks
  /// biasa yang diatur manual.
  bool _autoNumber = false;

  /// Sedang menjalankan OCR deteksi angka.
  bool _scanning = false;

  bool _working = false;
  bool get _busy => _working || _scanning;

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
          widget.templateMode
              ? 'Coret watermark contoh'
              : 'Hapus / Ganti Tulisan',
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
            child: _busy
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

  /// Area pratinjau hasil inpaint + teks pengganti (bila ada).
  /// Teks bisa digeser langsung dengan jari.
  Widget _previewArea() {
    final result = _result!;
    final imageSize = _imageSize;
    if (imageSize == null) {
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final container = ui.Size(constraints.maxWidth, constraints.maxHeight);
        final rect = displayedRect(container, imageSize);
        final stamp = _stamp;
        return Stack(
          children: [
            Positioned.fromRect(
              rect: rect,
              child: Image.memory(
                result.bytes,
                fit: BoxFit.fill,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white54,
                  size: 56,
                ),
              ),
            ),
            if (stamp != null && !stamp.isEmpty)
              Positioned(
                left: rect.left + stamp.centerX * rect.width,
                top: rect.top + stamp.centerY * rect.height,
                child: FractionalTranslation(
                  translation: const ui.Offset(-0.5, -0.5),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: (details) => setState(() {
                      stamp.centerX =
                          (stamp.centerX + details.delta.dx / rect.width)
                              .clamp(0.0, 1.0)
                              .toDouble();
                      stamp.centerY =
                          (stamp.centerY + details.delta.dy / rect.height)
                              .clamp(0.0, 1.0)
                              .toDouble();
                    }),
                    child: Text(
                      stamp.text,
                      textAlign: TextAlign.center,
                      style: textStampStyle(
                        stamp,
                        stamp.heightFraction * rect.height,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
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
      _detectedText = null;
      _detectedBox = null;
      _originalText = null;
      _autoNumber = false;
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

  Widget _stampColorDot(int color) {
    final selected = _stamp != null && _stamp!.color == color;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: _working ? null : () => setState(() => _stamp!.color = color),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: Color(color),
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? DnColors.accent : Colors.white38,
              width: selected ? 3 : 1,
            ),
          ),
        ),
      ),
    );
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
            if (!widget.templateMode) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _detectNumbers,
                  icon: const Icon(Icons.document_scanner_outlined, size: 18),
                  label: const Text('Deteksi Angka Otomatis'),
                  style: _barOutlineStyle,
                ),
              ),
              const SizedBox(height: 10),
            ],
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
                    : 'Ketuk Deteksi Angka Otomatis (atau tandai manual). '
                          'Setelah Terapkan, ketuk Tambah Angka/Teks untuk '
                          'menempel angka baru.',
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
            if (!widget.templateMode) ...[
              const SizedBox(height: 10),
              if (_stamp == null || _stamp!.isEmpty)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _working ? null : _addText,
                    icon: const Icon(Icons.text_fields, size: 18),
                    label: const Text('Tambah Angka / Teks'),
                    style: _barOutlineStyle,
                  ),
                )
              else ...[
                Text(
                  _autoNumber
                      ? 'Tempel otomatis: bentuk, ukuran & warna mengikuti '
                            'angka asli. Geser teks di foto untuk posisi.'
                      : 'Teks: "${_stamp!.text}" — geser di foto untuk '
                            'mengatur posisi.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 4),
                if (_autoNumber)
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_fix_high,
                        color: DnColors.accent,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'Mode mirip asli aktif',
                          style: TextStyle(
                            color: DnColors.accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _working
                            ? null
                            : () => setState(() => _autoNumber = false),
                        child: const Text('Atur manual'),
                      ),
                    ],
                  )
                else ...[
                  Row(
                    children: [
                      for (final color in const [
                        0xFFFFFFFF,
                        0xFF000000,
                        0xFFFFC107,
                        0xFFFF3B30,
                        0xFF34C759,
                      ])
                        _stampColorDot(color),
                      const Spacer(),
                      IconButton(
                        tooltip: _stamp!.bold ? 'Tebal: aktif' : 'Tebal: mati',
                        onPressed: _working
                            ? null
                            : () =>
                                  setState(() => _stamp!.bold = !_stamp!.bold),
                        icon: Icon(
                          Icons.format_bold,
                          color: _stamp!.bold
                              ? DnColors.accent
                              : Colors.white54,
                        ),
                      ),
                      IconButton(
                        tooltip: _stamp!.mono
                            ? 'Huruf mono: aktif'
                            : 'Huruf mono: mati',
                        onPressed: _working
                            ? null
                            : () =>
                                  setState(() => _stamp!.mono = !_stamp!.mono),
                        icon: Icon(
                          Icons.numbers,
                          color: _stamp!.mono
                              ? DnColors.accent
                              : Colors.white54,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.format_size,
                        color: Colors.white70,
                        size: 20,
                      ),
                      Expanded(
                        child: Slider(
                          value: _stamp!.heightFraction
                              .clamp(0.01, 0.15)
                              .toDouble(),
                          min: 0.01,
                          max: 0.15,
                          divisions: 28,
                          label:
                              '${(_stamp!.heightFraction * 100).toStringAsFixed(1)}%',
                          onChanged: _working
                              ? null
                              : (v) =>
                                    setState(() => _stamp!.heightFraction = v),
                        ),
                      ),
                      Text(
                        '${(_stamp!.heightFraction * 100).toStringAsFixed(1)}%',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: 'Ubah teks',
                      onPressed: _working ? null : () => _editStamp(_stamp!),
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: Colors.white70,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus teks pengganti',
                      onPressed: _working
                          ? null
                          : () => setState(() => _stamp = null),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ],
            ],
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
                    : () => setState(() {
                        _result = null;
                        _stamp = null;
                        _autoNumber = false;
                      }),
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

  /// Area angka terakhir: blok terakhir bila ada (satu blok = satu
  /// angka), atau gabungan coretan kuas. Dipakai untuk menaruh teks
  /// pengganti tepat di posisi angka yang dihapus.
  ui.Rect _markBounds() {
    if (_blocks.isNotEmpty) return _blocks.last;
    var minX = 1.0, minY = 1.0, maxX = 0.0, maxY = 0.0;
    for (final stroke in _strokes) {
      for (final p in stroke) {
        if (p.dx < minX) minX = p.dx;
        if (p.dy < minY) minY = p.dy;
        if (p.dx > maxX) maxX = p.dx;
        if (p.dy > maxY) maxY = p.dy;
      }
    }
    if (maxX <= minX || maxY <= minY) {
      return const ui.Rect.fromLTWH(0.25, 0.4, 0.5, 0.15);
    }
    return ui.Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  /// Deteksi angka otomatis (ML Kit) lalu pilih salah satu hasil.
  /// Blok diletakkan tepat di kotak angka yang dipilih.
  Future<void> _detectNumbers() async {
    final size = _imageSize;
    if (size == null) {
      showDnSnackBar(context, 'Foto belum siap — coba lagi');
      return;
    }
    setState(() => _scanning = true);
    try {
      final found = await scanNumbers(widget.photo.path);
      if (!mounted) return;
      setState(() => _scanning = false);
      if (found.isEmpty) {
        showDnSnackBar(
          context,
          'Tidak ada angka terdeteksi. Coba tandai manual dengan Kuas/Blok.',
        );
        return;
      }
      final choice = await showModalBottomSheet<ScannedNumber>(
        context: context,
        backgroundColor: DnColors.card,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Text(
                  'Pilih angka yang mau diganti',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: found.length,
                  itemBuilder: (_, i) => ListTile(
                    leading: const Icon(Icons.numbers, color: DnColors.accent),
                    title: Text(
                      found[i].text,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(ctx).pop(found[i]),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      if (!mounted || choice == null) return;
      final box = choice.box;
      // Sedikit dilebihkan supaya tepi angka yang anti-alias ikut
      // terhapus (margin ~6% tinggi huruf).
      final inflate = box.height * 0.06 + 2;
      final relative = ui.Rect.fromLTRB(
        (box.left - inflate) / size.width,
        (box.top - inflate) / size.height,
        (box.right + inflate) / size.width,
        (box.bottom + inflate) / size.height,
      );
      setState(() {
        _mode = _EraseMode.block;
        final block = _normalized(relative);
        _blocks.add(block);
        _activeBlock = _blocks.length - 1;
        _currentStroke = null;
        _dragKind = 0;
        _detectedText = choice.text;
        _detectedBox = block;
      });
      showDnSnackBar(
        context,
        'Angka "${choice.text}" dipilih — ketuk Terapkan',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _scanning = false);
      showDnSnackBar(context, 'Deteksi gagal: $e');
    }
  }

  /// Tombol "Tambah Angka/Teks": taruh teks baru di tengah area yang
  /// barusan dihapus; warna awal mengikuti warna tulisan asli yang
  /// dideteksi mesin hapus.
  void _addText() {
    final bounds = _markBounds();
    final autoBox = _detectedBox;
    final auto = autoBox != null && _originalText != null;
    final stamp = TextStamp(
      text: _detectedText ?? '',
      centerX: (auto ? autoBox.center.dx : bounds.center.dx)
          .clamp(0.0, 1.0)
          .toDouble(),
      centerY: (auto ? autoBox.center.dy : bounds.center.dy)
          .clamp(0.0, 1.0)
          .toDouble(),
      heightFraction: (bounds.height * 0.55).clamp(0.02, 0.12).toDouble(),
      color: _result?.suggestedTextColor ?? 0xFFFFFFFF,
      bold: true,
    );
    if (auto) {
      // Mode mirip asli: posisi & tinggi mengikuti kotak angka asli.
      // Font pratinjau diskalakan agar tinggi tinta digit mendekati
      // aslinya (Inter/mono: tinta ~0,72 em).
      stamp.mono = true;
      stamp.heightFraction = (autoBox.height * 0.86)
          .clamp(0.008, 0.15)
          .toDouble();
      setState(() => _autoNumber = true);
    } else {
      final size = _imageSize;
      if (stamp.text.isNotEmpty && size != null) {
        stamp.mono = RegExp(r'^[0-9.,:/\-\s]+$').hasMatch(stamp.text);
        stamp.heightFraction = fitTextHeightFraction(
          stamp,
          size.width.round(),
          size.height.round(),
          bounds,
        );
      }
      setState(() => _autoNumber = false);
    }
    _editStamp(stamp);
  }

  /// Dialog isi teks pengganti. Batal = tidak mengubah apa pun.
  Future<void> _editStamp(TextStamp stamp) async {
    final controller = TextEditingController(text: stamp.text);
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: DnColors.card,
        title: const Text('Ganti Angka / Teks'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: 'Contoh: 37.06'),
          onSubmitted: (value) => Navigator.of(ctx).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Pasang'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || text == null) return;
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      setState(() => _stamp = null);
      return;
    }
    setState(() {
      final wasEmpty = stamp.text.trim().isEmpty;
      stamp.text = trimmed;
      final box = _detectedBox;
      if (_autoNumber && box != null) {
        stamp.mono = true;
        if (wasEmpty) {
          stamp.centerX = box.center.dx.clamp(0.0, 1.0).toDouble();
          stamp.centerY = box.center.dy.clamp(0.0, 1.0).toDouble();
          stamp.heightFraction = (box.height * 0.86)
              .clamp(0.008, 0.15)
              .toDouble();
        }
      } else {
        // Angka murni default monospace; ukuran mengikuti area tanda.
        stamp.mono = RegExp(r'^[0-9.,:/\-\s]+$').hasMatch(trimmed);
        final size = _imageSize;
        if (size != null) {
          stamp.heightFraction = fitTextHeightFraction(
            stamp,
            size.width.round(),
            size.height.round(),
            _markBounds(),
          );
        }
      }
      _stamp = stamp;
    });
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
        _stamp = null;
        _autoNumber = false;
        if (_detectedText != null) {
          _originalText = _detectedText;
          _detectedBox = _markBounds();
        } else {
          _originalText = null;
        }
        _working = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _working = false);
      showDnSnackBar(context, 'Gagal menghapus: $e');
    }
  }

  /// Konfirmasi pratinjau: tempel teks pengganti (bila ada), lalu
  /// simpan (satu foto) atau kembalikan masker (mode template).
  Future<void> _confirm() async {
    if (widget.templateMode) {
      Navigator.of(context).pop<EraseMask>(_mask);
      return;
    }
    final base = _result;
    if (base == null) return;
    setState(() => _working = true);
    EraseResult result = base;
    final stamp = _stamp;
    final imageSize = _imageSize;
    try {
      if (stamp != null && !stamp.isEmpty && imageSize != null) {
        final w = imageSize.width, h = imageSize.height;
        final newNumber = normalizeNumberText(stamp.text);
        final box = _detectedBox;
        final originalText = _originalText;
        EraseResult? replaced;
        if (_autoNumber &&
            newNumber != null &&
            originalText != null &&
            box != null) {
          final fallbacks = <String, Uint8List>{};
          for (final ch in newNumber.split('').toSet()) {
            final png = await renderCharPng(stamp, ch);
            if (png != null) fallbacks[ch] = png;
          }
          _originalBytes ??= await File(widget.photo.path).readAsBytes();
          replaced = await EraseEngine.replaceNumberInIsolate(
            base: base,
            originalBytes: _originalBytes!,
            originalText: originalText,
            newText: newNumber,
            left: (box.left * w).round().clamp(0, w.round() - 1),
            top: (box.top * h).round().clamp(0, h.round() - 1),
            right: (box.right * w).round().clamp(1, w.round()),
            bottom: (box.bottom * h).round().clamp(1, h.round()),
            centerX: stamp.centerX * w,
            centerY: stamp.centerY * h,
            fallbackPngs: fallbacks,
          );
        }
        if (replaced != null) {
          result = replaced;
        } else {
          final rendered = await renderTextStampPng(
            stamp,
            w.round(),
            h.round(),
          );
          if (rendered == null) {
            throw StateError('Teks pengganti kosong');
          }
          final dstX = (stamp.centerX * w - rendered.width / 2).round();
          final dstY = (stamp.centerY * h - rendered.height / 2).round();
          result = await EraseEngine.addTextInIsolate(
            base,
            rendered.bytes,
            dstX,
            dstY,
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _working = false);
      showDnSnackBar(context, 'Gagal menempel teks: $e');
      return;
    }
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
        stamp != null && !stamp.isEmpty
            ? 'Angka/teks diganti — foto asli ada di tong sampah'
            : 'Tulisan dihapus — foto asli ada di tong sampah',
      );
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
