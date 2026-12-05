import 'package:equatable/equatable.dart';

/// The customer's personal information, as the backend keeps it.
class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.imageUrl,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;

  /// E.164 (`+962791234567`); null when the account has no number.
  final String? phone;
  final String? imageUrl;

  /// When the account was created (UTC).
  final DateTime? createdAt;

  @override
  List<Object?> get props => [id, name, email, phone, imageUrl, createdAt];
}
