import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../db.dart';
import '../models.dart';
import '../receipt.dart';
import '../template_share.dart';
import '../theme.dart';

/// Template Struk — daftar template bernama (spesifikasi §11).
class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  List<ReceiptTemplate> _templates = [];
  bool _loading = true;
  bool _ocrBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final templates = await AppDb.templates();
    if (!mounted) return;
    setState(() {
      _templates = templates;
      _loading = false;
    });
  }

  Future<void> _openEditor([ReceiptTemplate? existing]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TemplateEditorScreen(existing: existing),
      ),
    );
    if (saved == true) _load();
  }

  /// Bagikan template (Revisi T): ekspor ke berkas JSON lalu buka
  /// share sheet Android. Berkas ditulis ke folder sementara;
  /// share_plus sudah terbundel (tanpa unduhan runtime).
  Future<void> _share(ReceiptTemplate t) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${templateShareFileName(t.name)}');
      await file.writeAsString(encodeTemplateShare(t));
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path)],
        subject: 'Template Struk TM — ${t.name}',
        text: 'Template struk TM "${t.name}". '
            'Impor lewat menu Template Struk → Import Template.',
      ));
    } catch (e) {
      if (!mounted) return;
      showTmSnackBar(context, 'Gagal membagikan template: $e');
    }
  }

  /// Impor template (Revisi T): pilih berkas .json hasil Bagikan
  /// (atau .txt polos), validasi, simpan sebagai template BARU.
  Future<void> _import() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json', 'txt'],
    );
    if (picked.isEmpty) return;
    final f = picked.first;
    try {
      final bytes = await f.readAsBytes();
      final parsed =
          decodeTemplateFile(fileName: f.name, text: utf8.decode(bytes));
      final existing = await AppDb.templates();
      final name =
          uniqueTemplateName(parsed.name, existing.map((e) => e.name));
      await AppDb.saveTemplate(ReceiptTemplate(
        name: name,
        content: parsed.content,
        isDefault: false,
      ));
      if (!mounted) return;
      showTmSnackBar(context, 'Template "$name" berhasil diimpor.');
      _load();
    } on FormatException catch (e) {
      if (!mounted) return;
      showTmSnackBar(context, 'Gagal mengimpor template: ${e.message}');
    } catch (e) {
      if (!mounted) return;
      showTmSnackBar(context, 'Gagal mengimpor template: $e');
    }
  }

  /// Buat template dari foto struk: OCR lokal (ML Kit) menjadi saran teks.
  Future<void> _fromPhoto() async {
    final picked =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => _ocrBusy = true);
    String text;
    try {
      final recognizer = TextRecognizer();
      final result =
          await recognizer.processImage(InputImage.fromFilePath(picked.path));
      text = result.text;
      await recognizer.close();
    } catch (e) {
      if (!mounted) return;
      setState(() => _ocrBusy = false);
      showTmSnackBar(context, 'Gagal membaca foto: $e');
      return;
    }
    if (!mounted) return;
    setState(() => _ocrBusy = false);
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TemplateEditorScreen(initialContent: text),
      ),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ScreenTitle('Template Struk'),
              PillButton(
                label: 'Buat Template dari Foto',
                icon: Icons.camera_alt,
                busy: _ocrBusy,
                onPressed: _fromPhoto,
              ),
              const SizedBox(height: 10),
              OutlinePillButton(
                label: 'Buat Template Manual',
                onPressed: () => _openEditor(),
              ),
              const SizedBox(height: 10),
              OutlinePillButton(
                label: 'Import Template',
                icon: Icons.file_download_outlined,
                onPressed: _import,
              ),
              const SizedBox(height: 14),
              const InfoCard(
                'Hasil OCR hanya saran teks; koreksi dulu sebelum disimpan. '
                'Foto tidak diunggah ke server.',
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _templates.isEmpty
                        ? const EmptyState(
                            icon: Icons.description_outlined,
                            title: 'Belum ada template.',
                            message:
                                'Buat dari foto struk atau tulis manual.',
                          )
                        : ListView.builder(
                            itemCount: _templates.length,
                            itemBuilder: (ctx, i) {
                              final t = _templates[i];
                              return Card(
                                margin:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: ListTile(
                                  leading: const Icon(Icons.receipt_long,
                                      color: TmColors.accent),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(t.name,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight:
                                                    FontWeight.w600)),
                                      ),
                                      if (t.isDefault)
                                        const Chip(
                                          label: Text('Default',
                                              style:
                                                  TextStyle(fontSize: 11)),
                                          visualDensity:
                                              VisualDensity.compact,
                                        ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    t.content.split('\n').first,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: TmColors.textDim),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                            Icons.share_outlined,
                                            color: TmColors.textDim),
                                        tooltip: 'Bagikan template',
                                        onPressed: () => _share(t),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                            Icons.delete_outline,
                                            color: TmColors.textDim),
                                        onPressed: () async {
                                          await AppDb.deleteTemplate(t.id!);
                                          _load();
                                        },
                                      ),
                                    ],
                                  ),
                                  onTap: () => _openEditor(t),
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

/// Editor template (spesifikasi §12): nama, sakelar default, isi monospace,
/// chip placeholder (9 lama + revisi 4 "Jam dokumen"), pratinjau 58/80.
class TemplateEditorScreen extends StatefulWidget {
  final ReceiptTemplate? existing;
  final String? initialContent;
  const TemplateEditorScreen({super.key, this.existing, this.initialContent});

  @override
  State<TemplateEditorScreen> createState() => _TemplateEditorScreenState();
}

class _TemplateEditorScreenState extends State<TemplateEditorScreen> {
  late final TextEditingController _name;
  late final TextEditingController _content;
  bool _isDefault = true;
  int _paper = 58;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _content = TextEditingController(
        text: e?.content ?? widget.initialContent ?? kDefaultTemplate);
    _isDefault = e?.isDefault ?? true;
    _content.addListener(() => setState(() {}));
  }

  void _insert(String placeholder) {
    final sel = _content.selection;
    final text = _content.text;
    final start = sel.start < 0 ? text.length : sel.start;
    final end = sel.end < 0 ? text.length : sel.end;
    _content.text = text.replaceRange(start, end, placeholder);
    _content.selection =
        TextSelection.collapsed(offset: start + placeholder.length);
  }

  Future<void> _save() async {
    await AppDb.saveTemplate(ReceiptTemplate(
      id: widget.existing?.id,
      name: _name.text.trim().isEmpty
          ? 'Template Struk'
          : _name.text.trim(),
      content: _content.text,
      isDefault: _isDefault,
    ));
    if (!mounted) return;
    showTmSnackBar(context, 'Template disimpan.');
    Navigator.pop(context, true);
  }

  String get _preview {
    const sample = Customer(
      idpel: '001234567890',
      name: 'Contoh Pelanggan',
      tariff: 'R1',
      powerVa: 1300,
    );
    // Revisi G: pratinjau memakai tanggal/jam SAAT INI juga (renderReceipt
    // bawaan DateTime.now()) agar yang dilihat user = yang tercetak.
    return renderReceipt(
      template: _content.text,
      customer: sample,
      bill: null,
      periodOverride: '2026-11',
      amountOverride: 100000,
      adminFee: 2500,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            ScreenTitle(
                widget.existing == null ? 'Template Baru' : 'Ubah Template'),
            TextField(
              controller: _name,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Nama template',
                hintText: 'Contoh: Struk PLN 58 mm',
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Jadikan template default',
                  style: TextStyle(color: Colors.white)),
              subtitle: const Text(
                'Template default dipakai untuk rincian tagihan baru.',
                style: TextStyle(color: TmColors.textDim),
              ),
              value: _isDefault,
              activeColor: TmColors.accent,
              contentPadding: EdgeInsets.zero,
              onChanged: (v) => setState(() => _isDefault = v),
            ),
            const SizedBox(height: 8),
            const Text('Isi template',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
            const SizedBox(height: 8),
            TextField(
              controller: _content,
              maxLines: 14,
              style: const TextStyle(
                  fontFamily: 'monospace', fontSize: 12.5, color: Colors.white),
              decoration: const InputDecoration(
                helperText:
                    'Gunakan {{placeholder}} untuk nilai otomatis.',
              ),
            ),
            const SizedBox(height: 10),
            // Revisi H: chip placeholder kecil dan rapi — padding kecil,
            // teks 12.5px, jarak rapat konsisten; tetap mudah ditekan.
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final p in kPlaceholders)
                  ActionChip(
                    label: Text(p['label']!),
                    backgroundColor: TmColors.card,
                    labelStyle:
                        const TextStyle(color: Colors.white, fontSize: 12.5),
                    labelPadding:
                        const EdgeInsets.symmetric(horizontal: 5),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 3, vertical: 0),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    side: const BorderSide(color: Color(0xFF2A3D66)),
                    onPressed: () => _insert(p['value']!),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            PaperWidthToggle(
              value: _paper,
              onChanged: (v) => setState(() => _paper = v),
            ),
            const SizedBox(height: 12),
            Center(child: ReceiptPaper(text: _preview, widthMm: _paper)),
            const SizedBox(height: 20),
            PillButton(label: 'Simpan Template', onPressed: _save),
            const SizedBox(height: 10),
            OutlinePillButton(
              label: 'Kembali',
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
