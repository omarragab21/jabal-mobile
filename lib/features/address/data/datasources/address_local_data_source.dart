import 'dart:convert';

import '../../../../core/storage/local_storage.dart';
import '../../../../core/storage/storage_keys.dart';
import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/delivery_location.dart';
import '../models/address_model.dart';

/// What stays on the device: the delivery choice, and the address details the
/// server has no field for.
abstract interface class AddressLocalDataSource {
  /// By server id.
  Map<String, dynamic> readDetails();
  Future<void> writeDetails(Map<String, dynamic> details);
  DeliveryLocation? readDeliveryLocation();
  Future<void> writeDeliveryLocation(DeliveryLocation? location);
}

/// Keeps them as JSON in [LocalStorage]. Unreadable data is ignored, not
/// thrown: a corrupted value must not stop the app from starting.
class StorageAddressLocalDataSource implements AddressLocalDataSource {
  const StorageAddressLocalDataSource(this._storage);

  final LocalStorage _storage;

  Map<String, dynamic> _read(String key) {
    final raw = _storage.getString(key);
    if (raw == null) return {};
    try {
      return {...JsonReader.map(jsonDecode(raw))};
    } on FormatException {
      return {};
    }
  }

  @override
  Map<String, dynamic> readDetails() => _read(StorageKeys.addresses);

  @override
  Future<void> writeDetails(Map<String, dynamic> details) =>
      _storage.setString(StorageKeys.addresses, jsonEncode(details));

  @override
  DeliveryLocation? readDeliveryLocation() =>
      DeliveryLocationModel.tryFromJson(_read(StorageKeys.deliverySelection));

  @override
  Future<void> writeDeliveryLocation(DeliveryLocation? location) =>
      location == null
      ? _storage.remove(StorageKeys.deliverySelection)
      : _storage.setString(
          StorageKeys.deliverySelection,
          jsonEncode(DeliveryLocationModel.toJson(location)),
        );
}
