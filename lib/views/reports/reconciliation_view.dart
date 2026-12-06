/// @file reconciliation_view.dart
/// شاشة تقارير — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار reports.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../controllers/order_controller.dart';
import '../../controllers/expense_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../core/languages/translations.dart' as terzy_translations;
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../core/pdf_service.dart';
import '../../models/expense_model.dart';
import '../../database/database_helper.dart';

class ReconciliationView extends StatefulWidget {
  const ReconciliationView({super.key});

  @override
  State<ReconciliationView> createState() => _ReconciliationViewState();
}

class _ReconciliationViewState extends State<ReconciliationView> {
  final OrderController controller = Get.find();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');

  // Month/Year Filter for P&L Tab
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  
  bool _isLoading = false;
  
  double _revenues = 0;
  double _expenses = 0;
  double _orderValue = 0;
  double _orderPaid = 0;
  double _orderRemaining = 0;
  List<Map<String, dynamic>> _revDetails = [];
  List<Map<String, dynamic>> _orderDetails = [];
  List<Expense> _expDetails = [];

  // Payment Method Statement state
  String _selectedPaymentMethod = PaymentMethods.cash;
  DateTime _pmFromDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _pmToDate = DateTime.now();
  
  double _pmTotalIncome = 0;
  double _pmTotalExpense = 0;
  List<Map<String, dynamic>> _pmTransactions = [];
  bool _isLoadingStatement = false;

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadPaymentMethodStatement();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final data = await controller.getMonthlyReconciliation(_selectedMonth, _selectedYear);
    setState(() {
      _revenues = data['revenues'];
      _expenses = data['expenses'];
      _orderValue = data['orderValue'];
      _orderPaid = data['orderPaid'];
      _orderRemaining = data['orderRemaining'];
      _revDetails = List<Map<String, dynamic>>.from(data['revDetails']);
      _orderDetails = List<Map<String, dynamic>>.from(data['orderDetails']);
      
      final expRaw = List<Map<String, dynamic>>.from(data['expDetails']);
      _expDetails = expRaw.map((e) => Expense.fromJson(e)).toList();
      _isLoading = false;
    });
  }

  Future<void> _loadPaymentMethodStatement() async {
    setState(() => _isLoadingStatement = true);
    final db = await DatabaseHelper.instance.database;
    final startStr = '${DateFormat('yyyy-MM-dd').format(_pmFromDate)}T00:00:00';
    final endStr = '${DateFormat('yyyy-MM-dd').format(_pmToDate)}T23:59:59';

    final selected = _selectedPaymentMethod.trim();
    final isCash = selected == PaymentMethods.cash || selected == 'نقدي' || selected == 'cash';

    // 1. Income (payments)
    final payments = await db.rawQuery('''
      SELECT p.*, o.order_number, o.specific_payment_method as order_spm, c.name as customer_name
      FROM payments p
      LEFT JOIN orders o ON p.order_id = o.id
      LEFT JOIN customers c ON p.customer_id = c.id
      WHERE p.date BETWEEN ? AND ?
      ORDER BY p.date DESC
    ''', [startStr, endStr]);

    // 2. Expenses
    final expenses = await db.rawQuery('''
      SELECT * FROM expenses
      WHERE date BETWEEN ? AND ?
      ORDER BY date DESC
    ''', [startStr, endStr]);

    double incSum = 0;
    double expSum = 0;
    List<Map<String, dynamic>> items = [];

    for (var p in payments) {
      final pMethod = (p['payment_method'] as String?)?.trim();
      final oMethod = (p['order_spm'] as String?)?.trim();

      String effectiveMethod = 'نقدي';
      if (pMethod != null && pMethod.isNotEmpty && pMethod != 'cash') {
        effectiveMethod = pMethod;
      } else if (oMethod != null && oMethod.isNotEmpty && oMethod != 'cash') {
        effectiveMethod = oMethod;
      }

      bool matches = false;
      if (isCash) {
        matches = (effectiveMethod == 'نقدي' || effectiveMethod == 'cash' || effectiveMethod.isEmpty);
      } else {
        matches = (effectiveMethod.toLowerCase() == selected.toLowerCase()) ||
                  (pMethod != null && pMethod.toLowerCase() == selected.toLowerCase()) ||
                  (oMethod != null && oMethod.toLowerCase() == selected.toLowerCase());
      }

      if (matches) {
        final amt = (p['amount'] as num).toDouble();
        incSum += amt;
        final orderNum = p['order_number'];
        final custName = p['customer_name'];
        items.add({
          'type': 'income',
          'title': orderNum != null ? 'طلب #$orderNum' : 'دفعة زبون',
          'subtitle': custName != null ? 'الزبون: $custName' : '',
          'amount': amt,
          'date': p['date'],
        });
      }
    }

    for (var e in expenses) {
      final eMethod = (e['payment_method'] as String?)?.trim() ?? 'نقدي';

      bool matches = false;
      if (isCash) {
        matches = (eMethod == 'نقدي' || eMethod == 'cash' || eMethod.isEmpty);
      } else {
        matches = (eMethod.toLowerCase() == selected.toLowerCase());
      }

      if (matches) {
        final amt = (e['amount'] as num).toDouble();
        expSum += amt;
        final category = e['category'];
        final recipient = e['recipient'];
        items.add({
          'type': 'expense',
          'title': 'مصروف: $category',
          'subtitle': recipient != null && recipient.toString().isNotEmpty ? 'المستلم: $recipient' : '',
          'amount': amt,
          'date': e['date'],
        });
      }
    }

    items.sort((a, b) => b['date'].toString().compareTo(a['date'].toString()));

    setState(() {
      _pmTotalIncome = incSum;
      _pmTotalExpense = expSum;
      _pmTransactions = items;
      _isLoadingStatement = false;
    });
  }

  void _shareWhatsApp() async {
    final settings = Get.find<SettingsController>();
    final net = _revenues - _expenses;
    final isProfit = net >= 0;
    
    final buf = StringBuffer();
    buf.writeln('📈 *تقرير المطابقة الشهرية (الأرباح والخسائر)*');
    buf.writeln('🏪 المحل: ${settings.headerText}');
    buf.writeln('📅 الشهر: $_selectedMonth / $_selectedYear');
    buf.writeln('━━━━━━━━━━━━━━━━━━━━');
    
    buf.writeln('📦 إجمالي قيمة الطلبات: ${fmt.format(_orderValue)} ₪');
    buf.writeln('💰 المدفوع من الطلبات: ${fmt.format(_orderPaid)} ₪');
    buf.writeln('💳 المتبقي (ديون): ${fmt.format(_orderRemaining)} ₪');
    buf.writeln('━━━━━━━━━━━━━━━━━━━━');
    buf.writeln('💰 إجمالي المقبوضات: ${fmt.format(_revenues)} ₪');
    buf.writeln('📉 إجمالي المصروفات: ${fmt.format(_expenses)} ₪');
    buf.writeln('━━━━━━━━━━━━━━━━━━━━');
    buf.writeln('${isProfit ? "🟩 صافي الربح" : "🟥 صافي الخسارة"}: ${fmt.format(net.abs())} ₪');
    
    buf.writeln('\nتم الإنشاء بواسطة نظام Terzy ✂️');
    
    final encodedMsg = Uri.encodeComponent(buf.toString());
    final uri = Uri.parse('https://wa.me/?text=$encodedMsg');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _generatePDF() async {
    await PdfService.generatePLReport(_selectedMonth, _selectedYear, _revenues, _expenses, _revDetails, _expDetails);
  }

  void _generateStatementPDF() async {
    final fromStr = DateFormat('yyyy/MM/dd').format(_pmFromDate);
    final toStr = DateFormat('yyyy/MM/dd').format(_pmToDate);
    final net = _pmTotalIncome - _pmTotalExpense;
    await PdfService.generatePaymentMethodStatementReport(
      _selectedPaymentMethod,
      fromStr,
      toStr,
      _pmTotalIncome,
      _pmTotalExpense,
      net,
      _pmTransactions,
    );
  }

  void _showSearchablePaymentMethodPicker() {
    String query = '';
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filtered = PaymentMethods.all
                .where((m) => m.contains(query))
                .toList();

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('اختر طريقة الدفع', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'بحث في طرق الدفع...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onChanged: (v) {
                      setModalState(() => query = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(child: Text('لا توجد نتائج'))
                        : ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, i) {
                              final method = filtered[i];
                              final isSelected = method == _selectedPaymentMethod;
                              return ListTile(
                                leading: Text(PaymentMethods.icon(method), style: const TextStyle(fontSize: 22)),
                                title: Text(method, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                                trailing: isSelected ? const Icon(Icons.check_circle, color: AppTheme.primaryColor) : null,
                                onTap: () {
                                  if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                                  setState(() => _selectedPaymentMethod = method);
                                  _loadPaymentMethodStatement();
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAddIncomeModal() {
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String method = _selectedPaymentMethod;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16, right: 16, top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('إضافة دخل ($method)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green)),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amtCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'المبلغ (₪) *',
                  prefixIcon: const Icon(Icons.attach_money, color: Colors.green),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: InputDecoration(
                  labelText: 'البيان / ملاحظة (اختياري)',
                  prefixIcon: const Icon(Icons.notes),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.check_circle),
                  label: const Text('حفظ الدخل', style: TextStyle(fontSize: 16)),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                  onPressed: () async {
                    final amt = double.tryParse(amtCtrl.text.trim());
                    if (amt == null || amt <= 0) {
                      Get.snackbar('خطأ', 'الرجاء إدخال مبلغ صحيح أكبر من صفر', backgroundColor: AppTheme.dangerColor, colorText: Colors.white);
                      return;
                    }
                    final db = await DatabaseHelper.instance.database;
                    await db.insert('payments', {
                      'customer_id': null,
                      'order_id': null,
                      'amount': amt,
                      'payment_method': method,
                      'date': DateTime.now().toIso8601String(),
                    });
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    _loadPaymentMethodStatement();
                    if (Get.isRegistered<OrderController>()) {
                      Get.find<OrderController>().loadOrders();
                    }
                    Get.snackbar('تم', 'تمت إضافة الدخل بنجاح', backgroundColor: AppTheme.successColor, colorText: Colors.white);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddExpenseModal() {
    final amtCtrl = TextEditingController();
    final recipCtrl = TextEditingController();
    String category = ExpenseCategories.all.first;
    String method = _selectedPaymentMethod;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16, right: 16, top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('إضافة مصروف ($method)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.orange)),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: InputDecoration(
                      labelText: 'فئة المصروف *',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: ExpenseCategories.all.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amtCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'المبلغ (₪) *',
                      prefixIcon: const Icon(Icons.money_off, color: Colors.orange),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: recipCtrl,
                    decoration: InputDecoration(
                      labelText: 'المستلم / البيان (اختياري)',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.check_circle),
                      label: const Text('حفظ المصروف', style: TextStyle(fontSize: 16)),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade800, foregroundColor: Colors.white),
                      onPressed: () async {
                        final amt = double.tryParse(amtCtrl.text.trim());
                        if (amt == null || amt <= 0) {
                          Get.snackbar('خطأ', 'الرجاء إدخال مبلغ صحيح أكبر من صفر', backgroundColor: AppTheme.dangerColor, colorText: Colors.white);
                          return;
                        }
                        final exp = Expense(
                          type: 'يومي',
                          category: category,
                          amount: amt,
                          paymentMethod: method,
                          date: DateTime.now().toIso8601String(),
                          recipient: recipCtrl.text.trim().isNotEmpty ? recipCtrl.text.trim() : null,
                        );
                        final expCtrl = Get.isRegistered<ExpenseController>() ? Get.find<ExpenseController>() : Get.put(ExpenseController());
                        await expCtrl.addExpense(exp);
                        if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                        _loadPaymentMethodStatement();
                        Get.snackbar('تم', 'تمت إضافة المصروف بنجاح', backgroundColor: AppTheme.successColor, colorText: Colors.white);
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final net = _revenues - _expenses;
    final isProfit = net >= 0;
    
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(terzy_translations.Translations.tr('financialMatching')),
          bottom: TabBar(
            tabs: [
              Tab(icon: const Icon(Icons.analytics), text: terzy_translations.Translations.tr('monthlyMatching')),
              Tab(icon: const Icon(Icons.account_balance_wallet), text: terzy_translations.Translations.tr('statement')),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: terzy_translations.Translations.tr('exportPdf'),
              onPressed: _isLoading ? null : _generatePDF,
            ),
            IconButton(
              icon: const Icon(Icons.share),
              tooltip: terzy_translations.Translations.tr('whatsappShare'),
              onPressed: _isLoading ? null : _shareWhatsApp,
            ),
          ],
        ),
        body: TabBarView(
          children: [
            _buildReconciliationTab(context, net, isProfit),
            _buildPaymentMethodTab(context),
          ],
        ),
      ),
    );
  }

  Widget _buildReconciliationTab(BuildContext context, double net, bool isProfit) {
    return Column(
      children: [
        // Filter Header
        Container(
          padding: const EdgeInsets.all(16),
          color: AppTheme.surface(context),
          child: Row(
            children: [
              Icon(Icons.calendar_month, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _selectedMonth,
                  decoration: InputDecoration(labelText: terzy_translations.Translations.tr('selectMonth')),
                  items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text('${terzy_translations.Translations.tr("selectMonth")} ${i + 1}'))),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _selectedMonth = v);
                      _loadData();
                    }
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _selectedYear,
                  decoration: InputDecoration(labelText: terzy_translations.Translations.tr('selectYear')),
                  items: List.generate(10, (i) => DropdownMenuItem(value: DateTime.now().year - i, child: Text('${DateTime.now().year - i}'))),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _selectedYear = v);
                      _loadData();
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        
        Expanded(
          child: _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildOrderSummaryCard(context),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          title: terzy_translations.Translations.tr('revenue'),
                          amount: _revenues,
                          color: Colors.blue,
                          icon: Icons.arrow_downward,
                          context: context,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildSummaryCard(
                          title: terzy_translations.Translations.tr('expenses'),
                          amount: _expenses,
                          color: Colors.orange,
                          icon: Icons.arrow_upward,
                          context: context,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isProfit 
                            ? [Colors.green.shade400, Colors.green.shade700] 
                            : [Colors.red.shade400, Colors.red.shade700],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: (isProfit ? Colors.green : Colors.red).withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          isProfit ? terzy_translations.Translations.tr('netProfit') : terzy_translations.Translations.tr('netLoss'),
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${fmt.format(net.abs())} ₪',
                          style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  Text('تفاصيل الطلبات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                  const SizedBox(height: 8),
                  if (_orderDetails.isEmpty)
                    Text('لا توجد طلبات هذا الشهر', style: TextStyle(color: AppTheme.textSecondary(context))),
                  ..._orderDetails.map((o) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: const CircleAvatar(backgroundColor: Colors.indigo, child: Icon(Icons.receipt, color: Colors.white)),
                      title: Text('#${o['order_number']} - ${o['customer_name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('القيمة: ${fmt.format(o['net'])} ₪ • المدفوع: ${fmt.format(o['paid'])} ₪'),
                      trailing: Text('متبقي: ${fmt.format(o['remaining'])} ₪', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  )),
                  
                  const SizedBox(height: 24),
                  Text('تفاصيل المقبوضات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                  const SizedBox(height: 8),
                  if (_revDetails.isEmpty)
                    Text('لا توجد إيرادات مسجلة هذا الشهر', style: TextStyle(color: AppTheme.textSecondary(context))),
                  ..._revDetails.map((r) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: const CircleAvatar(backgroundColor: Colors.blueAccent, child: Icon(Icons.attach_money, color: Colors.white)),
                      title: Text(r['source'], style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${r['date']} • ${r['method']}'),
                      trailing: Text('+${fmt.format(r['amount'])} ₪', style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  )),
                  
                  const SizedBox(height: 24),
                  Text('تفاصيل المصروفات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                  const SizedBox(height: 8),
                  if (_expDetails.isEmpty)
                    Text('لا توجد مصروفات مسجلة هذا الشهر', style: TextStyle(color: AppTheme.textSecondary(context))),
                  ..._expDetails.map((e) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      leading: const CircleAvatar(backgroundColor: Colors.orangeAccent, child: Icon(Icons.money_off, color: Colors.white)),
                      title: Text(e.category, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${e.date.substring(0,10)} ${e.recipient != null ? "• المستلم: ${e.recipient}" : ""}'),
                      trailing: Text('-${fmt.format(e.amount)} ₪', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  )),
                ],
              ),
        ),
      ],
    );
  }

  Widget _buildOrderSummaryCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ملخص الطلبات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary(context))),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildMiniInfo('قيمة الطلبات', _orderValue, Colors.indigo)),
              Expanded(child: _buildMiniInfo('المدفوع', _orderPaid, Colors.green)),
              Expanded(child: _buildMiniInfo('المتبقي (ديون)', _orderRemaining, Colors.red)),
            ],
          ),
          const SizedBox(height: 8),
          Text('المعادلة: قيمة الطلبات = المدفوع + المتبقي', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
        ],
      ),
    );
  }

  Widget _buildMiniInfo(String label, double value, Color color) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 11, color: AppTheme.textSecondary(context))),
        const SizedBox(height: 4),
        Text('${fmt.format(value)} ₪', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  Widget _buildPaymentMethodTab(BuildContext context) {
    final pmNet = _pmTotalIncome - _pmTotalExpense;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Payment Method Picker Header
        InkWell(
          onTap: _showSearchablePaymentMethodPicker,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.card(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.primaryColor),
            ),
            child: Row(
              children: [
                Text(PaymentMethods.icon(_selectedPaymentMethod), style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('طريقة الدفع المختارة (اضغط للتغيير والبحث)', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      Text(_selectedPaymentMethod, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_drop_down_circle, color: AppTheme.primaryColor),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Date Range Selector
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _pmFromDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setState(() => _pmFromDate = picked);
                        _loadPaymentMethodStatement();
                      }
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('من تاريخ:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today, size: 16, color: AppTheme.primaryColor),
                            const SizedBox(width: 6),
                            Text(DateFormat('yyyy/MM/dd').format(_pmFromDate), style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Container(height: 30, width: 1, color: Colors.grey.shade300),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _pmToDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() => _pmToDate = picked);
                          _loadPaymentMethodStatement();
                        }
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('إلى تاريخ:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.event, size: 16, color: AppTheme.primaryColor),
                              const SizedBox(width: 6),
                              Text(DateFormat('yyyy/MM/dd').format(_pmToDate), style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Summary Card for Selected Method
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: pmNet >= 0
                  ? [Colors.teal.shade700, Colors.teal.shade900]
                  : [Colors.deepOrange.shade700, Colors.deepOrange.shade900],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('كشف حساب: $_selectedPaymentMethod', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ElevatedButton.icon(
                    onPressed: _generateStatementPDF,
                    icon: const Icon(Icons.print, size: 16),
                    label: const Text('طباعة الكشف'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                  ),
                ],
              ),
              const Divider(color: Colors.white30, height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text('إجمالي الدخل', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text('+${fmt.format(_pmTotalIncome)} ₪', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  Column(
                    children: [
                      const Text('إجمالي المصروف', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text('-${fmt.format(_pmTotalExpense)} ₪', style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  Column(
                    children: [
                      const Text('الصافي', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text('${fmt.format(pmNet)} ₪', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _showAddIncomeModal,
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: const Text('إضافة دخل'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _showAddExpenseModal,
                      icon: const Icon(Icons.remove_circle_outline, size: 18),
                      label: const Text('إضافة مصروف'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange.shade800,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Transactions list header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('سجل المعاملات التفصيلي (${_pmTransactions.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
        const SizedBox(height: 10),

        if (_isLoadingStatement)
          const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
        else if (_pmTransactions.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: Column(
                children: [
                  Icon(Icons.inbox, size: 48, color: Colors.grey),
                  SizedBox(height: 8),
                  Text('لا توجد معاملات لطريقة الدفع هذه في الفترة المحددة', style: TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          )
        else
          ..._pmTransactions.map((tx) {
            final isInc = tx['type'] == 'income';
            final dateStr = tx['date'].toString().substring(0, 10);

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isInc ? Colors.green.withValues(alpha: 0.15) : Colors.red.withValues(alpha: 0.15),
                  child: Icon(
                    isInc ? Icons.arrow_downward : Icons.arrow_upward,
                    color: isInc ? Colors.green : Colors.red,
                  ),
                ),
                title: Text(tx['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('$dateStr ${tx['subtitle'].isNotEmpty ? "• ${tx['subtitle']}" : ""}'),
                trailing: Text(
                  '${isInc ? "+" : "-"}${fmt.format(tx['amount'])} ₪',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: isInc ? Colors.green : Colors.red,
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildSummaryCard({required String title, required double amount, required Color color, required IconData icon, required BuildContext context}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(title, style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 14)),
            ],
          ),
          const SizedBox(height: 12),
          Text('${fmt.format(amount)} ₪', style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
