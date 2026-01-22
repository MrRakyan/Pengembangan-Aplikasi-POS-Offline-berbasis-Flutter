// lib/utils/database_helper.dart
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final _databaseName = "kasir_v2.db";
  static final _databaseVersion = 4;

  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String dbPath = await getDatabasesPath();
    String path = join(dbPath, _databaseName);

    try {
      final dir = Directory(dirname(path));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
    } catch (e) {
      debugPrint('Warning creating DB dir: $e');
    }

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onCreate(Database db, int version) async {
    // users
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL,
        password TEXT NOT NULL
      )
    ''');
    await db.insert('users', {'username': 'admin', 'password': 'admin123'});

    // products
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price INTEGER NOT NULL,
        stock INTEGER NOT NULL,
        image_path TEXT,
        category_id INTEGER
      )
    ''');

    // suppliers
    await db.execute('''
      CREATE TABLE suppliers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        email TEXT
      )
    ''');

    // categories
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT
      )
    ''');

    // transactions
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        timestamp TEXT NOT NULL,
        total INTEGER NOT NULL,
        items_json TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  FutureOr<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    try {
      if (oldVersion < 2) {
        // add transactions table when upgrading from v1 to v2
        await db.execute('''
          CREATE TABLE IF NOT EXISTS transactions (
            id TEXT PRIMARY KEY,
            timestamp TEXT NOT NULL,
            total INTEGER NOT NULL,
            items_json TEXT NOT NULL,
            is_synced INTEGER NOT NULL DEFAULT 0
          )
        ''');
      }

      // ensure suppliers table exists
      final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='suppliers';");
      if (tables.isEmpty) {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS suppliers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            phone TEXT,
            email TEXT
          )
        ''');
      }

      // ensure products has image_path column
      final res = await db.rawQuery("PRAGMA table_info(products);");
      final hasImagePath = res.any((col) {
        final name = col['name'];
        return name is String && name == 'image_path';
      });
      if (!hasImagePath) {
        await db.execute('ALTER TABLE products ADD COLUMN image_path TEXT;');
      }

      if (oldVersion < 3) {
        // add categories table
        await db.execute('''
          CREATE TABLE IF NOT EXISTS categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            description TEXT
          )
        ''');

        // add category_id column to products
        final hasCategoryId = res.any((col) {
          final name = col['name'];
          return name is String && name == 'category_id';
        });
        if (!hasCategoryId) {
          await db.execute('ALTER TABLE products ADD COLUMN category_id INTEGER;');
        }
      }

      // ensure categories table exists (for databases created with version 3 without categories)
      final categoryTables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='categories';");
      if (categoryTables.isEmpty) {
        await db.execute('''
          CREATE TABLE categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            description TEXT
          )
        ''');
      }
    } catch (e) {
      debugPrint('Database upgrade error: $e');
    }
  }

  // -----------------------
  // Users
  // -----------------------
  Future<bool> checkUser(String username, String password) async {
    final db = await instance.database;
    var res = await db.query('users', where: 'username = ? AND password = ?', whereArgs: [username, password]);
    return res.isNotEmpty;
  }

  // -----------------------
  // Products CRUD (keberadaan sudah kamu punya)
  // -----------------------
  Future<int> insertProduct(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('products', row);
  }

  Future<List<Map<String, dynamic>>> getProducts() async {
    final db = await instance.database;
    return await db.query('products', orderBy: 'id DESC');
  }

  Future<int> updateProduct(Map<String, dynamic> row) async {
    final db = await instance.database;
    final idValue = row['id'];
    final id = idValue is int ? idValue : int.tryParse(idValue.toString());
    return await db.update('products', row, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteProduct(int id) async {
    final db = await instance.database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  // -----------------------
  // Suppliers CRUD (baru — wajib)
  // -----------------------
  Future<int> insertSupplier(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('suppliers', row);
  }

  Future<List<Map<String, dynamic>>> getSuppliers() async {
    final db = await instance.database;
    return await db.query('suppliers', orderBy: 'id DESC');
  }

  Future<int> updateSupplier(Map<String, dynamic> row) async {
    final db = await instance.database;
    final idValue = row['id'];
    final id = idValue is int ? idValue : int.tryParse(idValue.toString());
    return await db.update('suppliers', row, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteSupplier(int id) async {
    final db = await instance.database;
    return await db.delete('suppliers', where: 'id = ?', whereArgs: [id]);
  }

  // -----------------------
  // Transactions CRUD (sudah ada sebelumnya)
  // -----------------------
  Future<int> insertTransaction(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('transactions', row, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getTransactions({String orderBy = 'timestamp DESC'}) async {
    final db = await instance.database;
    return await db.query('transactions', orderBy: orderBy);
  }

  Future<int> deleteTransaction(String id) async {
    final db = await instance.database;
    return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // -----------------------
  // Categories CRUD
  // -----------------------
  Future<int> insertCategory(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('categories', row);
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final db = await instance.database;
    return await db.query('categories', orderBy: 'id DESC');
  }

  Future<int> updateCategory(Map<String, dynamic> row) async {
    final db = await instance.database;
    final idValue = row['id'];
    final id = idValue is int ? idValue : int.tryParse(idValue.toString());
    return await db.update('categories', row, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteCategory(int id) async {
    final db = await instance.database;
    return await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}
