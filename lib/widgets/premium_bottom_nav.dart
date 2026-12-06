/// @file premium_bottom_nav.dart
/// شريط التنقل السفلي — تطبيق Terzy.
/// تنقل عائم زجاجي مع قائمة إجراءات سريعة Speed Dial.
library;

// ============================================================
// شريط التنقل السفلي الاحترافي (Premium Floating Bottom Navigation)
// يحتوي على زر بارز للأعلى مع قائمة سريعة للإجراءات (Speed Dial Menu)
// ============================================================

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/theme.dart';
import '../views/orders/add_order_view.dart';
import '../views/expenses/add_expense_view.dart';
import '../views/ai_assistant/ai_assistant_view.dart';
import '../core/languages/translations.dart' as tr;

class PremiumBottomNav extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const PremiumBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  @override
  State<PremiumBottomNav> createState() => _PremiumBottomNavState();
}

class _PremiumBottomNavState extends State<PremiumBottomNav>
    with SingleTickerProviderStateMixin {
  bool _isMenuOpen = false;
  late AnimationController _menuController;
  late Animation<double> _expandAnimation;
  late Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();
    _menuController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _expandAnimation = CurvedAnimation(
      parent: _menuController,
      curve: Curves.easeOutBack,
    );
    _rotateAnimation = Tween<double>(begin: 0.0, end: 0.125).animate(
      CurvedAnimation(parent: _menuController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _menuController.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    setState(() {
      _isMenuOpen = !_isMenuOpen;
      if (_isMenuOpen) {
        _menuController.forward();
      } else {
        _menuController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        // 1. خلفية معتمة عند فتح القائمة السريعة
        if (_isMenuOpen)
          Positioned.fill(
            child: GestureDetector(
              onTap: _toggleMenu,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: _isMenuOpen ? 1.0 : 0.0,
                child: Container(
                  color: Colors.black45,
                ),
              ),
            ),
          ),

        // 2. خيارات القائمة المنبثقة السريعة (Speed Dial Options)
        if (_isMenuOpen) ..._buildSpeedDialOptions(),

        // 3. شريط التنقل السفلي ذو التصميم الاحترافي والزجاجي
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: AppTheme.surface(context).withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      // العناصر على اليسار
                      _buildNavItem(0, Icons.dashboard_outlined, Icons.dashboard, tr.Translations.tr('dashboard')),
                      _buildNavItem(1, Icons.receipt_long_outlined, Icons.receipt_long, tr.Translations.tr('orders')),

                      // مساحة فارغة في المنتصف للزر البارز
                      const SizedBox(width: 56),

                      // العناصر على اليمين
                      _buildNavItem(2, Icons.people_outline, Icons.people, tr.Translations.tr('customers')),
                      _buildNavItem(4, Icons.bar_chart_outlined, Icons.bar_chart, tr.Translations.tr('reports')),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        // 4. الزر المركزي البارز للأعلى (Floating Center Action Button)
        Positioned(
          bottom: 24,
          child: GestureDetector(
            onTap: _toggleMenu,
            child: RotationTransition(
              turns: _rotateAnimation,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryColor, Color(0xFF1A3D5C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryColor.withValues(alpha: 0.4),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  _isMenuOpen ? Icons.close : Icons.add_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // إنشاء عناصر التنقل
  Widget _buildNavItem(int index, IconData icon, IconData activeIcon, String label) {
    final isSelected = widget.selectedIndex == index;
    return InkWell(
      onTap: () {
        if (_isMenuOpen) _toggleMenu();
        widget.onTabSelected(index);
      },
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? AppTheme.primaryColor : Colors.grey,
              size: 22,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppTheme.primaryColor : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // إنشاء خيارات الإجراء السريع المنبثقة
  List<Widget> _buildSpeedDialOptions() {
    return [
      _buildSpeedDialItem(
        bottom: 95,
        leftOffset: -80,
        label: tr.Translations.tr('newOrder'),
        icon: Icons.add_shopping_cart,
        color: AppTheme.primaryColor,
        onTap: () {
          _toggleMenu();
          Get.to(() => const AddOrderView());
        },
      ),
      _buildSpeedDialItem(
        bottom: 145,
        leftOffset: 0,
        label: tr.Translations.tr('aiAssistant') == 'aiAssistant' ? 'المساعد الذكي' : tr.Translations.tr('aiAssistant'),
        icon: Icons.auto_awesome,
        color: Colors.amber.shade700,
        onTap: () {
          _toggleMenu();
          Get.to(() => const AiAssistantView());
        },
      ),
      _buildSpeedDialItem(
        bottom: 95,
        leftOffset: 80,
        label: tr.Translations.tr('newExpense'),
        icon: Icons.money_off,
        color: AppTheme.dangerColor,
        onTap: () {
          _toggleMenu();
          Get.to(() => const AddExpenseView());
        },
      ),
    ];
  }

  Widget _buildSpeedDialItem({
    required double bottom,
    required double leftOffset,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Positioned(
      bottom: bottom,
      child: AnimatedBuilder(
        animation: _expandAnimation,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(leftOffset * _expandAnimation.value, 0),
            child: Opacity(
              opacity: _expandAnimation.value,
              child: ScaleTransition(
                scale: _expandAnimation,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onTap,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: color,
                              boxShadow: [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.4),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(icon, color: Colors.white, size: 24),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black87,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              label,
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
