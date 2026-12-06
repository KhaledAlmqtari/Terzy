/// @file order_model.dart
/// نموذج الطلب — تطبيق Terzy.
/// كيان الطلب وعناصره والحالة والدفع والمبالغ.
library;

/// سطر داخل الطلب: نوع القطعة ونوع التعديل والسعر والكمية.
class OrderItem {
  final int? id;
  final int orderId;
  final String itemType;
  final String? measurements;
  final String alterationType;
  final double price;
  final int quantity;
  final String? notes;

  OrderItem({
    this.id,
    required this.orderId,
    required this.itemType,
    this.measurements,
    required this.alterationType,
    required this.price,
    this.quantity = 1,
    this.notes,
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'order_id': orderId,
        'item_type': itemType,
        'measurements': measurements,
        'alteration_type': alterationType,
        'price': price,
        'quantity': quantity,
        'notes': notes,
      };

  static OrderItem fromJson(Map<String, Object?> json) => OrderItem(
        id: json['id'] as int?,
        orderId: json['order_id'] as int,
        itemType: json['item_type'] as String,
        measurements: json['measurements'] as String?,
        alterationType: json['alteration_type'] as String,
        price: (json['price'] as num).toDouble(),
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        notes: json['notes'] as String?,
      );
}

/// طلب خياطة: مبالغ (إجمالي/خصم/صافي/مدفوع/متبقي) وحالة ودفع.
class Order {
  final int? id;
  final String orderNumber;
  final int? customerId; // nullable - customer is optional
  final String? customerName;
  final String receiveDate;
  final String deliveryDate;
  String status;
  final String paymentType; // 'cash', 'credit'
  final String specificPaymentMethod; // نقدي، محفظة جيب، إلخ
  final double totalAmount;
  final double discount;
  final double netAmount;
  double paidAmount;
  double remainingAmount;
  final String? notes;
  final String createdAt;
  List<OrderItem> items;

  Order({
    this.id,
    required this.orderNumber,
    this.customerId,
    this.customerName,
    required this.receiveDate,
    required this.deliveryDate,
    required this.status,
    required this.paymentType,
    this.specificPaymentMethod = 'نقدي',
    required this.totalAmount,
    this.discount = 0,
    required this.netAmount,
    this.paidAmount = 0,
    this.remainingAmount = 0,
    this.notes,
    required this.createdAt,
    this.items = const [],
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'order_number': orderNumber,
        'customer_id': customerId,
        'receive_date': receiveDate,
        'delivery_date': deliveryDate,
        'status': status,
        'payment_type': paymentType,
        'specific_payment_method': specificPaymentMethod,
        'total_amount': totalAmount,
        'discount': discount,
        'net_amount': netAmount,
        'paid_amount': paidAmount,
        'remaining_amount': remainingAmount,
        'notes': notes,
        'created_at': createdAt,
      };

  static Order fromJson(Map<String, Object?> json) => Order(
        id: json['id'] as int?,
        orderNumber: json['order_number'] as String,
        customerId: json['customer_id'] as int,
        customerName: json['customer_name'] as String?,
        receiveDate: json['receive_date'] as String,
        deliveryDate: json['delivery_date'] as String,
        status: json['status'] as String,
        paymentType: json['payment_type'] as String,
        specificPaymentMethod: (json['specific_payment_method'] as String?) ?? 'نقدي',
        totalAmount: (json['total_amount'] as num).toDouble(),
        discount: (json['discount'] as num? ?? 0).toDouble(),
        netAmount: (json['net_amount'] as num).toDouble(),
        paidAmount: (json['paid_amount'] as num? ?? 0).toDouble(),
        remainingAmount: (json['remaining_amount'] as num? ?? 0).toDouble(),
        notes: json['notes'] as String?,
        createdAt: json['created_at'] as String,
      );

  String get statusAr {
    switch (status) {
      case 'pending': return 'قيد التنفيذ';
      case 'ready': return 'جاهز للاستلام';
      case 'delivered': return 'مُسلّم';
      default: return 'غير معروف';
    }
  }

  String get paymentTypeAr {
    switch (paymentType) {
      case 'cash': return 'نقدي/فوري';
      case 'credit': return 'آجل';
      default: return '';
    }
  }
}
