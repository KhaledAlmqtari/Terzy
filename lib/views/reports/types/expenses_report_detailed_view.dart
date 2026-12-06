/// @file expenses_report_detailed_view.dart
/// شاشة تقارير — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار reports.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../controllers/expense_controller.dart';
import '../../../core/theme.dart';
import '../../../core/pdf_service.dart';
import '../../../models/expense_model.dart';

class ExpensesReportDetailedView extends StatefulWidget {
  const ExpensesReportDetailedView({super.key});

  @override
  State<ExpensesReportDetailedView> createState() => _ExpensesReportDetailedViewState();
}

class _ExpensesReportDetailedViewState extends State<ExpensesReportDetailedView> {
  final ExpenseController controller = Get.find();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');
  DateTime _startDate = DateTime.now().copyWith(day: 1);
  DateTime _endDate = DateTime.now();
  List<Expense> _filtered = [];
  double _total = 0;
  bool _loading = false;
  int _viewType = 0; // 0=all, 1=by category, 2=by recipient

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final start = _startDate.toIso8601String().substring(0, 10);
    final end = _endDate.toIso8601String().substring(0, 10);
    
    _filtered = controller.expenses.where((e) {
      final d = e.date.substring(0, 10);
      return d.compareTo(start) >= 0 && d.compareTo(end) <= 0;
    }).toList();
    
    _total = _filtered.fold(0.0, (s, e) => s + e.amount);
    setState(() => _loading = false);
  }

  Map<String, double> get _byCategory {
    final res = <String, double>{};
    for (var e in _filtered) {
      res[e.category] = (res[e.category] ?? 0) + e.amount;
    }
    return res;
  }

  Map<String, double> get _byRecipient {
    final res = <String, double>{};
    for (var e in _filtered) {
      final r = e.recipient ?? 'غير محدد';
      res[r] = (res[r] ?? 0) + e.amount;
    }
    return res;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير المصروفات التفصيلي'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () {
              final startStr = '${_startDate.day}/${_startDate.month}/${_startDate.year}';
              final endStr = '${_endDate.day}/${_endDate.month}/${_endDate.year}';
              PdfService.generateExpenseReport(startStr, endStr, _filtered, _total, _byCategory, _byRecipient);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(),
          _buildSummary(),
          _buildToggles(),
          Expanded(child: _buildContent()),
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
          Expanded(child: _dateBtn('من', _startDate, (d) => setState(() { _startDate = d; _loadData(); }))),
          const SizedBox(width: 8),
          Expanded(child: _dateBtn('إلى', _endDate, (d) => setState(() { _endDate = d; _loadData(); }))),
        ],
      ),
    );
  }

  Widget _dateBtn(String label, DateTime date, Function(DateTime) onPick) {
    return OutlinedButton.icon(
      icon: const Icon(Icons.calendar_today, size: 14),
      label: Text('$label: ${date.day}/${date.month}/${date.year}', style: const TextStyle(fontSize: 11)),
      onPressed: () async {
        final d = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2030));
        if (d != null) onPick(d);
      },
    );
  }

  Widget _buildSummary() {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.dangerColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.dangerColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('إجمالي المصروفات:', style: TextStyle(fontWeight: FontWeight.bold)),
          Text('${fmt.format(_total)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.dangerColor)),
        ],
      ),
    );
  }

  Widget _buildToggles() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          _toggleItem('الكل', 0),
          _toggleItem('حسب الفئة', 1),
          _toggleItem('حسب المستلم', 2),
        ],
      ),
    );
  }

  Widget _toggleItem(String label, int type) {
    final selected = _viewType == type;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ChoiceChip(
          label: Center(child: Text(label, style: TextStyle(fontSize: 12, color: selected ? Colors.white : Colors.black))),
          selected: selected,
          onSelected: (v) => setState(() => _viewType = type),
          selectedColor: AppTheme.primaryColor,
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_filtered.isEmpty) return const Center(child: Text('لا توجد مصروفات'));

    if (_viewType == 1) return _buildGroupedList(_byCategory);
    if (_viewType == 2) return _buildGroupedList(_byRecipient);

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: _filtered.length,
      itemBuilder: (ctx, i) {
        final e = _filtered[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text(e.category, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${e.recipient ?? "-"} • ${e.date.substring(0, 10)}'),
            trailing: Text('${fmt.format(e.amount)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dangerColor)),
          ),
        );
      },
    );
  }

  Widget _buildGroupedList(Map<String, double> groups) {
    final entries = groups.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: entries.length,
      itemBuilder: (ctx, i) {
        final e = entries[i];
        final pct = _total > 0 ? e.value / _total : 0.0;
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('${fmt.format(e.value)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dangerColor)),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: pct, backgroundColor: Colors.grey.shade200, valueColor: const AlwaysStoppedAnimation(AppTheme.dangerColor)),
                const SizedBox(height: 4),
                Text('${(pct * 100).toStringAsFixed(1)}%', style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ),
        );
      },
    );
  }
}
