/// @file customer_model.dart
/// نموذج الزبون — تطبيق Terzy.
/// كيان الزبون (فرد/محل) مع التحويل من/إلى قاعدة البيانات.
library;

/// زبون فرد او محل؛ displayName يفصل اسم المحل عند توفره.
class Customer {
  final int? id;
  final String name;
  final String phone;
  final String type; // 'individual' or 'shop'
  final String? shopName;
  final double? creditLimit;
  final String? notes;
  final String createdAt;
  
  Customer({
    this.id,
    required this.name,
    required this.phone,
    required this.type,
    this.shopName,
    this.creditLimit,
    this.notes,
    required this.createdAt,
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'type': type,
        'shop_name': shopName,
        'credit_limit': creditLimit,
        'notes': notes,
        'created_at': createdAt,
      };

  static Customer fromJson(Map<String, Object?> json) => Customer(
        id: json['id'] as int?,
        name: json['name'] as String,
        phone: json['phone'] as String,
        type: json['type'] as String,
        shopName: json['shop_name'] as String?,
        creditLimit: json['credit_limit'] as double?,
        notes: json['notes'] as String?,
        createdAt: json['created_at'] as String,
      );

  String get displayName => (type == 'shop' && shopName != null && shopName!.isNotEmpty) ? shopName! : name;
  String get typeAr => type == 'shop' ? 'محل' : 'فرد';
}
