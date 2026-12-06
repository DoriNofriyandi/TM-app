// Urutan foto per album DN Galery (mode "Susun").
//
// Foto di album biasanya tampil menurut tanggal terbaru dulu. Bila user
// menyusun sendiri (tahan & geser, atau "Ke awal"/"Ke akhir"), urutan
// pilihannya dicatat di file `photo_order.json` (penyimpanan privat
// aplikasi, sama seperti albums.json).
//
// Kunci urutan = nama file foto. Nama file unik di dalam satu album dan
// stabil: tidak berubah saat album diganti nama (tidak seperti path
// yang memuat nama folder), dan PhotoItem tidak membawa ID/content URI
// MediaStore — jadi nama adalah kunci yang tersedia dan cukup. Foto
// yang pindah album / dihapus dikeluarkan dari urutan album lamanya
// (di album baru tampil belum diatur, di akhir menurut tanggal);
// foto baru yang ditambahkan juga tampil di akhir menurut tanggal
// sampai user menyusunnya.
//
// File rusak/hilang = tidak ada urutan tersimpan, bukan error.
import 'dart:convert';
import 'dart:io';

import 'models.dart';
import 'vault_backend.dart';

class PhotoOrder {
  final File file;

  PhotoOrder(this.file);

  /// Baca semua urutan tersimpan: nama album -> daftar nama foto.
  /// File hilang/rusak = peta kosong.
  Future<Map<String, List<String>>> loadAll() async {
    if (!await file.exists()) return {};
    try {
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final out = <String, List<String>>{};
      for (final entry in decoded.entries) {
        final album = sanitizeAlbumName(entry.key);
        final keys = <String>[];
        final list = entry.value as List<dynamic>? ?? [];
        for (final key in list) {
          final name = key.toString();
          if (name.isNotEmpty && !keys.contains(name)) keys.add(name);
        }
        if (keys.isNotEmpty) out[album] = keys;
      }
      return out;
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveAll(Map<String, List<String>> all) async {
    final clean = <String, List<String>>{};
    for (final entry in all.entries) {
      final album = sanitizeAlbumName(entry.key);
      final keys = entry.value.where((k) => k.isNotEmpty).toSet().toList();
      if (keys.isNotEmpty) clean[album] = keys;
    }
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(clean));
  }

  /// Urutan tersimpan untuk satu album (kosong bila belum diatur).
  Future<List<String>> load(String album) async {
    final all = await loadAll();
    return all[sanitizeAlbumName(album)] ?? [];
  }

  /// Simpan urutan penuh satu album. Daftar kosong = hapus entrinya.
  Future<void> save(String album, List<String> keys) async {
    final all = await loadAll();
    final clean = sanitizeAlbumName(album);
    final unique = keys.where((k) => k.isNotEmpty).toSet().toList();
    if (unique.isEmpty) {
      all.remove(clean);
    } else {
      all[clean] = unique;
    }
    await _saveAll(all);
  }

  /// Simpan seluruh peta (dipakai saat membersihkan kunci basi).
  Future<void> saveAll(Map<String, List<String>> all) async {
    await _saveAll(all);
  }

  /// Album diganti nama: entrinya ikut ganti nama.
  Future<void> rename(String oldName, String newName) async {
    final all = await loadAll();
    final cleanOld = sanitizeAlbumName(oldName);
    final cleanNew = sanitizeAlbumName(newName);
    if (!all.containsKey(cleanOld) || cleanOld == cleanNew) return;
    final keys = all.remove(cleanOld)!;
    all.putIfAbsent(cleanNew, () => keys);
    await _saveAll(all);
  }

  /// Album dihapus: entrinya ikut hilang.
  Future<void> removeAlbum(String name) async {
    final all = await loadAll();
    if (all.remove(sanitizeAlbumName(name)) == null) return;
    await _saveAll(all);
  }

  /// Satu foto pindah album / dihapus: keluarkan dari urutan album lama.
  Future<void> removePhoto(String album, String photoName) async {
    final keys = await load(album);
    if (!keys.contains(photoName)) return;
    keys.remove(photoName);
    await save(album, keys);
  }

  /// Beberapa foto pindah album / dihapus sekaligus: keluarkan
  /// semuanya dari urutan album lama dalam satu kali baca+tulis file
  /// (bukan sekali per foto — penting untuk album 400 foto).
  Future<void> removePhotos(String album, List<String> photoNames) async {
    if (photoNames.isEmpty) return;
    final keys = await load(album);
    final drop = photoNames.toSet();
    final kept = keys.where((k) => !drop.contains(k)).toList();
    if (kept.length == keys.length) return;
    await save(album, kept);
  }

  /// Pindahkan satu foto (drag tunggal) atau satu blok foto (drag
  /// kelompok) ke posisi [newIndex].
  ///
  /// [names]: urutan tampil saat ini (nama foto).
  /// [block]: nama-nama yang bergerak bersama. Bila nama di [oldIndex]
  /// tidak ada di [block] (atau blok hanya berisi 1 foto), hanya foto
  /// itu yang pindah.
  ///
  /// [newIndex] memakai semantik onReorderItem ReorderableListView
  /// (material_ui, dipakai mode Susun): posisi sisip DALAM daftar
  /// setelah foto yang digeser dikeluarkan (removeAt(oldIndex) lalu
  /// insert(newIndex, foto)). Untuk drag kelompok, posisi itu
  /// dihitung terhadap daftar tanpa foto yang digeser saja (L') —
  /// anggota blok lain yang berada sebelum posisi itu tidak ada di
  /// daftar sisa, jadi dikurangkan dari target.
  /// Hasil: blok disisipkan sebagai satu kesatuan dengan urutan
  /// relatif yang sama; foto lain bergeser mengikuti.
  /// Mengembalikan daftar baru; daftar asal tidak diubah.
  static List<String> moveBlock(
    List<String> names,
    Set<String> block,
    int oldIndex,
    int newIndex,
  ) {
    if (names.isEmpty) return List.of(names);
    final dragged = names[oldIndex];
    if (!block.contains(dragged) || block.length <= 1) {
      // Drag tunggal.
      final out = List.of(names);
      out.removeAt(oldIndex);
      out.insert(newIndex.clamp(0, out.length), dragged);
      return out;
    }
    // Drag kelompok: blok = foto terpilih dalam urutan tampil.
    final blockInOrder = names.where(block.contains).toList();
    final rest = names.where((n) => !block.contains(n)).toList();
    var target = newIndex;
    for (var i = 0; i < names.length; i++) {
      if (i == oldIndex) continue;
      if (!block.contains(names[i])) continue;
      // Indeks anggota blok ini di L' (daftar tanpa foto yang digeser).
      final indexInL = i < oldIndex ? i : i - 1;
      if (indexInL < newIndex) target--;
    }
    target = target.clamp(0, rest.length);
    return [
      ...rest.sublist(0, target),
      ...blockInOrder,
      ...rest.sublist(target),
    ];
  }

  /// Terapkan urutan tersimpan ke daftar foto: foto yang ada di urutan
  /// tampil dulu sesuai urutan itu; foto yang tidak ada di urutan
  /// (baru ditambahkan / belum diatur) tampil di akhir menurut tanggal
  /// terbaru dulu. Kunci basi (foto sudah tidak ada) diabaikan.
  /// Mengembalikan daftar baru; daftar asal tidak diubah.
  static List<PhotoItem> apply(
    List<PhotoItem> photos,
    List<String> order,
  ) {
    if (order.isEmpty) return List.of(photos);
    final byName = <String, PhotoItem>{};
    for (final p in photos) {
      byName[p.name] = p;
    }
    final out = <PhotoItem>[];
    for (final key in order) {
      final p = byName.remove(key);
      if (p != null) out.add(p);
    }
    final rest = byName.values.toList()
      ..sort((a, b) => b.modified.compareTo(a.modified));
    out.addAll(rest);
    return out;
  }
}
