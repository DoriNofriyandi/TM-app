import 'package:flutter/material.dart';

/// Palet aplikasi TM lama (hasil bedah rekaman layar 2026-12-02):
/// tema GELAP — background hitam kehijauan, aksen cyan muda, teal gelap.
class TmColors {
  static const background = Color(0xFF0B1512);
  static const card = Color(0xFF182420);
  static const cardSoft = Color(0xFF1E2D28);
  static const accent = Color(0xFF7ED6E8); // cyan muda
  static const teal = Color(0xFF0E4D4A); // teal gelap (avatar, Menu, total)
  static const textDim = Color(0xFF9DB4AB);
  static const dangerBg = Color(0xFF3A2326);
  static const dangerText = Color(0xFFF2A7B0);
  static const warningText = Color(0xFFF5C86B);
  static const infoBg = Color(0xFF1D2F45);
  static const green = Color(0xFF35C759);
}

ThemeData buildTmTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: TmColors.accent,
    brightness: Brightness.dark,
  ).copyWith(
    surface: TmColors.background,
    primary: TmColors.accent,
    onPrimary: const Color(0xFF06222B),
    error: TmColors.dangerText,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: TmColors.background,
    fontFamily: 'Roboto',
    inputDecorationTheme: InputDecorationTheme(
      filled: false,
      labelStyle: const TextStyle(color: TmColors.textDim),
      floatingLabelStyle: const TextStyle(color: TmColors.accent),
      helperStyle: const TextStyle(color: TmColors.textDim, fontSize: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF3A4A44)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: TmColors.accent, width: 1.6),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: TmColors.cardSoft,
      contentTextStyle: TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: const DialogThemeData(backgroundColor: TmColors.card),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: TmColors.card,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: const CardThemeData(
      color: TmColors.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
    dividerColor: const Color(0xFF2A3A34),
  );
}

/// Judul layar besar rata kiri (bukan AppBar), sesuai aplikasi lama.
class ScreenTitle extends StatelessWidget {
  final String title;
  final bool showBack;
  const ScreenTitle(this.title, {super.key, this.showBack = true});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol pill primer cyan full-width ala aplikasi lama.
class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: TmColors.accent,
          foregroundColor: const Color(0xFF06222B),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: busy
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Text(label),
                ],
              ),
      ),
    );
  }
}

/// Tombol pill outline (sekunder) ala aplikasi lama.
class OutlinePillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Ikon opsional di ujung kanan — penanda bahwa tombol ini pemilih
  /// (mis. pemilih berkas di halaman depan, Revisi F).
  final IconData? trailingIcon;
  const OutlinePillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFF3A4A44)),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(label, overflow: TextOverflow.ellipsis),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 4),
              Icon(trailingIcon, size: 20, color: TmColors.textDim),
            ],
          ],
        ),
      ),
    );
  }
}

/// Baris menu kartu (ikon cyan dalam kotak + judul + subjudul + chevron),
/// dipakai di bottom sheet Menu dan Pengaturan.
class MenuRowCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? iconColor;
  const MenuRowCard({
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
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: TmColors.cardSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor ?? TmColors.accent, size: 22),
        ),
        title: Text(title,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w600)),
        subtitle:
            Text(subtitle, style: const TextStyle(color: TmColors.textDim)),
        trailing: const Icon(Icons.chevron_right, color: TmColors.textDim),
        onTap: onTap,
      ),
    );
  }
}

/// Keadaan kosong ala aplikasi lama: lingkaran ikon besar + judul + teks.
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
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: TmColors.card,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 44, color: TmColors.textDim),
            ),
            const SizedBox(height: 16),
            Text(title,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: TmColors.textDim)),
          ],
        ),
      ),
    );
  }
}

/// Kartu info biru (Printer, Template Struk).
class InfoCard extends StatelessWidget {
  final String text;
  const InfoCard(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TmColors.infoBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text,
          style: const TextStyle(color: Color(0xFFBFD8F2), fontSize: 13)),
    );
  }
}

void showTmSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
}
