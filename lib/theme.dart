import 'package:flutter/material.dart';

class AppThemes {
  AppThemes._();

  // Sacred Lotus & Saffron brand palette
  static const primarySaffron = Color(0xFFC25922);
  static const secondaryMaroon = Color(0xFF7A2E28);
  static const accentGold = Color(0xFFD49B38);

  static const _lightBg = Color(0xFFFBF7F0);
  static const _lightSurface = Color(0xFFFFFFFF);
  static const _lightContainer = Color(0xFFF4E7D4);
  static const _lightInk = Color(0xFF241B14);
  static const _lightMuted = Color(0xFF6B5848);
  static const _lightOutline = Color(0xFFE3D4BE);

  static const _sepiaBg = Color(0xFFF3E8D2);
  static const _sepiaSurface = Color(0xFFF8EFE0);
  static const _sepiaContainer = Color(0xFFE7D6B8);
  static const _sepiaInk = Color(0xFF3A2B1C);
  static const _sepiaMuted = Color(0xFF6E5740);
  static const _sepiaOutline = Color(0xFFD5C1A0);

  static const _darkBg = Color(0xFF161210);
  static const _darkSurface = Color(0xFF211A16);
  static const _darkContainer = Color(0xFF2E241E);
  static const _darkPrimary = Color(0xFFF09A56);
  static const _darkInk = Color(0xFFF2E8DC);
  static const _darkMuted = Color(0xFFC2B2A2);
  static const _darkOutline = Color(0xFF3F322A);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primarySaffron,
      brightness: Brightness.light,
    ).copyWith(
      primary: primarySaffron,
      onPrimary: Colors.white,
      primaryContainer: _lightContainer,
      onPrimaryContainer: _lightInk,
      secondary: secondaryMaroon,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFF3DFDB),
      onSecondaryContainer: secondaryMaroon,
      tertiary: accentGold,
      surface: _lightSurface,
      onSurface: _lightInk,
      onSurfaceVariant: _lightMuted,
      outlineVariant: _lightOutline,
    );
    return _buildTheme(scheme, _lightBg, _lightOutline);
  }

  static ThemeData sepia() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primarySaffron,
      brightness: Brightness.light,
    ).copyWith(
      primary: const Color(0xFFA94B1D),
      onPrimary: Colors.white,
      primaryContainer: _sepiaContainer,
      onPrimaryContainer: _sepiaInk,
      secondary: secondaryMaroon,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFEAD4C4),
      onSecondaryContainer: _sepiaInk,
      tertiary: accentGold,
      surface: _sepiaSurface,
      onSurface: _sepiaInk,
      onSurfaceVariant: _sepiaMuted,
      outlineVariant: _sepiaOutline,
    );
    return _buildTheme(scheme, _sepiaBg, _sepiaOutline);
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primarySaffron,
      brightness: Brightness.dark,
    ).copyWith(
      primary: _darkPrimary,
      onPrimary: const Color(0xFF2C1406),
      primaryContainer: _darkContainer,
      onPrimaryContainer: _darkInk,
      secondary: const Color(0xFFD9877E),
      secondaryContainer: const Color(0xFF472522),
      onSecondaryContainer: _darkInk,
      tertiary: accentGold,
      surface: _darkSurface,
      onSurface: _darkInk,
      onSurfaceVariant: _darkMuted,
      outlineVariant: _darkOutline,
    );
    return _buildTheme(scheme, _darkBg, _darkOutline);
  }

  static ThemeData _buildTheme(
    ColorScheme scheme,
    Color scaffoldBg,
    Color borderColor,
  ) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor.withValues(alpha: 0.7)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide(color: borderColor),
        selectedColor: scheme.primaryContainer,
      ),
      sliderTheme: base.sliderTheme.copyWith(
        activeTrackColor: scheme.primary,
        thumbColor: scheme.primary,
        inactiveTrackColor: scheme.primaryContainer,
      ),
      dividerTheme: DividerThemeData(color: borderColor, thickness: 1),
    );
  }
}
