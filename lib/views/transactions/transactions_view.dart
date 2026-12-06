/// @file transactions_view.dart
/// شاشة معاملات — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار transactions.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/order_controller.dart';
import '../../controllers/expense_controller.dart';
import '../../core/theme.dart';
import '../../models/order_model.dart';
import '../../models/expense_model.dart';
import '../orders/order_detail_view.dart';

class TransactionsView extends StatefulWidget {
  const TransactionsView({super.key});

  @override
  State<TransactionsView> createState() => _TransactionsViewState();
}

class _TransactionsViewState extends State<TransactionsView> {
  final OrderController orderController = Get.find();
  final ExpenseController expenseController = Get.find();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');

  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  String _filterType = 'all'; // all, order, expense
  bool _isLoading = false;

  List<_TransactionItem> _transactions = [];

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  void _loadTransactions() {
    setState(() => _isLoading = true);
    final List<_TransactionItem> items = [];

    // Add Orders
    if (_filterType == 'all' || _filterType == 'order') {
      for (var o in orderController.orders) {
        items.add(_TransactionItem(
          id: o.id!,
          title: 'طلب #${o.orderNumber}',
          subtitle: o.customerName ?? 'زبون غير محدد',
          amount: o.netAmount,
          date: DateTime.parse(o.createdAt),
          type: 'order',
          originalData: o,
        ));
      }
    }

    // Add Expenses
    if (_filterType == 'all' || _filterType == 'expense') {
      for (var e in expenseController.expenses) {
        items.add(_TransactionItem(
          id: e.id!,
          title: e.category,
          subtitle: e.recipient ?? 'مصروف عام',
          amount: e.amount,
          date: DateTime.parse(e.date),
          type: 'expense',
          originalData: e,
        ));
      }
    }

    // Filter by date range
    final start = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final end = DateTime(_endDate.year, _endDate.month, _endDate.day, 23, 59, 59);
    
    _transactions = items.where((item) => item.date.isAfter(start) && item.date.isBefore(end)).toList();

    // Sort by date DESC
    _transactions.sort((a, b) => b.date.compareTo(a.date));

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل المعاملات'),
      ),
      body: Column(
        children: [
          _buildFilters(),
          _buildTypeSelector(),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text('من: ${_startDate.day}/${_startDate.month}/${_startDate.year}', style: const TextStyle(fontSize: 12)),
              onPressed: () async {
                final d = await showDatePicker(context: context, initialDate: _startDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
                if (d != null) { setState(() => _startDate = d); _loadTransactions(); }
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text('إلى: ${_endDate.day}/${_endDate.month}/${_endDate.year}', style: const TextStyle(fontSize: 12)),
              onPressed: () async {
                final d = await showDatePicker(context: context, initialDate: _endDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
                if (d != null) { setState(() => _endDate = d); _loadTransactions(); }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: Colors.white,
      child: Row(
        children: [
          _typeChip('الكل', 'all'),
          const SizedBox(width: 8),
          _typeChip('الطلبات', 'order'),
          const SizedBox(width: 8),
          _typeChip('المصروفات', 'expense'),
        ],
      ),
    );
  }

  Widget _typeChip(String label, String type) {
    final selected = _filterType == type;
    return ChoiceChip(
      label: Text(label, style: TextStyle(color: selected ? Colors.white : Colors.black, fontSize: 12)),
      selected: selected,
      onSelected: (v) { if (v) setState(() { _filterType = type; _loadTransactions(); }); },
      selectedColor: AppTheme.primaryColor,
    );
  }

  Widget _buildList() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_transactions.isEmpty) return const Center(child: Text('لا توجد معاملات لهذه الفترة'));

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _transactions.length,
      itemBuilder: (ctx, i) {
        final item = _transactions[i];
        final isOrder = item.type == 'order';
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            onTap: () => _showDetails(item),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (isOrder ? AppTheme.successColor : AppTheme.dangerColor).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(isOrder ? Icons.add_shopping_cart : Icons.remove_circle_outline, color: isOrder ? AppTheme.successColor : AppTheme.dangerColor),
            ),
            title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${item.subtitle}\n${DateFormat('yyyy-MM-dd HH:mm').format(item.date)}', style: const TextStyle(fontSize: 11)),
            trailing: Text(
              '${isOrder ? "+" : "-"}${fmt.format(item.amount)} ₪',
              style: TextStyle(fontWeight: FontWeight.bold, color: isOrder ? AppTheme.successColor : AppTheme.dangerColor),
            ),
            isThreeLine: true,
          ),
        );
      },
    );
  }

  void _showDetails(_TransactionItem item) {
    if (item.type == 'order') {
      Get.to(() => OrderDetailView(order: item.originalData as Order));
    } else {
      _showExpenseDialog(item.originalData as Expense);
    }
  }

  void _showExpenseDialog(Expense e) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تفاصيل المصروف'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('الفئة:', e.category),
            _detailRow('المستلم:', e.recipient ?? 'غير محدد'),
            _detailRow('المبلغ:', '${fmt.format(e.amount)} ₪'),
            _detailRow('التاريخ:', e.date.substring(0, 16).replaceAll('T', ' ')),
            _detailRow('طريقة الدفع:', e.paymentMethod),
            if (e.notes != null) _detailRow('ملاحظات:', e.notes!),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteExpense(e);
            },
            child: const Text('حذف', style: TextStyle(color: AppTheme.dangerColor)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _editExpenseDialog(e);
            },
            child: const Text('تعديل', style: TextStyle(color: AppTheme.primaryColor)),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
        ],
      ),
    );
  }

  void _deleteExpense(Expense e) async {
    final confirm = await Get.dialog<bool>(AlertDialog(
      title: const Text('حذف المصروف'),
      content: const Text('هل أنت متأكد من حذف هذا المصروف؟'),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: const Text('إلغاء')),
        TextButton(onPressed: () => Get.back(result: true), child: const Text('حذف', style: TextStyle(color: AppTheme.dangerColor))),
      ],
    ));

    if (confirm == true) {
      await expenseController.deleteExpense(e.id!);
      _loadTransactions();
      Get.snackbar('تم', 'تم حذف المصروف بنجاح', backgroundColor: AppTheme.successColor, colorText: Colors.white);
    }
  }

  void _editExpenseDialog(Expense e) {
    final amountController = TextEditingController(text: e.amount.toString());
    final recipientController = TextEditingController(text: e.recipient ?? '');
    String category = e.category;

    Get.dialog(AlertDialog(
      title: const Text('تعديل مصروف'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: expenseController.categories.contains(category) ? category : 'أخرى',
              items: expenseController.categories.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13)))).toList(),
              onChanged: (v) => category = v!,
              decoration: const InputDecoration(labelText: 'الفئة'),
            ),
            const SizedBox(height: 12),
            TextField(controller: recipientController, decoration: const InputDecoration(labelText: 'المستلم')),
            const SizedBox(height: 12),
            TextField(controller: amountController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المبلغ (₪)')),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () async {
            final amt = double.tryParse(amountController.text) ?? 0;
            if (amt > 0) {
              final updated = Expense(
                id: e.id,
                type: e.type,
                category: category,
                amount: amt,
                date: e.date,
                recipient: recipientController.text,
                paymentMethod: e.paymentMethod,
                notes: e.notes,
              );
              await expenseController.updateExpense(updated);
              _loadTransactions();
              Get.back();
              Get.snackbar('تم', 'تم تحديث المصروف', backgroundColor: AppTheme.successColor, colorText: Colors.white);
            }
          },
          child: const Text('حفظ'),
        ),
      ],
    ));
  }

  Widget _detailRow(String label, String val) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(width: 8),
          Expanded(child: Text(val, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}

class _TransactionItem {
  final int id;
  final String title;
  final String subtitle;
  final double amount;
  final DateTime date;
  final String type;
  final dynamic originalData;

  _TransactionItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.date,
    required this.type,
    required this.originalData,
  });
}
