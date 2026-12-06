/// @file shop_statement_view.dart
/// شاشة تقارير — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار reports.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../controllers/order_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../core/pdf_service.dart';
import '../../models/customer_model.dart';
import '../../models/order_model.dart';

class ShopStatementView extends StatefulWidget {
  final Customer shop;
  const ShopStatementView({super.key, required this.shop});

  @override
  State<ShopStatementView> createState() => _ShopStatementViewState();
}

class _ShopStatementViewState extends State<ShopStatementView> {
  final OrderController orderController = Get.find();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');

  DateTime _startDate = DateTime.now().copyWith(day: 1);
  DateTime _endDate = DateTime.now();
  List<Order> _orders = [];
  Map<int, List<OrderItem>> _itemsMap = {};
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

    _orders = orderController.orders.where((o) {
      if (o.customerId != widget.shop.id) return false;
      final d = o.createdAt.substring(0, 10);
      return d.compareTo(start) >= 0 && d.compareTo(end) <= 0;
    }).toList();

    // Load items for all orders
    _itemsMap = {};
    for (final order in _orders) {
      final items = await orderController.getOrderItems(order.id!);
      _itemsMap[order.id!] = items;
    }
    setState(() => _loading = false);
  }

  double get _totalNet => _orders.fold(0, (s, o) => s + o.netAmount);
  double get _totalPaid => _orders.fold(0, (s, o) => s + o.paidAmount);
  double get _totalRemaining => _orders.fold(0, (s, o) => s + o.remainingAmount);
  int get _totalItems => _itemsMap.values.fold(0, (s, items) => s + items.length);

String _buildStatementText() {
    final settings = Get.find<SettingsController>();
    final startStr = '${_startDate.day}/${_startDate.month}/${_startDate.year}';
    final endStr = '${_endDate.day}/${_endDate.month}/${_endDate.year}';
    final buf = StringBuffer();

    buf.writeln('🧵 *كشف حساب*');
    buf.writeln('🏪 المحل: ${settings.headerText}');
    buf.writeln('👤 العميل: ${widget.shop.displayName}');
    buf.writeln('📞 الهاتف: ${widget.shop.phone}');
    buf.writeln('📅 الفترة: $startStr ← $endStr');
    buf.writeln('━━━━━━━━━━━━━━━━━━━━');

    for (final order in _orders) {
      final items = _itemsMap[order.id!] ?? [];
      final date = _formatDate(order.createdAt);
      buf.writeln('\n📋 *طلب #${order.orderNumber}* | $date | ${order.statusAr}');
      buf.writeln('   القطع (${items.length}):');
      for (final item in items) {
        final qtyStr = item.quantity > 1 ? ' (${item.quantity} قطع)' : '';
        buf.writeln('   • ${item.itemType} - ${item.alterationType}$qtyStr: ${fmt.format(item.price)} ₪');
        if (item.measurements != null && item.measurements!.isNotEmpty) {
          buf.writeln('     القياس: ${item.measurements}');
        }
      }
      buf.writeln('   💰 إجمالي: ${fmt.format(order.netAmount)} ₪');
      buf.writeln('   ✅ مدفوع: ${fmt.format(order.paidAmount)} ₪');
      if (order.remainingAmount > 0) {
        buf.writeln('   ⚠️ متبقي: ${fmt.format(order.remainingAmount)} ₪');
      }
    }

    buf.writeln('\n━━━━━━━━━━━━━━━━━━━━');
    buf.writeln('📊 *ملخص الفترة:*');
    buf.writeln('   عدد الطلبات: ${_orders.length}');
    buf.writeln('   عدد القطع الكلي: $_totalItems قطعة');
    buf.writeln('   إجمالي الفاتورة: ${fmt.format(_totalNet)} ₪');
    buf.writeln('   إجمالي المدفوع: ${fmt.format(_totalPaid)} ₪');
    buf.writeln('   *إجمالي المتبقي: ${fmt.format(_totalRemaining)} ₪*');
    
    buf.writeln('━━━━━━━━━━━━━━━━━━━━');
    buf.writeln('تم الإنشاء بواسطة نظام Terzy ✂️\nلإدارة المشاغل والخياطين');

    return buf.toString();
  }

  void _shareStatement() async {
    final text = _buildStatementText();
    final phone = cleanWhatsAppPhone(widget.shop.phone);
    final encoded = Uri.encodeComponent(text);
    final uri = phone.isNotEmpty ? Uri.parse('https://wa.me/$phone?text=$encoded') : Uri.parse('https://wa.me/?text=$encoded');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      final fallback = Uri.parse('https://wa.me/?text=$encoded');
      if (await canLaunchUrl(fallback)) {
        await launchUrl(fallback, mode: LaunchMode.externalApplication);
      }
    }
  }

  String _formatDate(String iso) {
    try { return DateFormat('dd/MM/yyyy').format(DateTime.parse(iso)); }
    catch (_) { return iso; }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('كشف حساب: ${widget.shop.displayName}'),
        actions: [
          if (!_loading && _orders.isNotEmpty) ...[
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              onPressed: () {
                final startStr = '${_startDate.day}/${_startDate.month}/${_startDate.year}';
                final endStr = '${_endDate.day}/${_endDate.month}/${_endDate.year}';
                PdfService.generateStatement(widget.shop, _orders, _itemsMap, startStr, endStr);
              },
              tooltip: 'استخراج PDF',
            ),
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: _shareStatement,
              tooltip: 'مشاركة عبر واتساب',
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          // Date filter
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _DateBtn(label: 'من', date: _startDate, onPick: (d) { setState(() => _startDate = d); _loadData(); })),
                    const SizedBox(width: 8),
                    Expanded(child: _DateBtn(label: 'إلى', date: _endDate, onPick: (d) { setState(() => _endDate = d); _loadData(); })),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(label: const Text('هذا الشهر', style: TextStyle(fontSize: 12)), onPressed: () { final n = DateTime.now(); setState(() { _startDate = DateTime(n.year, n.month, 1); _endDate = n; }); _loadData(); }),
                    ActionChip(label: const Text('الشهر الماضي', style: TextStyle(fontSize: 12)), onPressed: () { final n = DateTime.now(); final lm = DateTime(n.year, n.month - 1, 1); setState(() { _startDate = lm; _endDate = DateTime(n.year, n.month, 0); }); _loadData(); }),
                    ActionChip(label: const Text('هذه السنة', style: TextStyle(fontSize: 12)), onPressed: () { final n = DateTime.now(); setState(() { _startDate = DateTime(n.year, 1, 1); _endDate = n; }); _loadData(); }),
                  ],
                ),
              ],
            ),
          ),

          if (_loading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (_orders.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.receipt_long_outlined, size: 60, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text('لا توجد طلبات لـ ${widget.shop.displayName}\nفي هذه الفترة', textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  // Summary Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.primaryColor, Color(0xFF1A3D5C)],
                        begin: AlignmentDirectional.topStart,
                        end: AlignmentDirectional.bottomEnd,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.store, color: Colors.white, size: 28),
                            const SizedBox(width: 12),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(widget.shop.displayName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                                Text(widget.shop.phone, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                              ],
                            )),
                            IconButton(icon: const Icon(Icons.share, color: Colors.white), onPressed: _shareStatement),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _SummaryChip(label: 'طلبات', value: '${_orders.length}', icon: Icons.receipt),
                            _SummaryChip(label: 'قطع', value: '$_totalItems', icon: Icons.content_cut),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _SummaryChip(label: 'الإجمالي', value: '${fmt.format(_totalNet)} ₪', icon: Icons.attach_money),
                            _SummaryChip(label: 'المدفوع', value: '${fmt.format(_totalPaid)} ₪', icon: Icons.check_circle_outline, color: Colors.greenAccent),
                          ],
                        ),
                        if (_totalRemaining > 0) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.warning_amber, color: Colors.white, size: 18),
                                const SizedBox(width: 6),
                                Text('المتبقي: ${fmt.format(_totalRemaining)} ₪', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Orders Detail
                  const Text('تفاصيل الطلبات', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimaryColor)),
                  const SizedBox(height: 8),
                  ..._orders.map((order) {
                    final items = _itemsMap[order.id!] ?? [];
                    final statusColor = order.status == 'pending' ? Colors.orange : order.status == 'ready' ? Colors.blue : Colors.green;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Order Header
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withValues(alpha: 0.06),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.receipt, color: AppTheme.primaryColor, size: 18),
                                const SizedBox(width: 8),
                                Expanded(child: Text('#${order.orderNumber}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor))),
                                Text(_formatDate(order.createdAt), style: const TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor)),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                                  child: Text(order.statusAr, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                          ),

                          // Items
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('القطع (${items.length})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textSecondaryColor)),
                                const SizedBox(height: 8),
                                ...items.map((item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 6, height: 6,
                                        decoration: const BoxDecoration(color: AppTheme.primaryColor, shape: BoxShape.circle),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text('${item.itemType} - ${item.alterationType} ${item.quantity > 1 ? "(${item.quantity} قطع)" : ""}', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                                            if (item.measurements != null && item.measurements!.isNotEmpty)
                                              Text('القياس: ${item.measurements}', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryColor)),
                                            if (item.notes != null && item.notes!.isNotEmpty)
                                              Text('ملاحظة: ${item.notes}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                          ],
                                        ),
                                      ),
                                      Text('${fmt.format(item.price)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                                    ],
                                  ),
                                )),

                                const Divider(),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    _FinRow(label: 'الإجمالي', value: '${fmt.format(order.netAmount)} ₪'),
                                    _FinRow(label: 'المدفوع', value: '${fmt.format(order.paidAmount)} ₪', color: AppTheme.successColor),
                                    _FinRow(label: 'المتبقي', value: '${fmt.format(order.remainingAmount)} ₪', color: order.remainingAmount > 0 ? AppTheme.dangerColor : AppTheme.successColor),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
        ],
      ),
      floatingActionButton: !_loading && _orders.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _shareStatement,
              icon: const Icon(Icons.share),
              label: const Text('مشاركة الكشف'),
              backgroundColor: AppTheme.primaryColor,
            )
          : null,
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _SummaryChip({required this.label, required this.value, required this.icon, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: color.withValues(alpha: 0.7), fontSize: 10)),
                Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FinRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _FinRow({required this.label, required this.value, this.color = AppTheme.textPrimaryColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryColor)),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
      ],
    );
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
        final p = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2030));
        if (p != null) onPick(p);
      },
      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
      child: Text('$label: ${date.day}/${date.month}/${date.year}', style: const TextStyle(fontSize: 12)),
    );
  }
}
