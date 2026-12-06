/// @file add_order_view.dart
/// شاشة طلبات — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار orders.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/customer_controller.dart';
import '../../controllers/order_controller.dart';
import '../../core/languages/translations.dart' as terzy_translations;
import '../../core/theme.dart';
import '../../core/constants.dart';
import '../../models/customer_model.dart';
import '../../models/order_model.dart';
import '../../widgets/searchable_dropdown.dart';
import '../customers/add_customer_view.dart';

class AddOrderView extends StatefulWidget {
  final Customer? preselectedCustomer;
  final Order? orderToEdit;
  final List<OrderItem>? itemsToEdit;

  const AddOrderView({super.key, this.preselectedCustomer, this.orderToEdit, this.itemsToEdit});

  @override
  State<AddOrderView> createState() => _AddOrderViewState();
}

class _AddOrderViewState extends State<AddOrderView> {
  final OrderController orderController = Get.find();
  final CustomerController customerController = Get.find();
  final _formKey = GlobalKey<FormState>();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');

  Customer? _selectedCustomer;
  String _paymentType = 'cash';
  String _specificPaymentMethod = PaymentMethods.cash;
  String _status = 'pending';
  DateTime _receiveDate = DateTime.now();
  DateTime _deliveryDate = DateTime.now().add(const Duration(days: 3));
  final _notesController = TextEditingController();
  final _discountController = TextEditingController(text: '0');
  final _paidController = TextEditingController(text: '0');
  bool _isLoading = false;

  List<_ItemEntry> _items = [_ItemEntry()];
  final List<String> _itemTypes = ['بنطلون', 'فستان', 'قميص', 'عباءة', 'جلابية', 'ثوب', 'كوت', 'تنورة', 'بلوزة', 'جاكيت', 'أخرى'];
  final List<String> _alterationTypes = ['تضييق', 'توسيع', 'تقصير', 'تطويل', 'تركيب سحاب', 'تغيير أزرار', 'إصلاح خياطة', 'تعديل أكمام', 'تعديل خصر', 'أخرى'];

  double get _totalAmount => _items.fold(0, (sum, i) => sum + ((double.tryParse(i.priceController.text) ?? 0) * (int.tryParse(i.quantityController.text) ?? 1)));
  double get _discount => double.tryParse(_discountController.text) ?? 0;
  double get _netAmount => (_totalAmount - _discount).clamp(0, double.infinity);
  double get _paidAmount => double.tryParse(_paidController.text) ?? 0;
  double get _remainingAmount => (_netAmount - _paidAmount).clamp(0, double.infinity);

  @override
  void initState() {
    super.initState();
    customerController.loadCustomers();

    if (widget.orderToEdit != null) {
      _selectedCustomer = widget.preselectedCustomer; // This should be pre-filled
      _paymentType = widget.orderToEdit!.paymentType;
      _specificPaymentMethod = widget.orderToEdit!.specificPaymentMethod;
      _status = widget.orderToEdit!.status;
      _receiveDate = DateTime.parse(widget.orderToEdit!.receiveDate);
      _deliveryDate = DateTime.parse(widget.orderToEdit!.deliveryDate);
      _notesController.text = widget.orderToEdit!.notes ?? '';
      _discountController.text = widget.orderToEdit!.discount.toString();
      _paidController.text = widget.orderToEdit!.paidAmount.toString();
      
      if (widget.itemsToEdit != null) {
        _items = widget.itemsToEdit!.map((i) => _ItemEntry(
          itemType: i.itemType,
          alterationType: i.alterationType,
          price: i.price.toString(),
          quantity: i.quantity.toString(),
          measurements: i.measurements ?? '',
          notes: i.notes ?? '',
        )).toList();
      }
    } else {
      _selectedCustomer = widget.preselectedCustomer;
    }
  }

Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    
    final order = Order(
      id: widget.orderToEdit?.id,
      orderNumber: widget.orderToEdit?.orderNumber ?? '',
      customerId: _selectedCustomer?.id ?? 0, // 0 means no customer (optional)
      receiveDate: _receiveDate.toIso8601String(),
      deliveryDate: _deliveryDate.toIso8601String(),
      status: _status,
      paymentType: _paymentType,
      specificPaymentMethod: _specificPaymentMethod,
      totalAmount: _totalAmount,
      discount: _discount,
      netAmount: _netAmount,
      paidAmount: _paidAmount,
      remainingAmount: _remainingAmount,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text,
      createdAt: widget.orderToEdit?.createdAt ?? DateTime.now().toIso8601String(),
    );

    final items = _items.map((i) => OrderItem(
      orderId: widget.orderToEdit?.id ?? 0,
      itemType: i.itemType,
      measurements: i.measurementsController.text.trim().isEmpty ? null : i.measurementsController.text,
      alterationType: i.alterationType,
      price: double.tryParse(i.priceController.text) ?? 0,
      quantity: int.tryParse(i.quantityController.text) ?? 1,
      notes: i.notesController.text.trim().isEmpty ? null : i.notesController.text,
    )).toList();

    if (widget.orderToEdit != null) {
      await orderController.updateOrderWithItems(order, items);
    } else {
      await orderController.addOrder(order, items);
    }
    
    setState(() => _isLoading = false);
    Get.back();
    Get.snackbar(
      terzy_translations.Translations.tr('saved'),
      widget.orderToEdit != null 
          ? terzy_translations.Translations.tr('orderUpdated')
          : terzy_translations.Translations.tr('orderSaved'),
      backgroundColor: AppTheme.successColor,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.orderToEdit != null
            ? terzy_translations.Translations.tr('updateOrder')
            : terzy_translations.Translations.tr('newOrder')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            // 1. Customer
            _SectionCard(
              title: terzy_translations.Translations.tr('customer'),
              icon: Icons.person,
              child: Column(
                children: [
                  Obx(() {
                    if (customerController.isLoading.value && customerController.customers.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Row(children: [SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)), SizedBox(width: 12), Text('...')]),
                      );
                    }
                    final options = [
                      SearchOption(value: 0, label: terzy_translations.Translations.tr('selectCustomerOptional'), icon: Icons.person_off, color: Colors.grey),
                      ...customerController.customers.map((c) => SearchOption(
                        value: c.id,
                        label: c.displayName,
                        icon: c.type == 'shop' ? Icons.store : Icons.person,
                        color: c.type == 'shop' ? Colors.purple : AppTheme.primaryColor,
                      )),
                    ];
                    return SearchableDropdown(
                      label: terzy_translations.Translations.tr('customer'),
                      options: options,
                      selected: _selectedCustomer != null
                          ? SearchOption(value: _selectedCustomer!.id, label: _selectedCustomer!.displayName)
                          : SearchOption(value: 0, label: terzy_translations.Translations.tr('selectCustomerOptional')),
                      onChanged: (opt) {
                        if (opt?.value != null && opt!.value is int) {
                          final id = opt.value as int;
                          if (id == 0) {
                            setState(() => _selectedCustomer = null);
                          } else {
                            final c = customerController.customers.firstWhere((cust) => cust.id == id, orElse: () => Customer(id: id, name: '', phone: '', type: 'individual', createdAt: ''));
                            setState(() => _selectedCustomer = c);
                          }
                        }
                      },
                    );
                  }),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    icon: const Icon(Icons.person_add, size: 18),
                    label: Text(terzy_translations.Translations.tr('addNewCustomer')),
                    onPressed: () async {
                      await Get.to(() => const AddCustomerView());
                      await customerController.loadCustomers();
                    },
                  ),
                ],
              ),
            ),

            // 2. Order Info
            _SectionCard(
              title: terzy_translations.Translations.tr('orderDetails'),
              icon: Icons.receipt,
              child: Column(
                children: [
                  _DateField(label: terzy_translations.Translations.tr('receiveDate'), date: _receiveDate, onPick: (d) => setState(() => _receiveDate = d)),
                  const SizedBox(height: 12),
                  _DateField(label: terzy_translations.Translations.tr('deliveryDate'), date: _deliveryDate, onPick: (d) => setState(() => _deliveryDate = d)),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: terzy_translations.Translations.tr('notes'),
                      prefixIcon: const Icon(Icons.note),
                    ),
                  ),
                ],
              ),
            ),

            // 3. Items
            _SectionCard(
              title: terzy_translations.Translations.tr('items'),
              icon: Icons.content_cut,
              child: Column(
                children: [
                  ..._items.asMap().entries.map((e) => _buildItemCard(e.key, e.value)),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.add),
                    label: Text(terzy_translations.Translations.tr('addItem')),
                    onPressed: () => setState(() => _items.add(_ItemEntry())),
                  ),
                ],
              ),
            ),

            // 4. Financial
            _SectionCard(
              title: terzy_translations.Translations.tr('financialDetails'),
              icon: Icons.payments,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Total display
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${terzy_translations.Translations.tr("subtotal")}:', style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text('${fmt.format(_totalAmount)} ₪', style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold, fontSize: 18)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _discountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: terzy_translations.Translations.tr('discount'),
                      prefixIcon: const Icon(Icons.discount),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: AppTheme.successColor.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${terzy_translations.Translations.tr("netTotal")}:', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${fmt.format(_netAmount)} ₪', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.successColor, fontSize: 16)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Payment Type
                  Text(terzy_translations.Translations.tr('paymentType'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor, fontSize: 13)),
                  RadioGroup<String>(
                    groupValue: _paymentType,
                    onChanged: (v) => setState(() {
                      _paymentType = v!;
                      if (_paymentType == 'cash') {
                        _specificPaymentMethod = PaymentMethods.cash;
                      }
                    }),
                    child: Row(
                      children: [
                        Expanded(child: RadioListTile<String>(
                          title: Text(terzy_translations.Translations.tr('cash')),
                          value: 'cash',
                          contentPadding: EdgeInsets.zero,
                        )),
                        Expanded(child: RadioListTile<String>(
                          title: Text(terzy_translations.Translations.tr('debt')),
                          value: 'credit',
                          contentPadding: EdgeInsets.zero,
                        )),
                      ],
                    ),
                  ),

                  // Payment Method (only for cash payments)
                  if (_paymentType == 'cash') ...[
                    Text(terzy_translations.Translations.tr('paymentMethod'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: PaymentMethods.all.map((method) {
                        final selected = _specificPaymentMethod == method;
                        return GestureDetector(
                          onTap: () => setState(() => _specificPaymentMethod = method),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: selected ? AppTheme.primaryColor : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: selected ? AppTheme.primaryColor : Colors.grey.shade300),
                              boxShadow: selected ? [BoxShadow(color: AppTheme.primaryColor.withValues(alpha: 0.3), blurRadius: 6)] : [],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(PaymentMethods.icon(method), style: const TextStyle(fontSize: 15)),
                                const SizedBox(width: 5),
                                Text(method, style: TextStyle(
                                  color: selected ? Colors.white : AppTheme.textPrimaryColor,
                                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                                  fontSize: 12,
                                )),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                  ],

                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _paidController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: terzy_translations.Translations.tr('paid'),
                            prefixIcon: const Icon(Icons.payments_outlined),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.done_all, size: 18),
                          label: Text(terzy_translations.Translations.tr('paidOnly')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.successColor,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: () {
                            setState(() {
                              _paidController.text = _netAmount.toStringAsFixed(2);
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _remainingAmount > 0 ? AppTheme.dangerColor.withValues(alpha: 0.08) : AppTheme.successColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${terzy_translations.Translations.tr("remaining")}:', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${fmt.format(_remainingAmount)} ₪', style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _remainingAmount > 0 ? AppTheme.dangerColor : AppTheme.successColor,
                          fontSize: 16,
                        )),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(widget.orderToEdit != null ? terzy_translations.Translations.tr('updateOrder') : terzy_translations.Translations.tr('saveOrder'), style: const TextStyle(fontSize: 16)),
                onPressed: _isLoading ? null : _save,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildItemCard(int index, _ItemEntry item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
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
                  decoration: BoxDecoration(color: AppTheme.primaryColor, borderRadius: BorderRadius.circular(8)),
                  child: Text('${terzy_translations.Translations.tr("piece")} ${index + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
                const Spacer(),
                if (_items.length > 1)
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline, size: 16, color: AppTheme.dangerColor),
                    label: Text(terzy_translations.Translations.tr('delete'), style: const TextStyle(color: AppTheme.dangerColor, fontSize: 12)),
                    onPressed: () => setState(() => _items.removeAt(index)),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: item.itemType,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: terzy_translations.Translations.tr('itemType'), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12)),
                    items: _itemTypes.map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 13)))).toList(),
                    onChanged: (v) => setState(() => item.itemType = v!),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: item.alterationType,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: terzy_translations.Translations.tr('alterationType'), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12)),
                    items: _alterationTypes.map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 13)))).toList(),
                    onChanged: (v) => setState(() => item.alterationType = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: item.measurementsController,
              decoration: InputDecoration(labelText: terzy_translations.Translations.tr('measurements'), prefixIcon: const Icon(Icons.straighten, size: 18)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: item.priceController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: terzy_translations.Translations.tr('price'), prefixIcon: const Icon(Icons.attach_money, size: 18)),
                    validator: (v) => v == null || v.isEmpty ? terzy_translations.Translations.tr('required') : null,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: item.quantityController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: terzy_translations.Translations.tr('quantity'), prefixIcon: const Icon(Icons.numbers, size: 18)),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: item.notesController,
              decoration: InputDecoration(labelText: terzy_translations.Translations.tr('notes'), prefixIcon: const Icon(Icons.note, size: 18)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemEntry {
  String itemType;
  String alterationType;
  final TextEditingController priceController;
  final TextEditingController quantityController;
  final TextEditingController measurementsController;
  final TextEditingController notesController;

  _ItemEntry({
    this.itemType = 'بنطلون',
    this.alterationType = 'تضييق',
    String price = '',
    String quantity = '1',
    String measurements = '',
    String notes = '',
  })  : priceController = TextEditingController(text: price),
        quantityController = TextEditingController(text: quantity),
        measurementsController = TextEditingController(text: measurements),
        notesController = TextEditingController(text: notes);
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _SectionCard({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppTheme.primaryColor, size: 20),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
              ],
            ),
            const Divider(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final DateTime date;
  final Function(DateTime) onPick;
  const _DateField({required this.label, required this.date, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
        );
        if (picked != null) onPick(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, prefixIcon: const Icon(Icons.calendar_today, size: 18)),
        child: Text('${date.day}/${date.month}/${date.year}', style: const TextStyle(fontSize: 14)),
      ),
    );
  }
}
