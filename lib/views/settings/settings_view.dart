/// @file settings_view.dart
/// شاشة إعدادات — تطبيق Terzy.
/// واجهة عرض وتفاعل ضمن مسار settings.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/language_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../controllers/order_controller.dart';
import '../../controllers/expense_controller.dart';
import '../../controllers/customer_controller.dart';
import '../../controllers/notebook_controller.dart';
import '../../core/languages/translations.dart' as terzy_translations;
import '../../core/theme.dart';
import '../../services/backup_service.dart';
import '../../services/notification_service.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final SettingsController controller;
  final ThemeController themeController = Get.find<ThemeController>();
  final LanguageController languageController = Get.find<LanguageController>();
  final BackupService backupService = BackupService();

  @override
  void initState() {
    super.initState();
    controller = Get.isRegistered<SettingsController>()
        ? Get.find<SettingsController>()
        : Get.put(SettingsController());
_loadCurrentSettings();
    _loadLastBackup();
  }
  final _formKey = GlobalKey<FormState>();
  
  final _shopNameController = TextEditingController();
  final _shopPhoneController = TextEditingController();
  final _shopAddressController = TextEditingController();
  final _ownerNameController = TextEditingController();
  
  final _geminiApiKeyController = TextEditingController();
  String _selectedAiModel = 'gemini-1.5-flash';
  
  bool _isLoading = false;
  bool _backupBusy = false;
  String? _lastBackup;

  String _modelLabel(String value) {
    switch (value) {
      case 'gemini-1.5-flash':
        return 'Gemini 1.5 Flash';
      case 'gemini-2.5-flash':
        return 'Gemini 2.5 Flash';
      case 'gemini-1.5-pro':
        return 'Gemini 1.5 Pro';
      case 'gemini-1.5-flash-8b':
        return 'Gemini 1.5 Flash-8B';
      default:
        return value;
    }
  }

  void _loadCurrentSettings() {
    _shopNameController.text = controller.shopName.value;
    _shopPhoneController.text = controller.shopPhone.value;
    _shopAddressController.text = controller.shopAddress.value;
    _ownerNameController.text = controller.ownerName.value;
    
    _geminiApiKeyController.text = controller.geminiApiKey.value;
    final savedModel = controller.aiModel.value;
    const validModels = ['gemini-1.5-flash', 'gemini-2.5-flash', 'gemini-1.5-pro', 'gemini-1.5-flash-8b'];
    _selectedAiModel = validModels.contains(savedModel) ? savedModel : 'gemini-1.5-flash';
  }

  Future<void> _loadLastBackup() async {
    final last = await backupService.lastBackupTime();
    if (mounted) setState(() => _lastBackup = last);
  }

  Future<void> _shareBackup() async {
    setState(() => _backupBusy = true);
    try {
      await backupService.shareBackup();
      await _loadLastBackup();
    } catch (e) {
      Get.snackbar('خطأ', 'تعذر إنشاء النسخة الاحتياطية: $e',
          backgroundColor: AppTheme.dangerColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _restoreBackup() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('استعادة نسخة احتياطية'),
        content: const Text('سيتم استبدال جميع البيانات الحالية بالنسخة المختارة. هل أنت متأكد؟'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerColor),
            child: const Text('استعادة'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

setState(() => _backupBusy = true);
    try {
      await backupService.restoreBackup();
      // Reload all controllers so the restored data appears immediately.
      if (Get.isRegistered<OrderController>()) {
        await Get.find<OrderController>().loadOrders();
      }
      if (Get.isRegistered<ExpenseController>()) {
        await Get.find<ExpenseController>().loadExpenses();
      }
      if (Get.isRegistered<CustomerController>()) {
        await Get.find<CustomerController>().loadCustomers();
      }
      if (Get.isRegistered<NotebookController>()) {
        await Get.find<NotebookController>().loadEntries();
      }
      Get.snackbar('تم', 'تمت استعادة النسخة الاحتياطية بنجاح',
          backgroundColor: AppTheme.successColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('خطأ', 'تعذر الاستعادة: $e',
          backgroundColor: AppTheme.dangerColor, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    
    try {
      await controller.saveSettings(
        shopName: _shopNameController.text.trim(),
        shopPhone: _shopPhoneController.text.trim(),
        shopAddress: _shopAddressController.text.trim(),
        ownerName: _ownerNameController.text.trim(),
        isReminder: controller.isReminderEnabled.value,
        rTime: controller.reminderTime.value,
      );
      
      await controller.saveAiSettings(
        apiKey: _geminiApiKeyController.text.trim(),
        model: _selectedAiModel,
      );
      
      Get.snackbar(
        'تم ✓',
        'تم حفظ الإعدادات والتذكيرات بنجاح',
        backgroundColor: AppTheme.successColor,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'خطأ',
        'حدث خطأ أثناء الحفظ: $e',
        backgroundColor: AppTheme.dangerColor,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
appBar: AppBar(
        title: Text(terzy_translations.Translations.tr('settings')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
Row(
                      children: [
                        const Icon(Icons.store, color: AppTheme.primaryColor),
                        const SizedBox(width: 8),
                        Text(terzy_translations.Translations.tr('shopData'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                      ],
                    ),
                    const Divider(height: 24),
                    TextFormField(
                      controller: _shopNameController,
                      decoration: InputDecoration(
                        labelText: terzy_translations.Translations.tr('shopName'),
                        prefixIcon: Icon(Icons.storefront),
                        hintText: 'سيظهر في فواتير وتقارير الواتساب',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty ? 'الرجاء إدخال اسم المحل' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _ownerNameController,
                      decoration: const InputDecoration(
                        labelText: 'اسم المالك (اختياري)',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _shopPhoneController,
                      decoration: const InputDecoration(
                        labelText: 'رقم هاتف المحل (اختياري)',
                        prefixIcon: Icon(Icons.phone),
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _shopAddressController,
                      decoration: const InputDecoration(
                        labelText: 'عنوان المحل (اختياري)',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                  ],
                ),
              ),
            ),
const SizedBox(height: 24),

            // Appearance / Theme
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
Row(
                      children: [
                        const Icon(Icons.palette_outlined, color: AppTheme.primaryColor),
                        const SizedBox(width: 8),
                        Text(terzy_translations.Translations.tr('appearance'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                      ],
                    ),
                    const Divider(height: 24),
                    Obx(() {
                      final mode = themeController.mode.value;
                      return SegmentedButton<ThemeMode>(
                        segments: [
                          ButtonSegment(value: ThemeMode.light, icon: const Icon(Icons.light_mode_outlined), label: Text(terzy_translations.Translations.tr('light'))),
                          ButtonSegment(value: ThemeMode.dark, icon: const Icon(Icons.dark_mode_outlined), label: Text(terzy_translations.Translations.tr('dark'))),
                          ButtonSegment(value: ThemeMode.system, icon: const Icon(Icons.brightness_auto), label: Text(terzy_translations.Translations.tr('system'))),
                        ],
                        selected: {mode},
                        onSelectionChanged: (s) => themeController.setMode(s.first),
                      );
                    }),
                  ],
                ),
              ),
            ),

const SizedBox(height: 14),

            // Language
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
Row(
                      children: [
                        const Icon(Icons.language, color: AppTheme.primaryColor),
                        const SizedBox(width: 8),
                        Text(terzy_translations.Translations.tr('language'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                      ],
                    ),
                    const Divider(height: 24),
                    Obx(() {
                      final isArabic = languageController.isArabic;
                      return SegmentedButton<String>(
                        segments: [
                          ButtonSegment(value: 'ar', icon: const Icon(Icons.translate), label: Text(terzy_translations.Translations.tr('arabic'))),
                          ButtonSegment(value: 'en', icon: const Icon(Icons.language), label: Text(terzy_translations.Translations.tr('english'))),
                        ],
                        selected: {isArabic ? 'ar' : 'en'},
                        onSelectionChanged: (s) => languageController.setLanguage(s.first),
                      );
                    }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // AI Settings
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.smart_toy_outlined, color: AppTheme.primaryColor),
                        const SizedBox(width: 8),
                        Text(terzy_translations.Translations.tr('aiSettings'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                      ],
                    ),
                    const Divider(height: 24),
                    Text(
                      terzy_translations.Translations.tr('aiKeyHint'),
                      style: const TextStyle(fontSize: 13, color: AppTheme.textSecondaryColor),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _geminiApiKeyController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: terzy_translations.Translations.tr('geminiApiKey'),
                        prefixIcon: const Icon(Icons.vpn_key_outlined),
                        hintText: 'AIzaSy...',
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.help_outline),
                          onPressed: () {
                            Get.defaultDialog(
                              title: terzy_translations.Translations.tr('getKeyHelp'),
                              middleText: terzy_translations.Translations.tr('getKeyHelpBody'),
                              textConfirm: terzy_translations.Translations.tr('done'),
                              confirmTextColor: Colors.white,
                              buttonColor: AppTheme.primaryColor,
                              onConfirm: () => Get.back(),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedAiModel,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: terzy_translations.Translations.tr('aiModel'),
                        prefixIcon: const Icon(Icons.memory),
                      ),
                      selectedItemBuilder: (context) => [
                        _modelLabel('gemini-1.5-flash'),
                        _modelLabel('gemini-2.5-flash'),
                        _modelLabel('gemini-1.5-pro'),
                        _modelLabel('gemini-1.5-flash-8b'),
                      ]
                          .map((t) => Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(t,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1),
                              ))
                          .toList(),
                      items: [
                        DropdownMenuItem(
                            value: 'gemini-1.5-flash',
                            child: Text(
                                _modelLabel('gemini-1.5-flash'),
                                overflow: TextOverflow.visible)),
                        DropdownMenuItem(
                            value: 'gemini-2.5-flash',
                            child: Text(
                                _modelLabel('gemini-2.5-flash'),
                                overflow: TextOverflow.visible)),
                        DropdownMenuItem(
                            value: 'gemini-1.5-pro',
                            child: Text(_modelLabel('gemini-1.5-pro'),
                                overflow: TextOverflow.visible)),
                        DropdownMenuItem(
                            value: 'gemini-1.5-flash-8b',
                            child: Text(
                                _modelLabel('gemini-1.5-flash-8b'),
                                overflow: TextOverflow.visible)),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedAiModel = val);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Notification Settings (إعدادات التذكير اليومي)
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.notifications_active_outlined, color: AppTheme.primaryColor),
                        const SizedBox(width: 8),
                        Text(terzy_translations.Translations.tr('dailyReminderTitle'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                      ],
                    ),
                    const Divider(height: 24),
                    Obx(() {
                      final isNotifEnabled = controller.isReminderEnabled.value;
                      final time = controller.reminderTime.value;
                      final timeStr = time.format(context);

                      return Column(
                        children: [
                          SwitchListTile(
                            title: Text(terzy_translations.Translations.tr('enableDailyReminder')),
                            subtitle: Text(terzy_translations.Translations.tr('dailyReminderSubtitle')),
                            value: isNotifEnabled,
                            activeThumbColor: AppTheme.primaryColor,
                            onChanged: (val) async {
                              await controller.setReminderEnabled(val);
                              if (val) {
                                await NotificationService().showConfirmationNotification(
                                  title: terzy_translations.Translations.tr('reminderTestNotification'),
                                );
                              }
                            },
                          ),
                          if (isNotifEnabled) ...[
                            const Divider(),
                            ListTile(
                              leading: const Icon(Icons.access_time),
                              title: Text(terzy_translations.Translations.tr('reminderTime')),
                              trailing: Chip(
                                label: Text(timeStr, style: const TextStyle(fontWeight: FontWeight.bold)),
                                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                              ),
                              onTap: () async {
                                final picked = await showTimePicker(
                                  context: context,
                                  initialTime: time,
                                );
                                if (picked != null) {
                                  await controller.setReminderTime(picked);
                                  await NotificationService().showConfirmationNotification(
                                    title: terzy_translations.Translations.tr('reminderTestNotification'),
                                  );
                                  Get.snackbar(
                                    terzy_translations.Translations.tr('saved'),
                                    terzy_translations.Translations.tr('reminderUpdated'),
                                    backgroundColor: AppTheme.successColor,
                                    colorText: Colors.white,
                                  );
                                }
                              },
                            ),
                          ],
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Backup & Sync
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
Row(
                      children: [
                        const Icon(Icons.cloud_upload_outlined, color: AppTheme.primaryColor),
                        const SizedBox(width: 8),
                        Text(terzy_translations.Translations.tr('backupSync'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                      ],
                    ),
                    const Divider(height: 24),
                    Text(
                      _lastBackup == null
                          ? terzy_translations.Translations.tr('noBackupYet')
                          : '${terzy_translations.Translations.tr('lastBackup')} $_lastBackup',
                      style: const TextStyle(fontSize: 13, color: AppTheme.textSecondaryColor),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.cloud_upload_outlined),
                            label: Text(_backupBusy ? '...' : terzy_translations.Translations.tr('backup')),
                            onPressed: _backupBusy ? null : _shareBackup,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.settings_backup_restore),
                            label: Text(_backupBusy ? '...' : terzy_translations.Translations.tr('restore')),
                            onPressed: _backupBusy ? null : _restoreBackup,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      terzy_translations.Translations.tr('backupHint'),
                      style: const TextStyle(fontSize: 11, color: AppTheme.textSecondaryColor),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(terzy_translations.Translations.tr('saveChanges'), style: const TextStyle(fontSize: 16)),
                onPressed: _isLoading ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
