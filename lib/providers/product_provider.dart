// lib/providers/product_provider.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'package:kasir_sederhana/models/product.dart';
import 'package:kasir_sederhana/database_helper.dart';

class ProductProvider with ChangeNotifier {
  List<Product> _products = [];
  bool _isLoading = false;

  List<Product> get products => _products;
  bool get isLoading => _isLoading;

  Future<void> loadProducts() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = DatabaseHelper.instance;
      final List<Map<String, dynamic>> maps = await db.getProducts();
      _products = maps.map((map) => Product.fromMap(map)).toList();
    } catch (e) {
      debugPrint("Error loading products: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------
  // SAVE IMAGE TO APP FOLDER
  // ---------------------------
  Future<String?> _saveImage(File file) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory(p.join(dir.path, "product_images"));

      if (!await folder.exists()) {
        await folder.create(recursive: true);
      }

      final fileName =
          "${DateTime.now().millisecondsSinceEpoch}${p.extension(file.path)}";

      final savedFile = await file.copy(p.join(folder.path, fileName));
      return savedFile.path;
    } catch (e) {
      debugPrint("Error saving image: $e");
      return null;
    }
  }

  // ---------------------------
  // ADD PRODUCT
  // ---------------------------
  Future<void> addProduct(Product product, {File? imageFile}) async {
    try {
      String? finalImagePath;

      if (imageFile != null) {
        finalImagePath = await _saveImage(imageFile);
      }

      final newProduct = product.copyWith(imagePath: finalImagePath);
      final db = DatabaseHelper.instance;

      final id = await db.insertProduct(newProduct.toMap());

      _products.insert(
        0,
        newProduct.copyWith(id: id),
      );

      notifyListeners();
    } catch (e) {
      debugPrint("Error adding product: $e");
    }
  }

  // ---------------------------
  // UPDATE PRODUCT
  // ---------------------------
  Future<void> updateProduct(Product product, {File? newImageFile}) async {
    try {
      String? finalImage = product.imagePath;

      // Replace image if new one is provided
      if (newImageFile != null) {
        finalImage = await _saveImage(newImageFile);

        // Delete old image
        if (product.imagePath != null) {
          final oldFile = File(product.imagePath!);
          if (await oldFile.exists()) {
            await oldFile.delete();
          }
        }
      }

      final updated = product.copyWith(imagePath: finalImage);

      final db = DatabaseHelper.instance;
      await db.updateProduct(updated.toMap());

      final idx = _products.indexWhere((p) => p.id == updated.id);
      if (idx != -1) {
        _products[idx] = updated;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error updating product: $e");
    }
  }

  // ---------------------------
  // DELETE PRODUCT
  // ---------------------------
  Future<void> deleteProduct(int id) async {
    try {
      final product = _products.firstWhere((p) => p.id == id);

      final db = DatabaseHelper.instance;
      await db.deleteProduct(id);

      // Delete local image file
      if (product.imagePath != null) {
        final f = File(product.imagePath!);
        if (await f.exists()) await f.delete();
      }

      _products.removeWhere((p) => p.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint("Error deleting product: $e");
    }
  }

  // ---------------------------
  // UPDATE STOCK
  // ---------------------------
  Future<void> updateStock(int productId, int newStock) async {
    try {
      final p = _products.firstWhere((e) => e.id == productId);

      final updated = p.copyWith(stock: newStock);

      final db = DatabaseHelper.instance;
      await db.updateProduct(updated.toMap());

      final idx = _products.indexWhere((e) => e.id == productId);
      if (idx != -1) {
        _products[idx] = updated;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error updating stock: $e");
    }
  }
}
