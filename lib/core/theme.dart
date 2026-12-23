import 'package:flutter/material.dart';

class WelMedTheme {
  // Minimal Naturalist Sanctuary Palette (Sienna, Terracotta, Cream & Teal)
  static const Color primaryMaroon = Color(0xFF922B20); // Earth Sienna / Terracotta
  static const Color terracotta = Color(0xFF922B20);
  static const Color primaryDark = Color(0xFF410000);
  static const Color primaryLight = Color(0xFFB24335);
  static const Color tertiaryTeal = Color(0xFF005860); // Sanctuary Teal
  static const Color sanctuaryTeal = Color(0xFF005860);
  static const Color sageGreen = Color(0xFF2E6B4F); // Deep Sage Green
  
  // Status Colors
  static const Color statusTaken = Color(0xFF496800); // Natural Olive / Forest Green
  static const Color statusLate = Color(0xFFBA1A1A); // Crimson Alert
  static const Color statusSkipped = Color(0xFFB45309); // Amber Earth
  static const Color statusUpcoming = Color(0xFF0F727C); // Deep Ocean Teal
  static const Color statusArchived = Color(0xFF87736B); // Soft Earth Stone

  // Surfaces & Backgrounds
  static const Color background = Color(0xFFFBFBE2); // Warm Cream
  static const Color surface = Color(0xFFF5F5DC); // Soft Linen
  static const Color surfaceSubtle = Color(0xFFEFEFD7);
  static const Color textPrimary = Color(0xFF1B1D0E); // Deep Forest Ink
  static const Color textSecondary = Color(0xFF54433C); // Warm Umber
  static const Color textMuted = Color(0xFF6F5F56); // Sandstone
  static const Color border = Color(0xFFE4DCD7); // Muted Line

  // Dark Naturalist Sanctuary Palette (Starry night over mountain silhouettes)
  static const Color darkBackground = Color(0xFF131512); // Deep Charcoal Night
  static const Color darkSurface = Color(0xFF1F221D); // Night Moss Slate
  static const Color darkSurfaceSubtle = Color(0xFF282B24);
  static const Color darkTextPrimary = Color(0xFFEDE9E3); // Crisp Moonlight Cream
  static const Color darkTextSecondary = Color(0xFFC8C0B7); // Warm Sand
  static const Color darkTextMuted = Color(0xFF867E77);
  static const Color darkBorder = Color(0xFF33372E);
  static const Color darkPrimary = Color(0xFFE07364); // Vibrant Terracotta for Dark surfaces
  static const Color darkSecondary = Color(0xFF38B2AC); // Sanctuary Cyan/Teal for Dark surfaces
  static const Color darkSageGreen = Color(0xFF5DB389);

  // Theme-aware Helper Methods
  static Color textPrimaryOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkTextPrimary : textPrimary;

  static Color textSecondaryOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkTextSecondary : textSecondary;

  static Color textMutedOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkTextMuted : textMuted;

  static Color primaryOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkPrimary : primaryMaroon;

  static Color secondaryOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSecondary : tertiaryTeal;

  static Color surfaceOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSurface : surface;

  static Color surfaceSubtleOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSurfaceSubtle : surfaceSubtle;

  static Color borderOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkBorder : border;

  // Design Tokens — Spacing
  static const double spacingXS = 4.0;
  static const double spacingS = 8.0;
  static const double spacingM = 12.0;
  static const double spacingL = 16.0;
  static const double spacingXL = 24.0;

  // Design Tokens — Sizing
  static const double minTouchTarget = 48.0;
  static const double iconSizeS = 18.0;
  static const double iconSizeM = 24.0;

  // Design Tokens — Radii
  static const double radiusS = 8.0;
  static const double radiusM = 16.0;
  static const double radiusL = 24.0;

  static ThemeData get themeData => getLightTheme();

  static ThemeData getLightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: Colors.transparent,
      primaryColor: primaryMaroon,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryMaroon,
        brightness: Brightness.light,
        primary: primaryMaroon,
        secondary: tertiaryTeal,
        surface: surface,
      ),
      fontFamily: 'Segoe UI',
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
        displayMedium: TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
        displaySmall: TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
        headlineLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.w900),
        headlineMedium: TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
        headlineSmall: TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
        titleLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
        titleSmall: TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: textPrimary),
        bodyMedium: TextStyle(color: textPrimary),
        bodySmall: TextStyle(color: textSecondary),
        labelLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
        labelMedium: TextStyle(color: textSecondary),
        labelSmall: TextStyle(color: textMuted),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceSubtle,
        labelStyle: const TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
        side: const BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: surface,
        titleTextStyle: TextStyle(color: textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
        contentTextStyle: TextStyle(color: textSecondary, fontSize: 14),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: primaryMaroon),
        titleTextStyle: TextStyle(
          color: primaryMaroon,
          fontSize: 22,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.5,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white.withValues(alpha: 0.5),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Colors.white, width: 1.2),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryMaroon,
          foregroundColor: Colors.white,
          elevation: 4,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        selectedItemColor: primaryMaroon,
        unselectedItemColor: textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceSubtle,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusS),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusS),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusS),
          borderSide: const BorderSide(color: primaryMaroon, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusS),
          borderSide: const BorderSide(color: statusLate),
        ),
        labelStyle: const TextStyle(color: textSecondary),
        hintStyle: const TextStyle(color: textMuted),
      ),
    );
  }

  static ThemeData getDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.transparent,
      primaryColor: const Color(0xFFD67362),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFD67362),
        brightness: Brightness.dark,
        primary: const Color(0xFFD67362),
        secondary: const Color(0xFF38B2AC),
        surface: darkSurface,
      ),
      fontFamily: 'Segoe UI',
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.bold),
        displayMedium: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.bold),
        displaySmall: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.bold),
        headlineLarge: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.w900),
        headlineMedium: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.bold),
        headlineSmall: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.bold),
        titleLarge: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.w700),
        titleSmall: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: darkTextPrimary),
        bodyMedium: TextStyle(color: darkTextPrimary),
        bodySmall: TextStyle(color: darkTextSecondary),
        labelLarge: TextStyle(color: darkTextPrimary, fontWeight: FontWeight.w700),
        labelMedium: TextStyle(color: darkTextSecondary),
        labelSmall: TextStyle(color: darkTextMuted),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: darkSurfaceSubtle,
        labelStyle: const TextStyle(color: darkTextPrimary, fontWeight: FontWeight.w600),
        side: const BorderSide(color: darkBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: darkSurface,
        titleTextStyle: TextStyle(color: darkTextPrimary, fontSize: 18, fontWeight: FontWeight.bold),
        contentTextStyle: TextStyle(color: darkTextSecondary, fontSize: 14),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: Color(0xFFD67362)),
        titleTextStyle: TextStyle(
          color: Color(0xFFD67362),
          fontSize: 22,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.5,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white.withValues(alpha: 0.08),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.15), width: 1.2),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFD67362),
          foregroundColor: Colors.white,
          elevation: 4,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        selectedItemColor: Color(0xFFD67362),
        unselectedItemColor: darkTextMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurfaceSubtle,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusS),
          borderSide: const BorderSide(color: darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusS),
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusS),
          borderSide: const BorderSide(color: Color(0xFFD67362), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusS),
          borderSide: const BorderSide(color: statusLate),
        ),
        labelStyle: const TextStyle(color: darkTextSecondary),
        hintStyle: const TextStyle(color: darkTextMuted),
      ),
    );
  }
}

/// Extension for easy access to theme-aware WelMed colors.
/// Usage: `final colors = context.welmedColors;`
extension WelMedColors on BuildContext {
  bool get _isDark => Theme.of(this).brightness == Brightness.dark;
  bool get isDark => _isDark;

  Color get welmedTextPrimary => _isDark ? WelMedTheme.darkTextPrimary : WelMedTheme.textPrimary;
  Color get welmedTextSecondary => _isDark ? WelMedTheme.darkTextSecondary : WelMedTheme.textSecondary;
  Color get welmedTextMuted => _isDark ? WelMedTheme.darkTextMuted : WelMedTheme.textMuted;
  Color get welmedPrimary => _isDark ? WelMedTheme.darkPrimary : WelMedTheme.primaryMaroon;
  Color get welmedSecondary => _isDark ? WelMedTheme.darkSecondary : WelMedTheme.sanctuaryTeal;
  Color get welmedBackground => _isDark ? WelMedTheme.darkBackground : WelMedTheme.background;
  Color get welmedSurface => _isDark ? WelMedTheme.darkSurface : WelMedTheme.surface;
  Color get welmedSurfaceSubtle => _isDark ? WelMedTheme.darkSurfaceSubtle : WelMedTheme.surfaceSubtle;
  Color get welmedBorder => _isDark ? WelMedTheme.darkBorder : WelMedTheme.border;
  Color get welmedBadgeBg => _isDark ? Colors.white.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.75);
}
