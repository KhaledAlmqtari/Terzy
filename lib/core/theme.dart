/// @file theme.dart
/// ثيم التطبيق — تطبيق Terzy.
/// ألوان وخطوط وستايلات الوضع الفاتح والداكن مع دوال مساعدة.
library;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';

/// ثيم التطبيق فاتح/داكن مع الوان ودوال تكيفية.
class AppTheme {
  static const Color primaryColor = Color(0xFF2B5B84); // A sophisticated tailor blue
  static const Color secondaryColor = Color(0xFFD4AF37); // Gold accent for premium feel
  static const Color backgroundColor = Color(0xFFF5F7FA);
  static const Color cardColor = Colors.white;
  static const Color textPrimaryColor = Color(0xFF2C3E50);
  static const Color textSecondaryColor = Color(0xFF7F8C8D);
  static const Color dangerColor = Color(0xFFE74C3C);
  static const Color successColor = Color(0xFF2ECC71);

  // Dark theme colors
  static const Color darkBackgroundColor = Color(0xFF121212);
  static const Color darkCardColor = Color(0xFF1E1E1E);
  static const Color darkSurfaceColor = Color(0xFF252525);
  static const Color darkTextPrimaryColor = Color(0xFFECF0F1);
  static const Color darkTextSecondaryColor = Color(0xFF95A5A6);
  static const Color darkSecondaryColor = Color(0xFFE6C15A); // lighter gold for dark bg

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,
      // fontFamily: يتم اختيار نوع الخط ديناميكياً بناءً على لغة النظام الحالية
      // إذا كانت اللغة 'en' (إنجليزية)، يتم اختيار خط 'Inter' لأنه يبدو عصرياً ومناسباً جداً للحروف اللاتينية
      // أما إذا كانت لغة أخرى (مثل العربية)، يتم استخدام خط 'Cairo' المصمم خصيصاً ليناسب الخطوط العربية
      fontFamily: Get.locale?.languageCode == 'en'
          ? GoogleFonts.inter().fontFamily
          : GoogleFonts.cairo().fontFamily,
      colorScheme: ColorScheme.light(
        primary: primaryColor,
        secondary: secondaryColor,
        error: dangerColor,
        surface: cardColor,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 1,
      ),
elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            height: 1.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 14, height: 1.2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          textStyle: const TextStyle(fontSize: 14, height: 1.2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: cardColor,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        indicatorColor: primaryColor.withValues(alpha: 0.15),
      ),
      dividerTheme: const DividerThemeData(color: Color(0xFFE0E0E0)),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: darkBackgroundColor,
      fontFamily: Get.locale?.languageCode == 'en'
          ? GoogleFonts.inter().fontFamily
          : GoogleFonts.cairo().fontFamily,
      colorScheme: ColorScheme.dark(
        primary: primaryColor,
        secondary: darkSecondaryColor,
        error: dangerColor,
        surface: darkCardColor,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        onSurface: darkTextPrimaryColor,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: darkSurfaceColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: darkTextPrimaryColor),
        titleTextStyle: const TextStyle(
          color: darkTextPrimaryColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: const CardThemeData(
        color: darkCardColor,
        elevation: 1,
      ),
elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            height: 1.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 14, height: 1.2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          textStyle: const TextStyle(fontSize: 14, height: 1.2),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkCardColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade700),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        labelStyle: const TextStyle(color: darkTextSecondaryColor),
        hintStyle: const TextStyle(color: darkTextSecondaryColor),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: darkCardColor,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: darkSurfaceColor,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkSurfaceColor,
        indicatorColor: primaryColor.withValues(alpha: 0.3),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return const IconThemeData(color: darkTextPrimaryColor);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return const TextStyle(color: darkTextPrimaryColor);
        }),
      ),
      dividerTheme: const DividerThemeData(color: Color(0xFF3A3A3A)),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

// Helper to pick text color based on brightness
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  // ---- Adaptive color helpers for dark/light theme support ----

  static Color bg(BuildContext context) =>
      isDark(context) ? darkBackgroundColor : backgroundColor;

  static Color card(BuildContext context) =>
      isDark(context) ? darkCardColor : cardColor;

  static Color surface(BuildContext context) =>
      isDark(context) ? darkSurfaceColor : Colors.white;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? darkTextPrimaryColor : textPrimaryColor;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? darkTextSecondaryColor : textSecondaryColor;

  static Color border(BuildContext context) =>
      isDark(context) ? Colors.grey.shade700 : Colors.grey.shade200;

  static Color inputFill(BuildContext context) =>
      isDark(context) ? darkCardColor : Colors.white;

  static Color inputText(BuildContext context) =>
      isDark(context) ? darkTextPrimaryColor : textPrimaryColor;

  static Color chipBg(BuildContext context, {Color? lightColor}) =>
      isDark(context) ? darkCardColor : (lightColor ?? Colors.white);

  static Color icon(BuildContext context) =>
      isDark(context) ? darkTextPrimaryColor : textPrimaryColor;

  static Color divider(BuildContext context) =>
      isDark(context) ? const Color(0xFF3A3A3A) : const Color(0xFFE0E0E0);

  // Dropdown / segmented / dialog text color
  static Color onSurface(BuildContext context) =>
      isDark(context) ? darkTextPrimaryColor : textPrimaryColor;
}
