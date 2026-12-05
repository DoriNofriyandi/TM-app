import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pilihan tema DN Maps — model tema TM bos (6 gaya, 2026-12-03).
/// Palet disalin persis dari ~/workspace/tm-rebuild/tm_app/lib/theme.dart.
enum DnThemeChoice {
  emeraldGlass,
  fintechTerang,
  midnightNeon,
  pastelEstetik,
  royalHitamEmas,
  cyberTerminal,
}

String dnThemeLabel(DnThemeChoice c) => switch (c) {
      DnThemeChoice.emeraldGlass => 'Emerald Glass',
      DnThemeChoice.fintechTerang => 'Fintech Terang',
      DnThemeChoice.midnightNeon => 'Midnight Neon',
      DnThemeChoice.pastelEstetik => 'Pastel Estetik',
      DnThemeChoice.royalHitamEmas => 'Royal Hitam-Emas',
      DnThemeChoice.cyberTerminal => 'Cyber Terminal',
    };

String dnThemeTagline(DnThemeChoice c) => switch (c) {
      DnThemeChoice.emeraldGlass => 'Hijau-teal gelap berkaca',
      DnThemeChoice.fintechTerang => 'Terang ala aplikasi bank',
      DnThemeChoice.midnightNeon => 'Navy-hitam + cyan neon menyala',
      DnThemeChoice.pastelEstetik => 'Peach–lavender lembut, kalem',
      DnThemeChoice.royalHitamEmas => 'Hitam pekat + emas, premium',
      DnThemeChoice.cyberTerminal => 'Hitam + hijau fosfor ala terminal',
    };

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

  static const midnightNeon = DnPalette(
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
    infoBg: Color(0xFF0E2145),
    infoText: Color(0xFFBFD8F2),
    green: Color(0xFF2FD65F),
    fieldEdge: Color(0xFF26355A),
  );

  static const emeraldGlass = DnPalette(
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
    infoBg: Color(0xFF0E2E22),
    infoText: Color(0xFFBFE8D2),
    green: Color(0xFF2FD65F),
    fieldEdge: Color(0xFF1E4630),
  );

  static const fintechTerang = DnPalette(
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
    infoBg: Color(0xFFE3EFFC),
    infoText: Color(0xFF175CD3),
    green: Color(0xFF12A150),
    fieldEdge: Color(0xFFCBDAEA),
  );

  static const pastelEstetik = DnPalette(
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
    infoBg: Color(0xFFE6E9FB),
    infoText: Color(0xFF4B4BC4),
    green: Color(0xFF3FA46A),
    fieldEdge: Color(0xFFEADCE8),
  );

  static const royalHitamEmas = DnPalette(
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
    infoBg: Color(0xFF221B0E),
    infoText: Color(0xFFEAD9A0),
    green: Color(0xFF4CAF6D),
    fieldEdge: Color(0xFF3A3018),
  );

  static const cyberTerminal = DnPalette(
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
    infoBg: Color(0xFF071A0D),
    infoText: Color(0xFF7DFF9E),
    green: Color(0xFF33FF66),
    fieldEdge: Color(0xFF1A3D24),
  );
}

DnPalette dnPaletteFor(DnThemeChoice c) => switch (c) {
      DnThemeChoice.emeraldGlass => DnPalette.emeraldGlass,
      DnThemeChoice.fintechTerang => DnPalette.fintechTerang,
      DnThemeChoice.midnightNeon => DnPalette.midnightNeon,
      DnThemeChoice.pastelEstetik => DnPalette.pastelEstetik,
      DnThemeChoice.royalHitamEmas => DnPalette.royalHitamEmas,
      DnThemeChoice.cyberTerminal => DnPalette.cyberTerminal,
    };

/// Tema aktif (bawaan: Fintech Terang — keputusan bos Revisi 3).
final ValueNotifier<DnThemeChoice> dnTheme =
    ValueNotifier<DnThemeChoice>(DnThemeChoice.fintechTerang);

DnPalette get dnPalette => dnPaletteFor(dnTheme.value);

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

const String _themeKey = 'theme';

Future<void> loadDnTheme() async {
  final prefs = await SharedPreferences.getInstance();
  final name = prefs.getString(_themeKey);
  if (name != null) {
    for (final c in DnThemeChoice.values) {
      if (c.name == name) {
        dnTheme.value = c;
        break;
      }
    }
  }
}

Future<void> saveDnTheme(DnThemeChoice c) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_themeKey, c.name);
  dnTheme.value = c;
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

/// Pemilih tema manual (model TM): daftar 6 gaya dengan contoh warna;
/// mengembalikan pilihan yang dikonfirmasi OK, atau null bila batal.
Future<DnThemeChoice?> showDnThemePicker(BuildContext context) {
  var selected = dnTheme.value;
  return showDialog<DnThemeChoice>(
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
                for (final c in DnThemeChoice.values)
                  ListTile(
                    leading: _ThemeSwatch(choice: c),
                    title: Text(dnThemeLabel(c)),
                    subtitle: Text(dnThemeTagline(c)),
                    trailing: selected == c
                        ? Icon(Icons.check_circle, color: DnColors.accent)
                        : Icon(Icons.circle_outlined,
                            color: DnColors.textFaint),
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

class _ThemeSwatch extends StatelessWidget {
  final DnThemeChoice choice;
  const _ThemeSwatch({required this.choice});

  @override
  Widget build(BuildContext context) {
    final p = dnPaletteFor(choice);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: p.background,
        border: Border.all(color: p.accent, width: 2),
      ),
      child: Center(
        child: Container(
          width: 12,
          height: 12,
          color: p.money,
        ),
      ),
    );
  }
}

/// Strip teks berjalan "DN MAPS •" di kepala layar — diketuk untuk
/// membuka pemilih tema (model marquee TM "TM DESIGN BY DN").
class MarqueeStrip extends StatefulWidget {
  final String text;
  final VoidCallback? onTap;
  const MarqueeStrip({super.key, this.text = 'DN MAPS', this.onTap});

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
    if (widget.onTap == null) return strip;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: strip,
    );
  }
}
