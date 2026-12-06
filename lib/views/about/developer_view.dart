/// @file developer_view.dart
/// شاشة تعريفية — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار about.
library;

/* import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';

class DeveloperView extends StatelessWidget {
  const DeveloperView({Key? key}) : super(key: key);

  void _openWhatsApp() async {
    const phone = '967773186702'; // اليمن
    const message = 'مرحباً ليث، أتواصل معك بخصوص تطبيق Terzy.';
    final uri = Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent(message)}');
    
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عن المطور')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 60,
              backgroundColor: AppTheme.primaryColor,
              child: Icon(Icons.developer_mode, size: 60, color: Colors.white),
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'ليث هزاع',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimaryColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'مهندس برمجيات ومطور تطبيقات',
              style: TextStyle(fontSize: 16, color: AppTheme.primaryColor, fontWeight: FontWeight.w600),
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
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.person, color: AppTheme.primaryColor),
                    SizedBox(width: 8),
                    Text(
                      'السيرة الذاتية',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'شغوف بابتكار حلول تقنية تسهل حياة المستخدمين وتلبي احتياجات الأعمال. أؤمن بأن البرمجة ليست مجرد كتابة أكواد، بل هي فن صناعة التميز وبناء جسور بين الفكرة والواقع. قمت بتطوير نظام Terzy كحل متكامل لمشاغل الخياطة إيماناً مني بأهمية تنظيم العمل ورفع كفاءة الإنتاجية.',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppTheme.textSecondaryColor,
                    height: 1.6,
                  ),
                ),
                const Divider(height: 30),
                const Row(
                  children: [
                    Icon(Icons.phone_android, color: AppTheme.primaryColor),
                    SizedBox(width: 8),
                    Text(
                      'للتواصل والدعم',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.phone, size: 20, color: Colors.grey),
                    const SizedBox(width: 8),
                    const Text('773186702', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: _openWhatsApp,
                      icon: const Icon(Icons.chat, size: 18, color: Colors.white),
                      label: const Text('واتساب', style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF25D366), // WhatsApp color
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          const Center(
            child: Text(
              'نصنع الإبداع بشغف ❤️',
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
 */
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';

class DeveloperView extends StatefulWidget {
  const DeveloperView({super.key});

  @override
  State<DeveloperView> createState() => _DeveloperViewState();
}

class _DeveloperViewState extends State<DeveloperView> {
  // حالة فتح وإغلاق البطاقات
  bool _isLaithExpanded = false;
  bool _isKhaledExpanded = false;

  void _openWhatsApp(String phone, String name) async {
    final message = 'مرحباً $name، أتواصل معك بخصوص تطبيق Terzy.';
    final uri = Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent(message)}');

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('عن المطورين'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32, // يضمن بقاء العناصر في منتصف الشاشة
                )
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                
                ,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center, // توسيط المحتوى في الشاشة
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // الأيقونة العلوية
                    const CircleAvatar(
                      radius: 42,
                      backgroundColor: AppTheme.primaryColor,
                      child: Icon(Icons.developer_mode, size: 42, color: Colors.white),
                    ),
                    const SizedBox(height: 24),

                    // ================= [بطاقة ليث هزاع] =================
                    _buildDeveloperCard(
                      name: 'ليث هزاع',
                      title: 'مهندس برمجيات ومطور تطبيقات',
                      bio: 'شغوف بابتكار حلول تقنية تسهل حياة المستخدمين وتلبي احتياجات الأعمال. أؤمن بأن البرمجة ليست مجرد كتابة أكواد، بل هي فن صناعة التميز وبناء جسور بين الفكرة والواقع. قمنا بتطوير نظام Terzy كحل متكامل لمشاغل الخياطة إيماناً منا بأهمية تنظيم العمل ورفع كفاءة الإنتاجية.',
                      phone: '+967773186702', // رقم ليث
                      isExpanded: _isLaithExpanded,
                      onToggle: () {
                        setState(() {
                          _isLaithExpanded = !_isLaithExpanded;
                        });
                      },
                    ),

                    const SizedBox(height: 16), // مسافة مرتبة بين الحقلين

                    // ================= [بطاقة خالد المقطري] =================
                    _buildDeveloperCard(
                      name: 'خالد المقطري',
                      title: 'مهندس برمجيات ومطور تطبيقات',
                      bio: 'أركز على بناء وتطوير أنظمة برمجية متطورة تترك أثراً حقيقياً وتصنع الفارق في تجربة المستخدم. أؤمن بأن الفخامة البرمجية تكمن في تقديم أداء متين وحلول ذكية تصمم لتدوم. قمنا بتطوير نظام Terzy كحل متكامل لمشاغل الخياطة إيماناً منا بأهمية تنظيم العمل ورفع كفاءة الإنتاجية.',
                      phone: '+967772929136', // ضع رقم خالد الخاص هنا
                      isExpanded: _isKhaledExpanded,
                      onToggle: () {
                        setState(() {
                          _isKhaledExpanded = !_isKhaledExpanded;
                        });
                      },
                    ),

                    const SizedBox(height: 30),
                    const Text(
                      'نصنع الإبداع بشغف ❤️',
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ويدجت إنشاء بطاقة المطور المنسدلة
  Widget _buildDeveloperCard({
    required String name,
    required String title,
    required String bio,
    required String phone,
    required bool isExpanded,
    required VoidCallback onToggle,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // شريط الاسم المتناسق في منتصف الحقل
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center, // توسيط الاسم والسهم
                children: [
                  const Spacer(),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 18, // خط مرتب ومتناسق
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimaryColor,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppTheme.primaryColor,
                    size: 26,
                  ),
                ],
              ),
            ),
          ),

          // المحتوى المنبثق عند الضغط
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // السيرة الذاتية
                  const Row(
                    children: [
                      Icon(Icons.person, color: AppTheme.primaryColor, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'السيرة الذاتية',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    bio,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppTheme.textSecondaryColor,
                      height: 1.6,
                    ),
                  ),

                  const Divider(height: 24),

                  // للتواصل والدعم
                  const Row(
                    children: [
                      Icon(Icons.phone_android, color: AppTheme.primaryColor, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'للتواصل والدعم',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.phone, size: 16, color: Colors.grey),
                      const SizedBox(width: 6),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          phone,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      ElevatedButton.icon(
                        onPressed: () => _openWhatsApp(phone, name),
                        icon: const Icon(Icons.chat, size: 16, color: Colors.white),
                        label: const Text('واتساب', style: TextStyle(color: Colors.white, fontSize: 13)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
          ),
        ],
      ),
    );
  }
}