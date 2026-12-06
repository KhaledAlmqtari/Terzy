/// @file main.dart
/// نقطة دخول التطبيق — تطبيق Terzy.
/// تهيئة الإشعارات وقاعدة البيانات والإعدادات والثيم واللغة ثم تشغيل TerzyApp.
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:terzy/database/database_helper.dart';
import 'core/theme.dart';
import 'controllers/auth_controller.dart';
import 'controllers/language_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/theme_controller.dart';
import 'core/languages/translations.dart';
import 'services/notification_service.dart';
import 'views/splash/splash_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Notification Service
  try {
    await NotificationService().initialize();
  } catch (e) {
    debugPrint('Notification initialization error: $e');
  }

  // Initialize DB helper
  await DatabaseHelper.instance.database;

  // Initialize and load settings before running app
  final settingsController = SettingsController();
  await settingsController.loadSettings();
  Get.put(settingsController, permanent: true);

  // Initialize theme controller
  final themeController = ThemeController();
  await themeController.loadThemeForStartup();
  Get.put(themeController, permanent: true);

  // Initialize language controller
  final languageController = LanguageController();
  await languageController.loadLanguageForStartup();
  Get.put(languageController, permanent: true);

  // Initialize date formatting for both locales
  try {
    await initializeDateFormatting('ar', null);
  } catch (_) {}
  try {
    await initializeDateFormatting('en', null);
  } catch (_) {}

  runApp(const TerzyApp());
}

class TerzyApp extends StatelessWidget {
  const TerzyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final themeController = Get.find<ThemeController>();
      final languageController = Get.find<LanguageController>();
      return GetMaterialApp(
        title: 'Terzy v2',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeController.mode.value,
        debugShowCheckedModeBanner: false,
        // locale: يتم قراءة اللغة الحالية من المتحكم (مثلاً 'ar' أو 'en')
        // عند تغييرها، سيقوم GetX تلقائياً بقلب اتجاه التطبيق LTR/RTL
        locale: languageController.locale,
        // fallbackLocale: اللغة البديلة في حال فشل تحميل لغة معينة أو كانت غير متوفرة
        fallbackLocale: const Locale('ar', 'AE'),
        // translations: يتم استدعاء القاموس الخاص بالتطبيق والذي يحتوي على النصوص بجميع اللغات
        translations: AppTranslations(),
        // اللغات التي يدعمها التطبيق بالكامل (يستخدمها محرك Flutter لضبط الاتجاهات والخطوط الأساسية)
        supportedLocales: const [
          Locale('ar', 'AE'), // اللغة العربية - من اليمين لليسار (RTL)
          Locale('en', 'US'), // اللغة الإنجليزية - من اليسار لليمين (LTR)
        ],
        // مفوضات الترجمة الأساسية للمكونات الجاهزة في Flutter (مثل القوائم والتواريخ)
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const SplashView(),
        onInit: () {
          Get.put(AuthController());
        },
      );
    });
  }
}
