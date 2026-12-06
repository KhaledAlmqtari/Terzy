/// @file settings_controller.dart
/// متحكم الإعدادات — تطبيق Terzy.
/// حفظ بيانات المحل والتذكير اليومي وإعدادات مساعد Gemini.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';

/// متحكم الإعدادات: بيانات المحل والتذكير ومفتاح Gemini.
class SettingsController extends GetxController {
  var shopName = 'محلي للتعديلات'.obs;
  var shopPhone = ''.obs;
  var shopAddress = ''.obs;
  var ownerName = ''.obs;

  var isReminderEnabled = true.obs;
  var reminderTime = const TimeOfDay(hour: 20, minute: 0).obs;

  var geminiApiKey = ''.obs;
  var aiModel = 'gemini-1.5-flash'.obs;

  @override
  void onInit() {
    super.onInit();
    loadSettings();
  }

  /// يقرأ الإعدادات المحفوظة وينظّف قيم الموديلات القديمة.
  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    shopName.value = prefs.getString('shopName') ?? 'محلي للتعديلات';
    shopPhone.value = prefs.getString('shopPhone') ?? '';
    shopAddress.value = prefs.getString('shopAddress') ?? '';
    ownerName.value = prefs.getString('ownerName') ?? '';

    isReminderEnabled.value = await NotificationService().isEnabled();
    reminderTime.value = await NotificationService().getSavedTime();

    geminiApiKey.value = (prefs.getString('geminiApiKey') ?? '').trim();
    final savedModel = prefs.getString('aiModel') ?? 'gemini-1.5-flash';
    // Normalize deprecated/invalid models like gemini-2.0-flash
    if (savedModel == 'gemini-2.0-flash' || savedModel.isEmpty) {
      aiModel.value = 'gemini-1.5-flash';
      await prefs.setString('aiModel', 'gemini-1.5-flash');
    } else {
      aiModel.value = savedModel;
    }
  }

  Future<void> setReminderEnabled(bool enabled) async {
    isReminderEnabled.value = enabled;
    try {
      if (enabled) {
        await NotificationService().scheduleDailyReminder(
          hour: reminderTime.value.hour,
          minute: reminderTime.value.minute,
        );
      } else {
        await NotificationService().cancelDailyReminder();
      }
    } catch (e) {
      debugPrint('Notification error: $e');
    }
  }

  Future<void> setReminderTime(TimeOfDay time) async {
    reminderTime.value = time;
    try {
      if (isReminderEnabled.value) {
        await NotificationService().scheduleDailyReminder(
          hour: time.hour,
          minute: time.minute,
        );
      }
    } catch (e) {
      debugPrint('Notification error: $e');
    }
  }

  /// يحفظ بيانات المحل والتذكير معاً.
  Future<void> saveSettings({
    required String shopName,
    required String shopPhone,
    required String shopAddress,
    required String ownerName,
    bool? isReminder,
    TimeOfDay? rTime,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('shopName', shopName);
    await prefs.setString('shopPhone', shopPhone);
    await prefs.setString('shopAddress', shopAddress);
    await prefs.setString('ownerName', ownerName);

    this.shopName.value = shopName;
    this.shopPhone.value = shopPhone;
    this.shopAddress.value = shopAddress;
    this.ownerName.value = ownerName;

    if (isReminder != null) {
      await setReminderEnabled(isReminder);
    }
    if (rTime != null) {
      await setReminderTime(rTime);
    }
  }

  Future<void> saveAiSettings({
    required String apiKey,
    required String model,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('geminiApiKey', apiKey.trim());
    await prefs.setString('aiModel', model);

    geminiApiKey.value = apiKey.trim();
    aiModel.value = model;
  }

  String get headerText {
    final name = shopName.value.isNotEmpty ? shopName.value : 'محلي للتعديلات';
    return name;
  }
}

