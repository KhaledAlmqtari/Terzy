/// @file user_model.dart
/// نموذج المستخدم — تطبيق Terzy.
/// بيانات صاحب المحل للدخول بالرمز.
library;

/// مستخدم التطبيق (صاحب المحل) للدخول بالرمز.
class User {
  final int? id;
  final String name;
  final String pin;
  final String role;

  User({
    this.id,
    required this.name,
    required this.pin,
    this.role = 'admin',
  });

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'pin': pin,
    'role': role,
  };

  static User fromJson(Map<String, Object?> json) => User(
    id: json['id'] as int?,
    name: json['name'] as String,
    pin: json['pin'] as String,
    role: json['role'] as String,
  );
}
