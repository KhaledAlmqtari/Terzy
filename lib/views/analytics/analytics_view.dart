/// @file analytics_view.dart
/// شاشة تحليلات — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار analytics.
library;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/order_controller.dart';
import '../../controllers/expense_controller.dart';
import '../../controllers/customer_controller.dart';
import '../../controllers/language_controller.dart';
import '../../core/languages/translations.dart' as tr;
import '../../core/theme.dart';

class _DayPoint {
  final DateTime day;
  final double revenue;
  final double expenses;
  _DayPoint(this.day, this.revenue, this.expenses);
}

class AnalyticsView extends StatefulWidget {
  const AnalyticsView({super.key});

  @override
  State<AnalyticsView> createState() => _AnalyticsViewState();
}

class _AnalyticsViewState extends State<AnalyticsView> with SingleTickerProviderStateMixin {
  final OrderController orderController = Get.find();
  final ExpenseController expenseController = Get.find();
  final CustomerController customerController = Get.find();
  late TabController _tabController;
  
  String _timeRange = 'week'; // week, month, year

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<_DayPoint> _buildData() {
    final now = DateTime.now();
    final revenue = <String, double>{};
    final expenses = <String, double>{};
    
    int days = _timeRange == 'week' ? 7 : (_timeRange == 'month' ? 30 : 365);
    
    for (int i = days - 1; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      final key = day.toIso8601String().substring(0, 10);
      revenue[key] = 0;
      expenses[key] = 0;
    }
    
    for (final o in orderController.orders) {
      if (o.createdAt.length >= 10) {
        final key = o.createdAt.substring(0, 10);
        if (revenue.containsKey(key)) {
          revenue[key] = (revenue[key] ?? 0) + o.netAmount;
        }
      }
    }
    
    for (final e in expenseController.expenses) {
      if (e.date.length >= 10) {
        final key = e.date.substring(0, 10);
        if (expenses.containsKey(key)) {
          expenses[key] = (expenses[key] ?? 0) + e.amount;
        }
      }
    }
    
    final points = <_DayPoint>[];
    revenue.forEach((key, value) {
      points.add(_DayPoint(DateTime.parse(key), value, expenses[key] ?? 0));
    });
    points.sort((a, b) => a.day.compareTo(b.day));
    return points;
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00');

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.Translations.tr('analytics')),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppTheme.primaryColor,
          tabs: [
            Tab(text: tr.Translations.tr('summary')),
            Tab(text: tr.Translations.tr('reports')),
          ],
        ),
      ),
      body: Obx(() {
        Get.find<LanguageController>().isRtl.value;
        
        final points = _buildData();
        final totalRevenue = orderController.orders.fold(0.0, (s, o) => s + o.netAmount);
        final totalExpenses = expenseController.expenses.fold(0.0, (s, e) => s + e.amount);
        final totalDebt = orderController.orders.fold(0.0, (s, o) => s + o.remainingAmount);
        final netProfit = totalRevenue - totalExpenses;

        return TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Summary Dashboard
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(child: _SummaryCard(label: tr.Translations.tr('revenue'), value: '${fmt.format(totalRevenue)} ₪', color: AppTheme.successColor, icon: Icons.trending_up)),
                    const SizedBox(width: 10),
                    Expanded(child: _SummaryCard(label: tr.Translations.tr('expenses'), value: '${fmt.format(totalExpenses)} ₪', color: AppTheme.dangerColor, icon: Icons.trending_down)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _SummaryCard(label: tr.Translations.tr('netToday'), value: '${fmt.format(netProfit)} ₪', color: netProfit >= 0 ? AppTheme.primaryColor : AppTheme.dangerColor, icon: Icons.account_balance)),
                    const SizedBox(width: 10),
                    Expanded(child: _SummaryCard(label: tr.Translations.tr('debtsTitle'), value: '${fmt.format(totalDebt)} ₪', color: Colors.orange, icon: Icons.account_balance_wallet)),
                  ],
                ),
                const SizedBox(height: 24),
                
                // Dropdown for filtering
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${tr.Translations.tr('revenue')} / ${tr.Translations.tr('expenses')}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    DropdownButton<String>(
                      value: _timeRange,
                      items: const [
                        DropdownMenuItem(value: 'week', child: Text('آخر 7 أيام')),
                        DropdownMenuItem(value: 'month', child: Text('آخر 30 يوم')),
                        DropdownMenuItem(value: 'year', child: Text('آخر سنة')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _timeRange = v);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      height: 250,
                      child: points.isEmpty
                          ? const Center(child: Text('لا توجد بيانات', style: TextStyle(color: Colors.grey)))
                          : LineChart(
                              LineChartData(
                                lineTouchData: LineTouchData(
                                  touchTooltipData: LineTouchTooltipData(
                                    getTooltipItems: (touchedSpots) {
                                      return touchedSpots.map((spot) {
                                        return LineTooltipItem(
                                          '${spot.y.toInt()} ₪',
                                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                        );
                                      }).toList();
                                    },
                                  ),
                                ),
                                gridData: FlGridData(show: true, drawVerticalLine: false),
                                titlesData: FlTitlesData(
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: true, reservedSize: 40, getTitlesWidget: (value, meta) => Text('${value.toInt()}', style: const TextStyle(fontSize: 10))),
                                  ),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (value, meta) {
                                        final idx = value.toInt();
                                        if (idx < 0 || idx >= points.length) return const SizedBox.shrink();
                                        if (_timeRange == 'month' && idx % 5 != 0) return const SizedBox.shrink();
                                        if (_timeRange == 'year' && idx % 30 != 0) return const SizedBox.shrink();
                                        return Padding(
                                          padding: const EdgeInsets.only(top: 4),
                                          child: Text('${points[idx].day.day}/${points[idx].day.month}', style: const TextStyle(fontSize: 10)),
                                        );
                                      },
                                    ),
                                  ),
                                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                ),
                                borderData: FlBorderData(show: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: points.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.revenue)).toList(),
                                    isCurved: true,
                                    color: AppTheme.successColor,
                                    barWidth: 3,
                                    dotData: FlDotData(show: false),
                                    belowBarData: BarAreaData(show: true, color: AppTheme.successColor.withValues(alpha: 0.1)),
                                  ),
                                  LineChartBarData(
                                    spots: points.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.expenses)).toList(),
                                    isCurved: true,
                                    color: AppTheme.dangerColor,
                                    barWidth: 3,
                                    dotData: FlDotData(show: false),
                                    belowBarData: BarAreaData(show: true, color: AppTheme.dangerColor.withValues(alpha: 0.1)),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLegendItem(AppTheme.successColor, tr.Translations.tr('revenue')),
                    const SizedBox(width: 20),
                    _buildLegendItem(AppTheme.dangerColor, tr.Translations.tr('expenses')),
                  ],
                ),
              ],
            ),
            
            // Tab 2: Detailed Reports placeholder
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.auto_awesome, size: 60, color: AppTheme.primaryColor),
                  const SizedBox(height: 16),
                  Text(tr.Translations.tr('analytics'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('يمكنك استخدام المساعد الذكي لتحليل مالي أعمق', style: TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _SummaryCard({required this.label, required this.value, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.card(context),
        borderRadius: BorderRadius.circular(12),
        border: Border(bottom: BorderSide(color: color, width: 3)),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(label, style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
          ),
        ],
      ),
    );
  }
}
