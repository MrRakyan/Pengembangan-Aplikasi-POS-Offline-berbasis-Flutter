// lib/tabs/stock_tab.dart
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import 'package:kasir_sederhana/models/product.dart';
import 'package:kasir_sederhana/providers/product_provider.dart';

// tambahan untuk kategori
import 'package:kasir_sederhana/models/category.dart';
import 'package:kasir_sederhana/providers/category_provider.dart';

class StockTab extends StatefulWidget {
  const StockTab({super.key});

  @override
  State<StockTab> createState() => _StockTabState();
}

class _StockTabState extends State<StockTab> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController();

  File? _pickedImage;
  bool _isSaving = false;

  // selected category id sementara (dipakai di dialog)
  int? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    // pastikan categories dimuat — jika provider sudah dimuat di main.dart, ini aman
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final catProv = context.read<CategoryProvider?>();
      if (catProv != null) {
        catProv.loadCategories();
      }
    });
  }

  // -----------------------
  // Image picking (mobile & desktop)
  // -----------------------
  Future<void> _pickImage() async {
    try {
      // Desktop / native (Windows, Linux, macOS) -> file_picker
      if (!kIsWeb) {
        try {
          if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
            final result = await FilePicker.platform.pickFiles(type: FileType.image);
            if (result != null && result.files.isNotEmpty && result.files.single.path != null) {
              setState(() {
                _pickedImage = File(result.files.single.path!);
              });
            }
            return;
          }
        } catch (e) {
          // Platform check might fail on some targets; continue to image_picker fallback
        }
      }

      // Mobile / fallback -> image_picker
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 85);
      if (picked != null) {
        setState(() {
          _pickedImage = File(picked.path);
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal memilih gambar.')));
    }
  }

  // -----------------------
  // Show dialog to add / edit product
  // -----------------------
  void _showProductDialog({Product? product}) {
    // If editing, prefill fields and preview image (if exists)
    if (product != null) {
      _nameController.text = product.name;
      _priceController.text = product.price.toString();
      _stockController.text = product.stock.toString();
      // prefill selected category id jika ada
      try {
        _selectedCategoryId = (product.categoryId is int) ? product.categoryId : (product.categoryId != null ? int.tryParse(product.categoryId.toString()) : null);
      } catch (_) {
        _selectedCategoryId = null;
      }

      if (product.imagePath != null && product.imagePath!.isNotEmpty) {
        // set preview image to existing image path (if file exists)
        final f = File(product.imagePath!);
        if (f.existsSync()) {
          _pickedImage = f;
        } else {
          _pickedImage = null;
        }
      } else {
        _pickedImage = null;
      }
    } else {
      _nameController.clear();
      _priceController.clear();
      _stockController.clear();
      _pickedImage = null;
      _selectedCategoryId = null;
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          // Use StatefulBuilder so dialog UI can update when picking image and changing dropdown
          builder: (context, setDialogState) {
            // local helper to pick image and update dialog state
            Future<void> pickAndUpdate() async {
              await _pickImage();
              setDialogState(() {}); // refresh dialog UI
            }

            // helper to update selected category inside dialog
            void _setSelectedCategory(int? v) {
              setDialogState(() {
                _selectedCategoryId = v;
              });
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text(product == null ? 'Tambah Produk' : 'Edit Produk'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // image preview / picker
                    GestureDetector(
                      onTap: pickAndUpdate,
                      child: _pickedImage != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(_pickedImage!, height: 120, width: 120, fit: BoxFit.cover),
                            )
                          : Container(
                              height: 120,
                              width: 120,
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.add_a_photo, size: 36, color: Colors.grey),
                                  SizedBox(height: 6),
                                  Text('Pilih Gambar', style: TextStyle(color: Colors.grey)),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),

                    // dropdown kategori (ambil dari CategoryProvider)
                    Consumer<CategoryProvider>(
                      builder: (context, catProv, _) {
                        final cats = catProv.categories;
                        final items = <DropdownMenuItem<int?>>[
                          const DropdownMenuItem<int?>(value: null, child: Text('— Tanpa Kategori —')),
                          ...cats.map((c) => DropdownMenuItem<int?>(value: c.id, child: Text(c.name)))
                        ];
                        return DropdownButtonFormField<int?>(
                          value: _selectedCategoryId,
                          decoration: const InputDecoration(labelText: 'Kategori (opsional)'),
                          items: items,
                          onChanged: (v) => _setSelectedCategory(v),
                        );
                      },
                    ),

                    const SizedBox(height: 8),
                    // input fields
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: 'Nama Produk'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _priceController,
                      decoration: const InputDecoration(labelText: 'Harga (Rp)'),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _stockController,
                      decoration: const InputDecoration(labelText: 'Stok'),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _isSaving
                      ? null
                      : () {
                          // reset temp image when cancel
                          _pickedImage = null;
                          Navigator.of(context).pop();
                        },
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : () async {
                          // basic validation
                          final name = _nameController.text.trim();
                          final priceDouble = double.tryParse(_priceController.text.trim()) ?? 0.0;
                          final price = priceDouble.toInt();
                          final stock = int.tryParse(_stockController.text.trim()) ?? 0;

                          if (name.isEmpty || price <= 0 || stock < 0) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Isi data produk dengan benar.')));
                            return;
                          }

                          setState(() => _isSaving = true);
                          try {
                            final provider = context.read<ProductProvider>();
                            if (product == null) {
                              // create product with optional categoryId
                              final newProduct = Product(
                                name: name,
                                price: price,
                                stock: stock,
                                // jika model Product mendukung categoryId, ini akan meng-setnya
                                // jika belum, tambahkan field categoryId ke model Product terlebih dahulu
                                categoryId: _selectedCategoryId,
                              );
                              await provider.addProduct(newProduct, imageFile: _pickedImage);
                            } else {
                              final updated = product.copyWith(
                                name: name,
                                price: price,
                                stock: stock,
                                // set category pada update juga
                                categoryId: _selectedCategoryId,
                              );
                              await provider.updateProduct(updated, newImageFile: _pickedImage);
                            }

                            // reset picked image after success
                            _pickedImage = null;
                            _selectedCategoryId = null;
                            Navigator.of(context).pop();
                          } catch (e) {
                            debugPrint('Error saving product: $e');
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal menyimpan produk.')));
                          } finally {
                            setState(() => _isSaving = false);
                          }
                        },
                  child: Text(product == null ? 'Tambah' : 'Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // -----------------------
  // Build UI list
  // -----------------------
  @override
  Widget build(BuildContext context) {
    return Consumer2<ProductProvider, CategoryProvider>(
      builder: (context, productProvider, categoryProvider, child) {
        final products = productProvider.products;
        final categories = categoryProvider.categories;
        return Scaffold(
          body: products.isEmpty
              ? const Center(child: Text('Belum ada produk. Tambahkan produk baru.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    // cari nama kategori jika ada
                    String? categoryName;
                    try {
                      final catId = product.categoryId;
                      if (catId != null) {
                        final found = categories.firstWhere((c) => c.id == catId, orElse: () => Category(id: null, name: '', description: null));
                        categoryName = (found.id != null && found.name.isNotEmpty) ? found.name : null;
                      }
                    } catch (_) {
                      categoryName = null;
                    }

                    final subtitleText = categoryName != null
                        ? 'Kategori: $categoryName\nStok: ${product.stock} | Harga: Rp ${product.price}'
                        : 'Stok: ${product.stock} | Harga: Rp ${product.price}';

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: product.imagePath != null && product.imagePath!.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(File(product.imagePath!), width: 56, height: 56, fit: BoxFit.cover, errorBuilder: (c, e, s) {
                                  return Container(width: 56, height: 56, color: Colors.grey[200], alignment: Alignment.center, child: Text(product.name[0]));
                                }),
                              )
                            : Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(8)),
                                alignment: Alignment.center,
                                child: Text(product.name.isNotEmpty ? product.name[0] : '?'),
                              ),
                        title: Text(product.name),
                        subtitle: Text(subtitleText),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => _showProductDialog(product: product),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () async {
                                if (product.id == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Produk belum tersimpan di database.')));
                                  return;
                                }
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (c) => AlertDialog(
                                    title: const Text('Hapus Produk'),
                                    content: const Text('Apakah Anda yakin ingin menghapus produk ini?'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Batal')),
                                      ElevatedButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Hapus')),
                                    ],
                                  ),
                                );
                                if (confirmed == true) {
                                  try {
                                    await context.read<ProductProvider>().deleteProduct(product.id!);
                                  } catch (e) {
                                    debugPrint('Error deleting product: $e');
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal menghapus produk.')));
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _showProductDialog(),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }
}
