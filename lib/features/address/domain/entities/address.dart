import 'package:equatable/equatable.dart';

import 'address_type.dart';
import 'geo_point.dart';

/// A delivery address the customer saved.
class Address extends Equatable {
  const Address({
    required this.id,
    required this.title,
    required this.details,
    this.point,
    this.type = AddressType.other,
    this.phone = '',
    this.building = '',
    this.floor = '',
    this.unit = '',
    this.instructions = '',
    this.city = '',
    this.area = '',
    this.isDefault = false,
  });

  final String id;

  /// What the customer calls it: "My Home", "المكتب".
  final String title;

  /// Street and area: "32, سهيل بن عمرو, طبربور".
  final String details;

  /// Where it is on the map; null for an address saved on another device
  /// (the server keeps no coordinates).
  final GeoPoint? point;
  final AddressType type;
  final String phone;

  /// Where exactly, by type: the building name (apartment, office) or a
  /// description of the place (other).
  final String building;
  final String floor;

  /// The house, apartment or office number.
  final String unit;

  /// Notes for the courier.
  final String instructions;

  final String city;
  final String area;

  /// The server's primary address.
  final bool isDefault;

  Address copyWith({
    String? id,
    String? title,
    String? details,
    GeoPoint? point,
    AddressType? type,
    String? phone,
    String? building,
    String? floor,
    String? unit,
    String? instructions,
    String? city,
    String? area,
    bool? isDefault,
  }) => Address(
    id: id ?? this.id,
    title: title ?? this.title,
    details: details ?? this.details,
    point: point ?? this.point,
    type: type ?? this.type,
    phone: phone ?? this.phone,
    building: building ?? this.building,
    floor: floor ?? this.floor,
    unit: unit ?? this.unit,
    instructions: instructions ?? this.instructions,
    city: city ?? this.city,
    area: area ?? this.area,
    isDefault: isDefault ?? this.isDefault,
  );

  @override
  List<Object?> get props => [
    id,
    title,
    details,
    point,
    type,
    phone,
    building,
    floor,
    unit,
    instructions,
    city,
    area,
    isDefault,
  ];
}
