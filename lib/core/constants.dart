/// @file constants.dart
/// ثوابت التطبيق — تطبيق Terzy.
/// طرق الدفع وفئات المصروفات ومعلومات العلامة ومساعد واتساب.
library;

// Payment Methods
/// طرق الدفع المعتمدة مع ايقونة لكل طريقة.
class PaymentMethods {
  static const String cash = 'نقدي';
  static const String jeeb = 'محفظة جيب';
  static const String jawali = 'محفظة جوالي';
  static const String onCash = 'محفظة ون كاش';
  static const String flosk = 'محفظة فلوسك';
  static const String karimi = 'كريمي';
  static const String sabaCash = 'سباء كاش';

  static const List<String> all = [cash, jeeb, jawali, onCash, flosk, karimi, sabaCash];

  static bool isDigitalWallet(String method) => method != cash;

  static String icon(String method) {
    switch (method) {
      case cash: return '💵';
      case jeeb: return '📱';
      case jawali: return '📱';
      case onCash: return '💳';
      case flosk: return '💳';
      case karimi: return '💳';
      case sabaCash: return '💳';
      default: return '💰';
    }
  }
}

// Expense Categories
/// فئات المصروفات الجاهزة للاختيار.
class ExpenseCategories {
  static const List<String> all = [
    'خيوط',
    'أزرار',
    'أقمشة',
    'أدوات خياطة',
    'مواصلات',
    'ضيافة',
    'طعام وشراب',
    'إيجار',
    'كهرباء',
    'مياه',
    'إنترنت',
    'رواتب',
    'تسويق وإعلان',
    'صيانة',
    'أخرى',
  ];
}

// App Info (for branding in reports)
/// هوية التطبيق للعلامة في التقارير.
class AppInfo {
  static const String appName = 'Terzy';
  static const String appTagline = 'نظام إدارة محلات التعديل';
  static const String appVersion = 'v1.0';
  static const String footerBranding = 'تم إنشاء هذا التقرير بواسطة تطبيق Terzy 🧵';
}

// WhatsApp Helper
String cleanWhatsAppPhone(String rawPhone) {
  String digits = rawPhone.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '';

  if (digits.startsWith('00')) {
    digits = digits.substring(2);
  }

  if (digits.startsWith('0') && digits.length == 10) {
    digits = '967${digits.substring(1)}';
  } else if (digits.length == 9 && digits.startsWith('7')) {
    digits = '967$digits';
  }

  return digits;
}
