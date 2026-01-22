// lib/models/daily_transaction.dart
import 'dart:convert';

class DailyTransaction {
  final String id; // contoh: '#T1634567890'
  final String time; // ISO string
  final double amount; // total (Rp)
  final bool isSynced;
  final List<Map<String, dynamic>> items; // [{productId:1, name:'A', price:10000, qty:2}, ...]

  DailyTransaction({
    required this.id,
    required this.time,
    required this.amount,
    required this.isSynced,
    required this.items,
  });

  factory DailyTransaction.fromMap(Map<String, dynamic> map) {
    final itemsJson = (map['items_json'] as String?) ?? '[]';
    List<Map<String, dynamic>> parsedItems = [];
    try {
      final decoded = json.decode(itemsJson);
      if (decoded is List) {
        parsedItems = List<Map<String, dynamic>>.from(decoded.map((e) => Map<String, dynamic>.from(e)));
      }
    } catch (_) {
      parsedItems = [];
    }

    return DailyTransaction(
      id: map['id'] as String,
      time: map['timestamp'] as String,
      amount: (map['total'] as num).toDouble(),
      isSynced: (map['is_synced'] as int) == 1,
      items: parsedItems,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': time,
      'total': amount.toInt(),
      'items_json': json.encode(items),
      'is_synced': isSynced ? 1 : 0,
    };
  }
}
