import 'package:flutter/material.dart';

/// Mode tema (Revisi AH — keputusan user 2026-12-03: aplikasi punya
/// DUA tema: mode malam dan mode siang yang BERBEDA rasa, bukan
/// sekadar terang/gelap dari tema yang sama).
enum TmThemeMode { malam, siang }

/// Mode tema yang sedang aktif. Pengaturan → Tema mengubahnya;
/// MaterialApp di main.dart mendengarkan notifier ini dan membangun
/// ulang seluruh aplikasi dengan palet + ThemeData yang sesuai.
/// Pilihan disimpan di settings (kunci 'theme_mode') dan dimuat
/// kembali saat aplikasi dimulai.
final ValueNotifier<TmThemeMode> tmThemeMode =
    ValueNotifier<TmThemeMode>(TmThemeMode.malam);

/// Label mode untuk Pengaturan.
String tmThemeModeLabel(TmThemeMode m) =>
    m == TmThemeMode.siang ? 'Mode siang' : 'Mode malam';

/// Nama rasa tema tiap mode.
String tmThemeName(TmThemeMode m) =>
    m == TmThemeMode.siang ? 'Kertas Langit' : 'Midnight Neon';

/// Satu set warna lengkap untuk satu mode. [TmColors] meneruskan
/// ke palet aktif, jadi cara pakai di seluruh layar tidak berubah —
/// cukup paletnya yang berganti.
class TmPalette {
  final Color background;
  final Color card;
  final Color cardSoft;
  final Color accent;
  final Color money;
  final Color onAccent;
  final Color edge;
  final Color teal;
  final Color text;
  final Color textDim;
  final Color textFaint;
  final Color dangerBg;
  final Color dangerText;
  final Color warningText;
  final Color infoBg;
  final Color infoText;
  final Color green;
  final Color fieldEdge;
  final List<Color> avatarPalette;

  const TmPalette({
    required this.background,
    required this.card,
    required this.cardSoft,
    required this.accent,
    required this.money,
    required this.onAccent,
    required this.edge,
    required this.teal,
    required this.text,
    required this.textDim,
    required this.textFaint,
    required this.dangerBg,
    required this.dangerText,
    required this.warningText,
    required this.infoBg,
    required this.infoText,
    required this.green,
    required this.fieldEdge,
    required this.avatarPalette,
  });

  /// Mode malam: "Midnight Neon" (keputusan user 2026-12-02 malam,
  /// menggantikan tampang aplikasi lama secara visual; fungsi tetap
  /// setia spesifikasi): background navy-hitam sangat gelap, aksen
  /// cyan neon menyala, amber khusus angka uang, kartu navy gelap
  /// bertepian cyan tipis.
  static const malam = TmPalette(
    background: Color(0xFF050914), // navy-hitam
    card: Color(0xFF0B1226), // navy gelap
    cardSoft: Color(0xFF131F3E),
    accent: Color(0xFF00E5FF), // cyan neon
    money: Color(0xFFFFB020), // amber — angka uang/total
    onAccent: Color(0xFF02202B), // teks di atas aksen cyan
    edge: Color(0xFF175A75), // tepian kartu bercahaya halus
    teal: Color(0xFF0D2242), // permukaan aksen navy gelap
    text: Color(0xFFFFFFFF),
    textDim: Color(0xFF93A5C7), // abu kebiruan
    textFaint: Color(0xFF71809F), // lebih redup — detail sekunder
    dangerBg: Color(0xFF33182B),
    dangerText: Color(0xFFF2A7B0),
    warningText: Color(0xFFFFB020),
    infoBg: Color(0xFF0E2145),
    infoText: Color(0xFFBFD8F2),
    green: Color(0xFF2FD65F),
    fieldEdge: Color(0xFF26355A),
    avatarPalette: <Color>[
      Color(0xFF00E5FF), // cyan neon
      Color(0xFFFFB020), // amber
      Color(0xFFFF4DFF), // magenta neon
      Color(0xFF4DFF88), // hijau neon
    ],
  );

  /// Mode siang: "Kertas Langit" (Revisi AH) — kertas terang
  /// kebiruan, kartu putih bersih, aksen biru langit pekat, amber
  /// uang digelapkan agar terbaca di atas terang, teks navy pekat.
  /// Sengaja berbeda rasa dari Midnight Neon.
  static const siang = TmPalette(
    background: Color(0xFFF2F5F9), // kertas kebiruan
    card: Color(0xFFFFFFFF), // kartu putih
    cardSoft: Color(0xFFE7EEF6),
    accent: Color(0xFF0284C7), // biru langit pekat
    money: Color(0xFFB45309), // amber gelap — angka uang/total
    onAccent: Color(0xFFFFFFFF), // teks di atas aksen biru
    edge: Color(0xFFB9CCDF), // tepian kartu lembut
    teal: Color(0xFFDCE9F5), // permukaan aksen terang
    text: Color(0xFF10233F), // navy pekat
    textDim: Color(0xFF5B7290),
    textFaint: Color(0xFF8498B0),
    dangerBg: Color(0xFFFDECEC),
    dangerText: Color(0xFFB3261E),
    warningText: Color(0xFFB45309),
    infoBg: Color(0xFFE1EEFB),
    infoText: Color(0xFF1D4E79),
    green: Color(0xFF1E9E4A),
    fieldEdge: Color(0xFFC9D6E4),
    avatarPalette: <Color>[
      Color(0xFF0284C7), // biru langit
      Color(0xFFD97706), // amber
      Color(0xFFDB2777), // magenta
      Color(0xFF16A34A), // hijau
    ],
  );
}

/// Palet yang sedang aktif mengikuti [tmThemeMode].
TmPalette get tmPalette =>
    tmThemeMode.value == TmThemeMode.siang ? TmPalette.siang : TmPalette.malam;

/// Warna-warna aplikasi. Dulu konstanta Midnight Neon; sejak
/// Revisi AH setiap nilai adalah getter ke palet mode aktif —
/// JANGAN dipakai di dalam ekspresi const.
class TmColors {
  static Color get background => tmPalette.background;
  static Color get card => tmPalette.card;
  static Color get cardSoft => tmPalette.cardSoft;
  static Color get accent => tmPalette.accent;
  static Color get money => tmPalette.money;
  static Color get onAccent => tmPalette.onAccent;
  static Color get edge => tmPalette.edge;
  static Color get teal => tmPalette.teal;
  static Color get text => tmPalette.text;
  static Color get textDim => tmPalette.textDim;
  static Color get textFaint => tmPalette.textFaint;
  static Color get dangerBg => tmPalette.dangerBg;
  static Color get dangerText => tmPalette.dangerText;
  static Color get warningText => tmPalette.warningText;
  static Color get infoBg => tmPalette.infoBg;
  static Color get infoText => tmPalette.infoText;
  static Color get green => tmPalette.green;
  static Color get fieldEdge => tmPalette.fieldEdge;

  /// Palet warna bingkai avatar inisial — bergantian secara
  /// deterministik berdasarkan nama pelanggan.
  static List<Color> get avatarPalette => tmPalette.avatarPalette;
}

/// Warna neon deterministik untuk sebuah nama (avatar pelanggan):
/// nama yang sama selalu mendapat warna yang sama.
Color neonColorFor(String seed) {
  var h = 0;
  for (final u in seed.codeUnits) {
    h = (h * 31 + u) & 0x7fffffff;
  }
  return TmColors.avatarPalette[h % TmColors.avatarPalette.length];
}

/// Huruf awal avatar dari nama pelanggan: SATU karakter saja — karakter
/// alfabet pertama pada nama, huruf kapital (Revisi O, keputusan user
/// 2026-12-02: jangan panjang seperti "ASB"/"ACR"). "A D I" -> "A",
/// "A SATIBI B IYAS" -> "A", "KENCONG BINTI MAITAM" -> "K". Nama tanpa
/// huruf sama sekali -> "?".
String initialsForName(String name) {
  final m = RegExp(r'[A-Za-z]').firstMatch(name);
  if (m == null) return '?';
  return m.group(0)!.toUpperCase();
}

ThemeData buildTmTheme() {
  // Revisi AH: ThemeData dibangun dari palet mode aktif — kecerahan,
  // aksen, permukaan, dan tepian mengikuti mode malam/siang.
  final palette = tmPalette;
  final brightness = tmThemeMode.value == TmThemeMode.siang
      ? Brightness.light
      : Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: palette.accent,
    brightness: brightness,
  ).copyWith(
    surface: palette.background,
    primary: palette.accent,
    onPrimary: palette.onAccent,
    error: palette.dangerText,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.background,
    // Revisi S (keputusan user 2026-12-02 malam): font tampilan gaya
    // iPhone. SF Pro asli milik Apple tidak boleh dibundel ke Android,
    // jadi dipakai Inter (OFL) yang terbundel di assets/fonts — visual
    // paling mirip SF Pro. Monospace tetap hanya untuk struk, nomor
    // dokumen, dan ID/kode aktivasi (ditetapkan per-teks di layarnya).
    fontFamily: 'Inter',
    inputDecorationTheme: InputDecorationTheme(
      filled: false,
      labelStyle: TextStyle(color: palette.textDim),
      floatingLabelStyle: TextStyle(color: palette.accent),
      helperStyle: TextStyle(color: palette.textDim, fontSize: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: palette.fieldEdge),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: palette.accent, width: 1.6),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.cardSoft,
      contentTextStyle: TextStyle(color: palette.text),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: DialogThemeData(backgroundColor: palette.card),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: palette.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        // Tepian tipis mengikuti palet: cyan bercahaya halus di mode
        // malam, biru lembut di mode siang.
        side: BorderSide(color: palette.edge),
      ),
    ),
    dividerColor: palette.fieldEdge,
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
              icon: Icon(Icons.arrow_back, color: TmColors.text),
              onPressed: () => Navigator.pop(context),
            ),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: TmColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol pill primer cyan full-width ala aplikasi lama.
///
/// [height]/[fontSize]/[iconSize] bawaan mempertahankan tampang lama;
/// halaman Pelanggan memakai varian ringkas (Revisi Y) tanpa mengubah
/// layar lain yang memakai widget ini.
class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final double height;
  final double fontSize;
  final double iconSize;
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.height = 52,
    this.fontSize = 16,
    this.iconSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: TmColors.accent,
          foregroundColor: TmColors.onAccent,
          shape: const StadiumBorder(),
          textStyle:
              TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600),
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
                    Icon(icon, size: iconSize),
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
///
/// [height]/[fontSize]/[iconSize] bawaan mempertahankan tampang lama;
/// halaman Pelanggan memakai varian ringkas (Revisi Y) tanpa mengubah
/// layar lain yang memakai widget ini.
class OutlinePillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Ikon opsional di ujung kanan — penanda bahwa tombol ini pemilih
  /// (mis. pemilih berkas di halaman depan, Revisi F).
  final IconData? trailingIcon;
  final double height;
  final double fontSize;
  final double iconSize;
  const OutlinePillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.height = 52,
    this.fontSize = 16,
    this.iconSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: TmColors.accent,
          side: const BorderSide(color: Color(0xFF2A3D66)),
          shape: const StadiumBorder(),
          textStyle:
              TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: iconSize),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(label, overflow: TextOverflow.ellipsis),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 4),
              Icon(trailingIcon, size: iconSize, color: TmColors.textDim),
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
    // Revisi AG: baris menu dibuat ringkas (keputusan user
    // 2026-12-03: kolom menu jangan terlalu besar) — kotak ikon
    // 34 (dari 42), ikon 19, judul 15, subjudul 12.5, padding
    // rapat. Berlaku untuk Menu utama dan baris-baris Pengaturan.
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: ListTile(
        dense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        minLeadingWidth: 34,
        leading: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: TmColors.cardSoft,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: iconColor ?? TmColors.accent, size: 19),
        ),
        title: Text(title,
            style: TextStyle(
                color: TmColors.text,
                fontWeight: FontWeight.w600,
                fontSize: 15)),
        subtitle: Text(subtitle,
            style: TextStyle(color: TmColors.textDim, fontSize: 12.5)),
        trailing:
            Icon(Icons.chevron_right, color: TmColors.textDim, size: 20),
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
              decoration: BoxDecoration(
                color: TmColors.card,
                shape: BoxShape.circle,
                border: Border.all(color: TmColors.edge),
              ),
              child: Icon(icon, size: 44, color: TmColors.textDim),
            ),
            const SizedBox(height: 16),
            Text(title,
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: TmColors.text)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: TextStyle(color: TmColors.textDim)),
          ],
        ),
      ),
    );
  }
}

/// Avatar pelanggan ala Midnight Neon: lingkaran berbingkai neon
/// berisi SATU huruf awal nama (bukan ikon orang; Revisi O). Warna
/// bingkai + huruf deterministik dari nama (lihat [neonColorFor] /
/// [initialsForName]), dengan cahaya (glow) tipis di sekeliling bingkai.
class NeonAvatar extends StatelessWidget {
  final String name;
  final double size;
  const NeonAvatar({super.key, required this.name, this.size = 46});

  @override
  Widget build(BuildContext context) {
    final color = neonColorFor(name);
    final initials = initialsForName(name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color, width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 10,
            spreadRadius: 0.5,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.42,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Strip teks berjalan (marquee) "TM DESIGN BY DN" di kepala layar
/// Pelanggan — Revisi M, keputusan user 2026-12-02 malam. Teks bergeser
/// terus-menerus dan berulang dengan pemisah " • ", warna cyan neon,
/// di dalam strip ramping berbingkai cyan bercahaya halus. Murni widget
/// Flutter bawaan (AnimationController), tanpa dependensi baru.
/// Animasi berhenti otomatis saat layar tertutup rute lain karena
/// ticker dibisukan oleh TickerMode (dan dicek eksplisit di
/// [didChangeDependencies]).
class MarqueeStrip extends StatefulWidget {
  final String text;
  const MarqueeStrip({super.key, this.text = 'TM DESIGN BY DN'});

  @override
  State<MarqueeStrip> createState() => _MarqueeStripState();
}

class _MarqueeStripState extends State<MarqueeStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _unitWidth = 0;

  // Revisi AH: gaya strip mengikuti palet aktif (dulu konstanta
  // neon) — aksen mode aktif + bayangan aksen 50%.
  TextStyle get _style => TextStyle(
        color: TmColors.accent,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.8,
        shadows: [
          Shadow(color: TmColors.accent.withValues(alpha: 0.5), blurRadius: 8),
        ],
      );

  String get _unitText => '${widget.text} • ';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    // Animasi dimulai di didChangeDependencies, setelah duration
    // dihitung dari lebar unit teks (repeat() butuh duration).
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Ukur lebar satu unit teks untuk menentukan kecepatan geser
    // (±42 px/detik) dan mengulang animasi secara mulus per unit.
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
    // Hentikan animasi saat layar tidak aktif (tertutup rute lain).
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
    return Container(
      height: 30,
      decoration: BoxDecoration(
        color: TmColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: TmColors.accent, width: 1),
        boxShadow: [
          BoxShadow(
            color: TmColors.accent.withValues(alpha: 0.22),
            blurRadius: 10,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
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
          style: TextStyle(color: TmColors.infoText, fontSize: 13)),
    );
  }
}

void showTmSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
}
