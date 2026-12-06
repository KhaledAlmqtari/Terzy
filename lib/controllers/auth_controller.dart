/// @file auth_controller.dart
/// متحكم المصادقة — تطبيق Terzy.
/// إدارة التسجيل/الدخول/الخروج ومهلة الجلسة والتوجيه حسب حالة المستخدم.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';
import '../models/user_model.dart';
import '../views/auth/login_view.dart';
import '../views/dashboard/dashboard_view.dart';
import '../views/auth/register_view.dart';
import '../views/splash/onboarding_view.dart';

/// متحكم المصادقة: دخول بالرمز، مهلة جلسة 10 دقائق، وتوجيه أولي حسب الإعداد.
class AuthController extends GetxController with WidgetsBindingObserver {
  var isCheckingAuth = true.obs;
  var hasUsers = false.obs;
  
  
  static const int sessionTimeoutMinutes = 10;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _checkInitialState();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // Store the timestamp when app goes to background
      _saveLastActiveTime();
    } else if (state == AppLifecycleState.resumed) {
      // Check if session timed out when app comes back
      _checkSessionTimeout();
    }
  }

  Future<void> _saveLastActiveTime() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('lastActiveTime', DateTime.now().millisecondsSinceEpoch);
  }

  Future<void> _checkSessionTimeout() async {
    final prefs = await SharedPreferences.getInstance();
    final lastActive = prefs.getInt('lastActiveTime');
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

    if (isLoggedIn && lastActive != null) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final diff = now - lastActive;
      final diffMinutes = diff / (1000 * 60);

      if (diffMinutes >= sessionTimeoutMinutes) {
        // Force login again
        await prefs.setBool('isLoggedIn', false);
        Get.offAll(() => LoginView());
      }
    }
  }

  Future<void> _checkInitialState() async {
    // Artificial delay for splash effect
    await Future.delayed(const Duration(seconds: 3));

    final db = await DatabaseHelper.instance.database;
    final result = await db.query('users');
    hasUsers.value = result.isNotEmpty;

    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    final hasCompletedOnboarding = prefs.getBool('hasCompletedOnboarding') ?? false;

    isCheckingAuth.value = false;

    if (!hasCompletedOnboarding) {
      Get.offAll(() => const OnboardingView());
    } else if (isLoggedIn && hasUsers.value) {
      Get.offAll(() => DashboardView());
    } else if (!hasUsers.value) {
      Get.offAll(() => RegisterView());
    } else {
      Get.offAll(() => LoginView());
    }
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasCompletedOnboarding', true);
    
    if (hasUsers.value) {
      Get.offAll(() => LoginView());
    } else {
      Get.offAll(() => RegisterView());
    }
  }

  /// ينشئ أول مستخدم ويدخل مباشرة للوحة.
  Future<void> registerUser(String name, String pin) async {
    final db = await DatabaseHelper.instance.database;
    final user = User(name: name, pin: pin);
    await db.insert('users', user.toJson());
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('userName', name);
    await _saveLastActiveTime(); // Init session timer
    
    Get.offAll(() => DashboardView());
  }

  /// يتحقق من الرمز؛ يُرجع true ويدخل للوحة عند النجاح.
  Future<bool> login(String pin) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.query(
      'users',
      where: 'pin = ?',
      whereArgs: [pin],
    );

    if (result.isNotEmpty) {
      final user = User.fromJson(result.first);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);
      await prefs.setString('userName', user.name);
      await _saveLastActiveTime(); // Init session timer
      
      Get.offAll(() => DashboardView());
      return true;
    } else {
      return false;
    }
  }

  /// ينهي الجلسة ويعود لشاشة الدخول.
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false);
    await prefs.remove('lastActiveTime');
    Get.offAll(() => LoginView());
  }

  Future<User?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('userName');
    if (name == null) return null;
    
    final db = await DatabaseHelper.instance.database;
    final result = await db.query('users', limit: 1);
    if (result.isNotEmpty) {
      return User.fromJson(result.first);
    }
    return null;
  }

  Future<bool> updateUserName(String newName) async {
    final user = await getCurrentUser();
    if (user == null || user.id == null) return false;
    
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'users',
      {'name': newName},
      where: 'id = ?',
      whereArgs: [user.id],
    );
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userName', newName);
    return true;
  }

  Future<String?> changePin(String oldPin, String newPin) async {
    final user = await getCurrentUser();
    if (user == null || user.id == null) return 'المستخدم غير موجود';
    
    if (user.pin != oldPin) {
      return 'كلمة المرور السابقة غير صحيحة';
    }
    
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'users',
      {'pin': newPin},
      where: 'id = ?',
      whereArgs: [user.id],
    );
    
    return null; // null means success
  }
}
