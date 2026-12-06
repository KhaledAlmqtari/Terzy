/// @file expense_model.dart
/// نموذج المصروف — تطبيق Terzy.
/// كيان المصروف مع طريقة الدفع والمستلم.
library;

/// مصروف واحد بتاريخ وطريقة دفع ومستلم اختياري.
class Expense {
  final int? id;
  final String type; // 'daily' or 'fixed'
  final String category;
  final double amount;
  final String paymentMethod;
  final String date;
  final String? notes;
  final String? recipient; // من أخذ المصروف / للشخص المسؤول

  Expense({
    this.id,
    required this.type,
    required this.category,
    required this.amount,
    this.paymentMethod = 'نقدي',
    required this.date,
    this.notes,
    this.recipient,
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'type': type,
        'category': category,
        'amount': amount,
        'payment_method': paymentMethod,
        'date': date,
        'notes': notes,
        'recipient': recipient,
      };

  static Expense fromJson(Map<String, Object?> json) => Expense(
        id: json['id'] as int?,
        type: json['type'] as String,
        category: json['category'] as String,
        amount: (json['amount'] as num).toDouble(),
        paymentMethod: (json['payment_method'] as String?) ?? 'نقدي',
        date: json['date'] as String,
        notes: json['notes'] as String?,
        recipient: json['recipient'] as String?,
      );
}
