// lib/tabs/reports_tab.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/daily_transaction.dart';
import '../providers/transaction_provider.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({Key? key}) : super(key: key);

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  bool _isExporting = false;

  String _formatRp(num n) {
    final r = n.toInt();
    // simple thousands separator with dot
    final s = r.toString();
    final reg = RegExp(r'(\d{1,3})(?=(\d{3})+$)');
    return 'Rp ' + s.replaceAllMapped(reg, (m) => '${m[1]}.');
  }

  Future<void> _confirmAndDelete(BuildContext context, String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text('Hapus transaksi #$id ?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Hapus')),
        ],
      ),
    );

    if (confirmed != true) return;

    final prov = context.read<TransactionProvider>();
    try {
      await prov.deleteTransaction(id);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaksi dihapus')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
    }
  }

  Widget _buildItem(BuildContext context, DailyTransaction t) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.receipt_long)),
        title: Text('#${t.id}'),
        subtitle: Text(t.time),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_formatRp(t.amount), style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
              tooltip: 'Hapus transaksi',
              onPressed: () => _confirmAndDelete(context, t.id),
            ),
          ],
        ),
        onTap: () => _showTransactionDetail(context, t),
      ),
    );
  }

  void _showTransactionDetail(BuildContext context, DailyTransaction tx) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Detail ${tx.id}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Waktu: ${tx.time}', style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 8),
                Text('Total: ${_formatRp(tx.amount)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                const Align(alignment: Alignment.centerLeft, child: Text('Items:', style: TextStyle(fontWeight: FontWeight.bold))),
                const SizedBox(height: 8),
                ...tx.items.map((it) {
                  final price = (it['price'] is num) ? (it['price'] as num).toInt() : int.tryParse(it['price'].toString()) ?? 0;
                  final qty = (it['qty'] is num) ? (it['qty'] as num).toInt() : int.tryParse(it['qty'].toString()) ?? 0;
                  return ListTile(
                    dense: true,
                    title: Text(it['name'] ?? ''),
                    subtitle: Text('${_formatRp(price)} x $qty'),
                    trailing: Text(_formatRp(price * qty)),
                  );
                }).toList(),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Tutup'))
          ],
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    // load transactions once after build if needed
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        context.read<TransactionProvider>().loadTransactions();
      } catch (_) {
        // ignore if provider unavailable
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, prov, child) {
        if (prov.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final txs = prov.transactions;
        if (txs.isEmpty) {
          return const Center(child: Text('Belum ada transaksi.'));
        }

        return Scaffold(
          body: ListView.builder(
            padding: const EdgeInsets.only(bottom: 120, top: 12),
            itemCount: txs.length,
            itemBuilder: (context, index) => _buildItem(context, txs[index]),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _isExporting
                ? null
                : () async {
                    setState(() => _isExporting = true);
                    try {
                      final path = await prov.exportCsv();
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('CSV disimpan: $path')));
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal export CSV: $e')));
                    } finally {
                      setState(() => _isExporting = false);
                    }
                  },
            icon: const Icon(Icons.file_download),
            label: _isExporting ? const Text('Exporting...') : const Text('Export CSV'),
          ),
        );
      },
    );
  }
}
