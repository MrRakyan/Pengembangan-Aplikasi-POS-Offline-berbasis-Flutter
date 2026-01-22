// lib/tabs/supplier_tab.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kasir_sederhana/models/supplier.dart';
import 'package:kasir_sederhana/providers/supplier_provider.dart';

class SupplierTab extends StatefulWidget {
  const SupplierTab({super.key});

  @override
  State<SupplierTab> createState() => _SupplierTabState();
}

class _SupplierTabState extends State<SupplierTab> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();

  Supplier? _editing;

  void _openForm({Supplier? supplier}) {
    _editing = supplier;
    if (supplier != null) {
      _nameCtrl.text = supplier.name;
      _phoneCtrl.text = supplier.phone ?? '';
      _emailCtrl.text = supplier.email ?? '';
    } else {
      _nameCtrl.clear();
      _phoneCtrl.clear();
      _emailCtrl.clear();
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(supplier == null ? 'Tambah Supplier' : 'Edit Supplier'),
          content: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _phoneCtrl,
                    decoration: const InputDecoration(labelText: 'Telepon'),
                    keyboardType: TextInputType.phone,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null; // optional
                      if (v.trim().length < 6) return 'Nomor telepon terlalu pendek';
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _emailCtrl,
                    decoration: const InputDecoration(labelText: 'Email'),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null; // optional
                      final emailRegex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$');
                      if (!emailRegex.hasMatch(v.trim())) return 'Format email tidak valid';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
            ElevatedButton(
              onPressed: _saveForm,
              child: Text(supplier == null ? 'Tambah' : 'Simpan'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<SupplierProvider>();
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim();
    final email = _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim();

    try {
      if (_editing == null) {
        final s = Supplier(name: name, phone: phone, email: email);
        await provider.addSupplier(s);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Supplier ditambahkan')));
      } else {
        final s = _editing!.copyWith(name: name, phone: phone, email: email);
        await provider.updateSupplier(s);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Supplier diperbarui')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan supplier: $e')));
    } finally {
      _editing = null;
      _nameCtrl.clear();
      _phoneCtrl.clear();
      _emailCtrl.clear();
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    }
  }

  Future<void> _confirmDelete(Supplier s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text('Hapus supplier "${s.name}" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await context.read<SupplierProvider>().deleteSupplier(s.id!);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Supplier dihapus')));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SupplierProvider>(
      builder: (context, prov, child) {
        if (prov.isLoading) return const Center(child: CircularProgressIndicator());
        final suppliers = prov.suppliers;

        return Scaffold(
          body: suppliers.isEmpty
              ? const Center(child: Text('Belum ada supplier. Tambahkan dengan tombol +'))
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: suppliers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final s = suppliers[index];
                    return Card(
                      child: ListTile(
                        title: Text('Nama: ${s.name}'),
                        subtitle: Text('Telephone: ${s.phone ?? "-"}\nEmail: ${s.email ?? "-"}'),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.edit), onPressed: () => _openForm(supplier: s)),
                            IconButton(icon: const Icon(Icons.delete), onPressed: () => _confirmDelete(s)),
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
