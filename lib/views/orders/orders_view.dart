/// @file orders_view.dart
/// شاشة طلبات — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار orders.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/order_controller.dart';
import '../../core/languages/translations.dart' as tr;
import '../../core/theme.dart';
import '../../models/order_model.dart';
import 'add_order_view.dart';
import 'order_detail_view.dart';

class OrdersView extends StatefulWidget {
  const OrdersView({super.key});

  @override
  State<OrdersView> createState() => _OrdersViewState();
}

class _OrdersViewState extends State<OrdersView> {
  final OrderController controller = Get.find();
  final _searchController = TextEditingController();
  String? _selectedStatus;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr.Translations.tr('orders')),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              await Get.to(() => const AddOrderView());
              controller.loadOrders();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: tr.Translations.tr('searchOrders'),
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (v) => controller.applyFilter(query: v, status: _selectedStatus),
            ),
          ),
          // Status filter chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _StatusChip(label: tr.Translations.tr('all'), selected: _selectedStatus == null, onTap: () { setState(() => _selectedStatus = null); controller.applyFilter(); }),
                  const SizedBox(width: 8),
                  _StatusChip(label: tr.Translations.tr('pending'), selected: _selectedStatus == 'pending', color: Colors.orange, onTap: () { setState(() => _selectedStatus = 'pending'); controller.applyFilter(status: 'pending'); }),
                  const SizedBox(width: 8),
                  _StatusChip(label: tr.Translations.tr('ready'), selected: _selectedStatus == 'ready', color: Colors.blue, onTap: () { setState(() => _selectedStatus = 'ready'); controller.applyFilter(status: 'ready'); }),
                  const SizedBox(width: 8),
                  _StatusChip(label: tr.Translations.tr('delivered'), selected: _selectedStatus == 'delivered', color: Colors.green, onTap: () { setState(() => _selectedStatus = 'delivered'); controller.applyFilter(status: 'delivered'); }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }
              if (controller.filteredOrders.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.receipt_long_outlined, size: 60, color: Colors.grey),
                      const SizedBox(height: 12),
                      Text(tr.Translations.tr('noOrdersFound'), style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.only(left: 12, right: 12, bottom: 90),
                itemCount: controller.filteredOrders.length,
                itemBuilder: (ctx, i) {
                  final order = controller.filteredOrders[i];
                  return _OrderCard(order: order, onTap: () async {
                    await Get.to(() => OrderDetailView(order: order));
                    controller.loadOrders();
                  });
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _StatusChip({required this.label, required this.selected, this.color = AppTheme.primaryColor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? color : Colors.grey.shade300),
        ),
        child: Text(label, style: TextStyle(color: selected ? Colors.white : Colors.grey, fontWeight: selected ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  final VoidCallback onTap;

  const _OrderCard({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');
    final statusColor = order.status == 'pending' ? Colors.orange : order.status == 'ready' ? Colors.blue : Colors.green;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('#${order.orderNumber}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.primaryColor))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                      child: Text(tr.Translations.tr(order.status), style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(order.customerName ?? '', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _InfoChip(label: tr.Translations.tr('total'), value: '${fmt.format(order.netAmount)} ₪')),
                  Expanded(child: _InfoChip(label: tr.Translations.tr('paid'), value: '${fmt.format(order.paidAmount)} ₪')),
                  Expanded(child: _InfoChip(label: tr.Translations.tr('remaining'), value: '${fmt.format(order.remainingAmount)} ₪', color: order.remainingAmount > 0 ? AppTheme.dangerColor : AppTheme.successColor)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _InfoChip({required this.label, required this.value, this.color = AppTheme.textPrimaryColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryColor)),
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}
