/// @file customers_view.dart
/// شاشة زبائن — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار customers.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/customer_controller.dart';
import '../../controllers/language_controller.dart';
import '../../core/languages/translations.dart' as tr;
import '../../core/theme.dart';
import '../../models/customer_model.dart';
import 'add_customer_view.dart';
import 'customer_detail_view.dart';

class CustomersView extends StatefulWidget {
  const CustomersView({super.key});

  @override
  State<CustomersView> createState() => _CustomersViewState();
}

class _CustomersViewState extends State<CustomersView> {
  late final CustomerController controller;
  final _searchController = TextEditingController();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<CustomerController>()
        ? Get.find<CustomerController>()
        : Get.put(CustomerController());
  }

@override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        title: Text(tr.Translations.tr('customersTitle')),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              await Get.to(() => const AddCustomerView());
              controller.loadCustomers();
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
                hintText: tr.Translations.tr('searchCustomer'),
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (v) => controller.applyFilter(query: v),
            ),
          ),
          // Tabs
          Obx(() {
            Get.find<LanguageController>().isRtl.value;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  _TabButton(label: tr.Translations.tr('all'), selected: controller.selectedTab.value == 0, onTap: () => controller.applyFilter(tab: 0)),
                  const SizedBox(width: 8),
                  _TabButton(label: tr.Translations.tr('individuals'), selected: controller.selectedTab.value == 1, onTap: () => controller.applyFilter(tab: 1)),
                  const SizedBox(width: 8),
                  _TabButton(label: tr.Translations.tr('shops'), selected: controller.selectedTab.value == 2, onTap: () => controller.applyFilter(tab: 2)),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }
              if (controller.filteredCustomers.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.people_outline, size: 60, color: Colors.grey),
                      const SizedBox(height: 12),
                      Text(tr.Translations.tr('noCustomers'), style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.only(left: 12, right: 12, bottom: 90),
                itemCount: controller.filteredCustomers.length,
                itemBuilder: (context, index) {
                  final customer = controller.filteredCustomers[index];
                  return _CustomerTile(customer: customer, onTap: () async {
                    await Get.to(() => CustomerDetailView(customer: customer));
                    controller.loadCustomers();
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

class _TabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppTheme.primaryColor : Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppTheme.textSecondaryColor,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _CustomerTile extends StatelessWidget {
  final Customer customer;
  final VoidCallback onTap;

  const _CustomerTile({required this.customer, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isShop = customer.type == 'shop';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: isShop ? Colors.purple.withValues(alpha: 0.15) : AppTheme.primaryColor.withValues(alpha: 0.15),
          child: Icon(
            isShop ? Icons.store : Icons.person,
            color: isShop ? Colors.purple : AppTheme.primaryColor,
          ),
        ),
        title: Text(customer.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        subtitle: Text(customer.phone, style: const TextStyle(color: AppTheme.textSecondaryColor)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isShop ? Colors.purple.withValues(alpha: 0.1) : AppTheme.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            isShop ? tr.Translations.tr('shop') : tr.Translations.tr('individual'),
            style: TextStyle(
              color: isShop ? Colors.purple : AppTheme.primaryColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
