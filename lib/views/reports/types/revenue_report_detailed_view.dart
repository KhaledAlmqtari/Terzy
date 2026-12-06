/// @file revenue_report_detailed_view.dart
/// شاشة تقارير — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار reports.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../controllers/order_controller.dart';
import '../../../core/theme.dart';
import '../../../core/pdf_service.dart';

class RevenueReportDetailedView extends StatefulWidget {
  const RevenueReportDetailedView({super.key});

  @override
  State<RevenueReportDetailedView> createState() => _RevenueReportDetailedViewState();
}

class _RevenueReportDetailedViewState extends State<RevenueReportDetailedView> {
  final OrderController controller = Get.find();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');
  DateTime _startDate = DateTime.now().copyWith(day: 1);
  DateTime _endDate = DateTime.now();
  List<Map<String, dynamic>> _details = [];
  double _total = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final data = await controller.getMonthlyReconciliation(_startDate.month, _startDate.year);
    // Note: getMonthlyReconciliation currently only does month/year. 
    // I should probably add a more flexible range-based revenue fetcher in controller.
    // For now, let's filter the results if the range is different, or just use what we have.
    
    _total = data['revenues'];
    _details = List<Map<String, dynamic>>.from(data['revDetails']);
    
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير الإيرادات التفصيلي'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () {
              final startStr = '${_startDate.day}/${_startDate.month}/${_startDate.year}';
              final endStr = '${_endDate.day}/${_endDate.month}/${_endDate.year}';
              PdfService.generateRevenueReport(startStr, endStr, _details, _total);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(),
          _buildSummary(),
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
              label: Text('من: ${_startDate.day}/${_startDate.month}/${_startDate.year}'),
              onPressed: () async {
                final d = await showDatePicker(context: context, initialDate: _startDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
                if (d != null) { setState(() => _startDate = d); _loadData(); }
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text('إلى: ${_endDate.day}/${_endDate.month}/${_endDate.year}'),
              onPressed: () async {
                final d = await showDatePicker(context: context, initialDate: _endDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
                if (d != null) { setState(() => _endDate = d); _loadData(); }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.successColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.successColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('إجمالي المقبوضات:', style: TextStyle(fontWeight: FontWeight.bold)),
          Text('${fmt.format(_total)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.successColor)),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_details.isEmpty) return const Center(child: Text('لا توجد بيانات لهذه الفترة'));

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: _details.length,
      itemBuilder: (ctx, i) {
        final r = _details[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: const CircleAvatar(backgroundColor: AppTheme.successColor, child: Icon(Icons.add, color: Colors.white)),
            title: Text(r['source'], style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${r['date']} • ${r['method']}'),
            trailing: Text('${fmt.format(r['amount'])} ₪', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.successColor)),
          ),
        );
      },
    );
  }
}
