import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light() => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kLightPrimary,
      brightness: Brightness.light,
    ).copyWith(
      surface: kLightBackground,
      onSurface: kLightForeground,
      primary: kLightPrimary,
      onPrimary: kLightPrimaryFg,
      surfaceContainerHighest: kLightCard,
    ),
    scaffoldBackgroundColor: kLightBackground,
    cardColor: kLightCard,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: kLightBackground,
      foregroundColor: kLightForeground,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    dividerColor: kLightBorder,
    cardTheme: CardThemeData(
      color: kLightCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kLightBorder),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kLightPrimary,
        foregroundColor: kLightPrimaryFg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? kLightPrimary : kLightMutedFg),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? kLightPrimary.withOpacity(0.5) : kLightBorder),
    ),
  );

  static ThemeData dark() => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kDarkPrimary,
      brightness: Brightness.dark,
    ).copyWith(
      surface: kDarkBackground,
      onSurface: kDarkForeground,
      primary: kDarkPrimary,
      onPrimary: kDarkPrimaryFg,
      surfaceContainerHighest: kDarkCard,
    ),
    scaffoldBackgroundColor: kDarkBackground,
    cardColor: kDarkCard,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: kDarkBackground,
      foregroundColor: kDarkForeground,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    dividerColor: kDarkBorder,
    cardTheme: CardThemeData(
      color: kDarkCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kDarkBorder),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kDarkPrimary,
        foregroundColor: kDarkPrimaryFg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? kDarkPrimary : kDarkMutedFg),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? kDarkPrimary.withOpacity(0.5) : kDarkBorder),
    ),
  );
}
