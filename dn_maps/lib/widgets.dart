import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Tombol utama kotak (boxy) — aksen tema, sudut siku.
class BoxButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final bool danger;
  final bool outline;
  const BoxButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.danger = false,
    this.outline = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = busy
        ? const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
    if (outline) {
      return OutlinedButton(
        onPressed: busy ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor:
              danger ? DnColors.dangerText : DnColors.accent,
          side: BorderSide(
            color: danger ? DnColors.dangerText : DnColors.edge,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(dnCorner),
          ),
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        child: child,
      );
    }
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor:
            danger ? DnColors.dangerBg : DnColors.accent,
        foregroundColor:
            danger ? DnColors.dangerText : DnColors.onAccent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(dnCorner),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      child: child,
    );
  }
}

/// Kartu kotak berisi ikon + judul + subjudul + chevron (menu).
class MenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? iconColor;
  const MenuRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        dense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: DnColors.cardSoft,
            borderRadius: BorderRadius.circular(dnCorner),
          ),
          child: Icon(icon,
              color: iconColor ?? DnColors.accent, size: 20),
        ),
        title: Text(title,
            style: TextStyle(
                color: DnColors.text,
                fontWeight: FontWeight.w600,
                fontSize: 15)),
        subtitle: Text(subtitle,
            style: TextStyle(color: DnColors.textDim, fontSize: 12.5)),
        trailing:
            Icon(Icons.chevron_right, color: DnColors.textDim, size: 20),
        onTap: onTap,
      ),
    );
  }
}

/// Judul seksi kecil di atas kelompok pengaturan.
class SectionTitle extends StatelessWidget {
  final String title;
  const SectionTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: DnColors.accent,
          fontWeight: FontWeight.w800,
          fontSize: 12,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

/// Kartu info (latar info tema, teks info tema).
class InfoBox extends StatelessWidget {
  final String text;
  const InfoBox(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DnColors.infoBg,
        borderRadius: BorderRadius.circular(dnCorner),
      ),
      child: Text(text,
          style: TextStyle(color: DnColors.infoText, fontSize: 13)),
    );
  }
}

/// Keadaan kosong: ikon + judul + pesan.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: DnColors.card,
                border: Border.all(color: DnColors.edge),
                borderRadius: BorderRadius.circular(dnCorner),
              ),
              child: Icon(icon, size: 40, color: DnColors.textDim),
            ),
            const SizedBox(height: 16),
            Text(title,
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: DnColors.text)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: TextStyle(color: DnColors.textDim)),
          ],
        ),
      ),
    );
  }
}

/// Dialog konfirmasi sederhana (kotak). Mengembalikan true bila YA.
Future<bool> confirmDialog(
  BuildContext context,
  String title,
  String message, {
  String yesLabel = 'Ya',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(yesLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}

void showDnSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}
