/// @file customer_report_detailed_view.dart
/// شاشة تقارير — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار reports.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../controllers/customer_controller.dart';
import '../../../controllers/order_controller.dart';
import '../../../core/theme.dart';
import '../../../core/pdf_service.dart';
import '../../../models/customer_model.dart';
import '../../../models/order_model.dart';

class CustomerReportDetailedView extends StatefulWidget {
  const CustomerReportDetailedView({super.key});

  @override
  State<CustomerReportDetailedView> createState() => _CustomerReportDetailedViewState();
}

class _CustomerReportDetailedViewState extends State<CustomerReportDetailedView> {
  final CustomerController customerController = Get.find<CustomerController>();
  final OrderController orderController = Get.find<OrderController>();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');

  Customer? _selectedCustomer;
  DateTime _fromDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _toDate = DateTime.now();

  bool _loading = false;
  List<Order> _filteredOrders = [];
  Map<int, List<OrderItem>> _itemsMap = {};

  double _totalNet = 0;
  double _totalPaid = 0;
  double _totalRemaining = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);

    final startStr = DateFormat('yyyy-MM-dd').format(_fromDate);
    final endStr = DateFormat('yyyy-MM-dd').format(_toDate);

    List<Order> ordersList = orderController.orders.where((o) {
      final orderDate = o.createdAt.length >= 10 ? o.createdAt.substring(0, 10) : o.createdAt;
      final dateMatch = orderDate.compareTo(startStr) >= 0 && orderDate.compareTo(endStr) <= 0;
      final customerMatch = _selectedCustomer == null || o.customerId == _selectedCustomer!.id;
      return dateMatch && customerMatch;
    }).toList();

    double netSum = 0;
    double paidSum = 0;
    double remSum = 0;
    Map<int, List<OrderItem>> itemsMap = {};

    for (var o in ordersList) {
      netSum += o.netAmount;
      paidSum += o.paidAmount;
      remSum += o.remainingAmount;

      if (o.id != null) {
        final items = await orderController.getOrderItems(o.id!);
        itemsMap[o.id!] = items;
      }
    }

    setState(() {
      _filteredOrders = ordersList;
      _itemsMap = itemsMap;
      _totalNet = netSum;
      _totalPaid = paidSum;
      _totalRemaining = remSum;
      _loading = false;
    });
  }

  void _showCustomerPicker() {
    String searchQuery = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final customers = customerController.customers.where((c) {
              final query = searchQuery.trim().toLowerCase();
              return c.name.toLowerCase().contains(query) ||
                  c.phone.contains(query) ||
                  (c.shopName ?? '').toLowerCase().contains(query);
            }).toList();

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.65,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('اختر العميل للتقرير', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        if (_selectedCustomer != null)
                          TextButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              setState(() => _selectedCustomer = null);
                              _loadData();
                            },
                            child: const Text('عرض الكل'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'بحث باسم العميل أو رقم الهاتف...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onChanged: (v) {
                        setModalState(() => searchQuery = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: customers.isEmpty
                          ? const Center(child: Text('لا يوجد عملاء مطبقين للبحث'))
                          : ListView.builder(
                              itemCount: customers.length,
                              itemBuilder: (context, i) {
                                final c = customers[i];
                                final isSelected = _selectedCustomer?.id == c.id;
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                                    child: Text(c.name.isNotEmpty ? c.name[0] : '?'),
                                  ),
                                  title: Text(c.displayName, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                                  subtitle: Text(c.phone),
                                  trailing: isSelected ? const Icon(Icons.check_circle, color: AppTheme.primaryColor) : null,
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    setState(() => _selectedCustomer = c);
                                    _loadData();
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _printPDF() async {
    final fromStr = DateFormat('yyyy/MM/dd').format(_fromDate);
    final toStr = DateFormat('yyyy/MM/dd').format(_toDate);

    if (_selectedCustomer != null) {
      await PdfService.generateStatement(
        _selectedCustomer!,
        _filteredOrders,
        _itemsMap,
        fromStr,
        toStr,
      );
    } else {
      // General report for all customers
      final List<Map<String, dynamic>> stats = [];
      for (var c in customerController.customers) {
        final custOrders = _filteredOrders.where((o) => o.customerId == c.id).toList();
        if (custOrders.isEmpty) continue;
        final spent = custOrders.fold(0.0, (s, o) => s + o.netAmount);
        final debt = custOrders.fold(0.0, (s, o) => s + o.remainingAmount);
        stats.add({
          'customer': c,
          'ordersCount': custOrders.length,
          'totalSpent': spent,
          'debt': debt,
        });
      }
      await PdfService.generateCustomersReport(stats);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تقرير العملاء التفصيلي'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'طباعة التقرير PDF',
            onPressed: _filteredOrders.isEmpty ? null : _printPDF,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Card Header
          Container(
            padding: const EdgeInsets.all(14),
            color: AppTheme.surface(context),
            child: Column(
              children: [
                // Customer Selector
                InkWell(
                  onTap: _showCustomerPicker,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.card(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.person_search, color: AppTheme.primaryColor),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('العميل المحدد (اضغط للبحث والاختيار):', style: TextStyle(fontSize: 10, color: Colors.grey)),
                              Text(
                                _selectedCustomer != null ? _selectedCustomer!.displayName : 'جميع العملاء',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down_circle, color: AppTheme.primaryColor),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Date Filter Row
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _fromDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setState(() => _fromDate = picked);
                            _loadData();
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.card(context),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('من تاريخ:', style: TextStyle(fontSize: 10, color: Colors.grey)),
                              Text(DateFormat('yyyy/MM/dd').format(_fromDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _toDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setState(() => _toDate = picked);
                            _loadData();
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.card(context),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('إلى تاريخ:', style: TextStyle(fontSize: 10, color: Colors.grey)),
                              Text(DateFormat('yyyy/MM/dd').format(_toDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Period Summary Bar
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            color: AppTheme.primaryColor.withValues(alpha: 0.08),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _summaryStat('الطلبات', '${_filteredOrders.length}'),
                _summaryStat('الإجمالي', '${fmt.format(_totalNet)} ₪'),
                _summaryStat('المدفوع', '${fmt.format(_totalPaid)} ₪', color: Colors.green),
                _summaryStat('المتبقي', '${fmt.format(_totalRemaining)} ₪', color: _totalRemaining > 0 ? AppTheme.dangerColor : Colors.green),
              ],
            ),
          ),

          // Orders List
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filteredOrders.isEmpty
                    ? const Center(
                        child: Text('لا توجد طلبات لهذا العميل في الفترة المحددة', style: TextStyle(color: Colors.grey)),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _filteredOrders.length,
                        itemBuilder: (ctx, i) {
                          final o = _filteredOrders[i];
                          final items = _itemsMap[o.id] ?? [];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: ExpansionTile(
                              leading: const CircleAvatar(
                                backgroundColor: Colors.indigo,
                                child: Icon(Icons.receipt, color: Colors.white, size: 20),
                              ),
                              title: Text('#${o.orderNumber} - ${o.customerName ?? "عميل"}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('${o.createdAt.length >= 10 ? o.createdAt.substring(0, 10) : o.createdAt} • ${o.statusAr}'),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('${fmt.format(o.netAmount)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  if (o.remainingAmount > 0)
                                    Text('متبقي: ${fmt.format(o.remainingAmount)} ₪', style: const TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold))
                                  else
                                    const Text('خالص', style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              children: [
                                if (items.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Divider(),
                                        const Text('القطع والتعديلات:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                        const SizedBox(height: 4),
                                        ...items.map((item) => Padding(
                                              padding: const EdgeInsets.symmetric(vertical: 2),
                                              child: Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Text('• ${item.itemType} (${item.alterationType}) × ${item.quantity}', style: const TextStyle(fontSize: 12)),
                                                  Text('${fmt.format(item.price * item.quantity)} ₪', style: const TextStyle(fontSize: 12)),
                                                ],
                                              ),
                                            )),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _summaryStat(String label, String value, {Color color = AppTheme.textPrimaryColor}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryColor)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
      ],
    );
  }
}
