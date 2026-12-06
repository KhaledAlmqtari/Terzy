/// @file theme_controller.dart
/// متحكم المظهر — تطبيق Terzy.
/// إدارة الوضع فاتح/داكن/نظام مع الحفظ المحلي.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// متحكم المظهر: فاتح/داكن/نظام مع حفظ التفضيل.
class ThemeController extends GetxController {
  static const String _themeKey = 'themeMode';

  final Rx<ThemeMode> mode = ThemeMode.light.obs;

@override
  void onInit() {
    super.onInit();
    _loadTheme();
  }

/// Loads the theme synchronously before app startup (used in main.dart).
  Future<void> loadThemeForStartup() => _loadTheme();

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_themeKey);
    if (saved == 'dark') {
      mode.value = ThemeMode.dark;
    } else if (saved == 'light') {
      mode.value = ThemeMode.light;
    } else {
      mode.value = ThemeMode.system;
    }
  }

  bool get isDark => mode.value == ThemeMode.dark;

  Future<void> toggleTheme() async {
    mode.value = isDark ? ThemeMode.light : ThemeMode.dark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.value.name);
  }

  Future<void> setMode(ThemeMode newMode) async {
    mode.value = newMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, newMode.name);
  }
}
