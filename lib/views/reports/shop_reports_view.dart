/// @file shop_reports_view.dart
/// شاشة تقارير — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار reports.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/customer_controller.dart';
import '../../core/theme.dart';
import '../../models/customer_model.dart';
import 'shop_statement_view.dart';

class ShopReportsView extends StatefulWidget {
  const ShopReportsView({super.key});

  @override
  State<ShopReportsView> createState() => _ShopReportsViewState();
}

class _ShopReportsViewState extends State<ShopReportsView> {
  final CustomerController customerController = Get.find();
  Customer? _selectedShop;

  @override
  void initState() {
    super.initState();
    customerController.loadCustomers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('كشوفات المحلات'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'اختر المحل لعرض كشف الحساب التفصيلي:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Obx(() {
              final shops = customerController.customers.where((c) => c.type == 'shop').toList();
              
              if (customerController.isLoading.value && shops.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              
              if (shops.isEmpty) {
                return const Center(
                  child: Text('لا يوجد محلات مسجلة حالياً.\nيرجى إضافة زبون من نوع "محل" أولاً.'),
                );
              }

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Customer>(
                    value: _selectedShop,
                    isExpanded: true,
                    hint: const Text('اختر المحل...'),
                    items: shops.map((s) => DropdownMenuItem(
                      value: s,
                      child: Text(s.displayName),
                    )).toList(),
                    onChanged: (v) => setState(() => _selectedShop = v),
                  ),
                ),
              );
            }),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.receipt_long),
                label: const Text('عرض الكشف التفصيلي', style: TextStyle(fontSize: 16)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _selectedShop == null ? null : () {
                  Get.to(() => ShopStatementView(shop: _selectedShop!));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
