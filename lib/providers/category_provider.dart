// lib/providers/category_provider.dart
import 'package:flutter/material.dart';
import '../models/category.dart';


import 'package:kasir_sederhana/database_helper.dart';

class CategoryProvider with ChangeNotifier {
  List<Category> _categories = [];
  bool _isLoading = false;

  List<Category> get categories => _categories;
  bool get isLoading => _isLoading;

  Future<void> loadCategories() async {
    _isLoading = true;
    notifyListeners();
    try {
      final rows = await DatabaseHelper.instance.getCategories();
      _categories = rows.map((r) => Category.fromMap(r)).toList();
    } catch (e) {
      debugPrint('Error loadCategories: $e');
      _categories = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addCategory(Category cat) async {
    final id = await DatabaseHelper.instance.insertCategory(cat.toMap());
    _categories.insert(0, cat.copyWith(id: id));
    notifyListeners();
  }

  Future<void> updateCategory(Category cat) async {
    await DatabaseHelper.instance.updateCategory(cat.toMap());
    final idx = _categories.indexWhere((c) => c.id == cat.id);
    if (idx != -1) {
      _categories[idx] = cat;
      notifyListeners();
    }
  }

  Future<void> deleteCategory(int id) async {
    await DatabaseHelper.instance.deleteCategory(id);
    _categories.removeWhere((c) => c.id == id);
    notifyListeners();
  }
}
