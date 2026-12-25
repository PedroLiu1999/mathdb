import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// MathDB brand palette and design tokens from `assets/logo/BRAND-GUIDELINES.md`.
abstract final class MathDbColors {
  // Core brand colors (strictly approved palette)
  static const scholarlyInk = Color(0xFF111827);
  static const proofVermilion = Color(0xFFC84B31);
  static const proofVermilionLight = Color(0xFFE05A3F);
  static const pureWhite = Color(0xFFFFFFFF);

  // Light neutrals
  static const lightCanvas = Color(0xFFF8F9FA);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSubtle = Color(0xFFF3F4F6);
  static const lightBorder = Color(0xFFE5E7EB);
  static const lightBorderStrong = Color(0xFFD1D5DB);
  static const lightSecondaryText = Color(0xFF4B5563);
  static const lightMutedText = Color(0xFF6B7280);

  // Dark neutrals
  static const darkCanvas = Color(0xFF111827);
  static const darkSurface = Color(0xFF18202F);
  static const darkElevated = Color(0xFF1F2937);
  static const darkBorder = Color(0xFF2E3748);
  static const darkBorderStrong = Color(0xFF3E4A5E);
  static const darkSecondaryText = Color(0xFF9CA3AF);
  static const darkMutedText = Color(0xFF6B7280);
}

/// Extension on [BuildContext] for quick access to semantic MathDB colors.
extension MathDbThemeContext on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get brandAccent =>
      isDark ? MathDbColors.proofVermilionLight : MathDbColors.proofVermilion;
  Color get surfaceColor =>
      isDark ? MathDbColors.darkSurface : MathDbColors.lightSurface;
  Color get subtleSurfaceColor =>
      isDark ? MathDbColors.darkElevated : MathDbColors.lightSubtle;
  Color get canvasColor =>
      isDark ? MathDbColors.darkCanvas : MathDbColors.lightCanvas;
  Color get borderColor =>
      isDark ? MathDbColors.darkBorder : MathDbColors.lightBorder;
  Color get borderStrongColor =>
      isDark ? MathDbColors.darkBorderStrong : MathDbColors.lightBorderStrong;
  Color get inkColor =>
      isDark ? MathDbColors.pureWhite : MathDbColors.scholarlyInk;
  Color get secondaryTextColor =>
      isDark ? MathDbColors.darkSecondaryText : MathDbColors.lightSecondaryText;
  Color get mutedTextColor =>
      isDark ? MathDbColors.darkMutedText : MathDbColors.lightMutedText;
}

/// Monospace text style helper (`JetBrains Mono` with system fallback).
TextStyle mathDbMonoStyle({
  double fontSize = 12,
  FontWeight fontWeight = FontWeight.w500,
  Color? color,
  double? letterSpacing,
  double? height,
}) {
  return GoogleFonts.jetBrainsMono(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}

/// Builds the light or dark ThemeData for MathDB.
ThemeData buildMathDbTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final accent =
      isDark ? MathDbColors.proofVermilionLight : MathDbColors.proofVermilion;
  final canvas = isDark ? MathDbColors.darkCanvas : MathDbColors.lightCanvas;
  final surface = isDark ? MathDbColors.darkSurface : MathDbColors.lightSurface;
  final subtle = isDark ? MathDbColors.darkElevated : MathDbColors.lightSubtle;
  final border = isDark ? MathDbColors.darkBorder : MathDbColors.lightBorder;
  final ink = isDark ? MathDbColors.pureWhite : MathDbColors.scholarlyInk;
  final secondary =
      isDark ? MathDbColors.darkSecondaryText : MathDbColors.lightSecondaryText;

  final baseTextTheme = ThemeData(brightness: brightness).textTheme;
  final textTheme = GoogleFonts.interTextTheme(baseTextTheme).copyWith(
    displaySmall: GoogleFonts.inter(
      fontSize: 28,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.6,
      height: 1.2,
      color: ink,
    ),
    headlineMedium: GoogleFonts.inter(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.4,
      height: 1.25,
      color: ink,
    ),
    headlineSmall: GoogleFonts.inter(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
      height: 1.3,
      color: ink,
    ),
    titleMedium: GoogleFonts.inter(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      height: 1.35,
      color: ink,
    ),
    titleSmall: GoogleFonts.inter(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      height: 1.35,
      color: ink,
    ),
    bodyMedium: GoogleFonts.inter(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.5,
      color: ink,
    ),
    bodySmall: GoogleFonts.inter(
      fontSize: 12.5,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: secondary,
    ),
    labelMedium: GoogleFonts.inter(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
      color: secondary,
    ),
    labelSmall: GoogleFonts.inter(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.5,
      color: secondary,
    ),
  );

  final colorScheme = ColorScheme(
    brightness: brightness,
    primary: accent,
    onPrimary: MathDbColors.pureWhite,
    secondary: isDark ? MathDbColors.pureWhite : MathDbColors.scholarlyInk,
    onSecondary: isDark ? MathDbColors.scholarlyInk : MathDbColors.pureWhite,
    error: accent,
    onError: MathDbColors.pureWhite,
    surface: surface,
    onSurface: ink,
    surfaceContainerHighest: subtle,
    outline: border,
    outlineVariant: border,
  );

  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(6),
    borderSide: BorderSide(color: border),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: canvas,
    textTheme: textTheme,
    dividerColor: border,
    dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: border),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: surface,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: border)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: surface,
      indicatorColor: accent.withValues(alpha: 0.12),
      selectedIconTheme: IconThemeData(color: accent, size: 22),
      unselectedIconTheme: IconThemeData(color: secondary, size: 22),
      selectedLabelTextStyle: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      unselectedLabelTextStyle: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: secondary,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      elevation: 0,
      indicatorColor: accent.withValues(alpha: 0.14),
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return IconThemeData(color: accent, size: 22);
        }
        return IconThemeData(color: secondary, size: 22);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: ink,
          );
        }
        return GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: secondary,
        );
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      hintStyle: GoogleFonts.inter(fontSize: 13.5, color: secondary),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: accent, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor:
            isDark ? MathDbColors.pureWhite : MathDbColors.scholarlyInk,
        foregroundColor:
            isDark ? MathDbColors.scholarlyInk : MathDbColors.pureWhite,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        side: BorderSide(color: border),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: subtle,
      selectedColor: accent.withValues(alpha: 0.14),
      side: BorderSide(color: border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      labelStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(border),
      radius: const Radius.circular(4),
      thickness: WidgetStateProperty.all(6),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: isDark ? MathDbColors.pureWhite : MathDbColors.scholarlyInk,
        borderRadius: BorderRadius.circular(4),
      ),
      textStyle: GoogleFonts.inter(
        fontSize: 12,
        color: isDark ? MathDbColors.scholarlyInk : MathDbColors.pureWhite,
      ),
    ),
  );
}
