/// @file profile_view.dart
/// شاشة مصادقة — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار auth.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../core/theme.dart';
import '../../core/languages/translations.dart' as tr;

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final AuthController authController = Get.find<AuthController>();
  
  bool _isLoading = true;

  final _nameController = TextEditingController();
  final _oldPinController = TextEditingController();
  final _newPinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await authController.getCurrentUser();
    if (mounted) {
      setState(() {
        _nameController.text = user?.name ?? '';
        _isLoading = false;
      });
    }
  }

  Future<void> _updateName() async {
    if (_nameController.text.trim().isEmpty) return;
    
    final success = await authController.updateUserName(_nameController.text.trim());
    if (success) {
      Get.snackbar('نجاح', 'تم تحديث الاسم بنجاح',
          backgroundColor: AppTheme.successColor,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _changePin() async {
    final oldPin = _oldPinController.text;
    final newPin = _newPinController.text;
    final confirmPin = _confirmPinController.text;

    if (oldPin.isEmpty || newPin.isEmpty || confirmPin.isEmpty) {
      Get.snackbar('خطأ', 'يرجى تعبئة جميع الحقول',
          backgroundColor: AppTheme.dangerColor, colorText: Colors.white);
      return;
    }

    if (newPin != confirmPin) {
      Get.snackbar('خطأ', 'كلمة المرور الجديدة غير متطابقة',
          backgroundColor: AppTheme.dangerColor, colorText: Colors.white);
      return;
    }

    if (newPin.length < 4) {
      Get.snackbar('خطأ', 'كلمة المرور يجب أن تكون 4 أرقام على الأقل',
          backgroundColor: AppTheme.dangerColor, colorText: Colors.white);
      return;
    }

    final error = await authController.changePin(oldPin, newPin);
    if (error == null) {
      Get.snackbar('نجاح', 'تم تغيير كلمة المرور بنجاح',
          backgroundColor: AppTheme.successColor, colorText: Colors.white);
      _oldPinController.clear();
      _newPinController.clear();
      _confirmPinController.clear();
    } else {
      Get.snackbar('خطأ', error,
          backgroundColor: AppTheme.dangerColor, colorText: Colors.white);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg(context),
      appBar: AppBar(
        title: Text(tr.Translations.tr('profile') == 'profile' ? 'الملف الشخصي' : tr.Translations.tr('profile')),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                    child: const Icon(Icons.person, size: 60, color: AppTheme.primaryColor),
                  ),
                  const SizedBox(height: 20),
                  
                  // Change Name Section
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('تغيير الاسم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'الاسم',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _updateName,
                              child: const Text('حفظ الاسم'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Change PIN Section
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('تغيير كلمة المرور (PIN)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _oldPinController,
                            obscureText: true,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'كلمة المرور الحالية',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _newPinController,
                            obscureText: true,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'كلمة المرور الجديدة',
                              prefixIcon: Icon(Icons.lock_reset),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _confirmPinController,
                            obscureText: true,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'تأكيد كلمة المرور الجديدة',
                              prefixIcon: Icon(Icons.check_circle_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _changePin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.secondaryColor,
                              ),
                              child: const Text('تغيير كلمة المرور'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _oldPinController.dispose();
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }
}
