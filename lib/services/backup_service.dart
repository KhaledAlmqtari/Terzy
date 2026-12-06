/// @file backup_service.dart
/// خدمة النسخ الاحتياطي — تطبيق Terzy.
/// إنشاء ومشاركة واستعادة نسخة .db مع التحقق من سلامتها.
library;

import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../views/splash/splash_view.dart';

/// نسخ احتياطي محلي .db مع مشاركة واستعادة متحقق منها بترويسة SQLite.
class BackupService {
  static const String _lastBackupKey = 'lastBackupTime';
  static bool _busy = false;

  /// Returns path to the app documents directory.
  Future<Directory> _documentsDir() async =>
      await getApplicationDocumentsDirectory();

  /// Returns the live database file path.
  Future<String> _dbPath() async {
    final dir = await _documentsDir();
    return p.join(dir.path, 'terzy_app.db');
  }

  /// Returns the backups folder (created if needed).
  Future<Directory> _backupsDir() async {
    final dir = await _documentsDir();
    final backups = Directory(p.join(dir.path, 'backups'));
    if (!await backups.exists()) {
      await backups.create(recursive: true);
    }
    return backups;
  }

  /// Creates a timestamped local copy of the database.
  /// Returns the backup file path.
  Future<String> createLocalBackup() async {
    final dbHelper = DatabaseHelper.instance;
    // Close DB so the file is consistent before copying.
    final db = await dbHelper.database;
    await db.close();

    final src = File(await _dbPath());
    final backups = await _backupsDir();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .replaceAll('.', '-');
    final dest = File(p.join(backups.path, 'terzy_backup_$stamp.db'));

    if (await src.exists()) {
      await src.copy(dest.path);
    } else {
      throw Exception('قاعدة البيانات غير موجودة');
    }

    // Reopen the database for normal app use.
    await dbHelper.database;
    return dest.path;
  }

  /// Creates a backup and returns the file path, saving the last-backup time.
  Future<String> createBackup() async {
    final path = await createLocalBackup();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _lastBackupKey, DateTime.now().toIso8601String());
    return path;
  }

  /// Shares the backup file so the user can save it to Google Drive or
  /// send via Gmail / any app.
  Future<void> shareBackup() async {
    if (_busy) return;
    _busy = true;
    try {
      final path = await createBackup();
      final fileName = p.basename(path);
      final result = await Share.shareXFiles(
        [
          XFile(
            path,
            // اسم صريح بامتداد .db + نوع MIME حتى لا يضيع الامتداد
            // عند الرفع إلى Drive/Gmail/WhatsApp
            name: fileName.endsWith('.db') ? fileName : '$fileName.db',
            mimeType: 'application/x-sqlite3',
          ),
        ],
        subject: 'نسخة احتياطية - Terzy',
        text: 'نسخة احتياطية من بيانات تطبيق Terzy للمحل',
      );
      if (result.status == ShareResultStatus.success) {
        await _recordLastBackup();
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _recordLastBackup() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _lastBackupKey, DateTime.now().toIso8601String());
  }

  /// Picks a backup file and restores it as the live database.
  /// يقبل ملفات .db / .sqlite حتى لو ضاع الامتداد عند المشاركة
  /// (Drive/Gmail قد تحفظ بدون امتداد) — بشرط أن تكون SQLite فعلية.
  Future<bool> _isSqliteFile(String path) async {
    try {
      final f = File(path);
      if (!await f.exists()) return false;
      final bytes = await f.openRead(0, 16).first;
      if (bytes.length < 16) return false;
      const magic = 'SQLite format 3\x00';
      for (int i = 0; i < 16; i++) {
        if (bytes[i] != magic.codeUnitAt(i)) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Picks a backup file and restores it as the live database v2.
  Future<void> restoreBackup() async {
    if (_busy) return;
    _busy = true;
    try {
      // نفتح نافذة اختيار الملفات للمستخدم
      // استخدمنا FileType.any بدلاً من FileType.custom لتجنب قيود الحماية (Scoped Storage) في أندرويد 11 وما فوق
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any, // السماح باختيار أي ملف لتفادي بهتان الملفات في مدير الملفات
        dialogTitle: 'اختر ملف النسخة الاحتياطية',
      );
      // إذا قام المستخدم بإلغاء العملية ولم يقم باختيار ملف، نخرج من الدالة
      if (result == null || result.files.single.path == null) return;

      final pickedPath = result.files.single.path!;
      
      // التحقق الذكي: نقبل .db / .sqlite / .sqlite3، ولو ضاع الامتداد
      // عند المشاركة (Drive/Gmail/WhatsApp) نتحقق من ترويسة SQLite نفسها
      final lower = pickedPath.toLowerCase();
      final hasDbExt = lower.endsWith('.db') ||
          lower.endsWith('.sqlite') ||
          lower.endsWith('.sqlite3');
      if (!hasDbExt && !await _isSqliteFile(pickedPath)) {
        throw Exception('الملف المختار ليس نسخة احتياطية صالحة (.db)');
      }
      if (!await _isSqliteFile(pickedPath)) {
        throw Exception('الملف المختار تالف وليس قاعدة بيانات Terzy');
      }
      final dbHelper = DatabaseHelper.instance;

      // Close the live DB before replacing.
      final db = await dbHelper.database;
      await db.close();

      final src = File(pickedPath);
      final dest = File(await _dbPath());
      if (await src.exists()) {
        await src.copy(dest.path);
      } else {
        // Reopen the live DB before throwing so the app stays usable.
        await dbHelper.resetDatabase();
        throw Exception('الملف المختار غير موجود');
      }

      // Drop the cached database instance so the next `database` call
      // reopens the newly restored file from disk.
      await dbHelper.resetDatabase();
      
      // هنا نقوم بتهيئة قاعدة البيانات الجديدة في الذاكرة
      await dbHelper.database;

      // بعد نجاح الاستعادة، يجب إعادة تشغيل التطبيق (توجيهه لشاشة البداية)
      // لكي يتم إعادة بناء جميع المتحكمات (Controllers) وتحديث البيانات في الشاشات
      Get.offAll(() => const SplashView());

      // إشعار المستخدم بنجاح العملية
      Get.snackbar(
        'تم بنجاح', 
        'تم استعادة النسخة الاحتياطية بنجاح',
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } finally {
      _busy = false;
    }
  }

  /// Returns the last backup timestamp if any, as a formatted string.
  Future<String?> lastBackupTime() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastBackupKey);
    if (raw == null) return null;
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    return _formatDateTime(dt);
  }

  String _formatDateTime(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}/${two(dt.month)}/${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }
}
