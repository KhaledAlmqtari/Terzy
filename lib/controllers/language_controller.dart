/// @file language_controller.dart
/// متحكم اللغة — تطبيق Terzy.
/// تبديل وحفظ اللغة (ar/en) وتحديث اتجاه التطبيق RTL/LTR.
library;

import 'package:flutter/material.dart' show Locale;
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/languages/translations.dart' as terzy_translations;

/// متحكم اللغة: عربي افتراضياً مع حفظ محلي وقلب RTL/LTR تلقائياً.
class LanguageController extends GetxController {
  static const String _langKey = 'appLanguage';

  final RxString currentLanguage = 'ar'.obs;
  final RxBool isRtl = true.obs;

  bool get isArabic => currentLanguage.value == 'ar';
  bool get isEnglish => currentLanguage.value == 'en';


  /// Loads the saved language synchronously before app startup (used in main.dart).
  Future<void> loadLanguageForStartup() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_langKey) ?? 'ar';
    await setLanguage(saved, persist: false);
  }

  Future<void> setLanguage(String lang, {bool persist = true}) async {
    currentLanguage.value = lang;
isRtl.value = lang == 'ar';
    terzy_translations.Translations.setCurrent(lang);
    if (persist) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_langKey, lang);
    }
    Get.updateLocale(locale);
  }

  Locale get locale => Locale(currentLanguage.value, isArabic ? 'AE' : 'US');

  Future<void> toggleLanguage() async {
    await setLanguage(isArabic ? 'en' : 'ar');
  }
}
