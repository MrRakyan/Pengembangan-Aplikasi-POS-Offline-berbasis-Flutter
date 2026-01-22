// lib/providers/supplier_provider.dart
import 'package:flutter/material.dart';
import 'package:kasir_sederhana/models/supplier.dart';
import 'package:kasir_sederhana/database_helper.dart';

class SupplierProvider with ChangeNotifier {
  List<Supplier> _suppliers = [];
  bool _isLoading = false;

  List<Supplier> get suppliers => _suppliers;
  bool get isLoading => _isLoading;

  Future<void> loadSuppliers() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = DatabaseHelper.instance;
      final List<Map<String, dynamic>> maps = await db.getSuppliers();
      _suppliers = maps.map((map) => Supplier.fromMap(map)).toList();
    } catch (e) {
      debugPrint("Error loading suppliers: $e");
      _suppliers = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addSupplier(Supplier supplier) async {
    try {
      final db = DatabaseHelper.instance;
      final id = await db.insertSupplier(supplier.toMap());
      _suppliers.insert(0, supplier.copyWith(id: id));
      notifyListeners();
    } catch (e) {
      debugPrint("Error adding supplier: $e");
      rethrow;
    }
  }

  Future<void> updateSupplier(Supplier supplier) async {
    try {
      final db = DatabaseHelper.instance;
      await db.updateSupplier(supplier.toMap());
      final idx = _suppliers.indexWhere((s) => s.id == supplier.id);
      if (idx != -1) {
        _suppliers[idx] = supplier;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error updating supplier: $e");
      rethrow;
    }
  }

  Future<void> deleteSupplier(int id) async {
    try {
      final db = DatabaseHelper.instance;
      await db.deleteSupplier(id);
      _suppliers.removeWhere((s) => s.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint("Error deleting supplier: $e");
      rethrow;
    }
  }
}
