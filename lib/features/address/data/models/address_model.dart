import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/delivery_location.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/entities/jordan_places.dart';

GeoPoint? _point(Map<String, dynamic> json) {
  final lat = JsonReader.decimalOrNull(json['lat']);
  final lng = JsonReader.decimalOrNull(json['lng']);
  if (lat == null || lng == null) return null;
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
  return GeoPoint(lat, lng);
}

/// [Address] as `/v1/mobile/addresses` carries it. The website sends and reads
/// the same shape on `/v1/website/addresses`:
/// `city` is "عمّان، عبدون" and `area` is "عبدون".
abstract final class AddressModel {
  /// Null when the record is unusable (no id).
  static Address? tryFromJson(Map<String, dynamic> json) {
    final id = JsonReader.stringOrNull(json['id']);
    if (id == null) return null;
    final (city, area) = JordanPlaces.splitCityArea(
      JsonReader.string(json['city']),
      JsonReader.string(json['area'], JsonReader.string(json['region'])),
    );
    return Address(
      id: id,
      name: JsonReader.string(
        json['name'],
        JsonReader.string(json['full_name']),
      ),
      details: JsonReader.string(json['address']),
      phone: JsonReader.string(
        json['phone_number'],
        JsonReader.string(json['phone']),
      ),
      city: city,
      area: area,
      notes: JsonReader.string(json['notes']),
      isDefault: JsonReader.boolean(json['is_default']),
    );
  }

  /// The request body, field for field what the website sends.
  static Map<String, dynamic> toJson(Address address) => {
    'name': address.name,
    'phone_number': address.phone,
    'city': address.cityLine,
    'area': address.area,
    'address': address.details,
    'notes': address.notes.isEmpty ? null : address.notes,
    'is_default': address.isDefault,
  };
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
