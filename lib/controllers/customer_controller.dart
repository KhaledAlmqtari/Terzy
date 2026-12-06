/// @file customer_controller.dart
/// متحكم الزبائن — تطبيق Terzy.
/// تحميل وفلترة وإضافة وتعديل وحذف الزبائن مع حساب الديون.
library;

import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/customer_model.dart';

/// متحكم الزبائن: قائمة تفاعلية (Rx) مع فلترة بالنوع والبحث، ويستبعد النوع `optional`.
class CustomerController extends GetxController {
  var customers = <Customer>[].obs;
  var filteredCustomers = <Customer>[].obs;
  var isLoading = false.obs;
  var selectedTab = 0.obs; // 0 = All, 1 = Individual, 2 = Shop

  @override
  void onInit() {
    super.onInit();
    loadCustomers();
  }

  /// يجلب الزبائن الحقيقيين مرتبين بالأحدث ويطبق الفلترة الحالية.
  Future<void> loadCustomers() async {
    isLoading.value = true;
    final db = await DatabaseHelper.instance.database;

    // سكربت تحديث لمرة واحدة (Migration)
    // يقوم بتحويل أي زبائن وهميين تم إنشاؤهم سابقاً بنوع 'individual' واسم 'زبون بدون اسم'
    // ويجعلهم بنوع 'optional' لضمان إخفائهم فوراً من الشاشة بدون أن يضطر المستخدم لمسحهم يدوياً
    await db.update('customers', {'type': 'optional'}, where: 'name = ?', whereArgs: ['زبون بدون اسم']);

    // جلب الزبائن من جدول 'customers'
    final List<Map<String, dynamic>> maps = await db.query(
      'customers',
      // شرط الاستبعاد: لا تجلب أي زبون يكون نوعه (type) يساوي 'optional'
      // هذا يضمن أن المستخدمين العابرين/الوهميين سيبقون في قاعدة البيانات من أجل الفواتير، لكنهم لن يظهروا في قائمة الزبائن الحقيقيين
      where: 'type != ?',
      whereArgs: ['optional'],
      // ترتيب الزبائن بحيث يظهر الأحدث أولاً بناءً على تاريخ الإنشاء
      orderBy: 'created_at DESC',
    );
    // تحويل البيانات من Map (بناء قاعدة البيانات) إلى كائنات (Objects) من نوع Customer
    customers.value = maps.map((m) => Customer.fromJson(m)).toList();
    
    // تطبيق البحث أو الفلترة إن وجد
    applyFilter();
    isLoading.value = false;
  }

  /// يفلتر القائمة المعروضة حسب النص والتبويب دون إعادة الاستعلام.
  void applyFilter({String query = '', int tab = -1}) {
    int t = tab == -1 ? selectedTab.value : tab;
    selectedTab.value = t;
    List<Customer> source = customers.toList();
    if (t == 1) source = source.where((c) => c.type == 'individual').toList();
    if (t == 2) source = source.where((c) => c.type == 'shop').toList();
    if (query.isNotEmpty) {
      source = source
          .where((c) =>
              c.name.contains(query) || c.phone.contains(query))
          .toList();
    }
    filteredCustomers.value = source;
  }

/// Checks whether a customer with the same name already exists.
  /// `excludeId` is used when editing to allow keeping the same name.
  Future<bool> isNameExists(String name, {int? excludeId}) async {
    final db = await DatabaseHelper.instance.database;
    final maps = await db.query(
      'customers',
      where: excludeId == null ? 'name = ?' : 'name = ? AND id != ?',
      whereArgs: excludeId == null ? [name] : [name, excludeId],
    );
    return maps.isNotEmpty;
  }

  /// يضيف فقط إذا لم يتكرر الاسم؛ يُرجع false عند التكرار.
  Future<bool> addCustomerIfUnique(Customer customer, {int? excludeId}) async {
    if (await isNameExists(customer.name, excludeId: excludeId)) {
      return false;
    }
    final db = await DatabaseHelper.instance.database;
    await db.insert('customers', customer.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    await loadCustomers();
    return true;
  }

  Future<void> addCustomer(Customer customer) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('customers', customer.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    await loadCustomers();
  }

  Future<void> updateCustomer(Customer customer) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('customers', customer.toJson(),
        where: 'id = ?', whereArgs: [customer.id]);
    await loadCustomers();
  }

  Future<void> deleteCustomer(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('customers', where: 'id = ?', whereArgs: [id]);
    await loadCustomers();
  }

  /// مجموع المبالغ المتبقية لطلبات زبون معين.
  Future<double> getCustomerDebt(int customerId) async {
    final db = await DatabaseHelper.instance.database;
    final result = await db.rawQuery(
        'SELECT SUM(remaining_amount) as total FROM orders WHERE customer_id = ? AND remaining_amount > 0',
        [customerId]);
    return (result.first['total'] as double?) ?? 0.0;
  }
}
