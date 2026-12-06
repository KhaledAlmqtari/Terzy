/// @file reports_view.dart
/// شاشة تقارير — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار reports.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/language_controller.dart';
import '../../core/theme.dart';
import '../../core/languages/translations.dart' as tr;
import 'types/expenses_report_detailed_view.dart';
import 'types/orders_report_detailed_view.dart';
import 'types/revenue_report_detailed_view.dart';
import 'types/customer_report_detailed_view.dart';
import 'types/debt_report_detailed_view.dart';
import 'reconciliation_view.dart';
import 'shop_reports_view.dart';

class ReportsView extends StatelessWidget {
  const ReportsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      Get.find<LanguageController>().isRtl.value;
      return Scaffold(
        appBar: AppBar(
          title: Text(tr.Translations.tr('reportsHub')),
          automaticallyImplyLeading: false,
        ),
        body: ListView(
          padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 90),
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            Text(tr.Translations.tr('operationalReports'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _ReportHubTile(
              title: tr.Translations.tr('expensesReport'),
              subtitle: tr.Translations.tr('expensesReportSub'),
              icon: Icons.money_off,
              color: AppTheme.dangerColor,
              onTap: () => Get.to(() => const ExpensesReportDetailedView()),
            ),
            _ReportHubTile(
              title: tr.Translations.tr('ordersReport'),
              subtitle: tr.Translations.tr('ordersReportSub'),
              icon: Icons.receipt_long,
              color: Colors.indigo,
              onTap: () => Get.to(() => const OrdersReportDetailedView()),
            ),
            _ReportHubTile(
              title: tr.Translations.tr('revenueReport'),
              subtitle: tr.Translations.tr('revenueReportSub'),
              icon: Icons.trending_up,
              color: AppTheme.successColor,
              onTap: () => Get.to(() => const RevenueReportDetailedView()),
            ),
            const SizedBox(height: 24),
            Text(tr.Translations.tr('debtsReportsGroup'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _ReportHubTile(
              title: tr.Translations.tr('unpaidDebtsReport'),
              subtitle: tr.Translations.tr('unpaidDebtsReportSub'),
              icon: Icons.account_balance_wallet,
              color: Colors.orange,
              onTap: () => Get.to(() => const DebtReportDetailedView()),
            ),
            _ReportHubTile(
              title: tr.Translations.tr('shopStatements'),
              subtitle: tr.Translations.tr('shopStatementsSub'),
              icon: Icons.store,
              color: AppTheme.primaryColor,
              onTap: () => Get.to(() => const ShopReportsView()),
            ),
            _ReportHubTile(
              title: tr.Translations.tr('customersReport'),
              subtitle: tr.Translations.tr('customersReportSub'),
              icon: Icons.people,
              color: Colors.teal,
              onTap: () => Get.to(() => const CustomerReportDetailedView()),
            ),
            const SizedBox(height: 24),
            Text(tr.Translations.tr('financialReportsGroup'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _ReportHubTile(
              title: tr.Translations.tr('monthlyMatching'),
              subtitle: tr.Translations.tr('monthlyMatchingSub'),
              icon: Icons.analytics,
              color: Colors.deepPurple,
              onTap: () => Get.to(() => const ReconciliationView()),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, Color(0xFF1A3D5C)],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.bar_chart, color: Colors.white, size: 32),
          const SizedBox(height: 12),
          Text(tr.Translations.tr('smartReportsSystem'), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          Text(tr.Translations.tr('smartReportsSystemSub'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
        ],
      ),
    );
  }
}

class _ReportHubTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ReportHubTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
