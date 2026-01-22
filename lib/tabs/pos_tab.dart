// lib/tabs/pos_tab.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:kasir_sederhana/models/product.dart';
import 'package:kasir_sederhana/models/daily_transaction.dart';
import 'package:kasir_sederhana/models/category.dart';
import 'package:kasir_sederhana/providers/product_provider.dart';
import 'package:kasir_sederhana/providers/category_provider.dart';

/// Simple local CartItem model used only inside this tab
class CartItem {
  final String id; // product id as string
  final String name;
  final double price;
  int qty;
  double get subtotal => qty * price;

  CartItem({required this.id, required this.name, required this.price, this.qty = 1});
}

class POSTab extends StatefulWidget {
  final Future<void> Function(DailyTransaction) addTransaction;

  const POSTab({super.key, required this.addTransaction});

  @override
  State<POSTab> createState() => _POSTabState();
}

class _POSTabState extends State<POSTab> {
  List<CartItem> cart = [];
  double grandTotal = 0;
  int? categoryFilterId; // null = all, else specific category id
  String searchQuery = ''; // search query for product names

  void _calculateTotal() {
    grandTotal = cart.fold(0.0, (sum, item) => sum + item.subtotal);
  }

  // Add item to cart but check stock first
  void _addItemToCart(Product product) {
    // if product has no id (not saved to DB) -> warn
    if (product.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Produk belum tersimpan, edit produk terlebih dahulu.')));
      return;
    }

    // find current stock from provider (fresh)
    final provider = context.read<ProductProvider>();
    final freshProduct = provider.products.firstWhere((p) => p.id == product.id, orElse: () => product);

    if (freshProduct.stock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stok kosong.')));
      return;
    }

    final existingIndex = cart.indexWhere((c) => c.id == product.id.toString());
    if (existingIndex >= 0) {
      // check whether increment would exceed stock
      final newQty = cart[existingIndex].qty + 1;
      if (newQty > freshProduct.stock) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tidak cukup stok untuk menambah item.')));
        return;
      }
      setState(() {
        cart[existingIndex].qty = newQty;
        _calculateTotal();
      });
    } else {
      setState(() {
        cart.add(CartItem(id: product.id.toString(), name: product.name, price: product.price.toDouble()));
        _calculateTotal();
      });
    }
  }

  void _changeQty(int index, int delta) {
    final provider = context.read<ProductProvider>();
    final productId = int.tryParse(cart[index].id);
    if (productId == null) return;

    final prod = provider.products.firstWhere((p) => p.id == productId, orElse: () => Product(id: null, name: '', price: 0, stock: 0));
    if (prod.id == null) return;

    final newQty = cart[index].qty + delta;
    if (newQty <= 0) {
      setState(() {
        cart.removeAt(index);
        _calculateTotal();
      });
      return;
    }

    // check stock limit
    if (newQty > prod.stock) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stok tidak cukup.')));
      return;
    }

    setState(() {
      cart[index].qty = newQty;
      _calculateTotal();
    });
  }

  void _showPaymentModal() {
    if (cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Keranjang masih kosong!')));
      return;
    }

    double cashReceived = grandTotal;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setModalState) {
          final change = cashReceived - grandTotal;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            title: const Text('Pembayaran Transaksi'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Transaksi:', style: TextStyle(fontSize: 18)),
                  Text('Rp ${grandTotal.toStringAsFixed(0)}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF2563EB))),
                  const SizedBox(height: 12),
                  TextField(
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Uang Tunai Diterima (Rp)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      hintText: cashReceived.toStringAsFixed(0),
                    ),
                    onChanged: (value) {
                      setModalState(() {
                        cashReceived = double.tryParse(value) ?? 0.0;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: change >= 0 ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: change >= 0 ? const Color(0xFF34D399) : const Color(0xFFF87171)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Uang Kembalian:', style: TextStyle(fontSize: 16, color: change >= 0 ? const Color(0xFF065F46) : const Color(0xFFB91C1C))),
                        Text('Rp ${change.toStringAsFixed(0)}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: change >= 0 ? const Color(0xFF065F46) : const Color(0xFFB91C1C))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal', style: TextStyle(color: Colors.grey))),
              ElevatedButton(
                onPressed: (cashReceived < grandTotal) ? null : () => _completeTransaction(),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
                child: const Text('Selesaikan Transaksi', style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        });
      },
    );
  }

  /// Complete transaction:
  /// - check again stock availability for all items
  /// - reduce stock in DB (via ProductProvider.updateStock)
  /// - call addTransaction callback (to be handled in MainScreen)
  /// - clear cart and update UI
  Future<void> _completeTransaction() async {
    final provider = context.read<ProductProvider>();

    // 1) Validate stock for all items again (fresh data)
    for (final item in cart) {
      final prodId = int.tryParse(item.id);
      if (prodId == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Produk bermasalah (ID invalid).')));
        return;
      }
      final prod = provider.products.firstWhere((p) => p.id == prodId, orElse: () => Product(id: null, name: '', price: 0, stock: 0));
      if (prod.id == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Produk tidak ditemukan di database.')));
        return;
      }
      if (item.qty > prod.stock) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Stok ${prod.name} tidak mencukupi (tersisa ${prod.stock})')));
        return;
      }
    }

    // 2) Reduce stock for each item (sequentially)
    try {
      for (final item in cart) {
        final prodId = int.parse(item.id);
        final prod = provider.products.firstWhere((p) => p.id == prodId);
        final newStock = prod.stock - item.qty;
        // call provider.updateStock which should update DB + local list + notifyListeners
        await provider.updateStock(prodId, newStock);
      }
    } catch (e) {
      debugPrint('Error updating stock: $e');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal memperbarui stok. Transaksi dibatalkan.')));
      return;
    }

    // 3) Build and save transaction (your MainScreen will handle storing it in memory or DB)
    final transaction = DailyTransaction(
      id: '#T${DateTime.now().millisecondsSinceEpoch}',
      time: DateTime.now().toIso8601String(),
      amount: grandTotal,
      isSynced: false,
      items: cart.map((c) => {
        'productId': int.tryParse(c.id) ?? 0,
        'name': c.name,
        'price': c.price.toInt(),
        'qty': c.qty,
      }).toList(),
    );

    try {
      await widget.addTransaction(transaction);
    } catch (e) {
      debugPrint('Error adding transaction: $e');
      // Note: transaction add failed but stock already reduced; consider rollback strategy if needed.
    }

    // 4) clear cart & update UI
    setState(() {
      cart.clear();
      grandTotal = 0;
    });

    // close any open dialogs (payment dialog)
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaksi berhasil dan stok diperbarui.')));
  }

  // Build product catalog using ProductProvider and CategoryProvider
  Widget _buildProductCatalog() {
    return Consumer2<ProductProvider, CategoryProvider>(
      builder: (context, productProvider, categoryProvider, child) {
        if (productProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final allProducts = productProvider.products;
        if (allProducts.isEmpty) {
          return const Center(child: Text('Belum ada produk. Tambahkan produk di tab STOK.'));
        }

        // Filter products based on categoryFilterId and searchQuery
        var products = categoryFilterId == null
            ? allProducts
            : allProducts.where((p) => p.categoryId == categoryFilterId).toList();

        // Apply search filter if searchQuery is not empty
        if (searchQuery.isNotEmpty) {
          products = products.where((p) =>
              p.name.toLowerCase().contains(searchQuery.toLowerCase())).toList();
        }

        // Build filter bar
        final categories = categoryProvider.categories;
        final filterButtons = <Widget>[
          // "All" button
          FilterChip(
            label: const Text('All'),
            selected: categoryFilterId == null,
            onSelected: (selected) {
              setState(() {
                categoryFilterId = null;
              });
            },
            backgroundColor: Colors.grey[200],
            selectedColor: const Color(0xFF2563EB),
            checkmarkColor: Colors.white,
            labelStyle: TextStyle(
              color: categoryFilterId == null ? Colors.white : Colors.black,
            ),
          ),
        ];

        // Add category buttons
        for (final category in categories) {
          filterButtons.add(
            FilterChip(
              label: Text(category.name),
              selected: categoryFilterId == category.id,
              onSelected: (selected) {
                setState(() {
                  categoryFilterId = selected ? category.id : null;
                });
              },
              backgroundColor: Colors.grey[200],
              selectedColor: const Color(0xFF2563EB),
              checkmarkColor: Colors.white,
              labelStyle: TextStyle(
                color: categoryFilterId == category.id ? Colors.white : Colors.black,
              ),
            ),
          );
        }

        return Column(
          children: [
            // Search bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Cari produk...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              searchQuery = '';
                            });
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey[100],
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
            // Filter bar
            Container(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: filterButtons.map((button) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: button,
                  )).toList(),
                ),
              ),
            ),
            // Product grid
            Expanded(
              child: products.isEmpty
                  ? const Center(child: Text('Tidak ada produk dalam kategori ini.'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 250,
                        childAspectRatio: 0.85,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: products.length,
                      itemBuilder: (context, index) {
                        final p = products[index];
                        return Card(
                          elevation: 3,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: InkWell(
                            onTap: () => _addItemToCart(p),
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    height: 80,
                                    decoration: BoxDecoration(color: const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(12)),
                                    alignment: Alignment.center,
                                    child: p.imagePath != null && p.imagePath!.isNotEmpty
                                        ? Image.file(File(p.imagePath!), fit: BoxFit.cover, errorBuilder: (c, e, s) => Text(p.name.isNotEmpty ? p.name[0] : '?', style: const TextStyle(fontSize: 40)))
                                        : Text(p.name.isNotEmpty ? p.name[0] : '?', style: const TextStyle(fontSize: 40)),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), overflow: TextOverflow.ellipsis),
                                  Text('Stok: ${p.stock}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                  const Spacer(),
                                  Text('Rp ${p.price.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF10B981))),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCartAndCheckout() {
    return Column(
      children: [
        Expanded(
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Keranjang Belanja', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 10),
                Expanded(
                  child: cart.isEmpty
                      ? const Center(child: Text('Keranjang masih kosong.', style: TextStyle(color: Colors.grey)))
                      : ListView.builder(
                          itemCount: cart.length,
                          itemBuilder: (context, index) {
                            final item = cart[index];
                            return Container(
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(8)),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                        Text('@ Rp ${item.price.toStringAsFixed(0)}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      IconButton(icon: const Icon(Icons.remove_circle, color: Colors.red), onPressed: () => _changeQty(index, -1)),
                                      Text('${item.qty}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                      IconButton(icon: const Icon(Icons.add_circle, color: Color(0xFF2563EB)), onPressed: () => _changeQty(index, 1)),
                                    ],
                                  ),
                                  const SizedBox(width: 10),
                                  SizedBox(width: 90, child: Text('Rp ${item.subtotal.toStringAsFixed(0)}', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.bold))),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)], borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20))),
          child: Column(
            children: [
              _buildSummaryRow('Subtotal', grandTotal),
              _buildSummaryRow('Diskon (0%)', 0.0, isDiscount: true),
              const Divider(height: 20, thickness: 2),
              _buildSummaryRow('TOTAL BAYAR', grandTotal, isTotal: true),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: cart.isEmpty ? null : _showPaymentModal,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  child: const Text('PROSES BAYAR (Fungsi Offline)', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String label, double amount, {bool isDiscount = false, bool isTotal = false}) {
    String formattedAmount = 'Rp ${amount.toStringAsFixed(0)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: isTotal ? 20 : 16, fontWeight: isTotal ? FontWeight.bold : FontWeight.normal, color: isTotal ? const Color(0xFF2563EB) : Colors.grey[700])),
          Text(isDiscount ? '- $formattedAmount' : formattedAmount, style: TextStyle(fontSize: isTotal ? 20 : 16, fontWeight: FontWeight.bold, color: isDiscount ? Colors.red : (isTotal ? const Color(0xFF2563EB) : Colors.black))),
        ],
      ),
    );
  }

  // Responsive layout: left catalog, right cart (desktop) or stacked (mobile)
  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 800;

    if (isDesktop) {
      return Row(children: [Expanded(flex: 3, child: _buildProductCatalog()), Expanded(flex: 2, child: _buildCartAndCheckout())]);
    } else {
      return Column(children: [Expanded(child: _buildProductCatalog()), _buildMobileCartSummary(context)]);
    }
  }

  Widget _buildMobileCartSummary(BuildContext context) {
    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
          builder: (context) => DraggableScrollableSheet(expand: false, initialChildSize: 0.8, minChildSize: 0.5, maxChildSize: 0.95, builder: (_, controller) => _buildCartSheetContent(controller)),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Color(0xFF2563EB),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 10)],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${cart.length} Item di Keranjang', style: const TextStyle(color: Colors.white, fontSize: 16)),
            Text('Rp ${grandTotal.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const Icon(Icons.expand_less, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _buildCartSheetContent(ScrollController controller) {
    return Column(
      children: [
        Padding(padding: const EdgeInsets.all(16.0), child: Text('Keranjang Belanja', style: Theme.of(context).textTheme.headlineSmall)),
        Expanded(
          child: ListView.builder(
            controller: controller,
            itemCount: cart.length,
            itemBuilder: (context, index) {
              final item = cart[index];
              return Container(
                margin: const EdgeInsets.symmetric(vertical: 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text('@ Rp ${item.price.toStringAsFixed(0)}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(icon: const Icon(Icons.remove_circle, color: Colors.red), onPressed: () => _changeQty(index, -1)),
                        Text('${item.qty}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.add_circle, color: Color(0xFF2563EB)), onPressed: () => _changeQty(index, 1)),
                      ],
                    ),
                    const SizedBox(width: 10),
                    SizedBox(width: 90, child: Text('Rp ${item.subtotal.toStringAsFixed(0)}', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.bold))),
                  ],
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)]),
          child: Column(
            children: [
              _buildSummaryRow('TOTAL BAYAR', grandTotal, isTotal: true),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: cart.isEmpty ? null : _showPaymentModal,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  child: const Text('PROSES BAYAR', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
 