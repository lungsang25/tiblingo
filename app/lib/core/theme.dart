import 'package:flutter/material.dart';

/// App palette. `brand` is Tib the yak's brown fur and is the main theme
/// colour; green is kept only to mean "correct" / "good".
abstract final class AppColors {
  static const brand = Color(0xFFD4823C);
  static const brandDark = Color(0xFFA85E22);
  static const brandLight = Color(0xFFFBE8D3);
  static const green = Color(0xFF58CC02);
  static const greenDark = Color(0xFF58A700);
  static const greenLight = Color(0xFFD7FFB8);
  static const blue = Color(0xFF1CB0F6);
  static const blueDark = Color(0xFF1899D6);
  static const blueLight = Color(0xFFDDF4FF);
  static const red = Color(0xFFFF4B4B);
  static const redDark = Color(0xFFEA2B2B);
  static const redLight = Color(0xFFFFDFE0);
  static const gold = Color(0xFFFFC800);
  static const goldDark = Color(0xFFE5A500);
  static const orange = Color(0xFFFF9600);
  static const purple = Color(0xFFCE82FF);

  static const ink = Color(0xFF4B4B4B);
  static const muted = Color(0xFF777777);
  static const faint = Color(0xFFAFAFAF);
  static const border = Color(0xFFE5E5E5);
  static const snow = Color(0xFFF7F7F7);
  static const locked = Color(0xFFE5E5E5);
  static const lockedDark = Color(0xFFB7B7B7);
}

/// A darker shade used for the 3D "lip" under buttons and nodes.
Color darken(Color c, [double amount = 0.12]) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
}

Color parseHex(String hex) {
  final v = hex.replaceFirst('#', '');
  return Color(int.parse(v.length == 6 ? 'FF$v' : v, radix: 16));
}

const tibetanFont = 'NotoSerifTibetan';

TextStyle tibetanStyle({
  double size = 22,
  Color color = AppColors.ink,
  FontWeight? weight,
}) => TextStyle(
  fontFamily: tibetanFont,
  fontSize: size,
  color: color,
  height: 1.6,
  fontWeight: weight,
);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Nunito',
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.brand,
      primary: AppColors.brand,
    ),
    scaffoldBackgroundColor: Colors.white,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.faint,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: 'Nunito',
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.muted,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.snow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: const TextStyle(
        color: AppColors.faint,
        fontWeight: FontWeight.w600,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.blue, width: 2),
      ),
    ),
    dividerColor: AppColors.border,
  );
}
