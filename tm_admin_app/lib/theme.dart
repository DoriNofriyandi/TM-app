import 'package:flutter/material.dart';

/// Tema TM Admin (Revisi Admin-AD — keputusan user 2026-12-03):
/// pemilih 6 tema SEPERTI TM (arsitektur palet meniru Revisi AI
/// TM persis), tema BAWAAN = Fintech Terang, dan semua kolom/
/// kartu berbentuk KOTAK (radius kecil [AdminRadius.r]) — bukan
/// oval/bulat. Tema diganti dengan mengetuk teks berjalan
/// "TM design by DN" di bawah judul Beranda, diterapkan
/// seketika, dan disimpan di secure storage.
enum AdminThemeChoice {
  emeraldGlass,
  fintechTerang,
  midnightNeon,
  pastelEstetik,
  royalHitamEmas,
  cyberTerminal,
}

/// Tema aktif (bawaan Fintech Terang — keputusan user
/// 2026-12-03). MaterialApp mendengarkan notifier ini.
final ValueNotifier<AdminThemeChoice> adminTheme =
    ValueNotifier<AdminThemeChoice>(AdminThemeChoice.fintechTerang);

String adminThemeLabel(AdminThemeChoice c) => switch (c) {
      AdminThemeChoice.emeraldGlass => 'Emerald Glass',
      AdminThemeChoice.fintechTerang => 'Fintech Terang',
      AdminThemeChoice.midnightNeon => 'Midnight Neon',
      AdminThemeChoice.pastelEstetik => 'Pastel Estetik',
      AdminThemeChoice.royalHitamEmas => 'Royal Hitam-Emas',
      AdminThemeChoice.cyberTerminal => 'Cyber Terminal',
    };

String adminThemeTagline(AdminThemeChoice c) => switch (c) {
      AdminThemeChoice.emeraldGlass => 'Hijau-teal gelap berkaca',
      AdminThemeChoice.fintechTerang =>
        'Terang ala aplikasi bank, nyaman di luar ruangan',
      AdminThemeChoice.midnightNeon => 'Navy-hitam + cyan neon menyala',
      AdminThemeChoice.pastelEstetik => 'Peach–lavender lembut, kalem estetik',
      AdminThemeChoice.royalHitamEmas => 'Hitam pekat + emas, premium',
      AdminThemeChoice.cyberTerminal => 'Hitam + hijau fosfor ala terminal',
    };

/// Radius KOTAK untuk semua kolom/kartu/tombol (Admin-AD:
/// "kotak ya jangan oval atau bulat").
class AdminRadius {
  static const double r = 6;
}

/// Satu set warna lengkap untuk satu tema. Nilai dasar meniru
/// palet TM (Revisi AI) persis; tambahan khusus Admin: [danger]
/// (merah solid untuk teks/ikon/tombol bahaya) dan [successBg]
/// (latar spanduk hijau + keadaan baik).
class AdminPalette {
  final Brightness brightness;
  final Color background;
  final Color card;
  final Color cardSoft;
  final Color accent;
  final Color money;
  final Color onAccent;
  final Color edge;
  final Color text;
  final Color textDim;
  final Color textFaint;
  final Color dangerBg;
  final Color dangerText;
  final Color danger;
  final Color green;
  final Color successBg;
  final Color fieldEdge;

  const AdminPalette({
    required this.brightness,
    required this.background,
    required this.card,
    required this.cardSoft,
    required this.accent,
    required this.money,
    required this.onAccent,
    required this.edge,
    required this.text,
    required this.textDim,
    required this.textFaint,
    required this.dangerBg,
    required this.dangerText,
    required this.danger,
    required this.green,
    required this.successBg,
    required this.fieldEdge,
  });

  static const emeraldGlass = AdminPalette(
    brightness: Brightness.dark,
    background: Color(0xFF06120D),
    card: Color(0xFF0C1F16),
    cardSoft: Color(0xFF143325),
    accent: Color(0xFF34D399),
    money: Color(0xFFFFB020),
    onAccent: Color(0xFF052E1B),
    edge: Color(0xFF1E5C40),
    text: Color(0xFFFFFFFF),
    textDim: Color(0xFF9CC5AE),
    textFaint: Color(0xFF739C85),
    dangerBg: Color(0xFF33182B),
    dangerText: Color(0xFFF2A7B0),
    danger: Color(0xFFFF5C5C),
    green: Color(0xFF2FD65F),
    successBg: Color(0xFF0E2E22),
    fieldEdge: Color(0xFF1E4630),
  );

  static const fintechTerang = AdminPalette(
    brightness: Brightness.light,
    background: Color(0xFFF5F8FC),
    card: Color(0xFFFFFFFF),
    cardSoft: Color(0xFFEAF1F9),
    accent: Color(0xFF1B6EF3),
    money: Color(0xFFB45309),
    onAccent: Color(0xFFFFFFFF),
    edge: Color(0xFFD3E0EE),
    text: Color(0xFF12263F),
    textDim: Color(0xFF4A617C),
    textFaint: Color(0xFF6B88A6),
    dangerBg: Color(0xFFFDECEC),
    dangerText: Color(0xFFC62828),
    danger: Color(0xFFDC2626),
    // Digelapkan dari hijau TM (#12A150) agar teks hijau di
    // atas successBg lulus audit kontras Admin-AD.
    green: Color(0xFF0E7C3A),
    successBg: Color(0xFFE2F4E8),
    fieldEdge: Color(0xFFCBDAEA),
  );

  static const midnightNeon = AdminPalette(
    brightness: Brightness.dark,
    background: Color(0xFF050914),
    card: Color(0xFF0B1226),
    cardSoft: Color(0xFF131F3E),
    accent: Color(0xFF00E5FF),
    money: Color(0xFFFFB020),
    onAccent: Color(0xFF02202B),
    edge: Color(0xFF175A75),
    text: Color(0xFFFFFFFF),
    textDim: Color(0xFF93A5C7),
    textFaint: Color(0xFF71809F),
    dangerBg: Color(0xFF33182B),
    dangerText: Color(0xFFF2A7B0),
    danger: Color(0xFFFF5C5C),
    green: Color(0xFF2FD65F),
    successBg: Color(0xFF0C2B1A),
    fieldEdge: Color(0xFF26355A),
  );

  static const pastelEstetik = AdminPalette(
    brightness: Brightness.light,
    background: Color(0xFFFBF6F2),
    card: Color(0xFFFFFFFF),
    cardSoft: Color(0xFFF6E9F0),
    accent: Color(0xFF8B52D6),
    money: Color(0xFFC05621),
    onAccent: Color(0xFFFFFFFF),
    edge: Color(0xFFEBD9E4),
    text: Color(0xFF3D3350),
    textDim: Color(0xFF6F6191),
    textFaint: Color(0xFF8F81A8),
    dangerBg: Color(0xFFFDECEC),
    dangerText: Color(0xFFB02A52),
    danger: Color(0xFFD64560),
    // Digelapkan dari hijau TM (#3FA46A) demi audit kontras.
    green: Color(0xFF2F7D4F),
    successBg: Color(0xFFE4F2E7),
    fieldEdge: Color(0xFFEADCE8),
  );

  static const royalHitamEmas = AdminPalette(
    brightness: Brightness.dark,
    background: Color(0xFF0A0906),
    card: Color(0xFF14110A),
    cardSoft: Color(0xFF1F1A10),
    accent: Color(0xFFD4AF37),
    money: Color(0xFFFFD34D),
    onAccent: Color(0xFF1A1405),
    edge: Color(0xFF6B5A2A),
    text: Color(0xFFF7F0DC),
    textDim: Color(0xFFC9B98F),
    textFaint: Color(0xFF9A8A63),
    dangerBg: Color(0xFF33182B),
    dangerText: Color(0xFFF2A7B0),
    danger: Color(0xFFFF6B5E),
    green: Color(0xFF4CAF6D),
    successBg: Color(0xFF1C2A12),
    fieldEdge: Color(0xFF3A3018),
  );

  static const cyberTerminal = AdminPalette(
    brightness: Brightness.dark,
    background: Color(0xFF000000),
    card: Color(0xFF050805),
    cardSoft: Color(0xFF0A120A),
    accent: Color(0xFF33FF66),
    money: Color(0xFFFFB000),
    onAccent: Color(0xFF001A05),
    edge: Color(0xFF1A3D24),
    text: Color(0xFFA7F3C0),
    textDim: Color(0xFF4ADE80),
    textFaint: Color(0xFF2E7D4F),
    dangerBg: Color(0xFF2B0E0E),
    dangerText: Color(0xFFFF6B6B),
    danger: Color(0xFFFF5340),
    green: Color(0xFF33FF66),
    successBg: Color(0xFF071A0D),
    fieldEdge: Color(0xFF1A3D24),
  );
}

AdminPalette adminPaletteFor(AdminThemeChoice c) => switch (c) {
      AdminThemeChoice.emeraldGlass => AdminPalette.emeraldGlass,
      AdminThemeChoice.fintechTerang => AdminPalette.fintechTerang,
      AdminThemeChoice.midnightNeon => AdminPalette.midnightNeon,
      AdminThemeChoice.pastelEstetik => AdminPalette.pastelEstetik,
      AdminThemeChoice.royalHitamEmas => AdminPalette.royalHitamEmas,
      AdminThemeChoice.cyberTerminal => AdminPalette.cyberTerminal,
    };

AdminPalette get adminPalette => adminPaletteFor(adminTheme.value);

/// Warna aplikasi sebagai getter ke palet aktif (pola TM
/// Revisi AH/AI) — JANGAN dipakai di dalam ekspresi const.
class AdminColors {
  static Color get background => adminPalette.background;
  static Color get card => adminPalette.card;
  static Color get cardSoft => adminPalette.cardSoft;
  static Color get accent => adminPalette.accent;
  static Color get money => adminPalette.money;
  static Color get onAccent => adminPalette.onAccent;
  static Color get edge => adminPalette.edge;
  static Color get text => adminPalette.text;
  static Color get textDim => adminPalette.textDim;
  static Color get textFaint => adminPalette.textFaint;
  static Color get dangerBg => adminPalette.dangerBg;
  static Color get dangerText => adminPalette.dangerText;
  static Color get danger => adminPalette.danger;
  static Color get green => adminPalette.green;
  static Color get greenBg => adminPalette.successBg;
  static Color get fieldEdge => adminPalette.fieldEdge;
}

ThemeData buildAdminTheme() {
  final p = adminPalette;
  final base = ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    fontFamily: 'Inter',
  );
  return base.copyWith(
    scaffoldBackgroundColor: p.background,
    colorScheme: base.colorScheme.copyWith(
      primary: p.accent,
      onPrimary: p.onAccent,
      surface: p.card,
      onSurface: p.text,
      error: p.danger,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: 'Inter',
      bodyColor: p.text,
      displayColor: p.text,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      foregroundColor: p.text,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.card,
      indicatorColor: p.accent.withValues(alpha: 0.18),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text),
      ),
      iconTheme: WidgetStatePropertyAll(IconThemeData(color: p.textDim)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminRadius.r)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AdminRadius.r),
        borderSide: BorderSide(color: p.fieldEdge),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AdminRadius.r),
        borderSide: BorderSide(color: p.fieldEdge),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AdminRadius.r),
        borderSide: BorderSide(color: p.accent, width: 1.4),
      ),
      labelStyle: TextStyle(color: p.textDim),
      hintStyle: TextStyle(color: p.textFaint),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.cardSoft,
      contentTextStyle: TextStyle(color: p.text),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminRadius.r)),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

void showAdminSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Tombol aksi utama: hijau identitas admin, bentuk KOTAK.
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
          backgroundColor: AdminColors.green,
          foregroundColor: AdminColors.onAccent,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AdminRadius.r)),
          textStyle: const TextStyle(
              fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: busy
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AdminColors.onAccent),
              )
            : Row(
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

/// Strip teks berjalan "TM DESIGN BY DN" di bawah judul
/// Beranda (Admin-AD, meniru MarqueeStrip TM Revisi M/AI):
/// bergeser terus, warna aksen tema aktif, bentuk KOTAK, dan
/// BISA DITEKUK untuk membuka pemilih tema.
class AdminMarqueeStrip extends StatefulWidget {
  final String text;
  final VoidCallback? onTap;
  const AdminMarqueeStrip(
      {super.key, this.text = 'TM DESIGN BY DN', this.onTap});

  @override
  State<AdminMarqueeStrip> createState() => _AdminMarqueeStripState();
}

class _AdminMarqueeStripState extends State<AdminMarqueeStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _unitWidth = 0;

  TextStyle get _style => TextStyle(
        color: AdminColors.accent,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.8,
        shadows: [
          Shadow(
              color: AdminColors.accent.withValues(alpha: 0.5), blurRadius: 8),
        ],
      );

  String get _unitText => '${widget.text} • ';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final painter = TextPainter(
      text: TextSpan(text: _unitText, style: _style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    if (painter.width > 0 && (painter.width - _unitWidth).abs() > 0.5) {
      _unitWidth = painter.width;
      _controller.duration =
          Duration(milliseconds: (_unitWidth / 42 * 1000).round());
    }
    if (TickerMode.valuesOf(context).enabled) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strip = Container(
      height: 30,
      decoration: BoxDecoration(
        color: AdminColors.card,
        borderRadius: BorderRadius.circular(AdminRadius.r),
        border: Border.all(color: AdminColors.accent, width: 1),
        boxShadow: [
          BoxShadow(
            color: AdminColors.accent.withValues(alpha: 0.22),
            blurRadius: 10,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AdminRadius.r),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final copies = _unitWidth <= 0
                ? 3
                : (constraints.maxWidth / _unitWidth).ceil() + 1;
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Transform.translate(
                  offset: Offset(-_unitWidth * _controller.value, 0),
                  child: OverflowBox(
                    alignment: Alignment.centerLeft,
                    maxWidth: double.infinity,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < copies; i++)
                          Text(_unitText, style: _style, softWrap: false),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
    if (widget.onTap == null) return strip;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: strip,
    );
  }
}

/// Pemilih tema manual (Admin-AD, meniru showTmThemePicker TM):
/// 6 gaya dengan contoh warna; OK mengembalikan pilihan.
Future<AdminThemeChoice?> showAdminThemePicker(BuildContext context) {
  var selected = adminTheme.value;
  return showDialog<AdminThemeChoice>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Pilih Tema'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final c in AdminThemeChoice.values)
                  ListTile(
                    leading: _AdminThemeSwatch(choice: c),
                    title: Text(adminThemeLabel(c)),
                    subtitle: Text(adminThemeTagline(c)),
                    trailing: selected == c
                        ? Icon(Icons.check_circle, color: AdminColors.accent)
                        : Icon(Icons.circle_outlined,
                            color: AdminColors.textFaint),
                    onTap: () => setState(() => selected = c),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, selected),
            child: const Text('OK'),
          ),
        ],
      ),
    ),
  );
}

/// Contoh warna satu tema: KOTAK latar tema + bingkai aksen +
/// titik warna uang (Admin-AD: kotak, bukan bulat).
class _AdminThemeSwatch extends StatelessWidget {
  final AdminThemeChoice choice;
  const _AdminThemeSwatch({required this.choice});

  @override
  Widget build(BuildContext context) {
    final p = adminPaletteFor(choice);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: p.background,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: p.accent, width: 2),
      ),
      child: Center(
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: p.money,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}
