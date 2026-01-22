// lib/models/supplier.dart
class Supplier {
  final int? id;
  final String name;
  final String? phone;
  final String? email;

  Supplier({
    this.id,
    required this.name,
    this.phone,
    this.email,
  });

  Supplier copyWith({
    int? id,
    String? name,
    String? phone,
    String? email,
  }) {
    return Supplier(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
    );
  }

  factory Supplier.fromMap(Map<String, dynamic> map) {
    return Supplier(
      id: map['id'] is int ? map['id'] as int : (map['id'] != null ? int.tryParse(map['id'].toString()) : null),
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String?,
      email: map['email'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    final m = <String, dynamic>{
      'name': name,
      'phone': phone,
      'email': email,
    };
    if (id != null) m['id'] = id;
    return m;
  }
}
