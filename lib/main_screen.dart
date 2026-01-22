// lib/utils/main_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../tabs/pos_tab.dart';
import '../tabs/stock_tab.dart';
import '../tabs/reports_tab.dart';
import '../tabs/supplier_tab.dart';
import '../tabs/category_tab.dart';
import '../models/daily_transaction.dart';
import '../providers/product_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/supplier_provider.dart';
import '../providers/category_provider.dart'; // keep try-catch when using
import '../login_page.dart';

// colors
const Color primaryBlue = Color(0xFF2563EB);
const Color secondaryGreen = Color(0xFF10B981);

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  bool _isDataLoaded = false;

  List<DailyTransaction> _transactionList = [];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await Future.delayed(const Duration(seconds: 1));

    try {
      await context.read<ProductProvider>().loadProducts();
    } catch (e) {
      debugPrint('Warning: failed to load products: $e');
    }

    try {
      final txProv = context.read<TransactionProvider>();
      await txProv.loadTransactions();
      _transactionList = List<DailyTransaction>.from(txProv.transactions);
    } catch (e) {
      debugPrint('Warning: failed to load transactions: $e');
      _transactionList = [];
    }

    try {
      await context.read<SupplierProvider>().loadSuppliers();
    } catch (e) {
      debugPrint('Warning: SupplierProvider not available or failed to load: $e');
    }

    try {
      await context.read<CategoryProvider>().loadCategories();
    } catch (e) {
      debugPrint('Warning: CategoryProvider not available or failed to load: $e');
    }

    setState(() {
      _isDataLoaded = true;
    });
  }

  Future<void> _updateStockList(List<dynamic> newStockList) async {
    await Future.delayed(const Duration(milliseconds: 100));
  }

  Future<void> _addTransaction(DailyTransaction transaction) async {
    try {
      await context.read<TransactionProvider>().addTransaction(transaction);
    } catch (e) {
      debugPrint('Failed to save transaction to DB: $e');
    }

    setState(() {
      _transactionList.insert(0, transaction);
      _selectedIndex = 4; // switch to laporan
    });
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Konfirmasi Logout'),
          content: const Text('Apakah Anda yakin ingin keluar dari sesi kasir?'),
          actions: <Widget>[
            TextButton(child: const Text('Batal', style: TextStyle(color: Colors.grey)), onPressed: () => Navigator.of(context).pop()),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                  (Route<dynamic> route) => false,
                );
              },
              child: const Text('Logout', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  List<Widget> get _widgetOptions {
    // 0=POS,1=STOK,2=KATEGORI,3=SUPPLIER,4=LAPORAN
    return [
      POSTab(addTransaction: _addTransaction),
      const StockTab(),
      const CategoryTab(),
      const SupplierTab(),
      const ReportsTab(), // <-- use provider directly (no transactions param)
    ];
  }

  Widget _buildTabButton(int index, String title, IconData icon) {
    bool isActive = _selectedIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: TextButton.icon(
        icon: Icon(icon, color: isActive ? Colors.white : Colors.grey[700]),
        label: Text(title, style: TextStyle(color: isActive ? Colors.white : Colors.grey[700], fontWeight: FontWeight.bold)),
        onPressed: () => _onItemTapped(index),
        style: TextButton.styleFrom(
          backgroundColor: isActive ? primaryBlue : Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          elevation: isActive ? 4 : 0,
          shadowColor: primaryBlue.withOpacity(0.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isDataLoaded) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: primaryBlue),
              SizedBox(height: 16),
              Text('Memuat data lokal...', style: TextStyle(color: primaryBlue)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 1,
        title: const Text('Nugraha Petshop', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        actions: [
          Row(
            children: [
              _buildTabButton(0, 'POS', Icons.point_of_sale_rounded),
              _buildTabButton(1, 'STOK', Icons.inventory),
              _buildTabButton(2, 'KATEGORI', Icons.label_rounded),
              _buildTabButton(3, 'SUPPLIER', Icons.business),
              _buildTabButton(4, 'LAPORAN', Icons.assessment),
            ],
          ),
          IconButton(icon: const Icon(Icons.logout, color: Colors.red), onPressed: _handleLogout),
          const SizedBox(width: 10),
        ],
      ),
      body: _widgetOptions.elementAt(_selectedIndex),
    );
  }
}
