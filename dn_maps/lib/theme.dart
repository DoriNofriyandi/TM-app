import 'package:material_ui/material_ui.dart';

/// Tema DN Maps — SATU tema tetap ala Google Maps (keputusan bos
/// Revisi 5): tidak ada lagi pemilih tema. Terang, bersih,
/// permukaan putih/abu muda, aksen biru Google, teks gelap.

/// Satu set warna lengkap untuk satu tema.
class DnPalette {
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
  final Color infoBg;
  final Color infoText;
  final Color green;
  final Color fieldEdge;

  const DnPalette({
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
    required this.infoBg,
    required this.infoText,
    required this.green,
    required this.fieldEdge,
  });

  /// Tema tunggal DN Maps — ala Google Maps: terang, bersih,
  /// permukaan putih/abu muda, aksen biru Google (#1a73e8), teks gelap.
  static const googleMaps = DnPalette(
    brightness: Brightness.light,
    background: Color(0xFFF8F9FA),
    card: Color(0xFFFFFFFF),
    cardSoft: Color(0xFFF1F3F4),
    accent: Color(0xFF1A73E8),
    money: Color(0xFF188038),
    onAccent: Color(0xFFFFFFFF),
    edge: Color(0xFFDADCE0),
    text: Color(0xFF202124),
    textDim: Color(0xFF5F6368),
    textFaint: Color(0xFF80868B),
    dangerBg: Color(0xFFFCE8E6),
    dangerText: Color(0xFFC5221F),
    infoBg: Color(0xFFE8F0FE),
    infoText: Color(0xFF174EA6),
    green: Color(0xFF188038),
    fieldEdge: Color(0xFFDADCE0),
  );
}
/// Palet tunggal yang dipakai seluruh aplikasi.
const DnPalette dnPalette = DnPalette.googleMaps;

/// Akses warna tema aktif dari mana saja.
class DnColors {
  static Color get background => dnPalette.background;
  static Color get card => dnPalette.card;
  static Color get cardSoft => dnPalette.cardSoft;
  static Color get accent => dnPalette.accent;
  static Color get money => dnPalette.money;
  static Color get onAccent => dnPalette.onAccent;
  static Color get edge => dnPalette.edge;
  static Color get text => dnPalette.text;
  static Color get textDim => dnPalette.textDim;
  static Color get textFaint => dnPalette.textFaint;
  static Color get dangerBg => dnPalette.dangerBg;
  static Color get dangerText => dnPalette.dangerText;
  static Color get infoBg => dnPalette.infoBg;
  static Color get infoText => dnPalette.infoText;
  static Color get green => dnPalette.green;
  static Color get fieldEdge => dnPalette.fieldEdge;
}

/// Gaya kotak/boxy — sudut siku (radius 4) di semua komponen,
/// sesuai keputusan bos (seperti TM Admin).
const double dnCorner = 4;

BorderRadius get dnRadius => BorderRadius.circular(dnCorner);

ThemeData buildDnTheme() {
  final p = dnPalette;
  final scheme = ColorScheme.fromSeed(
    seedColor: p.accent,
    brightness: p.brightness,
  ).copyWith(
    surface: p.background,
    primary: p.accent,
    onPrimary: p.onAccent,
    error: p.dangerText,
  );
  final shape =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(dnCorner));
  return ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      foregroundColor: p.text,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(dnCorner),
        side: BorderSide(color: p.edge),
      ),
      margin: const EdgeInsets.symmetric(vertical: 4),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      labelStyle: TextStyle(color: p.textDim),
      floatingLabelStyle: TextStyle(color: p.accent),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(dnCorner),
        borderSide: BorderSide(color: p.fieldEdge),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(dnCorner),
        borderSide: BorderSide(color: p.accent, width: 1.6),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(dnCorner),
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        shape: shape,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.accent,
        side: BorderSide(color: p.edge),
        shape: shape,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: p.accent),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(dnCorner),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(dnCorner),
          topRight: Radius.circular(dnCorner),
        ),
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: p.card,
      selectedItemColor: p.accent,
      unselectedItemColor: p.textDim,
      type: BottomNavigationBarType.fixed,
      showUnselectedLabels: true,
      selectedLabelStyle:
          const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
      unselectedLabelStyle: const TextStyle(fontSize: 12),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.cardSoft,
      contentTextStyle: TextStyle(color: p.text),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(dnCorner),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: p.accent,
      inactiveTrackColor: p.fieldEdge,
      thumbColor: p.accent,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? p.onAccent : p.textDim,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? p.accent : p.fieldEdge,
      ),
    ),
    dividerColor: p.fieldEdge,
  );
}

/// Strip teks berjalan "DN MAPS •" di kepala layar — judul statis
/// (model marquee TM "TM DESIGN BY DN").
class MarqueeStrip extends StatefulWidget {
  final String text;
  const MarqueeStrip({super.key, this.text = 'DN MAPS'});

  @override
  State<MarqueeStrip> createState() => _MarqueeStripState();
}

class _MarqueeStripState extends State<MarqueeStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _unitWidth = 0;

  TextStyle get _style => TextStyle(
        color: DnColors.accent,
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.8,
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
        color: DnColors.card,
        border: Border.all(color: DnColors.accent, width: 1),
      ),
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final copies = _unitWidth <= 0
                ? 3
                : (constraints.maxWidth / _unitWidth).ceil() + 1;
            return AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Transform.translate(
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
              ),
            );
          },
        ),
      ),
    );
    return strip;
  }
}
