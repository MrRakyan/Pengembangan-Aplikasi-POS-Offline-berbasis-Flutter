import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_sederhana/models/category.dart';
import 'package:kasir_sederhana/providers/category_provider.dart';

class CategoryTab extends StatefulWidget {
  const CategoryTab({super.key});

  @override
  State<CategoryTab> createState() => _CategoryTabState();
}

class _CategoryTabState extends State<CategoryTab> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();

  Category? _editing;

  void _openForm({Category? category}) {
    _editing = category;
    if (category != null) {
      _nameCtrl.text = category.name;
      _descCtrl.text = category.description ?? '';
    } else {
      _nameCtrl.clear();
      _descCtrl.clear();
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(category == null ? 'Tambah Kategori' : 'Edit Kategori'),
          content: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Kategori'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _descCtrl,
                    decoration: const InputDecoration(labelText: 'Deskripsi (Opsional)'),
                    maxLines: 3,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
            ElevatedButton(
              onPressed: _saveForm,
              child: Text(category == null ? 'Tambah' : 'Simpan'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<CategoryProvider>();
    final name = _nameCtrl.text.trim();
    final desc = _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim();

    try {
      if (_editing == null) {
        final c = Category(name: name, description: desc);
        await provider.addCategory(c);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kategori ditambahkan')));
      } else {
        final c = _editing!.copyWith(name: name, description: desc);
        await provider.updateCategory(c);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kategori diperbarui')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan kategori: $e')));
    } finally {
      _editing = null;
      _nameCtrl.clear();
      _descCtrl.clear();
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    }
  }

  Future<void> _confirmDelete(Category c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text('Hapus kategori "${c.name}" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await context.read<CategoryProvider>().deleteCategory(c.id!);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kategori dihapus')));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CategoryProvider>(
      builder: (context, prov, child) {
        if (prov.isLoading) return const Center(child: CircularProgressIndicator());
        final categories = prov.categories;

        return Scaffold(
          body: categories.isEmpty
              ? const Center(child: Text('Belum ada kategori. Tambahkan dengan tombol +'))
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final c = categories[index];
                    return Card(
                      child: ListTile(
                        title: Text('Nama: ${c.name}'),
                        subtitle: Text('Deskripsi: ${c.description ?? "-"}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.edit), onPressed: () => _openForm(category: c)),
                            IconButton(icon: const Icon(Icons.delete), onPressed: () => _confirmDelete(c)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _openForm(),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}
