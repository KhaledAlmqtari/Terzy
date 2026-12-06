/// @file ai_assistant_view.dart
/// المساعد الذكي — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار ai_assistant.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../../controllers/customer_controller.dart';
import '../../controllers/expense_controller.dart';
import '../../controllers/order_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../core/api_keys.dart';
import '../../core/languages/translations.dart' as terzy_translations;

class TerzyChatScreen extends StatefulWidget {
  const TerzyChatScreen({super.key});

  @override
  State<TerzyChatScreen> createState() => _TerzyChatScreenState();
}

class _TerzyChatScreenState extends State<TerzyChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  final List<Map<String, dynamic>> _history = [];

  static const String _baseSystemPrompt =
      'You are "Terzy" (ترزي), a smart AI assistant specialized in tailor shop management. '
      'Help the shop owner track orders, customers, debts, revenue, expenses, and profits. '
      'Provide accurate financial answers based on the real shop data provided below. '
      'Always respond in the same language the user uses (Arabic or English). '
      'Be friendly, professional, and concise.';

  String _buildLiveBusinessContext() {
    try {
      final orderCtrl = Get.isRegistered<OrderController>() ? Get.find<OrderController>() : null;
      final custCtrl = Get.isRegistered<CustomerController>() ? Get.find<CustomerController>() : null;
      final expCtrl = Get.isRegistered<ExpenseController>() ? Get.find<ExpenseController>() : null;
      final setCtrl = Get.isRegistered<SettingsController>() ? Get.find<SettingsController>() : null;

      final shopName = setCtrl?.shopName.value ?? 'محلي للتعديلات';
      final ownerName = setCtrl?.ownerName.value ?? '';

      int totalOrders = orderCtrl?.orders.length ?? 0;
      int pendingOrders = orderCtrl?.orders.where((o) => o.status == 'pending').length ?? 0;
      int readyOrders = orderCtrl?.orders.where((o) => o.status == 'ready').length ?? 0;
      int deliveredOrders = orderCtrl?.orders.where((o) => o.status == 'delivered').length ?? 0;

      double totalOrdersValue = orderCtrl?.orders.fold<double>(0.0, (sum, o) => sum + o.netAmount) ?? 0.0;
      double totalCollected = orderCtrl?.orders.fold<double>(0.0, (sum, o) => sum + o.paidAmount) ?? 0.0;
      double totalOrderDebts = orderCtrl?.orders.fold<double>(0.0, (sum, o) => sum + o.remainingAmount) ?? 0.0;

      double individualDebts = orderCtrl?.individualDebts.value ?? 0.0;
      double shopDebts = orderCtrl?.shopDebts.value ?? 0.0;
      double totalCustomerDebts = individualDebts + shopDebts;
      if (totalCustomerDebts == 0.0) totalCustomerDebts = totalOrderDebts;

      int totalCustomers = custCtrl?.customers.length ?? 0;
      int individualCustomers = custCtrl?.customers.where((c) => c.type == 'individual').length ?? 0;
      int shopCustomers = custCtrl?.customers.where((c) => c.type == 'shop').length ?? 0;

      double totalExpenses = expCtrl?.expenses.fold<double>(0.0, (sum, e) => sum + e.amount) ?? 0.0;
      int totalExpensesCount = expCtrl?.expenses.length ?? 0;

      double netProfit = totalCollected - totalExpenses;

      final topDebtors = orderCtrl?.orders
          .where((o) => o.remainingAmount > 0)
          .take(5)
          .map((o) => '${o.customerName ?? "زبون"}: ${o.remainingAmount.toStringAsFixed(1)}₪')
          .join(', ');

      return '''
[LIVE SHOP DATA & CONTEXT]
- Shop Name: $shopName
- Owner: ${ownerName.isNotEmpty ? ownerName : 'غير محدد'}
- Orders Summary: Total: $totalOrders (Pending: $pendingOrders, Ready: $readyOrders, Delivered: $deliveredOrders)
- Financial Summary:
  * Total Orders Net Value: ${totalOrdersValue.toStringAsFixed(2)} ₪
  * Total Collected Revenue: ${totalCollected.toStringAsFixed(2)} ₪
  * Total Outstanding Debts: ${totalCustomerDebts.toStringAsFixed(2)} ₪ (Individuals: ${individualDebts.toStringAsFixed(2)} ₪, Shops: ${shopDebts.toStringAsFixed(2)} ₪)
  * Total Expenses: ${totalExpenses.toStringAsFixed(2)} ₪ (Count: $totalExpensesCount)
  * Estimated Cash Net Profit (Collected - Expenses): ${netProfit.toStringAsFixed(2)} ₪
- Top Unpaid Orders: ${topDebtors != null && topDebtors.isNotEmpty ? topDebtors : 'لا توجد ديون معلقة'}
- Customers: Total: $totalCustomers (Individuals: $individualCustomers, Shops: $shopCustomers)
''';
    } catch (_) {
      return '';
    }
  }

  String _getSystemPrompt() {
    final contextData = _buildLiveBusinessContext();
    return '$_baseSystemPrompt\n\n$contextData\nWhen answering, use these real numbers directly whenever relevant.';
  }

  String _getApiKey() {
    try {
      final settings = Get.isRegistered<SettingsController>()
          ? Get.find<SettingsController>()
          : null;
      final key = settings?.geminiApiKey.value.trim() ?? '';
      if (key.isNotEmpty) return key;
    } catch (_) {}
    return ApiConstants.defaultGeminiApiKey;
  }

  String _getModel() {
    try {
      final settings = Get.isRegistered<SettingsController>()
          ? Get.find<SettingsController>()
          : null;
      final m = settings?.aiModel.value.trim() ?? '';
      if (m.isNotEmpty) return m;
    } catch (_) {}
    return 'gemini-1.5-flash';
  }

  bool get _isKeyValid {
    final k = _getApiKey();
    return k.isNotEmpty &&
      k != '/';
  }

  Future<bool> _hasInternet() async {
    try {
      final result = await InternetAddress.lookup(
              'generativelanguage.googleapis.com')
          .timeout(const Duration(seconds: 5));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> _sendMessage(String text) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty || _isLoading) return;

    if (!_isKeyValid) {
      _addBotMessage(
        terzy_translations.Translations.tr('apiKeyMissingWarning'),
        isError: true,
      );
      return;
    }

    _messageController.clear();
    setState(() {
      _messages.add(ChatMessage(text: trimmedText, isUser: true));
      _isLoading = true;
    });
    _scrollToBottom();

    if (!await _hasInternet()) {
      _addBotMessage('لا يوجد اتصال بالإنترنت. تحقق من اتصالك وحاول مجدداً.', isError: true);
      return;
    }

    _history.add({
      'role': 'user',
      'parts': [{'text': trimmedText}]
    });

    final apiKey = _getApiKey();
    final primaryModel = _getModel();
    final candidateModels = <String>[
      primaryModel,
      if (primaryModel != 'gemini-1.5-flash') 'gemini-1.5-flash',
      if (primaryModel != 'gemini-2.5-flash') 'gemini-2.5-flash',
      if (primaryModel != 'gemini-1.5-pro') 'gemini-1.5-pro',
      if (primaryModel != 'gemini-1.5-flash-8b') 'gemini-1.5-flash-8b',
    ];

    String? successfulReply;
    String lastErrorMessage = '';

    for (final model in candidateModels) {
      final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey');

      final body = jsonEncode({
        'system_instruction': {
          'parts': [{'text': _getSystemPrompt()}]
        },
        'contents': _history,
        'generationConfig': {
          'temperature': 0.7,
          'maxOutputTokens': 2048,
        },
      });

      try {
        final response = await http
            .post(
              uri,
              headers: {'Content-Type': 'application/json; charset=utf-8'},
              body: body,
            )
            .timeout(const Duration(seconds: 30));

        if (!mounted) return;

        if (response.statusCode == 200) {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));
          final replyText =
              decoded['candidates']?[0]?['content']?['parts']?[0]?['text']
                  as String?;
          successfulReply = replyText?.trim() ?? 'لم يتم استلام رد.';

          // If fallback succeeded on a different model, update settings in background
          if (model != primaryModel) {
            try {
              if (Get.isRegistered<SettingsController>()) {
                final sc = Get.find<SettingsController>();
                sc.saveAiSettings(apiKey: apiKey, model: model);
              }
            } catch (_) {}
          }
          break; // Succeeded! Stop trying further models.
        } else if (response.statusCode == 404 ||
            response.body.contains('no longer available') ||
            response.body.contains('not found')) {
          // Model deprecated/unsupported, continue to next fallback candidate
          continue;
        } else {
          try {
            final eb = jsonDecode(utf8.decode(response.bodyBytes));
            final msg = eb['error']?['message'] as String? ?? '';
            if (response.statusCode == 400) {
              lastErrorMessage = 'مفتاح API غير صالح أو صيغة الطلب غير مقبولة.\n$msg';
            } else if (response.statusCode == 403) {
              lastErrorMessage = 'مفتاح API غير مفعّل أو الصلاحية غير كافية.\n$msg';
            } else if (response.statusCode == 429) {
              lastErrorMessage = 'تم تجاوز الحد المسموح للطلبات المجانية. انتظر دقيقة وحاول مجدداً.';
            } else {
              lastErrorMessage = 'خطأ من الخادم (${response.statusCode}): $msg';
            }
          } catch (_) {
            lastErrorMessage = 'خطأ من الخادم (${response.statusCode}): ${response.body}';
          }
          break;
        }
      } on TimeoutException {
        lastErrorMessage = 'انتهت مهلة الطلب. تحقق من اتصال الإنترنت وحاول مجدداً.';
        break;
      } on SocketException {
        lastErrorMessage = 'تعذر الاتصال بالخادم. تحقق من اتصال الإنترنت.';
        break;
      } catch (e) {
        lastErrorMessage = 'خطأ غير متوقع: ${e.toString()}';
        break;
      }
    }

    if (!mounted) return;

    if (successfulReply != null) {
      _history.add({
        'role': 'model',
        'parts': [{'text': successfulReply}]
      });
      _addBotMessage(successfulReply);
    } else {
      if (_history.isNotEmpty) _history.removeLast();
      _addBotMessage(
        lastErrorMessage.isNotEmpty
            ? lastErrorMessage
            : 'تعذر الحصول على استجابة من نموذج الذكاء الاصطناعي. تحقق من صحة المفتاح والاتصال.',
        isError: true,
      );
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _addBotMessage(String text, {bool isError = false}) {
    if (!mounted) return;
    setState(() {
      _messages.add(ChatMessage(text: text, isUser: false, isError: isError));
      _isLoading = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _clearConversation() {
    setState(() {
      _messages.clear();
      _history.clear();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(terzy_translations.Translations.tr('aiAssistantTitle')),
        actions: [
          if (_messages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: terzy_translations.Translations.tr('clearChat'),
              onPressed: () => showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: Text(terzy_translations.Translations.tr('clearChat')),
                  content: Text(terzy_translations.Translations.tr('clearChatConfirm')),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(terzy_translations.Translations.tr('cancel')),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _clearConversation();
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red),
                      child: Text(terzy_translations.Translations.tr('clearAction'),
                          style: const TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          _buildKeyStatusBar(),
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) =>
                        _buildMessageBubble(_messages[index]),
                  ),
          ),
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 16),
              child: Row(
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 10),
                  Text(terzy_translations.Translations.tr('thinking'),
                      style: const TextStyle(color: Colors.grey, fontSize: 13)),
                ],
              ),
            ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildKeyStatusBar() {
    if (_isKeyValid) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: Colors.orange.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.warning_amber, color: Colors.orange, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              terzy_translations.Translations.tr('apiKeyMissingWarning'),
              style: const TextStyle(fontSize: 12, color: Colors.deepOrange),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.maybePop(context),
            child: Text(terzy_translations.Translations.tr('settings'), style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.smart_toy_outlined,
                size: 72, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              terzy_translations.Translations.tr('terzyGreeting'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              terzy_translations.Translations.tr('terzySubtitle'),
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _chip(terzy_translations.Translations.tr('chipPricing')),
                _chip(terzy_translations.Translations.tr('chipProfits')),
                _chip(terzy_translations.Translations.tr('chipDebts')),
                _chip(terzy_translations.Translations.tr('chipPending')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label) => ActionChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        onPressed: _isLoading ? null : () => _sendMessage(label),
      );

  Widget _buildMessageBubble(ChatMessage msg) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color botBg = isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF2F2F2);
    final Color botText = isDark ? Colors.white : Colors.black87;
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: msg.isError
              ? (isDark ? const Color(0xFF4A1F1A) : Colors.red.shade50)
              : msg.isUser
                  ? const Color(0xFF4A6CF7)
                  : botBg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(msg.isUser ? 16 : 4),
            bottomRight: Radius.circular(msg.isUser ? 4 : 16),
          ),
          border: msg.isError
              ? Border.all(color: Colors.red.shade200)
              : null,
        ),
        child: SelectableText(
          msg.text,
          style: TextStyle(
            color: msg.isError
                ? (isDark ? Colors.red.shade300 : Colors.red.shade800)
                : (msg.isUser ? Colors.white : botText),
            fontSize: 14.5,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color inputFill =
        isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade100;
    final Color inputText =
        isDark ? Colors.white : Colors.black87;
    final Color inputHint =
        isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 6,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                focusNode: _focusNode,
                minLines: 1,
                maxLines: 4,
                enabled: !_isLoading,
                textInputAction: TextInputAction.send,
                onSubmitted: _isLoading ? null : _sendMessage,
                style: TextStyle(color: inputText, fontSize: 15),
                cursorColor:
                    isDark ? Colors.white : const Color(0xFF4A6CF7),
                decoration: InputDecoration(
                  hintText: terzy_translations.Translations.tr('typeQuestion'),
                  hintStyle: TextStyle(color: inputHint, fontSize: 14),
                  filled: true,
                  fillColor: inputFill,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(
                      color: isDark
                          ? Colors.grey.shade700
                          : Colors.grey.shade300,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(
                        color: Color(0xFF4A6CF7), width: 1.5),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: _isLoading
                    ? Colors.grey.shade400
                    : const Color(0xFF4A6CF7),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.send_rounded, color: Colors.white),
                onPressed: _isLoading
                    ? null
                    : () => _sendMessage(_messageController.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final bool isError;

  const ChatMessage({
    required this.text,
    required this.isUser,
    this.isError = false,
  });
}

typedef AiAssistantView = TerzyChatScreen;
