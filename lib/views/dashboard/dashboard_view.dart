/// @file dashboard_view.dart
/// لوحة التحكم — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار dashboard.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/customer_controller.dart';
import '../../controllers/order_controller.dart';
import '../../controllers/expense_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../controllers/language_controller.dart';
import '../../core/languages/translations.dart' as terzy_translations;
import '../../core/theme.dart';
import '../customers/customers_view.dart';
import '../orders/orders_view.dart';
import '../orders/add_order_view.dart';
import '../expenses/add_expense_view.dart';
import '../debts/debts_view.dart';
import '../reports/reports_view.dart';
import '../reports/reconciliation_view.dart';
import '../settings/settings_view.dart';
import '../about/about_app_view.dart';
import '../about/developer_view.dart';
import '../auth/profile_view.dart';
import '../transactions/transactions_view.dart';
import '../notebook/notebook_entry_view.dart';
import '../analytics/analytics_view.dart';
import '../ai_assistant/ai_assistant_view.dart';
import '../../widgets/premium_bottom_nav.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final OrderController orderController = Get.put(OrderController());
  final ExpenseController expenseController = Get.put(ExpenseController());
  final CustomerController customerController = Get.put(CustomerController());
  final AuthController authController = Get.find();
  final NumberFormat currencyFormat = NumberFormat('#,##0.00', 'ar');
  
  String _userName = '';
  bool _loadingStats = true;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loadingStats = true);
    final prefs = await SharedPreferences.getInstance();
    _userName = prefs.getString('userName') ?? 'المدير';
    
    // Refresh all data
    await orderController.loadOrders();
    await expenseController.loadExpenses();
    await customerController.loadCustomers();
    
    setState(() => _loadingStats = false);
  }

@override
  Widget build(BuildContext context) {
    final pages = [
      _buildDashboardContent(),
      const OrdersView(),
      const CustomersView(),
      const DebtsView(),
      const ReportsView(),
    ];

    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      body: Stack(
        children: [
          Obx(() {
            // Rebuild on language change so translations update.
            Get.find<LanguageController>().isRtl.value;
            return pages[_selectedIndex];
          }),
          Positioned.fill(
            child: PremiumBottomNav(
              selectedIndex: _selectedIndex,
              onTabSelected: (index) => setState(() => _selectedIndex = index),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardContent() {
    final now = DateTime.now();
    final dayName = DateFormat('EEEE، d MMMM yyyy', 'ar').format(now);

return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        title: Column(
          children: [
            const Text('Terzy', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(dayName, style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        actions: [
Obx(() {
            final themeController = Get.find<ThemeController>();
            final isDark = themeController.mode.value == ThemeMode.dark;
            return IconButton(
              icon: Icon(
                isDark ? Icons.light_mode : Icons.dark_mode,
              ),
              tooltip: isDark ? 'الوضع الفاتح' : 'الوضع الداكن',
              onPressed: () => themeController.toggleTheme(),
            );
          }),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
          PopupMenuButton(
            icon: const Icon(Icons.more_vert),
            itemBuilder: (_) => <PopupMenuEntry<dynamic>>[
              PopupMenuItem(
                child: Row(children: [const Icon(Icons.person, size: 20), const SizedBox(width: 8), Text(terzy_translations.Translations.tr('profile') == 'profile' ? 'الملف الشخصي' : terzy_translations.Translations.tr('profile'))]),
                onTap: () => Future.delayed(const Duration(milliseconds: 10), () => Get.to(() => const ProfileView())),
              ),
              PopupMenuItem(
                child: Row(children: [const Icon(Icons.settings, size: 20), const SizedBox(width: 8), Text(terzy_translations.Translations.tr('settings'))]),
                onTap: () => Future.delayed(const Duration(milliseconds: 10), () => Get.to(() => const SettingsView())),
              ),
              PopupMenuItem(
                child: Row(children: [const Icon(Icons.info_outline, size: 20), const SizedBox(width: 8), Text(terzy_translations.Translations.tr('aboutApp'))]),
                onTap: () => Future.delayed(const Duration(milliseconds: 10), () => Get.to(() => const AboutAppView())),
              ),
              PopupMenuItem(
                child: Row(children: [const Icon(Icons.developer_mode, size: 20), const SizedBox(width: 8), Text(terzy_translations.Translations.tr('developer'))]),
                onTap: () => Future.delayed(const Duration(milliseconds: 10), () => Get.to(() => const DeveloperView())),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                child: Row(children: [const Icon(Icons.logout, size: 20, color: AppTheme.dangerColor), const SizedBox(width: 8), Text(terzy_translations.Translations.tr('logout'), style: const TextStyle(color: AppTheme.dangerColor))]),
                onTap: () => authController.logout(),
              ),
            ],
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: AppTheme.primaryColor),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text('Terzy ✂️', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('إدارة الخياطة والتعديلات', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: Text(terzy_translations.Translations.tr('dashboard')),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: Text(terzy_translations.Translations.tr('transactionsLog')),
              onTap: () {
                Navigator.pop(context);
                Get.to(() => const TransactionsView());
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome, color: Colors.amber),
              title: Text(terzy_translations.Translations.tr('aiAssistant') == 'aiAssistant' ? 'المساعد الذكي' : terzy_translations.Translations.tr('aiAssistant')),
              onTap: () {
                Navigator.pop(context);
                Get.to(() => const TerzyChatScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.analytics_outlined),
              title: Text(terzy_translations.Translations.tr('financialMatching')),
              onTap: () {
                Navigator.pop(context);
                Get.to(() => const ReconciliationView());
              },
            ),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(terzy_translations.Translations.tr('previousData')),
              onTap: () {
                Navigator.pop(context);
                Get.to(() => const NotebookEntryView());
              },
            ),
            ListTile(
              leading: const Icon(Icons.analytics_outlined),
              title: Text(terzy_translations.Translations.tr('analytics')),
              onTap: () {
                Navigator.pop(context);
                Get.to(() => const AnalyticsView());
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text(terzy_translations.Translations.tr('settings')),
              onTap: () {
                Navigator.pop(context);
                Get.to(() => const SettingsView());
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(terzy_translations.Translations.tr('aboutApp')),
              onTap: () {
                Navigator.pop(context);
                Get.to(() => const AboutAppView());
              },
            ),
          ],
        ),
      ),
      body: _loadingStats
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Greeting
                    Container(
                      width: double.infinity,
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
                          Text(
                            '${terzy_translations.Translations.tr('welcome')}، $_userName 👋',
                            style: const TextStyle(color: Colors.white70, fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            terzy_translations.Translations.tr('dashboardTitle'),
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

// Today Stats
                    Text(terzy_translations.Translations.tr('todayStats'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                    const SizedBox(height: 12),
                    Obx(() => Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            title: terzy_translations.Translations.tr('revenue'),
                            value: '${currencyFormat.format(orderController.todayRevenue.value)} ₪',
                            icon: Icons.trending_up,
                            color: AppTheme.successColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            title: terzy_translations.Translations.tr('expenses'),
                            value: '${currencyFormat.format(expenseController.todayExpenses.value)} ₪',
                            icon: Icons.trending_down,
                            color: AppTheme.dangerColor,
                          ),
                        ),
                      ],
                    )),
                    const SizedBox(height: 12),
                    Obx(() => _StatCard(
                      title: terzy_translations.Translations.tr('netToday'),
                      value: '${currencyFormat.format(orderController.todayRevenue.value - expenseController.todayExpenses.value)} ₪',
                      icon: Icons.account_balance,
                      color: AppTheme.secondaryColor,
                      wide: true,
                    )),

const SizedBox(height: 20),
                    Text(terzy_translations.Translations.tr('debtsTitle'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                    const SizedBox(height: 12),
                    Obx(() => Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            title: terzy_translations.Translations.tr('individualDebts'),
                            value: '${currencyFormat.format(orderController.individualDebts.value)} ₪',
                            icon: Icons.person_outline,
                            color: Colors.orange,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            title: terzy_translations.Translations.tr('shopDebts'),
                            value: '${currencyFormat.format(orderController.shopDebts.value)} ₪',
                            icon: Icons.store_outlined,
                            color: Colors.purple,
                          ),
                        ),
                      ],
                    )),

const SizedBox(height: 24),
                    Text(terzy_translations.Translations.tr('quickActions'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      children: [
                        _QuickAction(icon: Icons.auto_awesome, label: terzy_translations.Translations.tr('aiAssistant') == 'aiAssistant' ? 'المساعد الذكي' : terzy_translations.Translations.tr('aiAssistant'), color: Colors.amber.shade700, onTap: () => Get.to(() => const TerzyChatScreen())),
                        _QuickAction(icon: Icons.add_circle_outline, label: terzy_translations.Translations.tr('newOrder'), color: AppTheme.primaryColor, onTap: () => Get.to(() => const AddOrderView())),
                        _QuickAction(icon: Icons.money_off_outlined, label: terzy_translations.Translations.tr('newExpense'), color: AppTheme.dangerColor, onTap: () => Get.to(() => const AddExpenseView())),
                        _QuickAction(icon: Icons.people_outline, label: terzy_translations.Translations.tr('customers'), color: Colors.teal, onTap: () => setState(() => _selectedIndex = 2)),
                        _QuickAction(icon: Icons.receipt_long_outlined, label: terzy_translations.Translations.tr('orders'), color: Colors.indigo, onTap: () => setState(() => _selectedIndex = 1)),
                        _QuickAction(icon: Icons.account_balance_wallet_outlined, label: terzy_translations.Translations.tr('debts'), color: Colors.orange, onTap: () => setState(() => _selectedIndex = 3)),
                        _QuickAction(icon: Icons.bar_chart_outlined, label: terzy_translations.Translations.tr('reports'), color: Colors.green, onTap: () => setState(() => _selectedIndex = 4)),
                        _QuickAction(icon: Icons.analytics_outlined, label: terzy_translations.Translations.tr('reconciliation'), color: Colors.deepPurple, onTap: () => Get.to(() => const ReconciliationView())),
                        _QuickAction(icon: Icons.history, label: terzy_translations.Translations.tr('transactions'), color: Colors.blueGrey, onTap: () => Get.to(() => const TransactionsView())),
                        _QuickAction(icon: Icons.menu_book_outlined, label: terzy_translations.Translations.tr('previousData'), color: Colors.brown, onTap: () => Get.to(() => const NotebookEntryView())),
                        _QuickAction(icon: Icons.analytics_outlined, label: terzy_translations.Translations.tr('analytics'), color: Colors.teal, onTap: () => Get.to(() => const AnalyticsView())),
                      ],
                    ),
                    const SizedBox(height: 100), // Bottom space so content is never hidden under navbar
                  ],
                ),
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool wide;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.wide = false,
  });

@override
  Widget build(BuildContext context) {
    return Container(
      width: wide ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card(context),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4)),
        ],
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 22),
          ),
const SizedBox(width: 12),
Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context)),
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});

@override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.card(context),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}
