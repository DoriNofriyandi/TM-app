import 'dart:io';

import 'package:flutter/material.dart';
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
                                      style: const TextStyle(
                                          color: Colors.white,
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
                                      style: const TextStyle(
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
class NoteEditorScreen extends StatefulWidget {
  final NoteEntry? existing;
  const NoteEditorScreen({super.key, this.existing});

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleCtl;
  late final TextEditingController _bodyCtl;

  @override
  void initState() {
    super.initState();
    _titleCtl = TextEditingController(text: widget.existing?.title ?? '');
    _bodyCtl = TextEditingController(text: widget.existing?.body ?? '');
  }

  @override
  void dispose() {
    _titleCtl.dispose();
    _bodyCtl.dispose();
    super.dispose();
  }

  NoteEntry _current() => NoteEntry(
        id: widget.existing?.id,
        title: _titleCtl.text.trim(),
        body: _bodyCtl.text.trim(),
        updatedAt: DateTime.now().toIso8601String(),
      );

  bool get _isEmpty =>
      _titleCtl.text.trim().isEmpty && _bodyCtl.text.trim().isEmpty;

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
                    tooltip: 'Simpan sebagai berkas .txt',
                    icon: const Icon(Icons.share_outlined,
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
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600),
                decoration: const InputDecoration(
                  hintText: 'Judul',
                  border: InputBorder.none,
                ),
              ),
              const Divider(height: 1, color: TmColors.edge),
              Expanded(
                child: TextField(
                  controller: _bodyCtl,
                  expands: true,
                  maxLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'Tulis catatan…',
                    border: InputBorder.none,
                  ),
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
