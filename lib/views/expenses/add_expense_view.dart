/// @file add_expense_view.dart
/// شاشة مصروفات — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار expenses.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/expense_controller.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../models/expense_model.dart';

class AddExpenseView extends StatefulWidget {
  const AddExpenseView({super.key});

  @override
  State<AddExpenseView> createState() => _AddExpenseViewState();
}

class _AddExpenseViewState extends State<AddExpenseView> {
  final ExpenseController controller = Get.find();
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _recipientController = TextEditingController();
  final _notesController = TextEditingController();
  String _category = 'خيوط';
  String _type = 'daily';
  String _paymentMethod = PaymentMethods.cash;
  DateTime _date = DateTime.now();
  bool _isLoading = false;

Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final amount = _parseSafeAmount(_amountController.text);
    if (amount == null) {
      setState(() => _isLoading = false);
      Get.snackbar('خطأ', 'الرجاء إدخال مبلغ صحيح',
          backgroundColor: AppTheme.dangerColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
      return;
    }
    final expense = Expense(
      type: _type,
      category: _category,
      amount: amount,
      paymentMethod: _paymentMethod,
      date: _date.toIso8601String(),
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      recipient: _recipientController.text.trim().isEmpty ? null : _recipientController.text.trim(),
    );
await controller.addExpense(expense);
    setState(() => _isLoading = false);
    Get.back();
    Get.snackbar('تم', 'تمت إضافة المصروف بنجاح',
        backgroundColor: AppTheme.successColor,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM);
  }

  /// Safely parses a numeric string, handling Arabic-locale commas as thousands
  /// separators (e.g. "1,234.50" or "١٢٣٤"). Returns null if invalid.
  double? _parseSafeAmount(String text) {
    if (text.trim().isEmpty) return null;
    String normalized = text
        .trim()
        .replaceAll('،', '.')
        .replaceAll(',', '.')
        .replaceAll('٬', '.')
        .replaceAll('ٔ', '.')
        .trim();
    // Convert Arabic-Indic digits to Western digits
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const western = '0123456789';
    final buffer = StringBuffer();
    for (final ch in normalized.split('')) {
      final idx = arabic.indexOf(ch);
      buffer.write(idx >= 0 ? western[idx] : ch);
    }
    normalized = buffer.toString();
    // If multiple dots exist, keep only the last as the decimal separator
    final parts = normalized.split('.');
    if (parts.length > 2) {
      normalized = '${parts.sublist(0, parts.length - 1).join()}.${parts.last}';
    }
    return double.tryParse(normalized);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مصروف جديد')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Type
                    const Text('نوع المصروف', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                    RadioGroup<String>(
                      groupValue: _type,
                      onChanged: (v) => setState(() => _type = v!),
                      child: Row(
                        children: [
                          Expanded(child: RadioListTile<String>(title: const Text('يومي'), value: 'daily', contentPadding: EdgeInsets.zero)),
                          Expanded(child: RadioListTile<String>(title: const Text('ثابت شهري'), value: 'fixed', contentPadding: EdgeInsets.zero)),
                        ],
                      ),
                    ),
                    const Divider(),
                    const SizedBox(height: 8),

                    // Category
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'فئة المصروف *',
                        prefixIcon: Icon(Icons.category),
                      ),
                      items: controller.categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (v) => setState(() => _category = v!),
                    ),
                    const SizedBox(height: 14),

                    // Amount
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'المبلغ (₪) *',
                        prefixIcon: Icon(Icons.attach_money),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'الرجاء إدخال المبلغ';
                        if (double.tryParse(v) == null) return 'مبلغ غير صالح';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // Recipient
                    TextFormField(
                      controller: _recipientController,
                      decoration: const InputDecoration(
                        labelText: 'المستلم / صاحب المصروف (اختياري)',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Payment Method
                    const Text('طريقة الدفع', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: PaymentMethods.all.map((method) {
                        final selected = _paymentMethod == method;
                        return GestureDetector(
                          onTap: () => setState(() => _paymentMethod = method),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected ? AppTheme.primaryColor : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected ? AppTheme.primaryColor : Colors.grey.shade300,
                                width: selected ? 2 : 1,
                              ),
                              boxShadow: selected ? [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.3), blurRadius: 8)] : [],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(PaymentMethods.icon(method), style: const TextStyle(fontSize: 16)),
                                const SizedBox(width: 6),
                                Text(method, style: TextStyle(color: selected ? Colors.white : AppTheme.textPrimaryColor, fontWeight: selected ? FontWeight.bold : FontWeight.normal, fontSize: 12)),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),

                    // Date
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _date,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) setState(() => _date = picked);
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: 'التاريخ', prefixIcon: Icon(Icons.calendar_today)),
                        child: Text('${_date.day}/${_date.month}/${_date.year}'),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Notes
                    TextFormField(
                      controller: _notesController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'ملاحظات (اختياري)',
                        prefixIcon: Icon(Icons.note),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('حفظ المصروف', style: TextStyle(fontSize: 16)),
                onPressed: _isLoading ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
