import '../../../../core/utils/result.dart';
import '../entities/address.dart';
import '../entities/delivery_location.dart';

/// The customer's saved addresses and which place they deliver to.
abstract interface class AddressRepository {
  Future<Result<List<Address>>> getAddresses();

  /// Adds the address (empty id) or changes it; returns it as saved.
  Future<Result<Address>> saveAddress(Address address);

  Future<Result<void>> deleteAddress(String id);

  Future<Result<DeliveryLocation?>> getDeliveryLocation();

  /// `null` clears the choice. A saved address also becomes the server's
  /// default unless [markDefault] is false (it already is one).
  Future<Result<void>> setDeliveryLocation(
    DeliveryLocation? location, {
    bool markDefault = true,
  });
}
