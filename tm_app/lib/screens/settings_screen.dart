import 'package:flutter/material.dart';

import '../db.dart';
import '../receipt.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _template = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _template.text =
        await AppDb.getSetting('receipt_template') ?? kDefaultTemplate;
    if (mounted) setState(() => _loading = false);
  }

  void _insert(String placeholder) {
    final sel = _template.selection;
    final text = _template.text;
    final start = sel.start < 0 ? text.length : sel.start;
    final end = sel.end < 0 ? text.length : sel.end;
    _template.text = text.replaceRange(start, end, placeholder);
    _template.selection =
        TextSelection.collapsed(offset: start + placeholder.length);
  }

  Future<void> _save() async {
    await AppDb.setSetting('receipt_template', _template.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Template struk disimpan.')),
    );
  }

  Future<void> _reset() async {
    setState(() => _template.text = kDefaultTemplate);
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Template Struk')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Sisipkan placeholder:'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in kPlaceholders)
                      ActionChip(
                        label: Text(p['label']!),
                        onPressed: () => _insert(p['value']!),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _template,
                  maxLines: 18,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Isi template struk',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save),
                  label: const Text('Simpan Template'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _reset,
                  child: const Text('Kembalikan ke Template Bawaan'),
                ),
              ],
            ),
    );
  }
}
