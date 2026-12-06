/// @file expenses_view.dart
/// شاشة مصروفات — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار expenses.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../controllers/expense_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../core/pdf_service.dart';
import '../../models/expense_model.dart';
import 'add_expense_view.dart';

class ExpensesView extends StatefulWidget {
  const ExpensesView({super.key});

  @override
  State<ExpensesView> createState() => _ExpensesViewState();
}

class _ExpensesViewState extends State<ExpensesView> {
  final ExpenseController controller = Get.find();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');
  int _viewMode = 0; // 0=list, 1=by category, 2=by payment method, 3=by recipient
  DateTime _startDate = DateTime.now().copyWith(day: 1);
  DateTime _endDate = DateTime.now();

  List<Expense> get _filtered {
    final start = _startDate.toIso8601String().substring(0, 10);
    final end = _endDate.toIso8601String().substring(0, 10);
    return controller.expenses.where((e) {
      final d = e.date.substring(0, 10);
      return d.compareTo(start) >= 0 && d.compareTo(end) <= 0;
    }).toList();
  }

  Map<String, double> get _byCategory {
    final result = <String, double>{};
    for (final e in _filtered) {
      result[e.category] = (result[e.category] ?? 0) + e.amount;
    }
    return Map.fromEntries(result.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
  }

  Map<String, double> get _byPaymentMethod {
    final result = <String, double>{};
    for (final e in _filtered) {
      result[e.paymentMethod] = (result[e.paymentMethod] ?? 0) + e.amount;
    }
    return Map.fromEntries(result.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
  }

  Map<String, double> get _byRecipient {
    final result = <String, double>{};
    for (final e in _filtered) {
      final rec = e.recipient ?? 'غير محدد';
      result[rec] = (result[rec] ?? 0) + e.amount;
    }
    return Map.fromEntries(result.entries.toList()..sort((a, b) => b.value.compareTo(a.value)));
  }

  double get _total => _filtered.fold(0, (sum, e) => sum + e.amount);

String _buildShareText(bool detailed) {
    final settings = Get.find<SettingsController>();
    final startStr = '${_startDate.day}/${_startDate.month}/${_startDate.year}';
    final endStr = '${_endDate.day}/${_endDate.month}/${_endDate.year}';
    final buffer = StringBuffer();
    buffer.writeln('📊 *تقرير المصروفات*');
    buffer.writeln('محل: ${settings.headerText}');
    buffer.writeln('📅 الفترة: $startStr - $endStr');
    buffer.writeln('━━━━━━━━━━━━━━━━━');

    if (detailed) {
      // By category
      buffer.writeln('\n🗂 *التفصيل حسب الفئة:*');
      _byCategory.forEach((cat, amount) {
        buffer.writeln('  • $cat: ${fmt.format(amount)} ₪');
      });
      buffer.writeln('\n💳 *التفصيل حسب طريقة الدفع:*');
      _byPaymentMethod.forEach((method, amount) {
        buffer.writeln('  • ${PaymentMethods.icon(method)} $method: ${fmt.format(amount)} ₪');
      });
      buffer.writeln('\n👤 *التفصيل حسب المستلم:*');
      _byRecipient.forEach((rec, amount) {
        buffer.writeln('  • $rec: ${fmt.format(amount)} ₪');
      });
      buffer.writeln('\n📋 *التفاصيل الكاملة:*');
      for (final e in _filtered) {
        final d = e.date.substring(0, 10).split('-').reversed.join('/');
        buffer.writeln('  [$d] ${e.category} - ${PaymentMethods.icon(e.paymentMethod)} ${e.paymentMethod}: ${fmt.format(e.amount)} ₪');
        if (e.recipient != null && e.recipient!.isNotEmpty) {
          buffer.writeln('    المستلم: ${e.recipient}');
        }
        if (e.notes != null && e.notes!.isNotEmpty) {
          buffer.writeln('    ملاحظة: ${e.notes}');
        }
      }
    } else {
      buffer.writeln('\n🗂 *إجمالي حسب الفئة:*');
      _byCategory.forEach((cat, amount) {
        buffer.writeln('  • $cat: ${fmt.format(amount)} ₪');
      });
    }

    buffer.writeln('\n━━━━━━━━━━━━━━━━━');
    buffer.writeln('💰 *الإجمالي: ${fmt.format(_total)} ₪*');
    buffer.writeln('━━━━━━━━━━━━━━━━━');
    buffer.writeln('تم الإنشاء بواسطة نظام Terzy ✂️\nلإدارة المشاغل والخياطين');
    return buffer.toString();
  }

  void _shareReport(bool detailed) async {
    final text = _buildShareText(detailed);
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showShareDialog() {
    Get.dialog(AlertDialog(
      title: const Text('مشاركة التقرير'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.summarize, color: AppTheme.primaryColor),
            title: const Text('ملخص (إجمالي حسب الفئة)'),
            onTap: () { Get.back(); _shareReport(false); },
          ),
          ListTile(
            leading: const Icon(Icons.list_alt, color: AppTheme.successColor),
            title: const Text('تفصيلي (كل المصروفات)'),
            onTap: () { Get.back(); _shareReport(true); },
          ),
        ],
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المصروفات'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'استخراج PDF',
            onPressed: () {
              final startStr = '${_startDate.day}/${_startDate.month}/${_startDate.year}';
              final endStr = '${_endDate.day}/${_endDate.month}/${_endDate.year}';
              PdfService.generateExpenseReport(startStr, endStr, _filtered, _total, _byCategory, _byRecipient);
            },
          ),
          IconButton(icon: const Icon(Icons.share), onPressed: _showShareDialog, tooltip: 'مشاركة'),
          IconButton(icon: const Icon(Icons.add), onPressed: () async {
            await Get.to(() => const AddExpenseView());
            controller.loadExpenses();
          }),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return Column(
          children: [
            // Date Range Filter
            _buildDateFilter(),

            // Summary Card
            _buildSummaryCard(),

            // View Toggle
            _buildViewToggle(),

            // Content
            Expanded(child: _buildContent()),
          ],
        );
      }),
    );
  }

  Widget _buildDateFilter() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(child: _DateBtn(label: 'من', date: _startDate, onPick: (d) => setState(() => _startDate = d))),
          const SizedBox(width: 8),
          Expanded(child: _DateBtn(label: 'إلى', date: _endDate, onPick: (d) => setState(() => _endDate = d))),
          const SizedBox(width: 8),
          // Quick filters
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list, color: AppTheme.primaryColor),
            onSelected: (v) {
              final now = DateTime.now();
              setState(() {
                if (v == 'today') { _startDate = now; _endDate = now; }
                else if (v == 'week') { _startDate = now.subtract(Duration(days: now.weekday - 1)); _endDate = now; }
                else if (v == 'month') { _startDate = DateTime(now.year, now.month, 1); _endDate = now; }
              });
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'today', child: Text('اليوم')),
              const PopupMenuItem(value: 'week', child: Text('هذا الأسبوع')),
              const PopupMenuItem(value: 'month', child: Text('هذا الشهر')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.dangerColor, Color(0xFFC0392B)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.money_off, color: Colors.white, size: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('إجمالي المصروفات في الفترة', style: TextStyle(color: Colors.white70, fontSize: 12)),
                Text('${fmt.format(_total)} ₪', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22)),
                Text('${_filtered.length} مصروف مسجّل', style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.share, color: Colors.white), onPressed: _showShareDialog),
        ],
      ),
    );
  }

  Widget _buildViewToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          _ToggleBtn(label: 'قائمة', icon: Icons.list, selected: _viewMode == 0, onTap: () => setState(() => _viewMode = 0)),
          const SizedBox(width: 8),
          _ToggleBtn(label: 'حسب الفئة', icon: Icons.pie_chart, selected: _viewMode == 1, onTap: () => setState(() => _viewMode = 1)),
          const SizedBox(width: 8),
          _ToggleBtn(label: 'حسب الدفع', icon: Icons.credit_card, selected: _viewMode == 2, onTap: () => setState(() => _viewMode = 2)),
          const SizedBox(width: 8),
          _ToggleBtn(label: 'حسب الشخص', icon: Icons.person, selected: _viewMode == 3, onTap: () => setState(() => _viewMode = 3)),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_filtered.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.money_off, size: 60, color: Colors.grey),
            SizedBox(height: 12),
            Text('لا توجد مصروفات في هذه الفترة', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    if (_viewMode == 1) return _buildCategoryView();
    if (_viewMode == 2) return _buildPaymentMethodView();
    if (_viewMode == 3) return _buildRecipientView();
    return _buildListView();
  }

  Widget _buildListView() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: _filtered.length,
      itemBuilder: (ctx, i) {
        final e = _filtered[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppTheme.dangerColor.withValues(alpha: 0.1),
              child: Text(PaymentMethods.icon(e.paymentMethod), style: const TextStyle(fontSize: 20)),
            ),
            title: Row(
              children: [
                Expanded(child: Text(e.category, style: const TextStyle(fontWeight: FontWeight.bold))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: e.type == 'fixed' ? Colors.purple.withValues(alpha: 0.1) : Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(e.type == 'fixed' ? 'ثابت' : 'يومي', style: TextStyle(fontSize: 10, color: e.type == 'fixed' ? Colors.purple : Colors.blue)),
                ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${e.paymentMethod} • ${_formatDate(e.date)}', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor)),
                if (e.recipient != null && e.recipient!.isNotEmpty)
                  Text('المستلم: ${e.recipient}', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor, fontWeight: FontWeight.w600)),
                if (e.notes != null && e.notes!.isNotEmpty)
                  Text(e.notes!, style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('${fmt.format(e.amount)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dangerColor, fontSize: 14)),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 18),
                  onPressed: () => _confirmDelete(e.id!),
                ),
              ],
            ),
            isThreeLine: true,
          ),
        );
      },
    );
  }

  Widget _buildCategoryView() {
    final cats = _byCategory;
    if (cats.isEmpty) return const SizedBox();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: cats.entries.map((entry) {
        final pct = _total > 0 ? entry.value / _total : 0.0;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.label, color: AppTheme.primaryColor, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                    Text('${fmt.format(entry.value)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dangerColor, fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: const AlwaysStoppedAnimation(AppTheme.dangerColor),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 4),
                Text('${(pct * 100).toStringAsFixed(1)}% من إجمالي المصروفات', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryColor)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPaymentMethodView() {
    final methods = _byPaymentMethod;
    if (methods.isEmpty) return const SizedBox();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: methods.entries.map((entry) {
        final pct = _total > 0 ? entry.value / _total : 0.0;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(PaymentMethods.icon(entry.key), style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                    Text('${fmt.format(entry.value)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor, fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 4),
                Text('${(pct * 100).toStringAsFixed(1)}% من إجمالي المصروفات', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryColor)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRecipientView() {
    final recipients = _byRecipient;
    if (recipients.isEmpty) return const SizedBox();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: recipients.entries.map((entry) {
        final pct = _total > 0 ? entry.value / _total : 0.0;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person, color: Colors.teal, size: 22),
                    const SizedBox(width: 10),
                    Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                    Text('${fmt.format(entry.value)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal, fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: const AlwaysStoppedAnimation(Colors.teal),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 4),
                Text('${(pct * 100).toStringAsFixed(1)}% من إجمالي المصروفات', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryColor)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  String _formatDate(String iso) {
    try { return DateFormat('dd/MM/yyyy').format(DateTime.parse(iso)); }
    catch (_) { return iso; }
  }

  void _confirmDelete(int id) {
    Get.dialog(AlertDialog(
      title: const Text('حذف المصروف'),
      content: const Text('هل أنت متأكد من حذف هذا المصروف؟'),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () async { Get.back(); await controller.deleteExpense(id); },
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerColor),
          child: const Text('حذف'),
        ),
      ],
    ));
  }
}

class _DateBtn extends StatelessWidget {
  final String label;
  final DateTime date;
  final Function(DateTime) onPick;
  const _DateBtn({required this.label, required this.date, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () async {
        final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2030));
        if (picked != null) onPick(picked);
      },
      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
      child: Text('$label: ${date.day}/${date.month}/${date.year}', style: const TextStyle(fontSize: 12)),
    );
  }
}

class _ToggleBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _ToggleBtn({required this.label, required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? AppTheme.primaryColor : Colors.grey.shade300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: selected ? Colors.white : Colors.grey),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 11, color: selected ? Colors.white : Colors.grey, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      ),
    );
  }
}
