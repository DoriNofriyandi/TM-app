import 'package:flutter/material.dart';

/// Tema TM Admin: Midnight Neon — disamakan dengan aplikasi
/// TM (keputusan user 2026-12-03): navy-hitam, cyan neon,
/// amber untuk angka penting, hijau untuk keadaan baik.
class AdminColors {
  static const background = Color(0xFF050914); // navy-hitam
  static const card = Color(0xFF0B1226); // navy gelap
  static const cardSoft = Color(0xFF131F3E);
  static const accent = Color(0xFF00E5FF); // cyan neon
  static const money = Color(0xFFFFB020); // amber
  static const onAccent = Color(0xFF02202B);
  static const edge = Color(0xFF175A75);
  static const text = Color(0xFFFFFFFF);
  static const textDim = Color(0xFF93A5C7);
  static const textFaint = Color(0xFF71809F);
  static const dangerBg = Color(0xFF33182B);
  static const dangerText = Color(0xFFF2A7B0);
  static const danger = Color(0xFFFF5C5C);
  static const green = Color(0xFF2FD65F);
  static const greenBg = Color(0xFF0C2B1A);
  static const fieldEdge = Color(0xFF26355A);
}

ThemeData buildAdminTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AdminColors.background,
    colorScheme: base.colorScheme.copyWith(
      primary: AdminColors.accent,
      onPrimary: AdminColors.onAccent,
      surface: AdminColors.card,
      onSurface: AdminColors.text,
      error: AdminColors.danger,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: 'Inter',
      bodyColor: AdminColors.text,
      displayColor: AdminColors.text,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AdminColors.background,
      foregroundColor: AdminColors.text,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AdminColors.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AdminColors.fieldEdge),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AdminColors.fieldEdge),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AdminColors.accent, width: 1.4),
      ),
      labelStyle: const TextStyle(color: AdminColors.textDim),
      hintStyle: const TextStyle(color: AdminColors.textFaint),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AdminColors.cardSoft,
      contentTextStyle: TextStyle(color: AdminColors.text),
    ),
  );
}

void showAdminSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Tombol utama pil neon (pola tombol TM).
class AdminPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool busy;
  final VoidCallback? onPressed;
  const AdminPrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.busy = false,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          // Aksi utama hijau — warna identitas TM Admin lama,
          // di atas dasar Midnight Neon.
          backgroundColor: AdminColors.green,
          foregroundColor: AdminColors.onAccent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
              fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AdminColors.onAccent),
              )            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 19),
                    const SizedBox(width: 8),
                  ],
                  Text(label),
                ],
              ),
      ),
    );
  }
}
