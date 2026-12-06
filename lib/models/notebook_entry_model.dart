/// @file notebook_entry_model.dart
/// نموذج قيد الدفتر — تطبيق Terzy.
/// قيود الدخل والمصاريف القديمة مع عناصرها.
library;

/// سطر قيد دفتر: نوع القطعة والتعديل والكمية والسعر.
class NotebookItem {
  final int? id;
  final int entryId;
  final String itemType;
  final String alterationType;
  final int quantity;
  final double price;

  NotebookItem({
    this.id,
    required this.entryId,
    required this.itemType,
    required this.alterationType,
    this.quantity = 1,
    required this.price,
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'entry_id': entryId,
        'item_type': itemType,
        'alteration_type': alterationType,
        'quantity': quantity,
        'price': price,
      };

  static NotebookItem fromJson(Map<String, Object?> json) => NotebookItem(
        id: json['id'] as int?,
        entryId: json['entry_id'] as int,
        itemType: json['item_type'] as String,
        alterationType: json['alteration_type'] as String,
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        price: (json['price'] as num).toDouble(),
      );

  double get lineTotal => price * quantity;
}

/// قيد دفتر ورقي: دخل فرد/محل أو مصروف مع مدفوع ومتبقي.
class NotebookEntry {
  final int? id;
  final String type; // 'individual_income', 'shop_income', 'expense'
  final String? customerName; // for income entries
  final String? phone;
  final String? shopName; // for shop income
  final String? category; // for expense entries
  final String? recipient; // for expense entries
  final double amount;
  final double paidAmount;
  final double remainingAmount;
  final String paymentMethod;
  final String date;
  final String? notes;
  final String createdAt;
  List<NotebookItem> items;

  NotebookEntry({
    this.id,
    required this.type,
    this.customerName,
    this.phone,
    this.shopName,
    this.category,
    this.recipient,
    required this.amount,
    this.paidAmount = 0,
    this.remainingAmount = 0,
    this.paymentMethod = 'نقدي',
    required this.date,
    this.notes,
    required this.createdAt,
    this.items = const [],
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'type': type,
        'customer_name': customerName,
        'phone': phone,
        'shop_name': shopName,
        'category': category,
        'recipient': recipient,
        'amount': amount,
        'paid_amount': paidAmount,
        'remaining_amount': remainingAmount,
        'payment_method': paymentMethod,
        'date': date,
        'notes': notes,
        'created_at': createdAt,
      };

  static NotebookEntry fromJson(Map<String, Object?> json) => NotebookEntry(
        id: json['id'] as int?,
        type: json['type'] as String,
        customerName: json['customer_name'] as String?,
        phone: json['phone'] as String?,
        shopName: json['shop_name'] as String?,
        category: json['category'] as String?,
        recipient: json['recipient'] as String?,
        amount: (json['amount'] as num).toDouble(),
        paidAmount: (json['paid_amount'] as num? ?? 0).toDouble(),
        remainingAmount: (json['remaining_amount'] as num? ?? 0).toDouble(),
        paymentMethod: (json['payment_method'] as String?) ?? 'نقدي',
        date: json['date'] as String,
        notes: json['notes'] as String?,
        createdAt: json['created_at'] as String,
      );

  String get typeAr {
    switch (type) {
      case 'individual_income': return 'دخل زبون خارجي';
      case 'shop_income': return 'دخل زبون محل';
      case 'expense': return 'مصروف سابق';
      default: return type;
    }
  }
}
