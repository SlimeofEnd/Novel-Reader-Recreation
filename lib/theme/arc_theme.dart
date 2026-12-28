import 'package:material_ui/material_ui.dart';
import '../models/reader_settings.dart';

class ArcPalette {
  const ArcPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.accentSoft,
    required this.readerBg,
    required this.readerText,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color accentSoft;
  final Color readerBg;
  final Color readerText;

  static const light = ArcPalette(
    brightness: Brightness.light,
    background: Color(0xFFFAF8F4),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF3EFE8),
    border: Color(0xFFE6DFD3),
    textPrimary: Color(0xFF1F1C18),
    textSecondary: Color(0xFF6B6257),
    accent: Color(0xFFC27A2C),
    accentSoft: Color(0xFFF5E6D3),
    readerBg: Color(0xFFFAF8F4),
    readerText: Color(0xFF211E1A),
  );

  static const sepia = ArcPalette(
    brightness: Brightness.light,
    background: Color(0xFFF3EBD6),
    surface: Color(0xFFFAF4E4),
    surfaceElevated: Color(0xFFEAE0C7),
    border: Color(0xFFD9CBAE),
    textPrimary: Color(0xFF392E22),
    textSecondary: Color(0xFF72614D),
    accent: Color(0xFF9C5D24),
    accentSoft: Color(0xFFE8D7B9),
    readerBg: Color(0xFFF4ECD8),
    readerText: Color(0xFF3B2F23),
  );

  static const dark = ArcPalette(
    brightness: Brightness.dark,
    background: Color(0xFF131317),
    surface: Color(0xFF1C1C22),
    surfaceElevated: Color(0xFF25252D),
    border: Color(0xFF2F2F3A),
    textPrimary: Color(0xFFECE9E2),
    textSecondary: Color(0xFF9E9A93),
    accent: Color(0xFFE5A955),
    accentSoft: Color(0xFF33281A),
    readerBg: Color(0xFF16161B),
    readerText: Color(0xFFE2DFD8),
  );

  static const amoled = ArcPalette(
    brightness: Brightness.dark,
    background: Color(0xFF000000),
    surface: Color(0xFF0B0B0D),
    surfaceElevated: Color(0xFF141418),
    border: Color(0xFF222228),
    textPrimary: Color(0xFFDFDBD3),
    textSecondary: Color(0xFF8C877F),
    accent: Color(0xFFDCA14E),
    accentSoft: Color(0xFF241B10),
    readerBg: Color(0xFF000000),
    readerText: Color(0xFFD3CFC7),
  );

  static const eInk = ArcPalette(
    brightness: Brightness.light,
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    border: Color(0xFF000000),
    textPrimary: Color(0xFF000000),
    textSecondary: Color(0xFF262626),
    accent: Color(0xFF000000),
    accentSoft: Color(0xFFEEEEEE),
    readerBg: Color(0xFFFFFFFF),
    readerText: Color(0xFF000000),
  );

  static ArcPalette fromSettings(ReaderSettings s) {
    if (s.eInkMode) return eInk;
    switch (s.themeId) {
      case ReaderThemeId.light:
        return light;
      case ReaderThemeId.sepia:
        return sepia;
      case ReaderThemeId.dark:
        return dark;
      case ReaderThemeId.amoled:
        return amoled;
      case ReaderThemeId.custom:
        final bg = Color(s.customBgHex);
        final fg = Color(s.customTextHex);
        final isDark = bg.computeLuminance() < 0.5;
        return ArcPalette(
          brightness: isDark ? Brightness.dark : Brightness.light,
          background: bg,
          surface: Color.lerp(bg, isDark ? Colors.white : Colors.black, 0.05)!,
          surfaceElevated:
              Color.lerp(bg, isDark ? Colors.white : Colors.black, 0.1)!,
          border: Color.lerp(bg, fg, 0.18)!,
          textPrimary: fg,
          textSecondary: fg.withValues(alpha: 0.7),
          accent: isDark ? const Color(0xFFE5A955) : const Color(0xFFB56E25),
          accentSoft:
              (isDark ? const Color(0xFFE5A955) : const Color(0xFFB56E25))
                  .withValues(alpha: 0.18),
          readerBg: bg,
          readerText: fg,
        );
    }
  }
}

ThemeData buildArcTheme(ArcPalette p, {bool eInk = false}) {
  final scheme = ColorScheme(
    brightness: p.brightness,
    primary: p.accent,
    onPrimary: p.brightness == Brightness.dark ? const Color(0xFF1A140B) : Colors.white,
    secondary: p.accent,
    onSecondary: p.brightness == Brightness.dark ? const Color(0xFF1A140B) : Colors.white,
    error: const Color(0xFFD65A5A),
    onError: Colors.white,
    surface: p.surface,
    onSurface: p.textPrimary,
    outline: p.border,
    surfaceContainerHighest: p.surfaceElevated,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    dividerColor: p.border,
    splashFactory: eInk ? NoSplash.splashFactory : InkRipple.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      foregroundColor: p.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: p.textPrimary,
        fontSize: 21,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      color: p.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.border, width: eInk ? 1.4 : 1),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surfaceElevated,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.accent, width: 1.6),
      ),
      hintStyle: TextStyle(color: p.textSecondary),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.surfaceElevated,
      selectedColor: p.accentSoft,
      checkmarkColor: p.accent,
      side: BorderSide(color: p.border),
      labelStyle: TextStyle(
        color: p.textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: p.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor:
            p.brightness == Brightness.dark ? const Color(0xFF1A140B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.textPrimary,
        side: BorderSide(color: p.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: p.accentSoft,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return IconThemeData(color: p.accent, size: 23);
        }
        return IconThemeData(color: p.textSecondary, size: 22);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return TextStyle(
            color: p.accent,
            fontWeight: FontWeight.w700,
            fontSize: 11.5,
          );
        }
        return TextStyle(
          color: p.textSecondary,
          fontWeight: FontWeight.w500,
          fontSize: 11.5,
        );
      }),
    ),
  );
}

Color highlightColorValue(Object highlightName, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  switch (highlightName.toString()) {
    case 'HighlightColor.amber':
    case 'amber':
      return isDark ? const Color(0x66E5A955) : const Color(0x66F5C451);
    case 'HighlightColor.mint':
    case 'mint':
      return isDark ? const Color(0x5556C99E) : const Color(0x6670E0B2);
    case 'HighlightColor.sky':
    case 'sky':
      return isDark ? const Color(0x5556A8E8) : const Color(0x667EC8F8);
    case 'HighlightColor.rose':
    case 'rose':
      return isDark ? const Color(0x55E87495) : const Color(0x66F59BB5);
    default:
      return const Color(0x55E5A955);
  }
}

TextStyle readerTextStyle({
  required ReaderSettings settings,
  required Color color,
}) {
  String? family;
  List<String> fallback;
  switch (settings.fontFamily) {
    case ReaderFontFamily.serif:
      family = 'Georgia';
      fallback = const ['Merriweather', 'Lora', 'Times New Roman', 'serif'];
    case ReaderFontFamily.sans:
      family = 'Inter';
      fallback = const ['Roboto', 'Helvetica Neue', 'Arial', 'sans-serif'];
    case ReaderFontFamily.mono:
      family = 'Courier New';
      fallback = const ['JetBrains Mono', 'Menlo', 'monospace'];
    case ReaderFontFamily.humanist:
      family = 'Verdana';
      fallback = const ['Segoe UI', 'Open Sans', 'sans-serif'];
  }
  return TextStyle(
    fontFamily: family,
    fontFamilyFallback: fallback,
    fontSize: settings.fontSize,
    height: settings.lineHeight,
    color: color,
    letterSpacing: settings.fontFamily == ReaderFontFamily.humanist ? 0.45 : 0.1,
  );
}
