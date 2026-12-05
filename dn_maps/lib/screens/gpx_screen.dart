import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../geo.dart';
import '../gpx.dart';
import '../mock_engine.dart';
import '../theme.dart';
import '../widgets.dart';

/// GPX — impor file, ekspor rute, dan rekam rute asli (GPS nyata).
class GpxScreen extends StatefulWidget {
  final MovementEngine engine;
  const GpxScreen({super.key, required this.engine});

  @override
  State<GpxScreen> createState() => _GpxScreenState();
}

class _GpxScreenState extends State<GpxScreen> {
  GpxTrack? _imported;
  GpxTrack? _recorded;
  bool _busy = false;

  MovementEngine get _engine => widget.engine;

  Future<void> _import() async {
    setState(() => _busy = true);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['gpx'],
      );
      if (files.isEmpty) return;
      final file = files.single;
      final String text;
      if (file.path != null) {
        text = await File(file.path!).readAsString();
      } else {
        text = utf8.decode(await file.readAsBytes());
      }
      final track = parseGpx(text);
      if (!mounted) return;
      setState(() => _imported = track);
      showDnSnackBar(
        context,
        'GPX dimuat: ${track.points.length} titik, '
        '${formatDistance(gpxLengthMeters(track), _engine.settings.distanceUnit)}.',
      );
    } on FormatException catch (e) {
      if (mounted) showDnSnackBar(context, 'GPX tidak valid: ${e.message}');
    } catch (_) {
      if (mounted) showDnSnackBar(context, 'Gagal membuka file GPX.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _playTrack(GpxTrack track) async {
    final points = track.points.map((p) => p.latLng).toList();
    final route = interpolateRoute(points, 10);
    setState(() => _busy = true);
    final ok = await _engine.startRoute(route, multi: true);
    setState(() => _busy = false);
    if (!mounted) return;
    showDnSnackBar(
      context,
      ok
          ? 'Memutar rute "${track.name.isEmpty ? 'GPX' : track.name}".'
          : 'Gagal memulai — periksa mock location app.',
    );
  }

  Future<void> _toggleRecording() async {
    if (_engine.state == EngineState.recording) {
      final track = await _engine.stopRecording();
      setState(() => _recorded = track);
      if (!mounted) return;
      showDnSnackBar(
        context,
        track == null
            ? 'Rekaman terlalu pendek (butuh minimal 2 titik).'
            : 'Rekaman selesai: ${track.points.length} titik.',
      );
      return;
    }
    final ok = await _engine.startRecording();
    if (!mounted) return;
    if (ok) {
      setState(() {});
      showDnSnackBar(context, 'Merekam rute asli… jalanlah seperti biasa.');
    } else {
      showDnSnackBar(context, 'Gagal merekam — periksa izin lokasi.');
    }
  }

  Future<void> _shareTrack(GpxTrack track) async {
    setState(() => _busy = true);
    try {
      final dir = await getTemporaryDirectory();
      final name =
          'dn-maps-${track.name.isEmpty ? 'rute' : track.name.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}.gpx';
      final file = File('${dir.path}/$name');
      await file.writeAsString(buildGpx(track));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, name: name)],
          text: 'Rute GPX dari DN Maps',
        ),
      );
    } catch (_) {
      if (mounted) showDnSnackBar(context, 'Gagal membagikan GPX.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final recording = _engine.state == EngineState.recording;
    final currentRoute = _engine.currentRoute;

    return Scaffold(
      appBar: AppBar(title: const Text('GPX — Impor, Ekspor & Rekam')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('Rekam Rute Asli'),
          InfoBox(
            recording
                ? 'Merekam… ${_engine.recordedCount} titik. '
                    'Tap Berhenti Rekam untuk menyimpan.'
                : 'Rekam perjalanan nyata (GPS asli) lalu putar ulang '
                    'sebagai lokasi palsu, atau bagikan sebagai file GPX.',
          ),
          const SizedBox(height: 10),
          BoxButton(
            label: recording ? 'Berhenti Rekam' : 'Mulai Rekam Rute Asli',
            icon: recording ? Icons.stop : Icons.fiber_manual_record,
            danger: recording,
            onPressed: _toggleRecording,
          ),
          if (_recorded != null) ...[
            const SizedBox(height: 10),
            _trackCard(
              _recorded!,
              onPlay: () => _playTrack(_recorded!),
              onShare: _shareTrack,
            ),
          ],
          const SectionTitle('Impor GPX'),
          BoxButton(
            label: 'Pilih File GPX',
            icon: Icons.file_upload,
            outline: true,
            busy: _busy,
            onPressed: _busy ? null : _import,
          ),
          if (_imported != null) ...[
            const SizedBox(height: 10),
            _trackCard(
              _imported!,
              onPlay: () => _playTrack(_imported!),
              onShare: _shareTrack,
            ),
          ],
          const SectionTitle('Ekspor Rute Saat Ini'),
          if (currentRoute.length >= 2)
            _trackCard(
              GpxTrack(
                name: 'Rute DN Maps',
                points: currentRoute
                    .map(
                      (p) => GpxPoint(
                        lat: p.latitude,
                        lng: p.longitude,
                        time: DateTime.now(),
                      ),
                    )
                    .toList(),
              ),
              onPlay: null,
              onShare: (track) => _shareTrack(track),
            )
          else
            const InfoBox(
              'Tidak ada rute aktif. Mulai navigasi atau rute '
              'multi-titik dulu, lalu ekspor di sini.',
            ),
        ],
      ),
    );
  }

  Widget _trackCard(
    GpxTrack track, {
    required VoidCallback? onPlay,
    required void Function(GpxTrack track) onShare,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              track.name.isEmpty ? 'Tanpa nama' : track.name,
              style: TextStyle(
                color: DnColors.text,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${track.points.length} titik • '
              '${formatDistance(gpxLengthMeters(track), _engine.settings.distanceUnit)}',
              style: TextStyle(color: DnColors.textDim),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (onPlay != null)
                  Expanded(
                    child: BoxButton(
                      label: 'Putar Rute',
                      icon: Icons.play_arrow,
                      busy: _busy,
                      onPressed: _busy ? null : onPlay,
                    ),
                  ),
                if (onPlay != null) const SizedBox(width: 10),
                Expanded(
                  child: BoxButton(
                    label: 'Bagikan GPX',
                    icon: Icons.share,
                    outline: true,
                    busy: _busy,
                    onPressed: _busy ? null : () => onShare(track),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
