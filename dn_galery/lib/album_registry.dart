// Registry album DN Galery: sumber kebenaran album kosong.
//
// MediaStore tidak mengenal folder sebelum ada foto di dalamnya, jadi
// nama album kosong dicatat di file `albums.json` (penyimpanan privat
// aplikasi, sama seperti trash.json). Daftar album = gabungan registry
// + discovery MediaStore + daftar folder SAF (lihat loadAlbums di
// MediaStoreVaultBackend).
//
// Konsekuensi yang disadari: kalau aplikasi di-uninstall, registry
// ikut hilang — album kosong (tanpa foto) ikut hilang. Album yang
// sudah berisi foto selalu kembali lewat discovery MediaStore.
// File rusak/hilang = registry kosong, bukan error.
import 'dart:convert';
import 'dart:io';

import 'vault_backend.dart';

class AlbumRegistry {
  final File file;

  AlbumRegistry(this.file);

  /// Baca nama album yang tercatat. File hilang/rusak = daftar kosong.
  Future<List<String>> load() async {
    if (!await file.exists()) return [];
    try {
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return [];
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final names = decoded['albums'] as List<dynamic>? ?? [];
      final out = <String>{};
      for (final entry in names) {
        final clean = sanitizeAlbumName(entry.toString());
        if (clean != '.trash') out.add(clean);
      }
      return out.toList()..sort();
    } catch (_) {
      return [];
    }
  }

  Future<void> _save(List<String> names) async {
    final unique = names.map(sanitizeAlbumName).toSet().toList()..sort();
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode({'albums': unique}));
  }

  /// Catat album baru. Tidak pernah gagal karena .nomedia — ini hanya
  /// tulis file lokal.
  Future<void> add(String name) async {
    final names = await load();
    final clean = sanitizeAlbumName(name);
    if (names.contains(clean)) return;
    names.add(clean);
    await _save(names);
  }

  Future<void> addAll(Iterable<String> names) async {
    final current = await load();
    var changed = false;
    for (final name in names) {
      final clean = sanitizeAlbumName(name);
      if (!current.contains(clean)) {
        current.add(clean);
        changed = true;
      }
    }
    if (changed) await _save(current);
  }

  /// Gabungkan nama-nama yang ditemukan MediaStore/SAF ke registry
  /// (dipanggil tiap refresh) supaya folder berisi foto selalu
  /// tercatat — walau registry sempat hilang.
  Future<void> merge(Iterable<String> discovered) async {
    await addAll(discovered);
  }

  Future<void> rename(String oldName, String newName) async {
    final names = await load();
    final cleanOld = sanitizeAlbumName(oldName);
    final cleanNew = sanitizeAlbumName(newName);
    if (!names.contains(cleanOld)) return;
    if (cleanOld == cleanNew) return;
    names.remove(cleanOld);
    if (!names.contains(cleanNew)) names.add(cleanNew);
    await _save(names);
  }

  Future<void> remove(String name) async {
    final names = await load();
    final clean = sanitizeAlbumName(name);
    if (!names.contains(clean)) return;
    names.remove(clean);
    await _save(names);
  }
}
