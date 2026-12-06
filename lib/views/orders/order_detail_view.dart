/// @file order_detail_view.dart
/// شاشة طلبات — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار orders.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../controllers/order_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../controllers/customer_controller.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../core/pdf_service.dart';
import '../../models/order_model.dart';

import 'add_order_view.dart';
import '../../models/customer_model.dart';

class OrderDetailView extends StatefulWidget {
  final Order order;
  const OrderDetailView({super.key, required this.order});

  @override
  State<OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends State<OrderDetailView> {
  final OrderController controller = Get.find();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');
  List<OrderItem> _items = [];
  late Order _order;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    _loadItems();
  }

  Future<void> _loadItems() async {
    _items = await controller.getOrderItems(_order.id!);
    setState(() {});
  }

  Future<void> _deleteOrder() async {
    final confirm = await Get.dialog<bool>(AlertDialog(
      title: const Text('حذف الطلب'),
      content: const Text('هل أنت متأكد من حذف هذا الطلب نهائياً؟ لا يمكن التراجع عن هذا الإجراء.'),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: const Text('إلغاء')),
        TextButton(onPressed: () => Get.back(result: true), child: const Text('حذف', style: TextStyle(color: AppTheme.dangerColor))),
      ],
    ));

    if (confirm == true) {
      await controller.deleteOrder(_order.id!);
      Get.back();
      Get.snackbar('تم', 'تم حذف الطلب بنجاح', backgroundColor: AppTheme.successColor, colorText: Colors.white);
    }
  }

  Future<void> _editOrder() async {
    await Get.to(() => AddOrderView(
      orderToEdit: _order,
      itemsToEdit: _items,
preselectedCustomer: _order.customerId != null
          ? Customer(id: _order.customerId!, name: _order.customerName ?? '', phone: '', type: 'individual', createdAt: '')
          : null,
    ));
    // Refresh
    final updatedOrders = controller.orders.where((o) => o.id == _order.id).toList();
    if (updatedOrders.isNotEmpty) {
      setState(() => _order = updatedOrders.first);
      _loadItems();
    }
  }

  Future<void> _changeStatus(String newStatus) async {
    await controller.updateOrderStatus(_order.id!, newStatus);
    setState(() => _order.status = newStatus);

    // Offer to send WhatsApp message
    if (newStatus == 'ready' || newStatus == 'delivered') {
      _showSendMessageDialog();
    }
  }

void _showSendMessageDialog() {
    final settings = Get.find<SettingsController>();
    final message = '''
🏪 ${settings.headerText}

تم ${_order.status == 'ready' ? 'الانتهاء من تعديل' : 'تسليم'} طلبكم رقم (${_order.orderNumber}).
المبلغ الإجمالي: ${fmt.format(_order.netAmount)} ₪
المدفوع: ${fmt.format(_order.paidAmount)} ₪
المتبقي: ${fmt.format(_order.remainingAmount)} ₪

شكراً لتعاملكم معنا!
━━━━━━━━━━━━━
تم الإنشاء بواسطة نظام Terzy ✂️
''';
Get.dialog(AlertDialog(
      title: const Text('إرسال رسالة للزبون'),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('لاحقاً')),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(
              icon: const Icon(Icons.sms_outlined, size: 18),
              label: const Text('رسالة نصية'),
              onPressed: () {
                Get.back();
                _sendSMS(message);
              },
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.send, size: 18),
              label: const Text('واتساب'),
              onPressed: () {
                Get.back();
                _sendWhatsApp(message);
              },
            ),
          ],
        ),
      ],
    ));
  }

  void _sendWhatsApp(String message) async {
    final rawPhone = _getCustomerPhone();
    final phone = cleanWhatsAppPhone(rawPhone);
    final encodedMsg = Uri.encodeComponent(message);
    final uri = phone.isNotEmpty ? Uri.parse('https://wa.me/$phone?text=$encodedMsg') : Uri.parse('https://wa.me/?text=$encodedMsg');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _sendSMS(String message) async {
    final phone = _order.customerId != null ? _getCustomerPhone() : '';
    final uri = Uri(scheme: 'sms', path: phone, queryParameters: {'body': message});
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  String _getCustomerPhone() {
    final customers = Get.find<CustomerController>().customers;
    for (final c in customers) {
      if (c.id == _order.customerId) return c.phone;
    }
    return '';
  }

  void _showAddPaymentDialog() {
    final amountController = TextEditingController(text: fmt.format(_order.remainingAmount));
    Get.dialog(AlertDialog(
      title: const Text('إضافة دفعة'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('المتبقي: ${fmt.format(_order.remainingAmount)} ₪', style: const TextStyle(color: AppTheme.dangerColor, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'مبلغ الدفعة (₪)'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () async {
final amount = double.tryParse(amountController.text) ?? 0;
            if (amount > 0 && _order.customerId != null) {
              await controller.addPayment(_order.id!, _order.customerId!, amount, 'cash');
              // Refresh the order
              final updatedOrders = controller.orders.where((o) => o.id == _order.id).toList();
              if (updatedOrders.isNotEmpty) {
                setState(() => _order = updatedOrders.first);
              }
              Get.back();
              Get.snackbar('تم', 'تمت إضافة الدفعة بنجاح', backgroundColor: AppTheme.successColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
            }
          },
          child: const Text('حفظ'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _order.status == 'pending' ? Colors.orange : _order.status == 'ready' ? Colors.blue : Colors.green;

    return Scaffold(
      appBar: AppBar(
        title: Text('طلب #${_order.orderNumber}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'تعديل الطلب',
            onPressed: _editOrder,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'حذف الطلب',
            onPressed: _deleteOrder,
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'طباعة فاتورة',
            onPressed: () => PdfService.generateInvoice(_order, _items),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Status Banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: statusColor),
                const SizedBox(width: 8),
                Text('الحالة: ${_order.statusAr}', style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Customer & Dates
          _InfoCard(children: [
            _InfoRow(label: 'الزبون', value: _order.customerName ?? ''),
            _InfoRow(label: 'تاريخ الاستلام', value: _formatDate(_order.receiveDate)),
            _InfoRow(label: 'موعد التسليم', value: _formatDate(_order.deliveryDate)),
            _InfoRow(label: 'نوع الدفع', value: _order.paymentTypeAr),
            if (_order.notes != null && _order.notes!.isNotEmpty) _InfoRow(label: 'ملاحظات', value: _order.notes!),
          ]),

          // Financial
          _InfoCard(children: [
            _InfoRow(label: 'إجمالي المبلغ', value: '${fmt.format(_order.totalAmount)} ₪'),
            _InfoRow(label: 'الخصم', value: '${fmt.format(_order.discount)} ₪'),
            _InfoRow(label: 'المبلغ الصافي', value: '${fmt.format(_order.netAmount)} ₪', bold: true),
            _InfoRow(label: 'المدفوع', value: '${fmt.format(_order.paidAmount)} ₪', color: AppTheme.successColor),
            _InfoRow(label: 'المتبقي', value: '${fmt.format(_order.remainingAmount)} ₪', color: _order.remainingAmount > 0 ? AppTheme.dangerColor : AppTheme.successColor, bold: true),
          ]),

          // Items
          if (_items.isNotEmpty) ...[
            const Text('القطع والتعديلات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ..._items.map((item) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              child: ListTile(
                leading: const CircleAvatar(backgroundColor: AppTheme.primaryColor, radius: 20, child: Icon(Icons.content_cut, color: Colors.white, size: 18)),
                title: Text('${item.itemType} - ${item.alterationType} ${item.quantity > 1 ? "(${item.quantity} قطع)" : ""}', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.measurements != null && item.measurements!.isNotEmpty) Text('القياسات: ${item.measurements}'),
                    if (item.notes != null && item.notes!.isNotEmpty) Text('ملاحظة: ${item.notes}'),
                  ],
                ),
                trailing: Text('${fmt.format(item.price)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
              ),
            )),
          ],

          const SizedBox(height: 16),

          // Action Buttons
          const Text('الإجراءات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (_order.status == 'pending')
            _ActionButton(icon: Icons.check_circle_outline, label: 'تحديث: جاهز للاستلام', color: Colors.blue, onTap: () => _changeStatus('ready')),
          if (_order.status == 'ready')
            _ActionButton(icon: Icons.done_all, label: 'تحديث: تم التسليم', color: Colors.green, onTap: () => _changeStatus('delivered')),
          if (_order.remainingAmount > 0)
            _ActionButton(icon: Icons.payments_outlined, label: 'تسجيل دفعة (${fmt.format(_order.remainingAmount)} ₪)', color: AppTheme.primaryColor, onTap: _showAddPaymentDialog),
_ActionButton(icon: Icons.share, label: 'مشاركة تفاصيل الطلب', color: Colors.teal, onTap: () {
            final settings = Get.find<SettingsController>();
            _sendWhatsApp(
            '🏪 ${settings.headerText}\n\nطلب #${_order.orderNumber}\nالزبون: ${_order.customerName}\nالإجمالي: ${fmt.format(_order.netAmount)} ₪\nالمتبقي: ${fmt.format(_order.remainingAmount)} ₪\nالحالة: ${_order.statusAr}\n\n━━━━━━━━━━━━━\nتم الإنشاء بواسطة نظام Terzy ✂️',
            );
          }),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      return DateFormat('dd/MM/yyyy', 'ar').format(DateTime.parse(iso));
    } catch (_) {
      return iso;
    }
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(children: children),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? color;
  const _InfoRow({required this.label, required this.value, this.bold = false, this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondaryColor, fontSize: 13)),
          Text(value, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.w500, color: color ?? AppTheme.textPrimaryColor, fontSize: bold ? 15 : 13)),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: OutlinedButton.icon(
        icon: Icon(icon, color: color),
        label: Text(label, style: TextStyle(color: color)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: color),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          alignment: AlignmentDirectional.centerEnd,
        ),
        onPressed: onTap,
      ),
    );
  }
}
