/// @file expense_controller.dart
/// متحكم المصروفات — تطبيق Terzy.
/// إدارة المصروفات والفلترة بالتاريخ وحساب إجمالي اليوم.
library;

import 'package:get/get.dart';
import '../database/database_helper.dart';
import '../models/expense_model.dart';

/// متحكم المصروفات: تحميل وفلترة بالتاريخ مع إجمالي اليوم للوحة.
class ExpenseController extends GetxController {
  var expenses = <Expense>[].obs;
  var filteredExpenses = <Expense>[].obs;
  var isLoading = false.obs;
  var todayExpenses = 0.0.obs;

  final List<String> categories = [
    'خيوط',
    'أزرار',
    'مواصلات',
    'ضيافة',
    'إيجار',
    'كهرباء',
    'مياه',
    'إنترنت',
    'رواتب',
    'مصروف يومي أكل وشراب',
    'أخرى',
  ];

  @override
  void onInit() {
    super.onInit();
    loadExpenses();
  }

  /// يجلب المصروفات بالأحدث ويحدّث مصروف اليوم.
  Future<void> loadExpenses() async {
    isLoading.value = true;
    final db = await DatabaseHelper.instance.database;
    final maps = await db.query('expenses', orderBy: 'date DESC');
    expenses.value = maps.map((m) => Expense.fromJson(m)).toList();
    filteredExpenses.value = expenses.toList();
    await _updateDashboardStats();
    isLoading.value = false;
  }

  Future<void> _updateDashboardStats() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    todayExpenses.value = await getTotalForDateRange(
      '${today}T00:00:00',
      '${today}T23:59:59'
    );
  }

  void filterByDateRange(String startDate, String endDate) {
    filteredExpenses.value = expenses.where((e) {
      return e.date.compareTo(startDate) >= 0 &&
          e.date.compareTo(endDate) <= 0;
    }).toList();
  }

  Future<void> addExpense(Expense expense) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('expenses', expense.toJson());
    await loadExpenses();
  }

  Future<void> updateExpense(Expense expense) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('expenses', expense.toJson(),
        where: 'id = ?', whereArgs: [expense.id]);
    await loadExpenses();
  }

  Future<void> deleteExpense(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
    await loadExpenses();
  }

  /// مجموع فترة مع استبعاد قيود الدفتر افتراضياً لمنع التكرار.
  Future<double> getTotalForDateRange(String startDate, String endDate, {bool excludeNotebook = true}) async {
    final db = await DatabaseHelper.instance.database;
    final startDay = startDate.length >= 10 ? startDate.substring(0, 10) : startDate;
    final endDay = endDate.length >= 10 ? endDate.substring(0, 10) : endDate;

    final sql = excludeNotebook
        ? '''SELECT SUM(amount) as total FROM expenses 
             WHERE ((SUBSTR(date, 1, 10) BETWEEN ? AND ?) OR (date BETWEEN ? AND ?)) 
               AND (notes IS NULL OR (notes NOT LIKE '%قيد دفتر%' AND notes NOT LIKE '%notebook%'))
               AND (category IS NULL OR category NOT LIKE '%دفتر%')'''
        : '''SELECT SUM(amount) as total FROM expenses 
             WHERE ((SUBSTR(date, 1, 10) BETWEEN ? AND ?) OR (date BETWEEN ? AND ?))''';

    final args = [startDay, endDay, startDate, endDate];
    final result = await db.rawQuery(sql, args);
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }
}
