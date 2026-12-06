/// @file about_app_view.dart
/// شاشة تعريفية — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار about.
library;

import 'package:flutter/material.dart';
import '../../core/theme.dart';

class AboutAppView extends StatelessWidget {
  const AboutAppView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عن التطبيق')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 50,
              backgroundColor: AppTheme.primaryColor,
              child: Icon(Icons.cut, size: 50, color: Colors.white),
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'Terzy - ترزي',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'الإصدار 1.0.0',
              style: TextStyle(fontSize: 16, color: AppTheme.textSecondaryColor),
            ),
          ),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'نبذة عن التطبيق',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'تطبيق Terzy هو الحل المتكامل لإدارة مشاغل الخياطة بكل سهولة واحترافية. يهدف التطبيق إلى تحسين تجربة إدارة الطلبات، العملاء، والمصروفات، بالإضافة إلى توفير واجهة سلسة لتسجيل المقاسات ومتابعة حالة الطلبات.',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppTheme.textSecondaryColor,
                    height: 1.5,
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'مميزات التطبيق:',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimaryColor,
                  ),
                ),
                SizedBox(height: 8),
                Text('• إدارة كاملة للعملاء والطلبات\n• نظام ديون ودفعات مرن\n• تقارير شاملة ومفصلة\n• مشاركة الفواتير عبر الواتساب\n• إدارة المصروفات بسهولة',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppTheme.textSecondaryColor,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          const Center(
            child: Text(
              'جميع الحقوق محفوظة © 2026',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}
