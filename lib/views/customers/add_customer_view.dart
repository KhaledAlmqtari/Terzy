/// @file add_customer_view.dart
/// شاشة زبائن — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار customers.
library;

import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:get/get.dart';
import '../../controllers/customer_controller.dart';
import '../../core/theme.dart';
import '../../models/customer_model.dart';
import 'package:permission_handler/permission_handler.dart';

class AddCustomerView extends StatefulWidget {
  final Customer? customer; // If not null, we're editing
  const AddCustomerView({super.key, this.customer});

  @override
  State<AddCustomerView> createState() => _AddCustomerViewState();
}


class _AddCustomerViewState extends State<AddCustomerView> {
  final CustomerController controller = Get.find();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _shopNameController = TextEditingController();
  final _notesController = TextEditingController();
  String _type = 'individual';
  bool _isLoading = false;

  bool get _isEditing => widget.customer != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _nameController.text = widget.customer!.name;
      _phoneController.text = widget.customer!.phone;
      _shopNameController.text = widget.customer!.shopName ?? '';
      _notesController.text = widget.customer!.notes ?? '';
      _type = widget.customer!.type;
    }
  }

  // دالة لجلب البيانات من جهات الاتصال في الهاتف
  Future<void> _importFromContacts() async {
    bool permissionGranted = false;
    try {
      // نطلب أولاً إذن قراءة جهات الاتصال من النظام
      permissionGranted = await Permission.contacts.request().isGranted;
      // إذا لم ينجح الطلب عبر الحزمة الأولى، نحاول باستخدام حزمة FlutterContacts كبديل احتياطي
      if (!permissionGranted) {
        permissionGranted = await FlutterContacts.requestPermission();
      }
    } catch (e) {
      // في حال حدوث أي خطأ، نعتبر أن الإذن لم يُمنح
      permissionGranted = false;
    }

    // إذا رفض المستخدم إعطاء الصلاحية، نظهر له رسالة خطأ تنبيهية
    if (!permissionGranted) {
      Get.snackbar('خطأ', 'تم رفض إذن الوصول لجهات الاتصال',
          backgroundColor: AppTheme.dangerColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
      return;
    }

    try {
      // نعرض نافذة منبثقة للمستخدم لاختيار جهة الاتصال وننتظر النتيجة
      final selected = await _showContactsPicker();
      // إذا قام المستخدم بإغلاق النافذة دون اختيار، نخرج من الدالة
      if (selected == null) return; 

      // نقوم بتنظيف النص (الاسم ورقم الهاتف) من أي مسافات زائدة
      final name = selected['name']?.trim() ?? '';
      final phone = selected['phone']?.trim() ?? '';

      // إذا كان الاسم موجوداً، نضعه في حقل إدخال الاسم
      if (name.isNotEmpty) {
        _nameController.text = name;
        // إذا كان الاسم يحتوي على كلمات تدل على أنه محل تجاري وليس فرداً، نغير نوع الزبون تلقائياً
        if (RegExp(r'محل|مؤسسة|معرض|شركة').hasMatch(name)) {
          setState(() => _type = 'shop');
        }
      }
      // إذا كان الرقم موجوداً، نضعه في حقل إدخال الرقم
      if (phone.isNotEmpty) {
        _phoneController.text = phone;
      }
    } catch (e) {
      // التقاط أي أخطاء غير متوقعة أثناء القراءة وعرضها
      Get.snackbar('خطأ', 'تعذر قراءة جهة الاتصال: $e',
          backgroundColor: AppTheme.dangerColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    }
  }

  // دالة لعرض نافذة اختيار جهة الاتصال من أسفل الشاشة
  Future<Map<String, String>?> _showContactsPicker() async {
    List<Contact> contacts = [];
    try {
      // لجعل العملية سريعة جداً، نجلب قائمة جهات الاتصال *بدون التفاصيل* (مثل الأرقام والإيميلات) في البداية
      contacts = await FlutterContacts.getContacts(withProperties: false);
    } catch (e) {
      return null;
    }
    
    // نقوم بتصفية القائمة لإزالة جهات الاتصال التي لا تحتوي على اسم
    final entries = contacts.where((c) => c.displayName.trim().isNotEmpty).toList();

    // إذا لم تكن هناك أي جهات اتصال، نظهر رسالة تنبيهية
    if (entries.isEmpty) {
      Get.snackbar('تنبيه', 'لا توجد جهات اتصال على الجهاز',
          backgroundColor: Colors.orange, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
      return null;
    }

    if (!mounted) return null;

    // عرض القائمة السفلية (Bottom Sheet)
    return Get.bottomSheet<Map<String, String>>(
      SizedBox(
        height: MediaQuery.of(context).size.height * 0.75, // تحديد ارتفاع النافذة ليكون 75% من الشاشة
        child: Container(
          color: Theme.of(context).scaffoldBackgroundColor, // إعطاء النافذة لون خلفية يتناسب مع الوضع الليلي والنهاري
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('اختر جهة اتصال', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              const Divider(height: 1), // خط فاصل
              Expanded( // لجعل القائمة تأخذ المساحة المتبقية
                child: ListView.builder(
                  itemCount: entries.length,
                  itemBuilder: (ctx, i) {
                    final c = entries[i];
                    return ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.person)), // أيقونة شخص بجانب الاسم
                      title: Text(c.displayName.trim()), // عرض اسم جهة الاتصال
                      onTap: () async {
                        // عند اختيار جهة الاتصال، نقوم بجلب *التفاصيل الكاملة* لهذا الشخص فقط (مما يجعل العملية سريعة جداً)
                        final fullContact = await FlutterContacts.getContact(c.id);
                        if (fullContact == null) {
                           // إذا لم نتمكن من جلب التفاصيل، نرجع الاسم فقط بدون رقم
                           Get.back(result: {'name': c.displayName.trim(), 'phone': ''});
                           return;
                        }
                        // نبحث في الأرقام المسجلة، ونقوم بتنظيفها من المسافات
                        final phones = fullContact.phones.map((p) => p.number.trim()).where((n) => n.isNotEmpty).toList();
                        // نغلق النافذة ونرجع الاسم والرقم الأول (إن وجد)
                        Get.back(result: {
                          'name': fullContact.displayName.trim(),
                          'phone': phones.isNotEmpty ? phones.first : '',
                        });
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true, // لكي نسمح للنافذة بأن تأخذ مساحة كبيرة وتصبح قابلة للتمرير
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final customer = Customer(
      id: _isEditing ? widget.customer!.id : null,
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      type: _type,
      shopName: _type == 'shop' ? _shopNameController.text.trim() : null,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      createdAt: _isEditing ? widget.customer!.createdAt : DateTime.now().toIso8601String(),
    );

    if (_isEditing) {
      await controller.updateCustomer(customer);
      Get.back();
      Get.snackbar('تم', 'تم تعديل بيانات الزبون', backgroundColor: AppTheme.successColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    } else {
      final added = await controller.addCustomerIfUnique(customer);
      if (!added) {
        setState(() => _isLoading = false);
        Get.snackbar('تنبيه', 'يوجد زبون بنفس الاسم مسبقاً!',
            backgroundColor: AppTheme.dangerColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
        return;
      }
      Get.back();
      Get.snackbar('تم', 'تمت إضافة الزبون بنجاح', backgroundColor: AppTheme.successColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'تعديل الزبون' : 'زبون جديد')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Type Selection
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('نوع الزبون', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 8),
                    RadioGroup<String>(
                      groupValue: _type,
                      onChanged: (v) => setState(() => _type = v!),
                      child: Row(
                        children: [
                          Expanded(
                            child: RadioListTile<String>(
                              title: const Text('فرد'),
                              value: 'individual',
                            ),
                          ),
                          Expanded(
                            child: RadioListTile<String>(
                              title: const Text('محل'),
                              value: 'shop',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Main Info Card
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: 'الاسم الكامل *', prefixIcon: Icon(Icons.person)),
                      validator: (v) => v == null || v.isEmpty ? 'الرجاء إدخال الاسم' : null,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.contacts, color: AppTheme.primaryColor),
                        label: const Text('استيراد من جهات الاتصال'),
                        onPressed: _importFromContacts,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'رقم الهاتف *', prefixIcon: Icon(Icons.phone)),
                      validator: (v) => v == null || v.isEmpty ? 'الرجاء إدخال رقم الهاتف' : null,
                    ),
                    if (_type == 'shop') ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _shopNameController,
                        decoration: const InputDecoration(labelText: 'اسم المحل', prefixIcon: Icon(Icons.store)),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)', prefixIcon: Icon(Icons.note)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _save,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(_isEditing ? 'حفظ التعديلات' : 'إضافة الزبون'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
