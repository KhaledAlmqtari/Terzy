/// @file orders_report_detailed_view.dart
/// شاشة تقارير — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار reports.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../controllers/order_controller.dart';
import '../../../core/theme.dart';
import '../../../core/pdf_service.dart';
import '../../../models/order_model.dart';

class OrdersReportDetailedView extends StatefulWidget {
  const OrdersReportDetailedView({super.key});

  @override
  State<OrdersReportDetailedView> createState() => _OrdersReportDetailedViewState();
}

class _OrdersReportDetailedViewState extends State<OrdersReportDetailedView> {
  final OrderController controller = Get.find();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');
  DateTime _startDate = DateTime.now().copyWith(day: 1);
  DateTime _endDate = DateTime.now();
  List<Order> _filtered = [];
  double _totalNet = 0;
  double _totalPaid = 0;
  double _totalRemaining = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final start = _startDate.toIso8601String().substring(0, 10);
    final end = _endDate.toIso8601String().substring(0, 10);
    
    _filtered = controller.orders.where((o) {
      final d = o.createdAt.substring(0, 10);
      return d.compareTo(start) >= 0 && d.compareTo(end) <= 0;
    }).toList();
    
    _totalNet = _filtered.fold(0.0, (s, o) => s + o.netAmount);
    _totalPaid = _filtered.fold(0.0, (s, o) => s + o.paidAmount);
    _totalRemaining = _filtered.fold(0.0, (s, o) => s + o.remainingAmount);
    
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير الطلبات التفصيلي'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () {
              final startStr = '${_startDate.day}/${_startDate.month}/${_startDate.year}';
              final endStr = '${_endDate.day}/${_endDate.month}/${_endDate.year}';
              PdfService.generateOrdersReport(startStr, endStr, _filtered, _totalNet, _totalPaid, _totalRemaining);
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _sumItem('الصافي', _totalNet, AppTheme.primaryColor),
          _sumItem('المدفوع', _totalPaid, AppTheme.successColor),
          _sumItem('المتبقي', _totalRemaining, AppTheme.dangerColor),
        ],
      ),
    );
  }

  Widget _sumItem(String label, double val, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryColor)),
        Text(fmt.format(val), style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14)),
      ],
    );
  }

  Widget _buildList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_filtered.isEmpty) return const Center(child: Text('لا توجد طلبات لهذه الفترة'));

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: _filtered.length,
      itemBuilder: (ctx, i) {
        final o = _filtered[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text('طلب #${o.orderNumber}', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${o.customerName} • ${o.createdAt.substring(0, 10)}'),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${fmt.format(o.netAmount)} ₪', style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(o.statusAr, style: TextStyle(fontSize: 10, color: _getStatusColor(o.status))),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getStatusColor(String s) {
    if (s == 'pending') return Colors.orange;
    if (s == 'ready') return Colors.blue;
    return Colors.green;
  }
}
