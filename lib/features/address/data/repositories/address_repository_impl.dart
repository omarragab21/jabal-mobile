import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/delivery_location.dart';
import '../../domain/repositories/address_repository.dart';
import '../datasources/address_local_data_source.dart';
import '../datasources/address_remote_data_source.dart';
import '../models/address_model.dart';

/// The server owns the addresses; the device only adds what the server cannot
/// hold and remembers which one the order goes to.
class AddressRepositoryImpl implements AddressRepository {
  const AddressRepositoryImpl(this._remote, this._local);

  final AddressRemoteDataSource _remote;
  final AddressLocalDataSource _local;

  Address _complete(Address address, Map<String, dynamic> details) =>
      AddressDetailsModel.applyTo(address, JsonReader.map(details[address.id]));

  @override
  Future<Result<List<Address>>> getAddresses() => guard(() async {
    final records = await _remote.fetchAll();
    final details = _local.readDetails();
    return [
      for (final record in records)
        if (AddressModel.tryFromJson(record) case final address?)
          _complete(address, details),
    ];
  });

  /// A new address has an empty id; the returned one has the server's.
  @override
  Future<Result<Address>> saveAddress(Address address) => guard(() async {
    final body = AddressModel.toJson(address);
    final record = address.id.isEmpty
        ? await _remote.create(body)
        : await _remote.update(address.id, body);
    final server =
        AddressModel.tryFromJson(record) ??
        (throw const ServerException('The server answered without an address'));
    final details = _local.readDetails();
    details[server.id] = AddressDetailsModel.toJson(
      address.copyWith(id: server.id),
    );
    await _local.writeDetails(details);
    final saved = _complete(server, details);
    // An edited address that is the delivery place keeps the header in sync.
    if (_local.readDeliveryLocation()?.addressId == saved.id) {
      await _local.writeDeliveryLocation(DeliveryLocation.saved(saved));
    }
    return saved;
  });

  @override
  Future<Result<void>> deleteAddress(String id) => guard(() async {
    await _remote.delete(id);
    await _local.writeDetails(_local.readDetails()..remove(id));
    if (_local.readDeliveryLocation()?.addressId == id) {
      await _local.writeDeliveryLocation(null);
    }
  });

  @override
  Future<Result<DeliveryLocation?>> getDeliveryLocation() =>
      guard(() async => _local.readDeliveryLocation());

  @override
  Future<Result<void>> setDeliveryLocation(DeliveryLocation? location) =>
      guard(() async {
        await _local.writeDeliveryLocation(location);
        final id = location?.addressId;
        if (id != null) await _remote.setDefault(id);
      });
}
