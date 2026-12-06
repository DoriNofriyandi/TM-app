// Komponen UI gaya iOS untuk DN Galery (dibangun dari widget Material
// yang di-style, karena cupertino.dart deprecated di fork ini).
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Judul besar gaya iOS (large title) + subjudul opsional.
class DnLargeTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const DnLargeTitle({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.displayLarge),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

/// Tombol utama gaya iOS: penuh lebar, biru, sudut membulat.
class DnPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool danger;

  const DnPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor:
              danger ? DnColors.destructive : DnColors.accent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(dnCorner),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: Text(label),
      ),
    );
  }
}

/// Baris list gaya iOS (ikon bulat + judul + subjudul + chevron).
class DnListTile extends StatelessWidget {
  final IconData icon;
  final Color iconBackground;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool destructive;

  const DnListTile({
    super.key,
    required this.icon,
    required this.iconBackground,
    required this.title,
    this.subtitle,
    this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 17,
                      color: destructive
                          ? DnColors.destructive
                          : DnColors.text,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: DnColors.separator,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

/// Lembar aksi bawah gaya iOS (action sheet).
Future<T?> showDnActionSheet<T>({
  required BuildContext context,
  required String title,
  required List<DnActionSheetItem<T>> items,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: DnColors.card,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 4),
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  ...items.map((item) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Divider(height: 0.5),
                        InkWell(
                          onTap: () =>
                              Navigator.of(context).pop(item.value),
                          child: SizedBox(
                            width: double.infinity,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                              child: Text(
                                item.label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 17,
                                  color: item.destructive
                                      ? DnColors.destructive
                                      : DnColors.accent,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: DnColors.card,
                borderRadius: BorderRadius.circular(14),
              ),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(14),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'Batal',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: DnColors.accent,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class DnActionSheetItem<T> {
  final String label;
  final T value;
  final bool destructive;

  const DnActionSheetItem({
    required this.label,
    required this.value,
    this.destructive = false,
  });
}

/// Dialog input teks gaya iOS (untuk nama album).
Future<String?> showDnTextDialog({
  required BuildContext context,
  required String title,
  String? initialValue,
  String placeholder = '',
  String confirmLabel = 'Simpan',
}) async {
  final result = await showDialog<String>(
    context: context,
    builder: (context) => _DnTextDialog(
      title: title,
      initialValue: initialValue ?? '',
      placeholder: placeholder,
      confirmLabel: confirmLabel,
    ),
  );
  if (result == null || result.isEmpty) return null;
  return result;
}

/// Dialog input teks gaya iOS. Controller dimiliki widget ini sendiri
/// (dibuat di initState, di-dispose di dispose) supaya siklus hidupnya
/// selalu konsisten dengan tree dialog.
///
/// JANGAN buat controller di luar builder showDialog lalu dispose tepat
/// setelah showDialog selesai: route dialog masih ter-mount selama
/// animasi keluar, dan TextField-nya masih mendengarkan controller —
/// dispose di titik itu memicu "TextEditingController was used after
/// being disposed" saat animasi keluar me-rebuild field.
class _DnTextDialog extends StatefulWidget {
  final String title;
  final String initialValue;
  final String placeholder;
  final String confirmLabel;

  const _DnTextDialog({
    required this.title,
    required this.initialValue,
    required this.placeholder,
    required this.confirmLabel,
  });

  @override
  State<_DnTextDialog> createState() => _DnTextDialogState();
}

class _DnTextDialogState extends State<_DnTextDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: DnColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      title: Text(
        widget.title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          hintText: widget.placeholder,
          filled: true,
          fillColor: DnColors.groupedBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
        ),
        style: const TextStyle(fontFamily: 'Inter', fontSize: 17),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Batal',
            style: TextStyle(color: DnColors.accent),
          ),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(_controller.text.trim()),
          child: Text(
            widget.confirmLabel,
            style: const TextStyle(
              color: DnColors.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Snackbar gaya iOS (gelap, membulat).
void showDnSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: const TextStyle(fontFamily: 'Inter', fontSize: 15),
      ),
      backgroundColor: const Color(0xCC000000),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
    ),
  );
}

/// Jalankan tugas panjang (restore/import album besar) dengan dialog
/// progres yang tidak bisa ditutup — supaya UI tidak diam tanpa
/// umpan balik selama operasi massal. Dialog ditutup lagi apa pun
/// hasilnya; error tugas diteruskan ke pemanggil.
Future<T> runWithProgress<T>(
  BuildContext context,
  String label,
  Future<T> Function() task,
) async {
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: DnColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontFamily: 'Inter', fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  // Satu frame supaya rute dialog terpasang sebelum tugas berjalan.
  await Future<void>.delayed(Duration.zero);
  try {
    return await task();
  } finally {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

/// Seperti [runWithProgress], tapi label progres bisa berubah selama
/// tugas berjalan (mis. "Foto 37/400") dan user bisa membatalkan.
/// [label] adalah notifier yang ditulis tugas; [onCancel] dipanggil
/// saat tombol "Batalkan" diketuk — tugas sendiri yang berhenti
/// (dicek di antara foto), dialog tetap menutup saat tugas selesai.
Future<T> runCancellableBatch<T>(
  BuildContext context,
  ValueNotifier<String> label,
  VoidCallback onCancel,
  Future<T> Function() task,
) async {
  var cancelled = false;
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: DnColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            content: Row(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(width: 16),
                Expanded(
                  child: ValueListenableBuilder<String>(
                    valueListenable: label,
                    builder: (context, text, _) => Text(
                      text,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: cancelled
                    ? null
                    : () {
                        setState(() => cancelled = true);
                        onCancel();
                      },
                child: Text(
                  cancelled ? 'Membatalkan…' : 'Batalkan',
                  style: const TextStyle(color: DnColors.destructive),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
  // Satu frame supaya rute dialog terpasang sebelum tugas berjalan.
  await Future<void>.delayed(Duration.zero);
  try {
    return await task();
  } finally {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

/// Widget kosong (state kosong) gaya iOS.
class DnEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const DnEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: DnColors.placeholder),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
