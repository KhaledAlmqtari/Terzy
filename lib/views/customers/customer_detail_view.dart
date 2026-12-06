/// @file customer_detail_view.dart
/// شاشة زبائن — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار customers.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../controllers/customer_controller.dart';
import '../../controllers/order_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../core/pdf_service.dart';
import '../../models/customer_model.dart';
import '../../models/order_model.dart';
import '../orders/add_order_view.dart';
import 'add_customer_view.dart';

class CustomerDetailView extends StatefulWidget {
  final Customer customer;
  const CustomerDetailView({super.key, required this.customer});

  @override
  State<CustomerDetailView> createState() => _CustomerDetailViewState();
}

class _CustomerDetailViewState extends State<CustomerDetailView> {
  final OrderController orderController = Get.find();
  final CustomerController customerController = Get.find();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');

  List<Order> _orders = [];
  Map<int, List<OrderItem>> _itemsMap = {};
  double _totalDebt = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => _loading = true);
    // Load orders for this customer
    _orders = orderController.orders.where((o) => o.customerId == widget.customer.id).toList();
    _totalDebt = _orders.fold(0, (sum, o) => sum + o.remainingAmount);

    // Pre-load items for PDF generation
    _itemsMap = {};
    for (var o in _orders) {
      _itemsMap[o.id!] = await orderController.getOrderItems(o.id!);
    }

    setState(() => _loading = false);
  }

  void _openWhatsApp() async {
    final phone = cleanWhatsAppPhone(widget.customer.phone);
    final uri = phone.isNotEmpty ? Uri.parse('https://wa.me/$phone') : Uri.parse('https://wa.me/');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showBatchPaymentDialog() {
    final amountCtrl = TextEditingController();
    String method = PaymentMethods.cash;
    Get.dialog(AlertDialog(
      title: const Text('تسجيل دفعة مجمعة'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('إجمالي الدين: ${fmt.format(_totalDebt)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.dangerColor)),
          const SizedBox(height: 14),
          TextFormField(
            controller: amountCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'المبلغ المدفوع (₪)', prefixIcon: Icon(Icons.attach_money)),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: method,
            decoration: const InputDecoration(labelText: 'طريقة الدفع', prefixIcon: Icon(Icons.account_balance_wallet)),
            items: PaymentMethods.all.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
            onChanged: (v) => method = v!,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () async {
            final amt = double.tryParse(amountCtrl.text) ?? 0;
            if (amt <= 0 || amt > _totalDebt) {
              Get.snackbar('خطأ', 'الرجاء إدخال مبلغ صحيح ولا يتجاوز قيمة الدين', backgroundColor: AppTheme.dangerColor, colorText: Colors.white);
              return;
            }
            Get.back();
            setState(() => _loading = true);
            await orderController.addBatchPayment(widget.customer.id!, amt, method);
            await _loadOrders();
            Get.snackbar('تم', 'تم تسجيل الدفعة بنجاح', backgroundColor: AppTheme.successColor, colorText: Colors.white);
          },
          child: const Text('حفظ'),
        ),
      ],
    ));
  }

void _shareDebt() async {
    final settings = Get.find<SettingsController>();
    final buffer = StringBuffer();
    buffer.writeln('🧾 *كشف حساب*');
    buffer.writeln('محل: ${settings.headerText}');
    buffer.writeln('━━━━━━━━━━━━━━━━━');
    buffer.writeln('العميل: ${widget.customer.displayName}');
    buffer.writeln('إجمالي الدين المتبقي: ${fmt.format(_totalDebt)} ₪');
    
    final unpaidOrders = _orders.where((o) => o.remainingAmount > 0).toList();
    if (unpaidOrders.isNotEmpty) {
      buffer.writeln('\n📋 *تفاصيل الطلبات غير المسددة:*');
      for (var o in unpaidOrders) {
        buffer.writeln('  • طلب #${o.orderNumber} (${o.receiveDate.substring(0, 10)}):');
        buffer.writeln('    الإجمالي: ${fmt.format(o.netAmount)} ₪');
        buffer.writeln('    المدفوع: ${fmt.format(o.paidAmount)} ₪');
        buffer.writeln('    المتبقي: ${fmt.format(o.remainingAmount)} ₪');
      }
    }

    buffer.writeln('\n━━━━━━━━━━━━━━━━━');
    buffer.writeln('تم الإنشاء بواسطة نظام Terzy ✂️\nلإدارة المشاغل والخياطين');

    final text = buffer.toString();
    final phone = cleanWhatsAppPhone(widget.customer.phone);
    final encoded = Uri.encodeComponent(text);
    final uri = phone.isNotEmpty ? Uri.parse('https://wa.me/$phone?text=$encoded') : Uri.parse('https://wa.me/?text=$encoded');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.customer.displayName),
        actions: [
          IconButton(icon: const Icon(Icons.edit), onPressed: () async {
            await Get.to(() => AddCustomerView(customer: widget.customer));
            Get.back();
          }),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Info Card
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                          child: Icon(
                            widget.customer.type == 'shop' ? Icons.store : Icons.person,
                            color: AppTheme.primaryColor, size: 40,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(widget.customer.displayName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        Text(widget.customer.phone, style: const TextStyle(color: AppTheme.textSecondaryColor)),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ElevatedButton.icon(
                              onPressed: _openWhatsApp,
                              icon: const Icon(Icons.message, size: 18),
                              label: const Text('واتساب'),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                            ),
                            OutlinedButton.icon(
                              onPressed: () async {
                                await Get.to(() => AddOrderView(preselectedCustomer: widget.customer));
                                _loadOrders();
                              },
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('طلب جديد'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Debt summary
                if (_totalDebt > 0)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.dangerColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.dangerColor.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber, color: AppTheme.dangerColor),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('إجمالي الديون', style: TextStyle(color: AppTheme.dangerColor)),
                              Text('${fmt.format(_totalDebt)} ₪', style: const TextStyle(color: AppTheme.dangerColor, fontWeight: FontWeight.bold, fontSize: 18)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.payments, color: AppTheme.dangerColor),
                          tooltip: 'تسجيل دفعة',
                          onPressed: _showBatchPaymentDialog,
                        ),
                        IconButton(
                          icon: const Icon(Icons.share, color: AppTheme.dangerColor),
                          tooltip: 'مشاركة الدين',
                          onPressed: _shareDebt,
                        ),
                        IconButton(
                          icon: const Icon(Icons.picture_as_pdf, color: AppTheme.dangerColor),
                          tooltip: 'تصدير PDF',
                          onPressed: () {
                            final now = DateTime.now();
                            final startStr = '01/01/${now.year}'; // Default start
                            final endStr = '${now.day}/${now.month}/${now.year}';
                            PdfService.generateStatement(widget.customer, _orders, _itemsMap, startStr, endStr);
                          },
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                const Text('الطلبات', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (_orders.isEmpty)
                  const Center(child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('لا توجد طلبات بعد', style: TextStyle(color: Colors.grey)),
                  ))
                else
                  ..._orders.map((order) => _OrderCard(order: order, fmt: fmt)),
              ],
            ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  final NumberFormat fmt;
  const _OrderCard({required this.order, required this.fmt});

  @override
  Widget build(BuildContext context) {
    final statusColor = order.status == 'pending'
        ? Colors.orange
        : order.status == 'ready'
            ? Colors.blue
            : Colors.green;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        title: Text('طلب ${order.orderNumber}', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('الإجمالي: ${fmt.format(order.netAmount)} ₪  |  المتبقي: ${fmt.format(order.remainingAmount)} ₪'),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
          child: Text(order.statusAr, style: TextStyle(color: statusColor, fontSize: 12)),
        ),
      ),
    );
  }
}
