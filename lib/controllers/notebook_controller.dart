/// @file notebook_controller.dart
/// متحكم الدفتر اليدوي — تطبيق Terzy.
/// ترحيل قيود الدفتر القديم إلى الطلبات والزبائن والمصروفات.
library;

import 'package:get/get.dart';
import '../database/database_helper.dart';
import '../models/notebook_entry_model.dart';
import 'order_controller.dart';
import 'customer_controller.dart';
import 'expense_controller.dart';

/// متحكم الدفتر: يستورد قيود الدفتر الورقي ويرحّلها لطلبات/مصروفات فعلية.
class NotebookController extends GetxController {
  var entries = <NotebookEntry>[].obs;
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadEntries();
  }

  /// يجلب قيود الدفتر مع عناصر كل قيد.
  Future<void> loadEntries() async {
    isLoading.value = true;
    final db = await DatabaseHelper.instance.database;
    final maps = await db.query('notebook_entries', orderBy: 'date DESC');
    entries.value = <NotebookEntry>[];
    for (final m in maps) {
      final entry = NotebookEntry.fromJson(m);
      final items = await db.query('notebook_items',
          where: 'entry_id = ?', whereArgs: [entry.id]);
      entry.items = items.map((i) => NotebookItem.fromJson(i)).toList();
      entries.add(entry);
    }
    isLoading.value = false;
  }

  Future<void> addEntry(NotebookEntry entry, {List<NotebookItem> items = const [], int? selectedCustomerId}) async {
    final db = await DatabaseHelper.instance.database;
    final entryId = await db.insert('notebook_entries', entry.toJson());
    for (final item in items) {
      await db.insert('notebook_items', NotebookItem(
        entryId: entryId,
        itemType: item.itemType,
        alterationType: item.alterationType,
        quantity: item.quantity,
        price: item.price,
      ).toJson());
    }
    
    // Sync notebook entry to main app database (orders, customers, debts, expenses) with entered date
    await syncNotebookEntryToApp(entry: entry, items: items, selectedCustomerId: selectedCustomerId);

    await loadEntries();
  }

  /// يرحّل القيد لجداول التطبيق الفعلية بتاريخ القيد الأصلي.
  Future<void> syncNotebookEntryToApp({
    required NotebookEntry entry,
    required List<NotebookItem> items,
    int? selectedCustomerId,
  }) async {
    final db = await DatabaseHelper.instance.database;

    if (entry.type == 'individual_income' || entry.type == 'shop_income') {
      final isShop = entry.type == 'shop_income';
      final rawName = isShop ? entry.shopName : entry.customerName;
      final name = (rawName != null && rawName.trim().isNotEmpty) ? rawName.trim() : (isShop ? 'محل دفتر' : 'زبون دفتر');
      final phone = entry.phone ?? '';
      
      int customerId = selectedCustomerId ?? 0;

      if (customerId == 0) {
        final existing = await db.query(
          'customers',
          where: 'name = ? AND type = ?',
          whereArgs: [name, isShop ? 'shop' : 'individual'],
        );
        if (existing.isNotEmpty) {
          customerId = existing.first['id'] as int;
        } else {
          customerId = await db.insert('customers', {
            'name': name,
            'phone': phone,
            'type': isShop ? 'shop' : 'individual',
            'shop_name': isShop ? name : null,
            'credit_limit': 0,
            'notes': 'تم استيراده من الدفتر السابق',
            'created_at': entry.date,
          });
        }
      }

      final orderNumber = 'NB-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

      final orderId = await db.insert('orders', {
        'order_number': orderNumber,
        'customer_id': customerId,
        'receive_date': entry.date,
        'delivery_date': entry.date,
        'status': entry.remainingAmount > 0 ? 'متبقي ديون' : 'مكتمل',
        'payment_type': entry.paymentMethod,
        'total_amount': entry.amount,
        'discount': 0,
        'net_amount': entry.amount,
        'paid_amount': entry.paidAmount,
        'remaining_amount': entry.remainingAmount,
        'notes': entry.notes != null ? 'قيد دفتر: ${entry.notes}' : 'قيد دفتر سابق',
        'created_at': entry.date,
      });

      if (items.isNotEmpty) {
        for (var item in items) {
          await db.insert('order_items', {
            'order_id': orderId,
            'item_type': item.itemType,
            'measurements': null,
            'alteration_type': item.alterationType,
            'price': item.price,
            'quantity': item.quantity,
            'notes': null,
          });
        }
      } else {
        await db.insert('order_items', {
          'order_id': orderId,
          'item_type': 'قيد دفتر',
          'measurements': null,
          'alteration_type': 'تعديل',
          'price': entry.amount,
          'quantity': 1,
          'notes': null,
        });
      }

      if (entry.paidAmount > 0) {
        await db.insert('payments', {
          'customer_id': customerId,
          'order_id': orderId,
          'amount': entry.paidAmount,
          'payment_method': entry.paymentMethod,
          'date': entry.date,
        });
      }

      if (Get.isRegistered<OrderController>()) {
        await Get.find<OrderController>().loadOrders();
      }
      if (Get.isRegistered<CustomerController>()) {
        await Get.find<CustomerController>().loadCustomers();
      }
    } else if (entry.type == 'expense') {
      await db.insert('expenses', {
        'type': 'يومي',
        'category': (entry.category != null && entry.category!.trim().isNotEmpty) ? entry.category!.trim() : 'مصروف دفتر',
        'amount': entry.amount,
        'payment_method': entry.paymentMethod,
        'date': entry.date,
        'notes': entry.notes != null ? 'قيد دفتر: ${entry.notes}' : 'مصروف دفتر سابق',
        'recipient': entry.recipient,
      });

      if (Get.isRegistered<ExpenseController>()) {
        await Get.find<ExpenseController>().loadExpenses();
      }
    }
  }

  Future<void> updateEntry(NotebookEntry entry, {List<NotebookItem> items = const []}) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('notebook_entries', entry.toJson(),
        where: 'id = ?', whereArgs: [entry.id]);
    if (items.isNotEmpty) {
      await db.delete('notebook_items', where: 'entry_id = ?', whereArgs: [entry.id]);
      for (final item in items) {
        await db.insert('notebook_items', NotebookItem(
          entryId: entry.id!,
          itemType: item.itemType,
          alterationType: item.alterationType,
          quantity: item.quantity,
          price: item.price,
        ).toJson());
      }
    }
    await loadEntries();
  }

  Future<void> deleteEntry(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('notebook_items', where: 'entry_id = ?', whereArgs: [id]);
    await db.delete('notebook_entries', where: 'id = ?', whereArgs: [id]);
    await loadEntries();
  }

  List<NotebookEntry> getByType(String type) =>
      entries.where((e) => e.type == type).toList();

  double getTotalByType(String type) =>
      getByType(type).fold(0, (sum, e) => sum + e.amount);

  /// Total notebook debt (remaining amounts of unpaid income entries)
  double get totalNotebookDebt => entries
      .where((e) => e.type.contains('income') && e.remainingAmount > 0)
      .fold(0, (sum, e) => sum + e.remainingAmount);

  /// Total notebook income (all income entries)
  double get totalIncome => entries
      .where((e) => e.type.contains('income'))
      .fold(0, (sum, e) => sum + e.amount);

  /// Total notebook expenses
  double get totalExpense => entries
      .where((e) => e.type == 'expense')
      .fold(0, (sum, e) => sum + e.amount);
}
