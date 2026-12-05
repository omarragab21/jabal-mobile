import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/address_type.dart';
import '../../domain/entities/delivery_location.dart';
import '../../domain/entities/geo_point.dart';

GeoPoint? _point(Map<String, dynamic> json) {
  final lat = JsonReader.decimalOrNull(json['lat']);
  final lng = JsonReader.decimalOrNull(json['lng']);
  if (lat == null || lng == null) return null;
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
  return GeoPoint(lat, lng);
}

/// What the app collects about an address that the server has no field for
/// (type, map point, building, floor, number), kept on the device beside the
/// server's record.
abstract final class AddressDetailsModel {
  static Map<String, dynamic> toJson(Address address) => {
    // The server text these details were saved with: if the address is
    // changed elsewhere, they no longer apply.
    'sent': AddressModel.fullText(address),
    'street': address.details,
    'lat': address.point?.latitude,
    'lng': address.point?.longitude,
    'type': address.type.name,
    'building': address.building,
    'floor': address.floor,
    'unit': address.unit,
  };

  static Address applyTo(Address address, Map<String, dynamic> json) {
    if (JsonReader.string(json['sent']) != address.details) return address;
    return address.copyWith(
      details: JsonReader.string(json['street'], address.details),
      point: _point(json),
      type: AddressType.parse(JsonReader.stringOrNull(json['type'])),
      building: JsonReader.string(json['building']),
      floor: JsonReader.string(json['floor']),
      unit: JsonReader.string(json['unit']),
    );
  }
}

/// [Address] as `/v1/mobile/addresses` carries it.
abstract final class AddressModel {
  /// Null when the record is unusable (no id).
  static Address? tryFromJson(Map<String, dynamic> json) {
    final id = JsonReader.stringOrNull(json['id']);
    if (id == null) return null;
    return Address(
      id: id,
      title: JsonReader.string(json['name']),
      details: JsonReader.string(json['address']),
      phone: JsonReader.string(json['phone_number']),
      city: JsonReader.string(json['city']),
      area: JsonReader.string(json['area']),
      instructions: JsonReader.string(json['notes']),
      isDefault: JsonReader.boolean(json['is_default']),
    );
  }

  /// The whole place in one line, as the courier reads it.
  static String fullText(Address address) => [
    address.details,
    address.building,
    address.floor,
    address.unit,
  ].where((part) => part.trim().isNotEmpty).join('، ');

  /// The request body. City and area are required by the server: an address
  /// without them takes them from its text.
  static Map<String, dynamic> toJson(Address address) {
    final (city, area) = _cityAndArea(address);
    return {
      'name': address.title,
      'phone_number': address.phone,
      'city': city,
      'area': area,
      'address': fullText(address),
      'notes': address.instructions.isEmpty ? null : address.instructions,
    };
  }

  /// `street، area، city، country` -> (city, area).
  static (String, String) _cityAndArea(Address address) {
    if (address.city.isNotEmpty && address.area.isNotEmpty) {
      return (address.city, address.area);
    }
    final parts = address.details
        .split(RegExp('[،,]'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length >= 3) parts.removeLast(); // the country
    if (parts.isEmpty) return (address.title, address.title);
    final city = parts.last;
    final area = parts.length > 1 ? parts[parts.length - 2] : city;
    return (city, area);
  }
}

/// [DeliveryLocation] as it is stored on the device.
abstract final class DeliveryLocationModel {
  /// Null when there is neither a saved address nor a point.
  static DeliveryLocation? tryFromJson(Map<String, dynamic> json) {
    final point = _point(json);
    final addressId = JsonReader.stringOrNull(json['addressId']);
    if (point == null && addressId == null) return null;
    return DeliveryLocation(
      point: point,
      label: JsonReader.string(json['label']),
      details: JsonReader.string(json['details']),
      addressId: addressId,
    );
  }

  static Map<String, dynamic> toJson(DeliveryLocation location) => {
    'lat': location.point?.latitude,
    'lng': location.point?.longitude,
    'label': location.label,
    'details': location.details,
    'addressId': location.addressId,
  };
}
