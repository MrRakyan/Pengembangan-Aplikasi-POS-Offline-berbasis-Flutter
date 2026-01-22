/// lib/providers/transaction_provider.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';

import 'package:kasir_sederhana/models/daily_transaction.dart';
import 'package:kasir_sederhana/database_helper.dart';

class TransactionProvider with ChangeNotifier {
  List<DailyTransaction> _transactions = [];
  bool _isLoading = false;

  List<DailyTransaction> get transactions => _transactions;
  bool get isLoading => _isLoading;

  Future<void> loadTransactions() async {
    _isLoading = true;
    notifyListeners();
    try {
      final rows = await DatabaseHelper.instance.getTransactions();
      _transactions = rows.map((r) => DailyTransaction.fromMap(r)).toList();
    } catch (e) {
      debugPrint('Error loadTransactions: $e');
      _transactions = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addTransaction(DailyTransaction tx) async {
    try {
      await DatabaseHelper.instance.insertTransaction(tx.toMap());
      _transactions.insert(0, tx);
      notifyListeners();
    } catch (e) {
      debugPrint('Error addTransaction: $e');
      rethrow;
    }
  }

  Future<void> deleteTransaction(String id) async {
    try {
      await DatabaseHelper.instance.deleteTransaction(id);
      _transactions.removeWhere((t) => t.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleteTransaction: $e');
      rethrow;
    }
  }

  /// Export simple CSV where each row represents a transaction.
  /// Columns: id,timestamp,total,items_json,is_synced
  Future<String> exportCsv({String? filename}) async {
    final List<List<String>> rows = [];
    rows.add(['id', 'timestamp', 'total', 'items_json', 'is_synced']);
    for (final t in _transactions) {
      final itemsJson = json.encode(t.items);
      rows.add([t.id, t.time, t.amount.toInt().toString(), itemsJson, t.isSynced ? '1' : '0']);
    }

    final csv = rows.map((r) => r.map((c) {
      final s = c.replaceAll('"', '""');
      return '"$s"';
    }).join(',')).join('\n');

    final dir = await getApplicationDocumentsDirectory();
    final name = filename ?? 'transactions_${DateTime.now().toIso8601String().replaceAll(':', '-')}.csv';
    final file = File('${dir.path}/$name');
    await file.writeAsString(csv);
    return file.path;
  }
}
