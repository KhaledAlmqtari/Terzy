/// @file notebook_entry_view.dart
/// شاشة الدفتر — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار notebook.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../controllers/notebook_controller.dart';
import '../../controllers/customer_controller.dart';
import '../../core/theme.dart';
import '../../core/ocr_service.dart';
import '../../core/constants.dart';
import '../../core/gemini_service.dart';
import '../../models/notebook_entry_model.dart';
import '../../models/customer_model.dart';
import '../../widgets/searchable_dropdown.dart';

class NotebookEntryView extends StatefulWidget {
  const NotebookEntryView({super.key});

  @override
  State<NotebookEntryView> createState() => _NotebookEntryViewState();
}

class _NotebookEntryViewState extends State<NotebookEntryView> {
  late final NotebookController controller;
  late final CustomerController customerController;

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<NotebookController>()
        ? Get.find<NotebookController>()
        : Get.put(NotebookController());
    customerController = Get.isRegistered<CustomerController>()
        ? Get.find<CustomerController>()
        : Get.put(CustomerController());
  }
  final ImagePicker _picker = ImagePicker();
  final OcrService _ocr = OcrService();
  final GeminiService _gemini = GeminiService();
  bool _isProcessing = false;

  @override
  void dispose() {
    _ocr.dispose();
    super.dispose();
  }

  Future<String?> _pickAndSaveImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.camera);
    return image?.path;
  }

  Future<void> _processImageGemini(String entryType, NotebookFormController form) async {
    final path = await _pickAndSaveImage();
    if (path == null) return;
    setState(() => _isProcessing = true);
    try {
      final result = await _gemini.analyzeImage(path, entryType);
      form.populateFromGemini(result, entryType);
      if (mounted) {
        Get.snackbar('تم الاستخراج الذكي', 'تم تعبئة الحقول من الصورة عبر Gemini، يمكنك تعديلها قبل الحفظ',
            backgroundColor: AppTheme.successColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      // Fallback to local OCR
      _fallbackToOcr(path, entryType, form);
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _fallbackToOcr(String path, String entryType, NotebookFormController form) async {
    try {
      final result = await _ocr.recognizeImage(path);
      form.populateFromOcr(result.recognizedText, entryType);
      if (mounted) {
        Get.snackbar('تم الاستخراج', 'تم تعبئة الحقول من النص المستخرج، يمكنك تعديلها قبل الحفظ',
            backgroundColor: AppTheme.successColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      if (mounted) {
        Get.snackbar('خطأ', 'تعذر استخراج النص من الصورة',
            backgroundColor: AppTheme.dangerColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
      }
    }
  }

Future<void> _saveEntry(String entryType, NotebookFormController form) async {
    if (!form.validate()) return;
    final total = form.totalAmount;
    if (total <= 0) {
      if (mounted) {
        Get.snackbar('خطأ', 'المبلغ غير صالح، الرجاء إدخال مبلغ أكبر من صفر',
            backgroundColor: AppTheme.dangerColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
      }
      return;
    }
    final paid = form.paidAmount;
    final remaining = (total - paid).clamp(0, double.infinity).toDouble();

    final entry = NotebookEntry(
      type: entryType,
      customerName: entryType == 'individual_income' ? form.nameController.text.trim() : null,
      phone: entryType == 'individual_income' ? form.phoneController.text.trim() : null,
      shopName: entryType == 'shop_income' ? form.shopNameController.text.trim() : null,
      category: entryType == 'expense' ? form.categoryController.text.trim() : null,
      recipient: entryType == 'expense' ? form.recipientController.text.trim() : null,
      amount: total,
      paymentMethod: form.paymentMethod,
      date: form.date.toIso8601String(),
      notes: form.notesController.text.trim().isEmpty ? null : form.notesController.text.trim(),
      createdAt: DateTime.now().toIso8601String(),
      paidAmount: paid,
      remainingAmount: remaining,
    );

    final items = entryType != 'expense'
        ? form.items.map((i) => NotebookItem(
            entryId: 0,
            itemType: i.itemType,
            alterationType: i.alterationType,
            quantity: i.quantity,
            price: i.price,
          )).toList()
        : <NotebookItem>[];

    try {
      await controller.addEntry(entry, items: items, selectedCustomerId: form.selectedCustomerId ?? form.selectedShopId);
    } catch (e) {
      if (mounted) {
        Get.snackbar('خطأ', 'تعذر حفظ القيد: $e',
            backgroundColor: AppTheme.dangerColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
      }
      return;
    }
    form.clear();
    if (mounted) {
      Get.snackbar('تم', 'تم حفظ القيد السابق بنجاح',
          backgroundColor: AppTheme.successColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('البيانات السابقة'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'دخل زبائن', icon: Icon(Icons.person)),
              Tab(text: 'دخل محلات', icon: Icon(Icons.store)),
              Tab(text: 'مصاريف', icon: Icon(Icons.money_off)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _EntryTab(
              entryType: 'individual_income',
              title: 'دخل الزبائن الخارجيين',
              icon: Icons.person,
              color: AppTheme.successColor,
              isProcessing: _isProcessing,
              onCapture: (form) => _processImageGemini('individual_income', form),
              onSave: (form) => _saveEntry('individual_income', form),
            ),
            _EntryTab(
              entryType: 'shop_income',
              title: 'دخل زبائن المحلات',
              icon: Icons.store,
              color: Colors.purple,
              isProcessing: _isProcessing,
              onCapture: (form) => _processImageGemini('shop_income', form),
              onSave: (form) => _saveEntry('shop_income', form),
            ),
            _EntryTab(
              entryType: 'expense',
              title: 'المصاريف السابقة',
              icon: Icons.money_off,
              color: AppTheme.dangerColor,
              isProcessing: _isProcessing,
              onCapture: (form) => _processImageGemini('expense', form),
              onSave: (form) => _saveEntry('expense', form),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryTab extends StatefulWidget {
  final String entryType;
  final String title;
  final IconData icon;
  final Color color;
  final bool isProcessing;
  final Function(NotebookFormController) onCapture;
  final Function(NotebookFormController) onSave;

  const _EntryTab({
    required this.entryType,
    required this.title,
    required this.icon,
    required this.color,
    required this.isProcessing,
    required this.onCapture,
    required this.onSave,
  });

  @override
  State<_EntryTab> createState() => _EntryTabState();
}

class _EntryTabState extends State<_EntryTab> {
  final NotebookFormController _form = NotebookFormController();
  CustomerController get _customerController =>
      Get.isRegistered<CustomerController>()
          ? Get.find<CustomerController>()
          : Get.put(CustomerController());

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isExpense = widget.entryType == 'expense';
    final isShop = widget.entryType == 'shop_income';
    final isIndividual = widget.entryType == 'individual_income';
    final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Capture button
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Icon(widget.icon, color: widget.color, size: 40),
                const SizedBox(height: 8),
                Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    icon: widget.isProcessing
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.auto_awesome),
                    label: Text(widget.isProcessing ? 'جاري الاستخراج الذكي...' : 'تصوير الدفتر واستخراج البيانات (Gemini)'),
                    onPressed: widget.isProcessing ? null : () => widget.onCapture(_form),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Form
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _form.formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isIndividual) ...[
                    _buildCustomerSearch(),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _form.nameController,
                      decoration: const InputDecoration(labelText: 'اسم الزبون *', prefixIcon: Icon(Icons.person)),
                      validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _form.phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'رقم الهاتف', prefixIcon: Icon(Icons.phone)),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (isShop) ...[
                    _buildShopSearch(),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _form.shopNameController,
                      decoration: const InputDecoration(labelText: 'اسم المحل *', prefixIcon: Icon(Icons.store)),
                      validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (isExpense) ...[
                    TextFormField(
                      controller: _form.categoryController,
                      decoration: const InputDecoration(labelText: 'فئة المصروف *', prefixIcon: Icon(Icons.category)),
                      validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _form.recipientController,
                      decoration: const InputDecoration(labelText: 'المستلم (اختياري)', prefixIcon: Icon(Icons.person_outline)),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Items section (for income tabs)
                  if (!isExpense) ...[
                    const Text('القطع والتعديلات', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                    const SizedBox(height: 8),
                    ..._form.items.asMap().entries.map((e) => _buildItemCard(e.key, e.value, fmt)),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('إضافة قطعة أخرى'),
                      onPressed: () => setState(() => _form.items.add(NotebookItemEntry())),
                    ),
                    const SizedBox(height: 14),
                    // Total
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: widget.color.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
const Text('الإجمالي الكلي:', style: TextStyle(fontWeight: FontWeight.bold)),
                          Text('${fmt.format(_form.totalAmount)} ₪', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: widget.color)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _form.paidController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'المبلغ المدفوع (₪)', prefixIcon: Icon(Icons.payments_outlined)),
                      onChanged: (_) => setState(() {}),
                      validator: (v) {
                        if (v != null && v.isNotEmpty && double.tryParse(v) == null) return 'مبلغ غير صالح';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
const Text('المتبقي (دين):', style: TextStyle(fontWeight: FontWeight.bold)),
                          Text('${fmt.format(_form.remainingAmount)} ₪', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: _form.remainingAmount > 0 ? AppTheme.dangerColor : AppTheme.successColor)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  if (isExpense) ...[
                    TextFormField(
                      controller: _form.amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'المبلغ (₪) *', prefixIcon: Icon(Icons.attach_money)),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'مطلوب';
                        if (double.tryParse(v) == null) return 'مبلغ غير صالح';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Payment method
                  const Text('طريقة الدفع', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: PaymentMethods.all.map((method) {
                      final selected = _form.paymentMethod == method;
                      return GestureDetector(
                        onTap: () => setState(() => _form.paymentMethod = method),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: selected ? widget.color : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: selected ? widget.color : Colors.grey.shade300),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(PaymentMethods.icon(method), style: const TextStyle(fontSize: 16)),
                              const SizedBox(width: 6),
                              Text(method, style: TextStyle(color: selected ? Colors.white : AppTheme.textPrimaryColor, fontWeight: selected ? FontWeight.bold : FontWeight.normal, fontSize: 12)),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  // Date
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _form.date,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) setState(() => _form.date = picked);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'التاريخ', prefixIcon: Icon(Icons.calendar_today)),
                      child: Text(DateFormat('dd/MM/yyyy').format(_form.date)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _form.notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)', prefixIcon: Icon(Icons.note)),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.save),
            label: const Text('حفظ القيد'),
            onPressed: () => widget.onSave(_form),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomerSearch() {
    return Obx(() {
      final customers = _customerController.customers
          .where((c) => c.type == 'individual')
          .toList();
      final options = customers.map((c) => SearchOption(
        value: c.id,
        label: c.displayName,
        icon: Icons.person,
        color: AppTheme.successColor,
      )).toList();
      return SearchableDropdown(
        label: 'اختر زبوناً من القائمة (اختياري)',
        options: options,
        selected: _form.selectedCustomerId != null
            ? SearchOption(value: _form.selectedCustomerId, label: customers.firstWhere((c) => c.id == _form.selectedCustomerId, orElse: () => Customer(id: _form.selectedCustomerId, name: '', phone: '', type: 'individual', createdAt: '')).displayName)
            : null,
        onChanged: (opt) {
          if (opt?.value != null && opt!.value is int) {
            final c = customers.firstWhere((cust) => cust.id == opt.value, orElse: () => Customer(id: opt.value as int, name: '', phone: '', type: 'individual', createdAt: ''));
            setState(() {
              _form.selectedCustomerId = opt.value as int;
              if (c.name.isNotEmpty) {
                _form.nameController.text = c.displayName;
                _form.phoneController.text = c.phone;
              }
            });
          }
        },
      );
    });
  }

  Widget _buildShopSearch() {
    return Obx(() {
      final shops = _customerController.customers
          .where((c) => c.type == 'shop')
          .toList();
      final options = shops.map((c) => SearchOption(
        value: c.id,
        label: c.displayName,
        icon: Icons.store,
        color: Colors.purple,
      )).toList();
      return SearchableDropdown(
        label: 'اختر المحل من القائمة (اختياري)',
        options: options,
        selected: _form.selectedShopId != null
            ? SearchOption(value: _form.selectedShopId, label: shops.firstWhere((c) => c.id == _form.selectedShopId, orElse: () => Customer(id: _form.selectedShopId, name: '', phone: '', type: 'shop', createdAt: '')).displayName)
            : null,
        onChanged: (opt) {
          if (opt?.value != null && opt!.value is int) {
            final c = shops.firstWhere((cust) => cust.id == opt.value, orElse: () => Customer(id: opt.value as int, name: '', phone: '', type: 'shop', createdAt: ''));
            setState(() {
              _form.selectedShopId = opt.value as int;
              if (c.name.isNotEmpty) {
                _form.shopNameController.text = c.displayName;
              }
            });
          }
        },
      );
    });
  }

  Widget _buildItemCard(int index, NotebookItemEntry item, NumberFormat fmt) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: widget.color.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: widget.color, borderRadius: BorderRadius.circular(8)),
                  child: Text('قطعة ${index + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
                const Spacer(),
                if (_form.items.length > 1)
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline, size: 16, color: AppTheme.dangerColor),
                    label: const Text('حذف', style: TextStyle(color: AppTheme.dangerColor, fontSize: 12)),
                    onPressed: () => setState(() => _form.items.removeAt(index)),
                  ),
              ],
            ),
            const SizedBox(height: 10),
Row(
              children: [
                Expanded(
                  child: _SafeDropdown(
                    initialValue: item.itemType,
                    options: NotebookItemEntry.itemTypes,
                    label: 'نوع القطعة *',
                    onChanged: (v) => setState(() => item.itemType = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SafeDropdown(
                    initialValue: item.alterationType,
                    options: NotebookItemEntry.alterationTypes,
                    label: 'نوع التعديل *',
                    onChanged: (v) => setState(() => item.alterationType = v),
                  ),
                ),
              ],
            ),
const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: item.priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'سعر القطعة (₪) *', prefixIcon: Icon(Icons.attach_money, size: 18)),
                    validator: (v) => v == null || v.isEmpty ? 'مطلوب' : null,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: item.quantityController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'عدد القطع', prefixIcon: Icon(Icons.numbers, size: 18)),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('مجموع القطعة:', style: TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor)),
                  Text('${fmt.format(item.lineTotal)} ₪', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: widget.color)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NotebookItemEntry {
  String itemType;
  String alterationType;
  final TextEditingController priceController;
  final TextEditingController quantityController;

  static const List<String> itemTypes = ['بنطلون', 'فستان', 'قميص', 'عباءة', 'جلابية', 'ثوب', 'كوت', 'تنورة', 'بلوزة', 'جاكيت', 'أخرى'];
  static const List<String> alterationTypes = ['تضييق', 'توسيع', 'تقصير', 'تطويل', 'تركيب سحاب', 'تغيير أزرار', 'إصلاح خياطة', 'تعديل أكمام', 'تعديل خصر', 'أخرى'];

  NotebookItemEntry({
    this.itemType = 'بنطلون',
    this.alterationType = 'تضييق',
    String price = '',
    String quantity = '1',
  })  : priceController = TextEditingController(text: price),
        quantityController = TextEditingController(text: quantity);

  double get price => double.tryParse(priceController.text) ?? 0;
  int get quantity => int.tryParse(quantityController.text) ?? 1;
  double get lineTotal => price * quantity;

  void dispose() {
    priceController.dispose();
    quantityController.dispose();
  }
}

class NotebookFormController {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final shopNameController = TextEditingController();
  final categoryController = TextEditingController();
  final recipientController = TextEditingController();
  final amountController = TextEditingController();
  final paidController = TextEditingController(text: '0');
  final notesController = TextEditingController();
  String paymentMethod = PaymentMethods.cash;
  DateTime date = DateTime.now();
  int? selectedCustomerId;
  int? selectedShopId;
  List<NotebookItemEntry> items = [NotebookItemEntry()];

  double get itemsTotal => items.fold(0, (sum, i) => sum + i.lineTotal);
  double get _singleAmount => double.tryParse(amountController.text) ?? 0;
  double get totalAmount => itemsTotal > 0 ? itemsTotal : _singleAmount;
  double get paidAmount => double.tryParse(paidController.text) ?? 0;
  double get remainingAmount => (totalAmount - paidAmount).clamp(0, double.infinity);

  bool validate() => formKey.currentState?.validate() ?? false;

  void clear() {
    nameController.clear();
    phoneController.clear();
    shopNameController.clear();
    categoryController.clear();
    recipientController.clear();
    amountController.clear();
    paidController.text = '0';
    notesController.clear();
    paymentMethod = PaymentMethods.cash;
    date = DateTime.now();
    selectedCustomerId = null;
    selectedShopId = null;
    for (final i in items) {
      i.dispose();
    }
    items = [NotebookItemEntry()];
  }

  void populateFromGemini(GeminiExtractionResult result, String entryType) {
    if (result.customerName != null && entryType == 'individual_income') {
      nameController.text = result.customerName!;
    }
    if (result.phone != null && entryType == 'individual_income') {
      phoneController.text = result.phone!;
    }
    if (result.shopName != null && entryType == 'shop_income') {
      shopNameController.text = result.shopName!;
    }
    if (result.category != null && entryType == 'expense') {
      categoryController.text = result.category!;
    }
    if (result.recipient != null && entryType == 'expense') {
      recipientController.text = result.recipient!;
    }
    if (result.amount != null && entryType == 'expense') {
      amountController.text = result.amount!.toStringAsFixed(2);
    }
    if (result.paidAmount != null) {
      paidController.text = result.paidAmount!.toStringAsFixed(2);
    }
    if (result.paymentMethod.isNotEmpty) {
      paymentMethod = result.paymentMethod;
    }
    if (result.date != null) {
      try {
        final parts = result.date!.split('/');
        if (parts.length == 3) {
          date = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
        }
      } catch (_) {}
    }
    if (result.notes != null) {
      notesController.text = result.notes!;
    }
    // Populate items
    if (result.items.isNotEmpty) {
      for (final i in items) {
        i.dispose();
      }
      items = result.items.map((gi) => NotebookItemEntry(
        itemType: gi.itemType.isEmpty ? 'بنطلون' : gi.itemType,
        alterationType: gi.alterationType.isEmpty ? 'تضييق' : gi.alterationType,
        price: gi.price.toString(),
        quantity: gi.quantity.toString(),
      )).toList();
      if (items.isEmpty) items = [NotebookItemEntry()];
    }
  }

  void populateFromOcr(String text, String entryType) {
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    if (lines.isEmpty) return;

    final amountRegex = RegExp(r'(\d+(?:[.,]\d+)?)');
    final amountMatch = amountRegex.allMatches(text).toList();
    if (amountMatch.isNotEmpty) {
      amountController.text = amountMatch.last.group(1)!.replaceAll(',', '');
    }

    for (final line in lines) {
      if (line.contains(RegExp(r'[أ-ي]'))) {
        if (entryType == 'shop_income') {
          shopNameController.text = line;
        } else if (entryType == 'expense') {
          recipientController.text = line;
        } else {
          nameController.text = line;
        }
        break;
      }
    }

    final phoneRegex = RegExp(r'0?\d{7,12}');
    final phoneMatch = phoneRegex.firstMatch(text);
    if (phoneMatch != null && entryType == 'individual_income') {
      phoneController.text = phoneMatch.group(0)!;
    }

    if (entryType == 'expense') {
      for (final line in lines) {
        if (!line.contains(RegExp(r'\d')) && line.length < 30) {
          categoryController.text = line;
          break;
        }
      }
    }

    final dateRegex = RegExp(r'(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})');
    final dateMatch = dateRegex.firstMatch(text);
    if (dateMatch != null) {
      try {
        date = DateTime(
          int.parse(dateMatch.group(3)!),
          int.parse(dateMatch.group(2)!),
          int.parse(dateMatch.group(1)!),
        );
      } catch (_) {}
    }
  }

void dispose() {
    nameController.dispose();
    phoneController.dispose();
    shopNameController.dispose();
    categoryController.dispose();
    recipientController.dispose();
    amountController.dispose();
    paidController.dispose();
    notesController.dispose();
    for (final i in items) {
      i.dispose();
    }
  }
}

/// A DropdownButtonFormField that never crashes when the provided value is not
/// present in the options list (e.g. value extracted from Gemini/OCR that isn't
/// one of the predefined item/alteration types). It merges the unknown value
/// into the options so the dropdown always has a valid selected item.
class _SafeDropdown extends StatelessWidget {
  final String initialValue;
  final List<String> options;
  final String label;
  final ValueChanged<String> onChanged;

  const _SafeDropdown({
    required this.initialValue,
    required this.options,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isKnown = options.contains(initialValue);
    final displayValue = isKnown ? initialValue : initialValue;
    // Merge the unknown value into the options so there's always a match.
    final mergedOptions = isKnown
        ? options
        : [...options, initialValue];

    return DropdownButtonFormField<String>(
      initialValue: displayValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      items: mergedOptions
          .map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 13))))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
