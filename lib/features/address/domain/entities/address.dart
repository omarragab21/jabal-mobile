import 'package:equatable/equatable.dart';

import 'jordan_places.dart';

/// A delivery address the customer saved. It holds exactly what the website's
/// address form holds, so the same record reads the same on both.
class Address extends Equatable {
  const Address({
    required this.id,
    required this.name,
    required this.details,
    this.phone = '',
    this.city = '',
    this.area = '',
    this.notes = '',
    this.isDefault = false,
  });

  final String id;

  /// Who receives the order ("اسم المستلم").
  final String name;

  /// The address in detail: street, building number, apartment.
  final String details;

  /// International form: `+962791234567`.
  final String phone;

  /// One of [JordanPlaces.cities] for an address saved by the app or the
  /// website; an older address may hold anything.
  final String city;

  /// One of the [city]'s areas.
  final String area;

  /// Delivery notes for the courier.
  final String notes;

  /// The server's default address.
  final bool isDefault;

  /// "عمّان، عبدون": the city line the website shows.
  String get cityLine => JordanPlaces.joinCityArea(city, area);

  Address copyWith({
    String? id,
    String? name,
    String? details,
    String? phone,
    String? city,
    String? area,
    String? notes,
    bool? isDefault,
  }) => Address(
    id: id ?? this.id,
    name: name ?? this.name,
    details: details ?? this.details,
    phone: phone ?? this.phone,
    city: city ?? this.city,
    area: area ?? this.area,
    notes: notes ?? this.notes,
    isDefault: isDefault ?? this.isDefault,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    details,
    phone,
    city,
    area,
    notes,
    isDefault,
  ];
}
