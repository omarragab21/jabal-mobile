import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/delivery_location.dart';
import '../../domain/repositories/address_repository.dart';
import '../datasources/address_local_data_source.dart';
import '../datasources/address_remote_data_source.dart';
import '../models/address_model.dart';

/// The server owns the addresses, exactly as the website stores them; the
/// device only remembers which place the order goes to.
class AddressRepositoryImpl implements AddressRepository {
  const AddressRepositoryImpl(this._remote, this._local);

  final AddressRemoteDataSource _remote;
  final AddressLocalDataSource _local;

  @override
  Future<Result<List<Address>>> getAddresses() => guard(() async {
    final records = await _remote.fetchAll();
    return [for (final record in records) ?AddressModel.tryFromJson(record)];
  });

  /// A new address has an empty id; the returned one has the server's.
  @override
  Future<Result<Address>> saveAddress(Address address) => guard(() async {
    final body = AddressModel.toJson(address);
    final record = address.id.isEmpty
        ? await _remote.create(body)
        : await _remote.update(address.id, body);
    final saved =
        AddressModel.tryFromJson(record) ??
        (throw const ServerException('The server answered without an address'));
    // An edited address that is the delivery place keeps the header in sync.
    if (_local.readDeliveryLocation()?.addressId == saved.id) {
      await _local.writeDeliveryLocation(DeliveryLocation.saved(saved));
    }
    return saved;
  });

  @override
  Future<Result<void>> deleteAddress(String id) => guard(() async {
    await _remote.delete(id);
    if (_local.readDeliveryLocation()?.addressId == id) {
      await _local.writeDeliveryLocation(null);
    }
  });

  @override
  Future<Result<DeliveryLocation?>> getDeliveryLocation() =>
      guard(() async => _local.readDeliveryLocation());

  @override
  Future<Result<void>> setDeliveryLocation(
    DeliveryLocation? location, {
    bool markDefault = true,
  }) => guard(() async {
    await _local.writeDeliveryLocation(location);
    final id = location?.addressId;
    // Staging's set-default flips the flag: sent for the default address it
    // leaves the customer with none. So it is only sent to change it.
    if (id != null && markDefault) await _remote.setDefault(id);
  });
}
