/// @file database_helper.dart
/// مساعد قاعدة البيانات — تطبيق Terzy.
/// إنشاء وترقية جداول SQLite وإدارة نسخة القاعدة Singleton.
library;

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

/// بوابة SQLite الوحيدة (Singleton) — إنشاء v7 وترقيات آمنة لأجهزة قديمة.
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('terzy_app.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, filePath);
return await openDatabase(path, version: 7, onCreate: _createDB, onUpgrade: _upgradeDB);
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    // Ensure notebook tables exist BEFORE any ALTER referencing them.
    // (Fix: devices upgrading from v4 or lower had notebook_items never created,
    //  causing a crash when saving notebook entries.)
    if (oldVersion < 5 || oldVersion < 7) {
      try {
        await db.execute('''CREATE TABLE IF NOT EXISTS notebook_entries (id INTEGER PRIMARY KEY AUTOINCREMENT, type TEXT NOT NULL, customer_name TEXT, phone TEXT, shop_name TEXT, category TEXT, recipient TEXT, amount REAL NOT NULL, payment_method TEXT NOT NULL DEFAULT 'نقدي', date TEXT NOT NULL, notes TEXT, created_at TEXT NOT NULL, paid_amount REAL DEFAULT 0, remaining_amount REAL DEFAULT 0)''');
      } catch (_) {}
      try {
        await db.execute('''CREATE TABLE IF NOT EXISTS notebook_items (id INTEGER PRIMARY KEY AUTOINCREMENT, entry_id INTEGER NOT NULL, item_type TEXT NOT NULL, alteration_type TEXT NOT NULL, quantity INTEGER DEFAULT 1, price REAL NOT NULL, FOREIGN KEY (entry_id) REFERENCES notebook_entries (id) ON DELETE CASCADE)''');
      } catch (_) {}
      // Ensure paid_amount / remaining_amount columns exist regardless of table creation path
      try { await db.execute('ALTER TABLE notebook_entries ADD COLUMN paid_amount REAL DEFAULT 0'); } catch (_) {}
      try { await db.execute('ALTER TABLE notebook_entries ADD COLUMN remaining_amount REAL DEFAULT 0'); } catch (_) {}
    }
    if (oldVersion < 2) {
      try { await db.execute('ALTER TABLE expenses ADD COLUMN payment_method TEXT DEFAULT "نقدي"'); } catch (_) {}
      try { await db.execute('ALTER TABLE payments ADD COLUMN payment_method TEXT DEFAULT "نقدي"'); } catch (_) {}
      try { await db.execute('ALTER TABLE orders ADD COLUMN specific_payment_method TEXT DEFAULT "نقدي"'); } catch (_) {}
    }
    if (oldVersion < 3) {
      try { await db.execute('ALTER TABLE expenses ADD COLUMN recipient TEXT'); } catch (_) {}
    }
    if (oldVersion < 4) {
      try { await db.execute('ALTER TABLE order_items ADD COLUMN quantity INTEGER DEFAULT 1'); } catch (_) {}
    }
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''CREATE TABLE users (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, pin TEXT NOT NULL, role TEXT DEFAULT 'admin')''');
    await db.execute('''CREATE TABLE customers (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, phone TEXT NOT NULL, type TEXT NOT NULL, shop_name TEXT, credit_limit REAL DEFAULT 0, notes TEXT, created_at TEXT NOT NULL)''');
    await db.execute('''CREATE TABLE orders (id INTEGER PRIMARY KEY AUTOINCREMENT, order_number TEXT NOT NULL, customer_id INTEGER NOT NULL, receive_date TEXT NOT NULL, delivery_date TEXT NOT NULL, status TEXT NOT NULL, payment_type TEXT NOT NULL, specific_payment_method TEXT DEFAULT 'نقدي', total_amount REAL NOT NULL, discount REAL DEFAULT 0, net_amount REAL NOT NULL, paid_amount REAL DEFAULT 0, remaining_amount REAL DEFAULT 0, notes TEXT, created_at TEXT NOT NULL, FOREIGN KEY (customer_id) REFERENCES customers (id) ON DELETE CASCADE)''');
    await db.execute('''CREATE TABLE order_items (id INTEGER PRIMARY KEY AUTOINCREMENT, order_id INTEGER NOT NULL, item_type TEXT NOT NULL, measurements TEXT, alteration_type TEXT NOT NULL, price REAL NOT NULL, quantity INTEGER DEFAULT 1, notes TEXT, FOREIGN KEY (order_id) REFERENCES orders (id) ON DELETE CASCADE)''');
    await db.execute('''CREATE TABLE payments (id INTEGER PRIMARY KEY AUTOINCREMENT, customer_id INTEGER NOT NULL, order_id INTEGER, amount REAL NOT NULL, payment_method TEXT NOT NULL DEFAULT 'نقدي', date TEXT NOT NULL, FOREIGN KEY (customer_id) REFERENCES customers (id) ON DELETE CASCADE, FOREIGN KEY (order_id) REFERENCES orders (id) ON DELETE CASCADE)''');
await db.execute('''CREATE TABLE expenses (id INTEGER PRIMARY KEY AUTOINCREMENT, type TEXT NOT NULL, category TEXT NOT NULL, amount REAL NOT NULL, payment_method TEXT NOT NULL DEFAULT 'نقدي', date TEXT NOT NULL, notes TEXT, recipient TEXT)''');
await db.execute('''CREATE TABLE notebook_entries (id INTEGER PRIMARY KEY AUTOINCREMENT, type TEXT NOT NULL, customer_name TEXT, phone TEXT, shop_name TEXT, category TEXT, recipient TEXT, amount REAL NOT NULL, payment_method TEXT NOT NULL DEFAULT 'نقدي', date TEXT NOT NULL, notes TEXT, created_at TEXT NOT NULL, paid_amount REAL DEFAULT 0, remaining_amount REAL DEFAULT 0)''');
    await db.execute('''CREATE TABLE notebook_items (id INTEGER PRIMARY KEY AUTOINCREMENT, entry_id INTEGER NOT NULL, item_type TEXT NOT NULL, alteration_type TEXT NOT NULL, quantity INTEGER DEFAULT 1, price REAL NOT NULL, FOREIGN KEY (entry_id) REFERENCES notebook_entries (id) ON DELETE CASCADE)''');
  }

Future<void> close() async => (await instance.database).close();

  /// Resets the cached database instance so the next call to [database]
  /// reopens the file from disk. Used after restoring a backup.
  Future<void> resetDatabase() async {
    if (_database != null) {
      try { await _database!.close(); } catch (_) {}
      _database = null;
    }
  }
}
