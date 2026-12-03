import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../db.dart';
import '../models.dart';
import '../theme.dart';

/// Dialog konfirmasi hapus catatan (Revisi AG) — pola sama dengan
/// dialog hapus lain di aplikasi ini: Batal berupa tombol teks,
/// Hapus merah. Mengembalikan true HANYA bila user menekan Hapus.
Future<bool> confirmDeleteNoteDialog(BuildContext context, NoteEntry n) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus catatan ini?'),
      content: Text(
        "Catatan '${n.displayTitle}' akan dihapus. "
        'Tindakan ini tidak bisa dibatalkan.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Latar yang tersingkap saat baris catatan digeser ke kiri
/// (Revisi AG) — pola yang sama dengan layar lain.
class _NoteDeleteBackground extends StatelessWidget {
  const _NoteDeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.redAccent,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 22),
      child: const Icon(Icons.delete, color: Colors.white),
    );
  }
}

/// Menu Catatan (Revisi AG — keputusan user 2026-12-03): daftar
/// catatan kecil dengan tampilan simple dan ikon kecil. Ketuk
/// baris untuk mengubah, geser kiri untuk menghapus, tombol +
/// kecil di kanan bawah untuk catatan baru.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<NoteEntry> _notes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final notes = await AppDb.notes();
    if (!mounted) return;
    setState(() {
      _notes = notes;
      _loading = false;
    });
  }

  Future<void> _openEditor([NoteEntry? existing]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorScreen(existing: existing)),
    );
    if (changed == true) _load();
  }

  Future<void> _deleteNote(NoteEntry n) async {
    setState(() => _notes.removeWhere((x) => x.id == n.id));
    if (n.id != null) await AppDb.deleteNote(n.id!);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.small(
        onPressed: () => _openEditor(),
        tooltip: 'Catatan baru',
        child: const Icon(Icons.add, size: 20),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScreenTitle('Catatan'),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _notes.isEmpty
                        ? const EmptyState(
                            icon: Icons.note_alt_outlined,
                            title: 'Belum ada catatan',
                            message:
                                'Ketuk tombol + untuk menulis catatan '
                                'kecil.',
                          )
                        : ListView.builder(
                            itemCount: _notes.length,
                            itemBuilder: (ctx, i) {
                              final n = _notes[i];
                              final preview = n.preview;
                              return Dismissible(
                                key: ValueKey('note-${n.id}'),
                                direction: DismissDirection.endToStart,
                                background: const _NoteDeleteBackground(),
                                confirmDismiss: (_) =>
                                    confirmDeleteNoteDialog(context, n),
                                onDismissed: (_) => _deleteNote(n),
                                child: Card(
                                  margin:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: ListTile(
                                    dense: true,
                                    title: Text(
                                      n.displayTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          color: TmColors.text,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15),
                                    ),
                                    subtitle: Text(
                                      preview.isEmpty
                                          ? formatUpdatedAt(n.updatedAt)
                                          : '${formatUpdatedAt(n.updatedAt)} • '
                                              '$preview',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          color: TmColors.textDim,
                                          fontSize: 12),
                                    ),
                                    onTap: () => _openEditor(n),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Editor catatan (Revisi AG): judul + isi, tombol Simpan,
/// simpan sebagai berkas .txt ke HP lewat share sheet, dan
/// hapus (hanya saat mengubah catatan yang sudah ada). Semua
/// ikon kecil sesuai permintaan user.
///
/// Revisi AJ: isi diedit per baris — bilah format Teks /
/// Ceklis / Nomor menambah baris sejenis; baris ceklis punya
/// kotak centang dan yang tercentang tampil dicoret; baris
/// bernomor mendapat nomor urut otomatis. Isi tersimpan tetap
/// teks biasa berpenanda (lihat parseNoteBody di models.dart).
class NoteEditorScreen extends StatefulWidget {
  final NoteEntry? existing;
  const NoteEditorScreen({super.key, this.existing});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

/// Satu baris editor catatan (Revisi AJ): jenis baris + status
/// centang + pengendali teks/fokus miliknya sendiri.
class _NoteLine {
  final NoteLineType type;
  bool done;
  final TextEditingController ctl;
  final FocusNode focus;

  _NoteLine(this.type, String text, {this.done = false})
      : ctl = TextEditingController(text: text),
        focus = FocusNode();

  void dispose() {
    ctl.dispose();
    focus.dispose();
  }
}

/// Gaya tampilan SELURUH isi catatan (Revisi AT — permintaan
/// user 2026-12-03): bebas (satu teks utuh), ceklis (semua
/// baris jadi daftar centang), atau nomor (semua baris jadi
/// daftar bernomor). Menggantikan tombol tambah-baris per
/// jenis Revisi AJ dan tombol Bebas/Mode Baris Revisi AN.
enum _NoteStyle { bebas, ceklis, nomor }

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleCtl;
  late List<_NoteLine> _lines;

  /// Gaya berjalan editor (Revisi AT). Pada gaya bebas, isi
  /// diedit sebagai SATU kolom teks utuh lewat [_freeCtl] —
  /// tempelan banyak baris dari aplikasi lain (mis. WhatsApp)
  /// masuk apa adanya; kolom baris tunggal membuang karakter
  /// baris-baru pada sebagian papan ketik Android (pelajaran
  /// Revisi AN). Beralih ke ceklis/nomor mengubah SEMUA baris
  /// menjadi gaya itu lengkap dengan fungsinya.
  late _NoteStyle _style;
  final TextEditingController _freeCtl = TextEditingController();

  /// Gaya awal dari isi catatan yang dibuka: seragam ceklis →
  /// ceklis, seragam bernomor → nomor, selain itu bebas.
  static _NoteStyle _initialStyle(String body) {
    final parsed = parseNoteBody(body);
    if (parsed.every((l) => l.type == NoteLineType.check)) {
      return _NoteStyle.ceklis;
    }
    if (parsed.every((l) => l.type == NoteLineType.number)) {
      return _NoteStyle.nomor;
    }
    return _NoteStyle.bebas;
  }

  @override
  void initState() {
    super.initState();
    _titleCtl = TextEditingController(text: widget.existing?.title ?? '');
    _style = _initialStyle(widget.existing?.body ?? '');
    _freeCtl.text = widget.existing?.body ?? '';
    _lines = [
      for (final d in parseNoteBody(widget.existing?.body ?? ''))
        _NoteLine(d.type, d.text, done: d.done),
    ];
  }

  @override
  void dispose() {
    _titleCtl.dispose();
    _freeCtl.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  /// Beralih gaya seluruh catatan (Revisi AT): isi tidak
  /// berubah — hanya gaya + fungsinya. Dari bebas, teks diurai
  /// menjadi baris-baris (penanda [x]/[ ] dan "N. " dikenali);
  /// ke bebas, baris dirangkai kembali menjadi teks utuh.
  /// Status centang baris dipertahankan bolak-balik.
  void _switchStyle(_NoteStyle next) {
    if (next == _style) return;
    if (next == _NoteStyle.bebas) {
      _freeCtl.text = _bodyText();
      setState(() => _style = next);
      return;
    }
    if (_style == _NoteStyle.bebas) {
      final parsed = parseNoteBody(_freeCtl.text);
      for (final l in _lines) {
        l.dispose();
      }
      _lines = [
        for (final d in parsed) _NoteLine(d.type, d.text, done: d.done),
      ];
    }
    final target = next == _NoteStyle.ceklis
        ? NoteLineType.check
        : NoteLineType.number;
    final rebuilt = [
      for (final l in _lines) _NoteLine(target, l.ctl.text, done: l.done),
    ];
    for (final l in _lines) {
      l.dispose();
    }
    setState(() {
      _lines = rebuilt;
      _style = next;
    });
  }

  /// Isi catatan dalam format tersimpan: pada gaya baris
  /// (ceklis/nomor) baris editor dirangkai kembali dengan
  /// penanda ceklis dan nomor urut yang ditulis ulang rapi;
  /// pada gaya bebas teksnya disimpan apa adanya.
  String _bodyText() => _style == _NoteStyle.bebas
      ? _freeCtl.text.trim()
      : serializeNoteBody([
          for (final l in _lines)
            NoteLineData(l.type, l.ctl.text.trimRight(), done: l.done),
        ]).trim();

  NoteEntry _current() => NoteEntry(
        id: widget.existing?.id,
        title: _titleCtl.text.trim(),
        body: _bodyText(),
        updatedAt: DateTime.now().toIso8601String(),
      );

  bool get _isEmpty =>
      _titleCtl.text.trim().isEmpty && _bodyText().isEmpty;

  /// Simpan ke tabel notes. Catatan yang benar-benar kosong
  /// tidak ditulis — layar langsung ditutup.
  Future<void> _save() async {
    if (_isEmpty) {
      Navigator.pop(context, false);
      return;
    }
    final n = _current();
    if (n.id == null) {
      await AppDb.insertNote(n);
    } else {
      await AppDb.updateNote(n);
    }
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  /// Salin seluruh catatan ke clipboard (Revisi AT —
  /// permintaan user 2026-12-03: "semua hasilnya bisa di
  /// salin"): judul + isi dalam bentuk teks gaya berjalan
  /// (ceklis → baris [x]/[ ], nomor → "1. …", bebas → apa
  /// adanya), siap ditempel di aplikasi mana pun.
  Future<void> _copy() async {
    if (_isEmpty) {
      showTmSnackBar(context, 'Catatan masih kosong.');
      return;
    }
    await Clipboard.setData(
        ClipboardData(text: noteExportText(_current())));
    if (!mounted) return;
    showTmSnackBar(context, 'Catatan tersalin — tinggal tempel.');
  }

  /// Simpan catatan sebagai berkas .txt di HP (Revisi AG):
  /// tulis ke folder sementara lalu buka share sheet Android —
  /// user memilih sendiri tujuannya (Files/Drive/WhatsApp).
  /// Pola sama dengan Bagikan template (Revisi T).
  Future<void> _share() async {
    if (_isEmpty) {
      showTmSnackBar(context, 'Catatan masih kosong.');
      return;
    }
    final n = _current();
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${noteExportFileName(n)}');
      await file.writeAsString(noteExportText(n));
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path)],
        subject: 'Catatan TM — ${n.displayTitle}',
        text: 'Catatan TM "${n.displayTitle}".',
      ));
    } catch (e) {
      if (!mounted) return;
      showTmSnackBar(context, 'Gagal menyimpan berkas catatan: $e');
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || existing.id == null) return;
    final ok = await confirmDeleteNoteDialog(context, existing);
    if (!ok) return;
    await AppDb.deleteNote(existing.id!);
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  /// Tambah baris jenis tertentu (Revisi AJ): tanpa posisi =
  /// di akhir; dengan posisi = tepat sesudah baris itu (dipakai
  /// tombol Enter). Baris baru langsung difokuskan.
  void _addLine(NoteLineType type, {int? after}) {
    final line = _NoteLine(type, '');
    setState(() {
      if (after == null || after >= _lines.length - 1) {
        _lines.add(line);
      } else {
        _lines.insert(after + 1, line);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) line.focus.requestFocus();
    });
  }

  /// Hapus satu baris (Revisi AJ); bila tinggal satu baris,
  /// isinya dikosongkan saja agar editor tidak pernah kosong.
  void _removeLine(int i) {
    if (_lines.length == 1) {
      _lines[i].ctl.clear();
      setState(() => _lines[i].done = false);
      return;
    }
    final removed = _lines[i];
    setState(() => _lines.removeAt(i));
    removed.dispose();
  }

  /// Tempelan multi-baris dipecah menjadi baris-baris sejenis
  /// (Revisi AJ), mengikuti baris pertamanya.
  void _handleNewlines(int i) {
    final line = _lines[i];
    final v = line.ctl.text;
    if (!v.contains('\n')) return;
    final parts = v.split('\n');
    line.ctl.text = parts.first;
    line.ctl.selection =
        TextSelection.collapsed(offset: line.ctl.text.length);
    var at = i;
    for (final p in parts.skip(1)) {
      at++;
      _lines.insert(at, _NoteLine(line.type, p));
    }
    setState(() {});
    if (at > i) _lines[i + 1].focus.requestFocus();
  }

  /// Nomor urut baris daftar bernomor pada posisi i (Revisi
  /// AJ): dihitung dari awal kelompok berurutannya.
  int _numberFor(int i) {
    var n = 0;
    for (var j = 0; j <= i; j++) {
      n = _lines[j].type == NoteLineType.number ? n + 1 : 0;
    }
    return n;
  }

  /// Satu baris editor (Revisi AJ): kotak centang untuk baris
  /// ceklis (yang tercentang tampil dicoret + redup), nomor
  /// urut untuk baris bernomor, kolom teks satu baris, dan
  /// tombol × kecil untuk menghapus baris.
  Widget _lineRow(int i) {
    final line = _lines[i];
    final checked = line.type == NoteLineType.check && line.done;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 40,
          child: switch (line.type) {
            NoteLineType.check => Checkbox(
                value: line.done,
                onChanged: (v) => setState(() => line.done = v ?? false),
              ),
            NoteLineType.number => Text(
                '${_numberFor(i)}.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: TmColors.textDim,
                    fontSize: 14,
                    fontWeight: FontWeight.w600),
              ),
            NoteLineType.text => const SizedBox.shrink(),
          },
        ),
        Expanded(
          child: TextField(
            controller: line.ctl,
            focusNode: line.focus,
            maxLines: 1,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _addLine(line.type, after: i),
            onChanged: (_) => _handleNewlines(i),
            style: TextStyle(
              color: checked ? TmColors.textDim : TmColors.text,
              fontSize: 14,
              decoration: checked ? TextDecoration.lineThrough : null,
            ),
            decoration: InputDecoration(
              hintText: i == 0 ? 'Tulis catatan…' : null,
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
        IconButton(
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          tooltip: 'Hapus baris',
          icon: Icon(Icons.close, color: TmColors.textFaint),
          onPressed: () => _removeLine(i),
        ),
      ],
    );
  }

  /// Satu tombol gaya pada bilah gaya editor (Revisi AT).
  Widget _styleChip(String label, IconData icon, _NoteStyle s) =>
      Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ChoiceChip(
          avatar: Icon(icon, size: 16),
          label: Text(label),
          selected: _style == s,
          onSelected: (_) => _switchStyle(s),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final isNew = widget.existing == null;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenTitle(isNew ? 'Catatan Baru' : 'Ubah Catatan'),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    iconSize: 20,
                    tooltip: 'Salin catatan',
                    icon: Icon(Icons.content_copy,
                        color: TmColors.textDim),
                    onPressed: _copy,
                  ),
                  IconButton(
                    iconSize: 20,
                    tooltip: 'Simpan sebagai berkas .txt',
                    icon: Icon(Icons.share_outlined,
                        color: TmColors.textDim),
                    onPressed: _share,
                  ),
                  if (!isNew)
                    IconButton(
                      iconSize: 20,
                      tooltip: 'Hapus catatan',
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.redAccent),
                      onPressed: _delete,
                    ),
                ],
              ),
              TextField(
                controller: _titleCtl,
                style: TextStyle(
                    color: TmColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w600),
                decoration: const InputDecoration(
                  hintText: 'Judul',
                  border: InputBorder.none,
                ),
              ),
              Divider(height: 1, color: TmColors.edge),
              // Bilah gaya (Revisi AT): tiga mode untuk SELURUH
              // catatan — Bebas (satu teks utuh; tombol "Teks"
              // lama dihilangkan, digantikan Bebas), Ceklis
              // (semua baris jadi daftar centang), Nomor (semua
              // baris jadi daftar bernomor). Beralih mode
              // mengubah semua baris sekaligus.
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    _styleChip(
                        'Bebas', Icons.subject, _NoteStyle.bebas),
                    _styleChip('Ceklis', Icons.check_box_outlined,
                        _NoteStyle.ceklis),
                    _styleChip('Nomor', Icons.format_list_numbered,
                        _NoteStyle.nomor),
                  ],
                ),
              ),
              Expanded(
                child: _style == _NoteStyle.bebas
                    ? TextField(
                        controller: _freeCtl,
                        maxLines: null,
                        expands: true,
                        keyboardType: TextInputType.multiline,
                        textAlignVertical: TextAlignVertical.top,
                        style: TextStyle(
                            color: TmColors.text, fontSize: 14, height: 1.5),
                        decoration: const InputDecoration(
                          hintText: 'Tulis atau tempel teks di sini…',
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      )
                    : ListView(
                        children: [
                          for (var i = 0; i < _lines.length; i++)
                            _lineRow(i),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: FilledButton(
                  onPressed: _save,
                  child: const Text('Simpan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
