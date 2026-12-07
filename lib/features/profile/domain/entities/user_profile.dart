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
    this.birthDate,
  });

  final String id;
  final String name;
  final String email;

  /// E.164 (`+962791234567`); null when the account has no number.
  final String? phone;
  final String? imageUrl;

  /// When the account was created (UTC).
  final DateTime? createdAt;

  /// The day only (local midnight); null when not set.
  final DateTime? birthDate;

  @override
  List<Object?> get props => [
    id,
    name,
    email,
    phone,
    imageUrl,
    createdAt,
    birthDate,
  ];
}
