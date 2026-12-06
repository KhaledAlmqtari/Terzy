/// @file customer_api_service.dart
/// خدمة API الزبائن — تطبيق Terzy.
/// مزامنة الزبائن مع خادم خارجي وتصدير/استيراد JSON.
library;

// ============================================================
// خدمة التعامل مع API العملاء (Customer API Service)
// تتيح هذه الخدمة:
// 1. جلب بيانات العملاء من خادم خارجي (Remote Server) عبر HTTP API
// 2. إرسال وتحديث بيانات العملاء إلى API
// 3. مزامنة بيانات العملاء بين التطبيق والخادم لتسريع العمليات والإنتاج
// 4. تصدير واستيراد بيانات العملاء بتنسيق JSON
// ============================================================

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/customer_model.dart';

/// مزامنة اختيارية للزبائن مع REST خارجي + تصدير/استيراد JSON.
class CustomerApiService {
  // رأس الطلب الموحد (Headers)
  static const Map<String, String> _headers = {
    'Content-Type': 'application/json; charset=UTF-8',
    'Accept': 'application/json',
  };

  // المهلة الزمنية الافتراضية للطلبات (15 ثانية)
  static const Duration _timeoutDuration = Duration(seconds: 15);

  /// جلب قائمة العملاء من رابط API خارجي
  Future<List<Customer>> fetchCustomersFromApi(String apiUrl, {String? authToken}) async {
    try {
      final headers = Map<String, String>.from(_headers);
      if (authToken != null && authToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $authToken';
      }

      final response = await http
          .get(Uri.parse(apiUrl), headers: headers)
          .timeout(_timeoutDuration);

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = jsonDecode(response.body);
        return jsonList.map((item) => Customer.fromJson(item as Map<String, dynamic>)).toList();
      } else {
        throw Exception('فشل جلب العملاء من API. كود الاستجابة: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('خطأ أثناء جلب العملاء عبر API: $e');
      rethrow;
    }
  }

  /// إرسال عميل جديد إلى الـ API الخارجي
  Future<Customer?> createCustomerApi(String apiUrl, Customer customer, {String? authToken}) async {
    try {
      final headers = Map<String, String>.from(_headers);
      if (authToken != null && authToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $authToken';
      }

      final bodyData = jsonEncode(customer.toJson());
      final response = await http
          .post(Uri.parse(apiUrl), headers: headers, body: bodyData)
          .timeout(_timeoutDuration);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> jsonResponse = jsonDecode(response.body);
        return Customer.fromJson(jsonResponse);
      } else {
        throw Exception('فشل إضافة العميل عبر API. كود الاستجابة: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('خطأ أثناء إنشاء العميل عبر API: $e');
      rethrow;
    }
  }

  /// تحديث بيانات عميل حالي عبر الـ API
  Future<bool> updateCustomerApi(String apiUrl, Customer customer, {String? authToken}) async {
    try {
      final headers = Map<String, String>.from(_headers);
      if (authToken != null && authToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $authToken';
      }

      final bodyData = jsonEncode(customer.toJson());
      final response = await http
          .put(Uri.parse('$apiUrl/${customer.id}'), headers: headers, body: bodyData)
          .timeout(_timeoutDuration);

      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      debugPrint('خطأ أثناء تحديث العميل عبر API: $e');
      return false;
    }
  }

  /// حذف عميل عبر الـ API
  Future<bool> deleteCustomerApi(String apiUrl, int customerId, {String? authToken}) async {
    try {
      final headers = Map<String, String>.from(_headers);
      if (authToken != null && authToken.isNotEmpty) {
        headers['Authorization'] = 'Bearer $authToken';
      }

      final response = await http
          .delete(Uri.parse('$apiUrl/$customerId'), headers: headers)
          .timeout(_timeoutDuration);

      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      debugPrint('خطأ أثناء حذف العميل عبر API: $e');
      return false;
    }
  }

  /// تصدير قائمة العملاء كاملة إلى نص JSON محلي لتسريع نقل البيانات للأنظمة الخارجية
  String exportCustomersToJson(List<Customer> customers) {
    final List<Map<String, dynamic>> jsonList = customers.map((c) => c.toJson()).toList();
    return const JsonEncoder.withIndent('  ').convert(jsonList);
  }

  /// استيراد قائمة عملاء من نص JSON
  List<Customer> importCustomersFromJson(String jsonString) {
    try {
      final List<dynamic> decodedList = jsonDecode(jsonString);
      return decodedList.map((item) => Customer.fromJson(item as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('خطأ أثناء تحويل نص JSON للعملاء: $e');
      return [];
    }
  }
}
