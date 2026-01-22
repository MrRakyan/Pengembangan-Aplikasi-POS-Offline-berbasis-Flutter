// lib/main.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'login_page.dart';
import 'providers/product_provider.dart';
import 'providers/transaction_provider.dart'; // <-- baru
import 'providers/supplier_provider.dart'; // <-- baru
import 'providers/category_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProductProvider()..loadProducts()),
        ChangeNotifierProvider(create: (_) => TransactionProvider()..loadTransactions()), // <-- baru
        ChangeNotifierProvider(create: (_) => SupplierProvider()..loadSuppliers()), // <-- baru
        ChangeNotifierProvider(create: (_) => CategoryProvider()..loadCategories()),
      ],
      child: MaterialApp(
        title: 'Aplikasi POST Offline',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        ),
        home: const LoginPage(),
      ),
    );
  }
}
