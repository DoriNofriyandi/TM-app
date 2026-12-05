import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

/// Direktori cache tile global — diisi di main() sebelum runApp.
late Directory dnTileDir;

/// Penyedia tile OSM dengan cache disk: bila tile sudah ada di cache,
/// dibaca dari file (peta offline); bila belum, diunduh lalu disimpan.
///
/// Struktur cache: `<dir>`/dn_tiles/{z}/{x}/{y}.png
class CachedTileProvider extends TileProvider {
  final Directory cacheDir;
  final String urlTemplate;

  CachedTileProvider({
    required this.cacheDir,
    this.urlTemplate = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  });

  File _tileFile(TileCoordinates c) => File(
        '${cacheDir.path}/${c.z}/${c.x}/${c.y}.png',
      );

  String _tileUrl(TileCoordinates c) => urlTemplate
      .replaceAll('{z}', c.z.toString())
      .replaceAll('{x}', c.x.toString())
      .replaceAll('{y}', c.y.toString());

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return _TileImageProvider(
      file: _tileFile(coordinates),
      url: _tileUrl(coordinates),
    );
  }

  /// Jumlah tile yang tersimpan di cache + ukuran total (byte).
  Future<(int, int)> cacheStats() async {
    var count = 0;
    var bytes = 0;
    if (!await cacheDir.exists()) return (0, 0);
    await for (final e in cacheDir.list(recursive: true)) {
      if (e is File) {
        count++;
        bytes += await e.length();
      }
    }
    return (count, bytes);
  }

  Future<void> clearCache() async {
    if (await cacheDir.exists()) {
      await cacheDir.delete(recursive: true);
    }
  }
}

class _TileImageProvider
    extends ImageProvider<_TileImageProvider> {
  final File file;
  final String url;

  const _TileImageProvider({required this.file, required this.url});

  @override
  ImageStreamCompleter loadImage(
    _TileImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, decode),
      scale: 1,
      debugLabel: url,
    );
  }

  Future<ui.Codec> _loadAsync(
    _TileImageProvider key,
    ImageDecoderCallback decode,
  ) async {
    try {
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        return await decode(
            await ui.ImmutableBuffer.fromUint8List(bytes));
      }
      final res = await http
          .get(Uri.parse(url),
              headers: {'User-Agent': 'DN Maps/2.0 (Android)'})
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        try {
          await file.parent.create(recursive: true);
          await file.writeAsBytes(res.bodyBytes);
        } catch (_) {
          // Gagal menyimpan cache — tetap tampilkan tile.
        }
        return await decode(
            await ui.ImmutableBuffer.fromUint8List(res.bodyBytes));
      }
      throw HttpException('Tile HTTP ${res.statusCode}');
    } catch (e) {
      // Tile gagal dimuat — flutter_map menampilkan tile kosong.
      return await decode(await ui.ImmutableBuffer.fromUint8List(
          Uint8List(0)));
    }
  }

  @override
  Future<_TileImageProvider> obtainKey(ImageConfiguration configuration) =>
      Future.value(this);

  @override
  bool operator ==(Object other) =>
      other is _TileImageProvider && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

/// Unduh tile OSM untuk satu area (peta offline).
class OfflineDownloader {
  static const int maxTiles = 4000;

  /// Hitung jumlah tile untuk [bounds] pada zoom [minZoom]..[maxZoom].
  static int countTiles(
    LatLngBounds bounds,
    int minZoom,
    int maxZoom,
  ) {
    var total = 0;
    for (var z = minZoom; z <= maxZoom; z++) {
      final nw = _toTile(bounds.northWest, z);
      final se = _toTile(bounds.southEast, z);
      final dx = (se.x - nw.x).abs() + 1;
      final dy = (se.y - nw.y).abs() + 1;
      total += dx * dy;
    }
    return total;
  }

  /// Unduh semua tile; [onProgress] dipanggil (selesai, total).
  static Future<int> downloadArea({
    required LatLngBounds bounds,
    required int minZoom,
    required int maxZoom,
    required Directory cacheDir,
    void Function(int done, int total)? onProgress,
  }) async {
    final jobs = <_TileJob>[];
    for (var z = minZoom; z <= maxZoom; z++) {
      final nw = _toTile(bounds.northWest, z);
      final se = _toTile(bounds.southEast, z);
      final x0 = math.min(nw.x, se.x);
      final x1 = math.max(nw.x, se.x);
      final y0 = math.min(nw.y, se.y);
      final y1 = math.max(nw.y, se.y);
      for (var x = x0; x <= x1; x++) {
        for (var y = y0; y <= y1; y++) {
          jobs.add(_TileJob(z, x, y));
        }
      }
    }
    if (jobs.length > maxTiles) {
      throw StateError(
        'Area terlalu besar (${jobs.length} tile, maks $maxTiles). '
        'Perkecil area atau zoom.',
      );
    }
    var done = 0;
    final client = http.Client();
    try {
      for (final job in jobs) {
        final file = File(
          '${cacheDir.path}/${job.z}/${job.x}/${job.y}.png',
        );
        if (!await file.exists()) {
          try {
            final res = await client
                .get(
                  Uri.parse(
                    'https://tile.openstreetmap.org/${job.z}/${job.x}/${job.y}.png',
                  ),
                  headers: {'User-Agent': 'DN Maps/2.0 (Android)'},
                )
                .timeout(const Duration(seconds: 15));
            if (res.statusCode == 200) {
              await file.parent.create(recursive: true);
              await file.writeAsBytes(res.bodyBytes);
            }
          } catch (_) {
            // Lewati tile yang gagal — lanjut ke berikutnya.
          }
        }
        done++;
        onProgress?.call(done, jobs.length);
      }
    } finally {
      client.close();
    }
    return done;
  }

  static math.Point<int> _toTile(LatLng p, int z) {
    final n = math.pow(2, z).toDouble();
    final x = ((p.longitude + 180) / 360 * n).floor();
    final latRad = p.latitude * math.pi / 180;
    final y = ((1 -
                math.log(math.tan(latRad) + 1 / math.cos(latRad)) /
                    math.pi) /
            2 *
            n).floor();
    return math.Point<int>(x, y);
  }
}

class _TileJob {
  final int z, x, y;
  const _TileJob(this.z, this.x, this.y);
}

/// Direktori cache tile (dibuat bila belum ada).
Future<Directory> tileCacheDir() async {
  final base = await getApplicationDocumentsDirectory();
  final dir = Directory('${base.path}/dn_tiles');
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir;
}
