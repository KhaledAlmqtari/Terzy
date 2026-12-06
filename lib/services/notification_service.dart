/// @file notification_service.dart
/// خدمة الإشعارات — تطبيق Terzy.
/// التذكير اليومي وإدارة القناة والأذونات Singleton.
library;

// ============================================================
// خدمة الإشعارات المحلية (Local Notification Service)
// تتحمل هذه الخدمة مسؤولية:
// 1. تهيئة نظام الإشعارات عند بدء التطبيق
// 2. جدولة إشعار يومي تذكيري في الوقت الذي يحدده المستخدم
// 3. إلغاء الإشعارات عند الحاجة
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;

/// إشعار يومي واحد (Singleton) بقناة عالية الأولوية وإعادة جدولة عند التشغيل.
class NotificationService {
  // نمط Singleton: نضمن وجود كائن واحد فقط من هذه الخدمة طوال فترة عمل التطبيق
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // الكائن الرئيسي من مكتبة flutter_local_notifications
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  // مفتاح تخزين وقت الإشعار في SharedPreferences
  static const String _hourKey = 'notifHour';
  static const String _minuteKey = 'notifMinute';
  static const String _enabledKey = 'notifEnabled';

  // قيم افتراضية: الإشعار في الساعة 8 مساءً
  static const int defaultHour = 20;
  static const int defaultMinute = 0;

  // ============================================================
  // تهيئة الخدمة - يتم استدعاؤها مرة واحدة في main.dart
  // ============================================================
  Future<void> initialize() async {
    // تهيئة بيانات المناطق الزمنية لكي نستطيع جدولة إشعارات في وقت دقيق
    tz.initializeTimeZones();

    // إعدادات نظام أندرويد
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
    );

    // تهيئة المكتبة مع معالج النقر على الإشعار
    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    // طلب صلاحية إرسال الإشعارات (أندرويد 13+)
    await androidPlugin?.requestNotificationsPermission();
    // طلب صلاحية المنبه الدقيق (أندرويد 13 و 14+)
    await androidPlugin?.requestExactAlarmsPermission();

    // إنشاء القناة بدرجة أولوية عالية
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'terzy_daily_reminder',
      'التذكيرات اليومية',
      description: 'تذكير يومي بتسجيل الدخل والمصروفات',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );
    await androidPlugin?.createNotificationChannel(channel);

    // إعادة جدولة الإشعار اليومي عند تشغيل التطبيق
    await rescheduleIfEnabled();
  }

  // دالة تُستدعى عند نقر المستخدم على الإشعار
  void _onNotificationTap(NotificationResponse response) {
    // يمكن لاحقاً توجيه المستخدم لشاشة معينة عند النقر
  }

  // ============================================================
  // إرسال إشعار فوري للتأكيد واختبار العمل الفعلي
  // ============================================================
  Future<void> showConfirmationNotification({
    String? title,
    String? body,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'terzy_daily_reminder',
      'التذكيرات اليومية',
      channelDescription: 'تذكير يومي بتسجيل الدخل والمصروفات',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
    );

    const NotificationDetails notifDetails = NotificationDetails(
      android: androidDetails,
    );

    await _plugin.show(
      0,
      title ?? '⏰ Terzy - تم ضبط التذكير اليومي بنجاح!',
      body ?? 'سيصلك تنبيه يومي في الوقت المحدد لتسجيل الحسابات والطلبات 📊',
      notifDetails,
    );
  }

  // ============================================================
  // جدولة الإشعار اليومي
  // ============================================================
  /// يجدول تذكيراً يومياً متكرراً بنفس الوقت.
  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    // إلغاء أي إشعار مجدول سابق لتجنب التكرار
    await cancelDailyReminder();

    // حساب أول وقت إشعار قادم بناءً على الوقت المحدد
    final tz.TZDateTime scheduledDate = _nextInstanceOfTime(hour, minute);

    // إعدادات إشعار أندرويد
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'terzy_daily_reminder', // معرف القناة (Channel ID)
      'التذكيرات اليومية', // اسم القناة
      channelDescription: 'تذكير يومي بتسجيل الدخل والمصروفات',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
    );

    const NotificationDetails notifDetails = NotificationDetails(
      android: androidDetails,
    );

    // جدولة الإشعار بحيث يتكرر كل يوم في نفس الوقت
    await _plugin.zonedSchedule(
      1, // معرف الإشعار
      '⏰ Terzy - تذكير يومي',
      'لم تسجّل دخلك ومصروفاتك اليوم! افتح التطبيق وسجّل بياناتك الآن 📊',
      scheduledDate,
      notifDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // يتكرر في نفس الوقت كل يوم
    );

    // حفظ الوقت المحدد في الإعدادات
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_hourKey, hour);
    await prefs.setInt(_minuteKey, minute);
    await prefs.setBool(_enabledKey, true);
  }

  // ============================================================
  // إلغاء الإشعار اليومي
  // ============================================================
  Future<void> cancelDailyReminder() async {
    await _plugin.cancel(1);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, false);
  }

  // ============================================================
  // إعادة الجدولة عند فتح التطبيق (إذا كانت مفعلة)
  // ============================================================
  Future<void> rescheduleIfEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_enabledKey) ?? true; // افتراضياً مفعل
    if (!enabled) return;

    final hour = prefs.getInt(_hourKey) ?? defaultHour;
    final minute = prefs.getInt(_minuteKey) ?? defaultMinute;

    await scheduleDailyReminder(hour: hour, minute: minute);
  }

  // ============================================================
  // قراءة الوقت المحفوظ
  // ============================================================
  Future<TimeOfDay> getSavedTime() async {
    final prefs = await SharedPreferences.getInstance();
    final hour = prefs.getInt(_hourKey) ?? defaultHour;
    final minute = prefs.getInt(_minuteKey) ?? defaultMinute;
    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? true;
  }

  // ============================================================
  // دالة مساعدة: تحسب الوقت القادم للإشعار اليوم أو غداً
  // ============================================================
  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // إذا مرّ الوقت اليوم، نجدول لليوم التالي
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
