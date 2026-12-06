/// @file debt_report_detailed_view.dart
/// شاشة تقارير — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار reports.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../controllers/order_controller.dart';
import '../../../controllers/customer_controller.dart';
import '../../../core/theme.dart';
import '../../../core/pdf_service.dart';

class DebtReportDetailedView extends StatefulWidget {
  const DebtReportDetailedView({super.key});

  @override
  State<DebtReportDetailedView> createState() => _DebtReportDetailedViewState();
}

class _DebtReportDetailedViewState extends State<DebtReportDetailedView> {
  final OrderController orderController = Get.find();
  final CustomerController customerController = Get.find();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');
  
  List<Map<String, dynamic>> _debtors = [];
  double _totalDebt = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final List<Map<String, dynamic>> result = [];
    double total = 0;

    for (var customer in customerController.customers) {
      final orders = orderController.orders.where((o) => o.customerId == customer.id && o.remainingAmount > 0).toList();
      if (orders.isNotEmpty) {
        final debt = orders.fold(0.0, (sum, o) => sum + o.remainingAmount);
        total += debt;
        result.add({
          'name': customer.displayName,
          'phone': customer.phone,
          'type': customer.type,
          'ordersCount': orders.length,
          'debt': debt,
        });
      }
    }
    
    result.sort((a, b) => b['debt'].compareTo(a['debt']));
    _debtors = result;
    _totalDebt = total;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير الديون التفصيلي'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () => PdfService.generateDebtsReport(_debtors, _totalDebt),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSummary(),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('إجمالي الديون القائمة:', style: TextStyle(fontWeight: FontWeight.bold)),
          Text('${fmt.format(_totalDebt)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.orange)),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_debtors.isEmpty) return const Center(child: Text('لا توجد ديون مسجلة'));

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: _debtors.length,
      itemBuilder: (ctx, i) {
        final d = _debtors[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: d['type'] == 'shop' ? Colors.purple.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1),
              child: Icon(d['type'] == 'shop' ? Icons.store : Icons.person, color: d['type'] == 'shop' ? Colors.purple : Colors.orange),
            ),
            title: Text(d['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${d['phone']} • ${d['ordersCount']} طلبات معلقة'),
            trailing: Text('${fmt.format(d['debt'])} ₪', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dangerColor)),
          ),
        );
      },
    );
  }
}
