// lib/models/product.dart

class Product {
  final int? id;
  final String name;
  final int price;
  final int stock;
  final String? imagePath;

  // baru: relasi ke kategori (nullable)
  final int? categoryId;

  Product({
    this.id,
    required this.name,
    required this.price,
    required this.stock,
    this.imagePath,
    this.categoryId,
  });

  Product copyWith({
    int? id,
    String? name,
    int? price,
    int? stock,
    String? imagePath,
    int? categoryId,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      imagePath: imagePath ?? this.imagePath,
      categoryId: categoryId ?? this.categoryId,
    );
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] is int ? map['id'] as int : (map['id'] != null ? int.tryParse(map['id'].toString()) : null),
      name: map['name'] as String? ?? '',
      price: (map['price'] as num?)?.toInt() ?? 0,
      stock: (map['stock'] as num?)?.toInt() ?? 0,
      imagePath: map['image_path'] as String?,
      categoryId: map.containsKey('category_id')
          ? (map['category_id'] is int ? map['category_id'] as int : (map['category_id'] != null ? int.tryParse(map['category_id'].toString()) : null))
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    final m = <String, dynamic>{
      'name': name,
      'price': price,
      'stock': stock,
      'image_path': imagePath,
      'category_id': categoryId,
    };
    if (id != null) m['id'] = id;
    return m;
  }
}
