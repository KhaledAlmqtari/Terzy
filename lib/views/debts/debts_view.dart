/// @file debts_view.dart
/// شاشة الديون — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار debts.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/order_controller.dart';
import '../../controllers/language_controller.dart';
import '../../core/theme.dart';
import '../../core/languages/translations.dart' as terzy_translations;
import '../../models/order_model.dart';

class DebtsView extends StatefulWidget {
  const DebtsView({super.key});

  @override
  State<DebtsView> createState() => _DebtsViewState();
}

class _DebtsViewState extends State<DebtsView> {
  final OrderController controller = Get.find();
  final NumberFormat fmt = NumberFormat('#,##0.00', 'ar');

  @override
  Widget build(BuildContext context) {
return Scaffold(
      appBar: AppBar(
        title: Text(terzy_translations.Translations.tr('debts')),
        automaticallyImplyLeading: false,
      ),
body: Obx(() {
        // Rebuild on language change.
        Get.find<LanguageController>().isRtl.value;
        final orders = controller.orders.where((o) => o.remainingAmount > 0).toList();
        final totalDebt = orders.fold(0.0, (sum, o) => sum + o.remainingAmount);

        return Column(
          children: [
            // Summary banner
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [AppTheme.dangerColor.withValues(alpha: 0.8), AppTheme.dangerColor]),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet, color: Colors.white, size: 36),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(terzy_translations.Translations.tr('totalUnpaidDebts'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text('${fmt.format(totalDebt)} ₪', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22)),
                        ),
                        Text('${orders.length} ${terzy_translations.Translations.tr('unpaidOrders')}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (orders.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle, size: 60, color: Colors.green),
                      const SizedBox(height: 12),
                      Text(terzy_translations.Translations.tr('noDebts'), style: const TextStyle(color: Colors.grey, fontSize: 16)),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(left: 12, right: 12, bottom: 90),
                  itemCount: orders.length,
                  itemBuilder: (ctx, i) {
                    final order = orders[i];
                    return _DebtCard(order: order, fmt: fmt, onPayment: () async {
                      await _showPaymentDialog(order);
                    });
                  },
                ),
              ),
          ],
        );
      }),
    );
  }

  Future<void> _showPaymentDialog(Order order) async {
    final amountCtrl = TextEditingController(text: fmt.format(order.remainingAmount));
    await Get.dialog(AlertDialog(
      title: Text('تسديد دين - طلب #${order.orderNumber}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${order.customerName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Text('المتبقي: ${fmt.format(order.remainingAmount)} ₪', style: const TextStyle(color: AppTheme.dangerColor)),
          const SizedBox(height: 12),
          TextField(
            controller: amountCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'مبلغ الدفعة (₪)'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () async {
final amount = double.tryParse(amountCtrl.text) ?? 0;
            if (amount > 0 && order.customerId != null) {
              await controller.addPayment(order.id!, order.customerId!, amount, 'cash');
              Get.back();
              Get.snackbar('تم', 'تمت إضافة الدفعة بنجاح', backgroundColor: AppTheme.successColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
            }
          },
          child: const Text('تأكيد الدفعة'),
        ),
      ],
    ));
  }
}

class _DebtCard extends StatelessWidget {
  final Order order;
  final NumberFormat fmt;
  final VoidCallback onPayment;

  const _DebtCard({required this.order, required this.fmt, required this.onPayment});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.person_outline, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                Expanded(child: Text(order.customerName ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                Text('#${order.orderNumber}', style: const TextStyle(color: AppTheme.textSecondaryColor, fontSize: 12)),
              ],
            ),
const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('الإجمالي: ${fmt.format(order.netAmount)} ₪', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text('المدفوع: ${fmt.format(order.paidAmount)} ₪', style: const TextStyle(fontSize: 12, color: AppTheme.successColor), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
                    const Text('المتبقي', style: TextStyle(fontSize: 12, color: AppTheme.textSecondaryColor)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text('${fmt.format(order.remainingAmount)} ₪', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.dangerColor)),
                    ),
                  ]),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.payments_outlined, size: 18),
                label: const Text('تسجيل دفعة'),
                style: OutlinedButton.styleFrom(foregroundColor: AppTheme.primaryColor, side: const BorderSide(color: AppTheme.primaryColor)),
                onPressed: onPayment,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
