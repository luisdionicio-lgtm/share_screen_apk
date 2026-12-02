import 'package:flutter/material.dart';

abstract final class LinkColors {
  static const background = Color(0xFF070D1D);
  static const surface = Color(0xFF101B35);
  static const blue = Color(0xFF078BFF);
  static const purple = Color(0xFF713BFF);
  static const green = Color(0xFF20D98B);
  static const secondary = Color(0xFFA8B3C7);
  static const gradient = LinearGradient(colors: [blue, purple]);
}

ThemeData screenLinkTheme() => ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: LinkColors.background,
  colorScheme: ColorScheme.fromSeed(
    seedColor: LinkColors.blue,
    brightness: Brightness.dark,
    surface: LinkColors.surface,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: LinkColors.background,
    centerTitle: false,
  ),
  cardTheme: CardThemeData(
    color: LinkColors.surface,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: LinkColors.surface,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  ),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: LinkColors.surface,
    indicatorColor: Color(0xFF163E70),
  ),
  useMaterial3: true,
);
