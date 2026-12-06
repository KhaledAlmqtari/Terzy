/// @file order_controller.dart
/// متحكم الطلبات — تطبيق Terzy.
/// إدارة الطلبات والمدفوعات والتقارير اليومية والشهرية وإحصائيات اللوحة.
library;
import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/order_model.dart';

/// متحكم الطلبات: طلبات ومدفوعات وتقارير وإحصائيات تفاعلية للوحة.
class OrderController extends GetxController {
  var orders = <Order>[].obs;
  var filteredOrders = <Order>[].obs;
  var isLoading = false.obs;

  // Reactive Stats for Dashboard
  var todayRevenue = 0.0.obs;
  var todayPaid = 0.0.obs;
  var individualDebts = 0.0.obs;
  var shopDebts = 0.0.obs;

  @override
  void onInit() {
    super.onInit();
    loadOrders();
  }

  /// يجلب الطلبات مع اسم الزبون (JOIN) ويحدّث إحصائيات اللوحة.
  Future<void> loadOrders() async {
    isLoading.value = true;
    final db = await DatabaseHelper.instance.database;
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT orders.*, customers.name as customer_name
      FROM orders
      LEFT JOIN customers ON orders.customer_id = customers.id
      ORDER BY orders.created_at DESC
    ''');
    orders.value = maps.map((m) => Order.fromJson(m)).toList();
    filteredOrders.value = orders.toList();
    await _updateDashboardStats();
    isLoading.value = false;
  }

  Future<void> _updateDashboardStats() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final stats = await getDailyStats(today);
    todayRevenue.value = stats['revenue'] ?? 0.0;
    todayPaid.value = stats['paid'] ?? 0.0;
    individualDebts.value = await getTotalIndividualDebts();
    shopDebts.value = await getTotalShopDebts();
  }

  /// يفلتر القائمة المعروضة حسب النص والتبويب دون إعادة الاستعلام.
  void applyFilter({
    String query = '',
    String? status,
    String? paymentStatus,
    String? dateFilter,
    String? customerType,
  }) {
    List<Order> source = orders.toList();
    if (query.isNotEmpty) {
      source = source.where((o) =>
          o.orderNumber.contains(query) ||
          (o.customerName ?? '').contains(query)).toList();
    }
    if (status != null && status.isNotEmpty) {
      source = source.where((o) => o.status == status).toList();
    }
    if (paymentStatus == 'paid') {
      source = source.where((o) => o.remainingAmount == 0).toList();
    } else if (paymentStatus == 'unpaid') {
      source = source.where((o) => o.remainingAmount > 0).toList();
    }
    filteredOrders.value = source;
  }

  Future<String> _generateOrderNumber() async {
    final db = await DatabaseHelper.instance.database;
    final now = DateTime.now();
    final prefix = DateFormat('yyyyMM').format(now);
    final result = await db.rawQuery(
        "SELECT COUNT(*) as cnt FROM orders WHERE order_number LIKE '$prefix%'");
    final count = (result.first['cnt'] as int) + 1;
    return '$prefix${count.toString().padLeft(4, '0')}';
  }

Future<int> addOrder(Order order, List<OrderItem> items) async {
    final db = await DatabaseHelper.instance.database;
    final orderNumber = await _generateOrderNumber();
    int customerId = order.customerId ?? 0;
    // If no customer selected (0), create a generic customer
    if (customerId == 0) {
      // إذا لم يقم المستخدم بتحديد زبون حالي أو كتابة اسم زبون جديد
      // سنقوم بإنشاء زبون وهمي/مؤقت (عابر) لربط الطلب به
      final generic = {
        'name': 'زبون بدون اسم',
        'phone': '',
        // قمنا بتغيير النوع هنا إلى 'optional' بدلاً من 'individual'
        // هذا النوع 'optional' يضمن أننا سنتمكن من استبعاده لاحقاً عند عرض قائمة الزبائن الحقيقيين
        'type': 'optional',
        'credit_limit': 0,
        'notes': 'زبون عام (بدون اسم)',
        'created_at': DateTime.now().toIso8601String(),
      };
      // نقوم بإدخال الزبون الوهمي في قاعدة البيانات ونجلب الـ ID الخاص به
      final insertedId = await db.insert('customers', generic);
      customerId = insertedId;
    }
    final orderWithNumber = Order(
      orderNumber: orderNumber,
      customerId: customerId,
      receiveDate: order.receiveDate,
      deliveryDate: order.deliveryDate,
      status: order.status,
      paymentType: order.paymentType,
      totalAmount: order.totalAmount,
      discount: order.discount,
      netAmount: order.netAmount,
      paidAmount: order.paidAmount,
      remainingAmount: order.remainingAmount,
      notes: order.notes,
      createdAt: DateTime.now().toIso8601String(),
    );

    final orderId = await db.insert('orders', orderWithNumber.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace);

    for (var item in items) {
      final itemWithOrderId = OrderItem(
        orderId: orderId,
        itemType: item.itemType,
        measurements: item.measurements,
        alterationType: item.alterationType,
        price: item.price,
        quantity: item.quantity,
        notes: item.notes,
      );
      await db.insert('order_items', itemWithOrderId.toJson());
    }

    if (order.paidAmount > 0) {
      final method = (order.specificPaymentMethod.trim().isNotEmpty)
          ? order.specificPaymentMethod.trim()
          : (order.paymentType == 'cash' ? 'نقدي' : order.paymentType);
      await db.insert('payments', {
        'customer_id': customerId,
        'order_id': orderId,
        'amount': order.paidAmount,
        'payment_method': method,
        'date': DateTime.now().toIso8601String(),
      });
    }

    await loadOrders();
    return orderId;
  }

  Future<void> deleteOrder(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('orders', where: 'id = ?', whereArgs: [id]);
    await db.delete('order_items', where: 'order_id = ?', whereArgs: [id]);
    await db.delete('payments', where: 'order_id = ?', whereArgs: [id]);
    await loadOrders();
  }

  Future<void> updateOrderWithItems(Order order, List<OrderItem> items) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('orders', order.toJson(),
        where: 'id = ?', whereArgs: [order.id]);
    
    // Replace items
    await db.delete('order_items', where: 'order_id = ?', whereArgs: [order.id]);
    for (var item in items) {
      final itemWithOrderId = OrderItem(
        orderId: order.id!,
        itemType: item.itemType,
        measurements: item.measurements,
        alterationType: item.alterationType,
        price: item.price,
        quantity: item.quantity,
        notes: item.notes,
      );
      await db.insert('order_items', itemWithOrderId.toJson());
    }
    await loadOrders();
  }

  Future<void> updateOrderStatus(int orderId, String status) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('orders', {'status': status},
        where: 'id = ?', whereArgs: [orderId]);
    await loadOrders();
  }

  Future<List<OrderItem>> getOrderItems(int orderId) async {
    final db = await DatabaseHelper.instance.database;
    final maps = await db.query('order_items',
        where: 'order_id = ?', whereArgs: [orderId]);
    return maps.map((m) => OrderItem.fromJson(m)).toList();
  }

  Future<void> addPayment(int orderId, int customerId, double amount, String method) async {
    final db = await DatabaseHelper.instance.database;
    final normalizedMethod = (method == 'cash' || method == 'نقدي' || method.trim().isEmpty) ? 'نقدي' : method.trim();
    await db.insert('payments', {
      'customer_id': customerId,
      'order_id': orderId,
      'amount': amount,
      'payment_method': normalizedMethod,
      'date': DateTime.now().toIso8601String(),
    });
    // Update remaining amount
    final result = await db.query('orders', where: 'id = ?', whereArgs: [orderId]);
    if (result.isNotEmpty) {
      final currentRemaining = (result.first['remaining_amount'] as num).toDouble();
      final currentPaid = (result.first['paid_amount'] as num).toDouble();
      await db.update('orders', {
        'paid_amount': currentPaid + amount,
        'remaining_amount': (currentRemaining - amount).clamp(0, double.infinity),
      }, where: 'id = ?', whereArgs: [orderId]);
    }
    await loadOrders();
  }

  Future<void> addBatchPayment(int customerId, double amount, String method) async {
    final db = await DatabaseHelper.instance.database;
    
    // Get all unpaid orders for this customer, oldest first
    final List<Map<String, dynamic>> unpaidOrdersMap = await db.query(
      'orders',
      where: 'customer_id = ? AND remaining_amount > 0',
      whereArgs: [customerId],
      orderBy: 'created_at ASC',
    );

    double remainingToPay = amount;

    for (var orderMap in unpaidOrdersMap) {
      if (remainingToPay <= 0) break;

      final orderId = orderMap['id'] as int;
      final currentRemaining = (orderMap['remaining_amount'] as num).toDouble();

      final amountForThisOrder = remainingToPay >= currentRemaining ? currentRemaining : remainingToPay;
      
      await addPayment(orderId, customerId, amountForThisOrder, method);
      remainingToPay -= amountForThisOrder;
    }
    
    await loadOrders();
  }

  // Statistics
  Future<Map<String, double>> getDailyStats(String date) async {
    final db = await DatabaseHelper.instance.database;
    final dayStr = date.substring(0, 10);
    final dayStart = '${dayStr}T00:00:00';
    final dayEnd = '${dayStr}T23:59:59';

    final revenueResult = await db.rawQuery('''
      SELECT SUM(net_amount) as total FROM orders 
      WHERE (SUBSTR(created_at, 1, 10) = ? OR created_at BETWEEN ? AND ?) 
        AND (notes IS NULL OR (notes NOT LIKE '%قيد دفتر%' AND notes NOT LIKE '%notebook%')) 
        AND (order_number IS NULL OR order_number NOT LIKE 'NB-%')
    ''', [dayStr, dayStart, dayEnd]);

    final expenseResult = await db.rawQuery('''
      SELECT SUM(amount) as total FROM expenses 
      WHERE (SUBSTR(date, 1, 10) = ? OR date BETWEEN ? AND ?) 
        AND (notes IS NULL OR (notes NOT LIKE '%قيد دفتر%' AND notes NOT LIKE '%notebook%')) 
        AND (category IS NULL OR category NOT LIKE '%دفتر%')
    ''', [dayStr, dayStart, dayEnd]);

    final paidResult = await db.rawQuery('''
      SELECT SUM(paid_amount) as total FROM orders 
      WHERE (SUBSTR(created_at, 1, 10) = ? OR created_at BETWEEN ? AND ?) 
        AND (notes IS NULL OR (notes NOT LIKE '%قيد دفتر%' AND notes NOT LIKE '%notebook%')) 
        AND (order_number IS NULL OR order_number NOT LIKE 'NB-%')
    ''', [dayStr, dayStart, dayEnd]);

    final revenue = (revenueResult.first['total'] as num?)?.toDouble() ?? 0.0;
    final expenses = (expenseResult.first['total'] as num?)?.toDouble() ?? 0.0;
    final paid = (paidResult.first['total'] as num?)?.toDouble() ?? 0.0;

    return {
      'revenue': revenue,
      'expenses': expenses,
      'net': revenue - expenses,
      'paid': paid,
    };
  }

  Future<double> getTotalIndividualDebts() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.rawQuery('''
      SELECT SUM(o.remaining_amount) as total 
      FROM orders o 
      JOIN customers c ON o.customer_id = c.id 
      WHERE o.remaining_amount > 0 AND c.type = 'individual'
    ''');
    return (result.first['total'] as double?) ?? 0;
  }

  Future<double> getTotalShopDebts() async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.rawQuery('''
      SELECT SUM(o.remaining_amount) as total 
      FROM orders o 
      JOIN customers c ON o.customer_id = c.id 
      WHERE o.remaining_amount > 0 AND c.type = 'shop'
    ''');
    return (result.first['total'] as double?) ?? 0;
  }

// Monthly Reconciliation (P&L)
  Future<Map<String, dynamic>> getMonthlyReconciliation(int month, int year) async {
    final db = await DatabaseHelper.instance.database;
    final firstDay = DateTime(year, month, 1);
    final lastDay = DateTime(year, month + 1, 0);
    final dayStart = '${firstDay.toIso8601String().substring(0, 10)}T00:00:00';
    final dayEnd = '${lastDay.toIso8601String().substring(0, 10)}T23:59:59';

    // إجمالي قيمة الطلبات (التي تم إنشاؤها في هذا الشهر) + دفعاتها
    final ordersResult = await db.rawQuery('''
      SELECT o.*, customers.name as customer_name
      FROM orders o
      LEFT JOIN customers ON o.customer_id = customers.id
      WHERE o.created_at BETWEEN ? AND ?
      ORDER BY o.created_at DESC
    ''', [dayStart, dayEnd]);

    double totalOrderValue = 0; // إجمالي قيمة الطلبات الصافية
    double totalOrderPaid = 0;  // المدفوع من هذه الطلبات
    double totalOrderRemaining = 0; // المتبقي (ديون) من هذه الطلبات
    List<Map<String, dynamic>> orderDetails = [];
    for (var o in ordersResult) {
      final net = (o['net_amount'] as num).toDouble();
      final paid = (o['paid_amount'] as num).toDouble();
      final rem = (o['remaining_amount'] as num).toDouble();
      totalOrderValue += net;
      totalOrderPaid += paid;
      totalOrderRemaining += rem;
      orderDetails.add({
        'order_number': o['order_number'],
        'customer_name': o['customer_name'],
        'net': net,
        'paid': paid,
        'remaining': rem,
      });
    }

    // المقبوضات (من جدول payments) - كل المبالغ المقبوضة في هذا الشهر
    final revenueResult = await db.rawQuery('''
      SELECT p.*, o.order_number 
      FROM payments p
      LEFT JOIN orders o ON p.order_id = o.id
      WHERE p.date BETWEEN ? AND ?
      ORDER BY p.date DESC
    ''', [dayStart, dayEnd]);

    double totalRevenues = 0;
    List<Map<String, dynamic>> revDetails = [];
    for (var r in revenueResult) {
      final amt = (r['amount'] as num).toDouble();
      totalRevenues += amt;
      revDetails.add({
        'source': r['order_number'] != null ? 'طلب #${r['order_number']}' : 'دفعة ديون',
        'date': (r['date'] as String).substring(0, 10),
        'method': r['payment_method'],
        'amount': amt,
      });
    }

    // المصروفات
    final expensesResult = await db.query(
      'expenses',
      where: 'date BETWEEN ? AND ?',
      whereArgs: [dayStart, dayEnd],
      orderBy: 'date DESC',
    );

    double totalExpenses = 0;
    List<dynamic> expDetails = [];
    for (var e in expensesResult) {
      totalExpenses += (e['amount'] as num).toDouble();
      expDetails.add(e);
    }

    return {
      'orderValue': totalOrderValue,
      'orderPaid': totalOrderPaid,
      'orderRemaining': totalOrderRemaining,
      'orderDetails': orderDetails,
      'revenues': totalRevenues,
      'expenses': totalExpenses,
      'revDetails': revDetails,
      'expDetails': expDetails,
    };
  }

  /// تقرير حسب طريقة الدفع: كم دخل/خرج من كل طريقة
  Future<Map<String, dynamic>> getPaymentMethodReport() async {
    final db = await DatabaseHelper.instance.database;

    // المقبوضات حسب طريقة الدفع
    final paymentsResult = await db.rawQuery('''
      SELECT payment_method, SUM(amount) as total, COUNT(*) as count
      FROM payments
      GROUP BY payment_method
      ORDER BY total DESC
    ''');
    Map<String, double> incomeByMethod = {};
    Map<String, int> incomeCount = {};
    for (var r in paymentsResult) {
      final m = (r['payment_method'] as String?) ?? 'نقدي';
      incomeByMethod[m] = (r['total'] as num?)?.toDouble() ?? 0;
      incomeCount[m] = (r['count'] as int?) ?? 0;
    }

    // المصروفات حسب طريقة الدفع
    final expensesResult = await db.rawQuery('''
      SELECT payment_method, SUM(amount) as total, COUNT(*) as count
      FROM expenses
      GROUP BY payment_method
      ORDER BY total DESC
    ''');
    Map<String, double> expenseByMethod = {};
    Map<String, int> expenseCount = {};
    for (var r in expensesResult) {
      final m = (r['payment_method'] as String?) ?? 'نقدي';
      expenseByMethod[m] = (r['total'] as num?)?.toDouble() ?? 0;
      expenseCount[m] = (r['count'] as int?) ?? 0;
    }

    double totalIncome = incomeByMethod.values.fold(0, (s, v) => s + v);
    double totalExpense = expenseByMethod.values.fold(0, (s, v) => s + v);

    return {
      'incomeByMethod': incomeByMethod,
      'incomeCount': incomeCount,
      'expenseByMethod': expenseByMethod,
      'expenseCount': expenseCount,
      'totalIncome': totalIncome,
      'totalExpense': totalExpense,
    };
  }
}
