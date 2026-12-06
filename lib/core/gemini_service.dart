/// @file gemini_service.dart
/// خدمة Gemini الذكية — تطبيق Terzy.
/// استخراج بيانات القيود من صور الدفاتر وإرجاعها بشكل منظم.
library;

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:get/get.dart';
import '../controllers/settings_controller.dart';
import 'api_keys.dart';

/// Result of Gemini analysis with structured fields for notebook entry extraction.
class GeminiExtractionResult {
  final String? customerName;
  final String? phone;
  final String? shopName;
  final String? category;
  final String? recipient;
  final double? amount;
  final double? paidAmount;
  final String paymentMethod;
  final String? date;
  final String? notes;
  final List<GeminiItem> items;

  GeminiExtractionResult({
    this.customerName,
    this.phone,
    this.shopName,
    this.category,
    this.recipient,
    this.amount,
    this.paidAmount,
    this.paymentMethod = 'نقدي',
    this.date,
    this.notes,
    this.items = const [],
  });

  double get totalAmount =>
      items.isEmpty ? (amount ?? 0) : items.fold(0, (s, i) => s + i.lineTotal);
  double get remaining => (totalAmount - (paidAmount ?? 0)).clamp(0, double.infinity);
}

/// صنف مستخرج عبر Gemini مع اجمالي السطر.
class GeminiItem {
  final String itemType;
  final String alterationType;
  final int quantity;
  final double price;

  GeminiItem({
    required this.itemType,
    required this.alterationType,
    this.quantity = 1,
    required this.price,
  });

  double get lineTotal => price * quantity;
}

/// يحلل صورة قيد ويرجع حقولاً منظمة (زبون/مبلغ/أصناف) مع بدائل موديلات.
class GeminiService {
  late final String _apiKey;
  late final String _model;

  GeminiService({String? apiKey, String? model}) {
    final settings = Get.isRegistered<SettingsController>() 
        ? Get.find<SettingsController>() 
        : Get.put(SettingsController());
        
    _apiKey = apiKey ?? (settings.geminiApiKey.value.isNotEmpty 
        ? settings.geminiApiKey.value 
        : ApiConstants.defaultGeminiApiKey);
        
    _model = model ?? (settings.aiModel.value.isNotEmpty 
        ? settings.aiModel.value 
        : 'gemini-1.5-flash');
  }

  /// Analyzes an image and returns structured extraction for a specific entry type.
  /// entryType: 'individual_income', 'shop_income', or 'expense'
  Future<GeminiExtractionResult> analyzeImage(
      String imagePath, String entryType) async {
    final bytes = File(imagePath).readAsBytesSync();
    final base64Image = base64Encode(bytes);
    final mimeType = _detectMimeType(imagePath);

    final prompt = _buildPrompt(entryType);

    final body = {
      'contents': [
        {
          'parts': [
            {
              'inline_data': {
                'mime_type': mimeType,
                'data': base64Image,
              }
            },
            {'text': prompt},
          ],
        }
      ],
      'generationConfig': {
        'temperature': 0.2,
        'maxOutputTokens': 1024,
      },
    };

    final candidateModels = <String>[
      _model,
      if (_model != 'gemini-1.5-flash') 'gemini-1.5-flash',
      if (_model != 'gemini-2.5-flash') 'gemini-2.5-flash',
      if (_model != 'gemini-1.5-pro') 'gemini-1.5-pro',
      if (_model != 'gemini-1.5-flash-8b') 'gemini-1.5-flash-8b',
    ];

    String lastError = '';

    for (final m in candidateModels) {
      final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$_apiKey');
      try {
        final response = await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        ).timeout(const Duration(seconds: 40));

        if (response.statusCode == 200) {
          final json = jsonDecode(utf8.decode(response.bodyBytes));
          final text = _extractText(json);
          return _parseResponse(text, entryType);
        } else if (response.statusCode == 404 ||
            response.body.contains('no longer available') ||
            response.body.contains('not found')) {
          lastError = 'Model $m unavailable: ${response.body}';
          continue; // Try next fallback candidate
        } else {
          throw Exception('Gemini API error (${response.statusCode}): ${response.body}');
        }
      } catch (e) {
        if (e is Exception && e.toString().startsWith('Exception: Gemini API error (404')) {
          continue;
        }
        if (m == candidateModels.last) {
          rethrow;
        }
      }
    }

    throw Exception('Gemini API failed with all fallback models: $lastError');
  }

  String _detectMimeType(String path) {
    final ext = path.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  String _buildPrompt(String entryType) {
    switch (entryType) {
      case 'individual_income':
        return '''
أنت مساعد ذكي لاستخراج بيانات من صور دفاتر يدوية لمحل خياطة. حلل الصورة واستخرج البيانات التالية وأعدها بصيغة JSON فقط بدون أي نص إضافي:
{
  "customerName": "اسم الزبون",
  "phone": "رقم الهاتف",
  "amount": 0,
  "paidAmount": 0,
  "paymentMethod": "نقدي",
  "date": "DD/MM/YYYY",
  "notes": "ملاحظات",
  "items": [
    {"itemType": "نوع القطعة", "alterationType": "نوع التعديل", "quantity": 1, "price": 0}
  ]
}
استخرج نوع القطعة (بنطلون، فستان، قميص...) ونوع التعديل (تضييق، تقصير...) وعدد القطع وسعر القطعة الواحدة. إذا لم تجد قيمة ضعها null أو 0. التاريخ بصيغة DD/MM/YYYY.
''';
      case 'shop_income':
        return '''
أنت مساعد ذكي لاستخراج بيانات من صور دفاتر يدوية لمحل خياطة. حلل الصورة واستخرج بيانات إيرادات المحلات وأعدها بصيغة JSON فقط بدون أي نص إضافي:
{
  "shopName": "اسم المحل",
  "amount": 0,
  "paidAmount": 0,
  "paymentMethod": "نقدي",
  "date": "DD/MM/YYYY",
  "notes": "ملاحظات",
  "items": [
    {"itemType": "نوع القطعة", "alterationType": "نوع التعديل", "quantity": 1, "price": 0}
  ]
}
استخرج نوع القطعة (بنطلون، فستان، قميص...) ونوع التعديل (تضييق، تقصير...) وعدد القطع وسعر القطعة الواحدة. إذا لم تجد قيمة ضعها null أو 0. التاريخ بصيغة DD/MM/YYYY.
''';
      case 'expense':
        return '''
أنت مساعد ذكي لاستخراج بيانات من صور دفاتر يدوية لمحل خياطة. حلل الصورة واستخرج بيانات المصاريف وأعدها بصيغة JSON فقط بدون أي نص إضافي:
{
  "category": "فئة المصروف",
  "recipient": "المستلم",
  "amount": 0,
  "paymentMethod": "نقدي",
  "date": "DD/MM/YYYY",
  "notes": "ملاحظات"
}
استخرج فئة المصروف (خيوط، أزرار، إيجار...) والمبلغ والمستلم. إذا لم تجد قيمة ضعها null أو 0. التاريخ بصيغة DD/MM/YYYY.
''';
      default:
        return '';
    }
  }

  String _extractText(Map<String, dynamic> json) {
    try {
      final candidates = json['candidates'] as List;
      if (candidates.isEmpty) return '';
      final parts = (candidates.first as Map)['content']['parts'] as List;
      if (parts.isEmpty) return '';
      return parts.first['text'] as String? ?? '';
    } catch (_) {
      return '';
    }
  }

  GeminiExtractionResult _parseResponse(String rawText, String entryType) {
    // Attempt to extract JSON from the response (may be wrapped in markdown fences)
    final jsonStr = _extractJson(rawText);
    String? customerName;
    String? phone;
    String? shopName;
    String? category;
    String? recipient;
    double? amount;
    double? paidAmount;
    String paymentMethod = 'نقدي';
    String? date;
    String? notes;
    List<GeminiItem> items = [];

    if (jsonStr != null) {
      try {
        final data = jsonDecode(jsonStr) as Map<String, dynamic>;
        customerName = data['customerName'] as String?;
        phone = data['phone'] as String?;
        shopName = data['shopName'] as String?;
        category = data['category'] as String?;
        recipient = data['recipient'] as String?;
        amount = (data['amount'] as num?)?.toDouble();
        paidAmount = (data['paidAmount'] as num?)?.toDouble();
        paymentMethod = (data['paymentMethod'] as String?) ?? 'نقدي';
        date = data['date'] as String?;
        notes = data['notes'] as String?;
        final itemsRaw = data['items'] as List?;
        if (itemsRaw != null) {
          items = itemsRaw.map((e) {
            final m = e as Map<String, dynamic>;
            return GeminiItem(
              itemType: (m['itemType'] as String?) ?? '',
              alterationType: (m['alterationType'] as String?) ?? '',
              quantity: (m['quantity'] as num?)?.toInt() ?? 1,
              price: (m['price'] as num?)?.toDouble() ?? 0,
            );
          }).toList();
        }
      } catch (_) {}
    }

    return GeminiExtractionResult(
      customerName: (customerName == null || customerName.isEmpty) ? null : customerName,
      phone: (phone == null || phone.isEmpty) ? null : phone,
      shopName: (shopName == null || shopName.isEmpty) ? null : shopName,
      category: (category == null || category.isEmpty) ? null : category,
      recipient: (recipient == null || recipient.isEmpty) ? null : recipient,
      amount: (amount == null || amount == 0) ? null : amount,
      paidAmount: (paidAmount == null || paidAmount == 0) ? null : paidAmount,
      paymentMethod: paymentMethod,
      date: date,
      notes: (notes == null || notes.isEmpty) ? null : notes,
      items: items,
    );
  }

  String? _extractJson(String text) {
    // Try everything in braces
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start != -1 && end != -1 && end > start) {
      return text.substring(start, end + 1);
    }
    return null;
  }
}
