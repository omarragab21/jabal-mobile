import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';

import '../../domain/entities/address.dart';
import '../../domain/entities/delivery_location.dart';
import '../../domain/usecases/address_use_cases.dart';
import '../../domain/usecases/place_use_cases.dart';
import 'delivery_location_state.dart';

/// Shared by the whole app: the saved addresses and the place the order is
/// delivered to (home header, address sheets, map page).
class DeliveryLocationCubit extends Cubit<DeliveryLocationState> {
  DeliveryLocationCubit({
    required GetAddresses getAddresses,
    required GetDeliveryLocation getDeliveryLocation,
    required SetDeliveryLocation setDeliveryLocation,
    required SaveAddress saveAddress,
    required DeleteAddress deleteAddress,
    required GetCurrentLocation getCurrentLocation,
    required DescribePlace describePlace,
  }) : _getAddresses = getAddresses,
       _getDeliveryLocation = getDeliveryLocation,
       _setDeliveryLocation = setDeliveryLocation,
       _saveAddress = saveAddress,
       _deleteAddress = deleteAddress,
       _getCurrentLocation = getCurrentLocation,
       _describePlace = describePlace,
       super(const DeliveryLocationState());

  final GetAddresses _getAddresses;
  final GetDeliveryLocation _getDeliveryLocation;
  final SetDeliveryLocation _setDeliveryLocation;
  final SaveAddress _saveAddress;
  final DeleteAddress _deleteAddress;
  final GetCurrentLocation _getCurrentLocation;
  final DescribePlace _describePlace;

  Future<void> load() async {
    final result = await _getAddresses();
    var selection = (await _getDeliveryLocation()).when(
      success: (location) => location,
      failure: (_) => null,
    );
    if (isClosed) return;
    final addresses = result.when(
      success: (list) => list,
      failure: (_) => null,
    );
    if (addresses != null) {
      if (selection != null && selection.isSaved) {
        // The saved address may have changed or gone since.
        final current = addresses
            .where((a) => a.id == selection!.addressId)
            .firstOrNull;
        selection = current == null ? null : DeliveryLocation.saved(current);
      }
      if (selection == null) {
        final primary = addresses.where((a) => a.isDefault).firstOrNull;
        if (primary != null) selection = DeliveryLocation.saved(primary);
      }
    }
    emit(
      state.copyWith(
        status: DeliveryLocationStatus.ready,
        addresses: addresses ?? const [],
        selection: () => selection,
        loadFailure: () => result.when(success: (_) => null, failure: (f) => f),
      ),
    );
  }

  /// Forgets the customer's places (signed out).
  void reset() => emit(const DeliveryLocationState());

  Future<void> _reloadAddresses() async {
    final addresses = (await _getAddresses()).when(
      success: (list) => list,
      failure: (_) => state.addresses,
    );
    if (!isClosed) emit(state.copyWith(addresses: addresses));
  }

  /// Delivers to the saved [address], which becomes the default one.
  Future<void> selectAddress(Address address) =>
      _select(DeliveryLocation.saved(address), markDefault: !address.isDefault);

  /// Delivers to [location] (saved or not).
  Future<void> selectLocation(DeliveryLocation location) => _select(location);

  Future<void> _select(
    DeliveryLocation location, {
    bool markDefault = true,
  }) async {
    emit(state.copyWith(selection: () => location, hintDismissed: false));
    await _setDeliveryLocation(location, markDefault: markDefault);
  }

  /// Saves [address] (a new one or an edited one). The order goes to it only
  /// when it is saved as the default, as on the website; editing the
  /// delivery address keeps the header in sync.
  /// Null when saved, otherwise why not.
  Future<Failure?> saveAddress(Address address) async {
    switch (await _saveAddress(address)) {
      case Err(:final failure):
        return failure;
      case Success(data: final saved):
        if (saved.isDefault && state.selection?.addressId != saved.id) {
          await selectAddress(saved);
        }
        await _reloadAddresses();
        if (!isClosed && state.selection?.addressId == saved.id) {
          emit(state.copyWith(selection: () => DeliveryLocation.saved(saved)));
        }
        return null;
    }
  }

  /// Saves [address] and delivers to it.
  Future<Failure?> saveAndSelect(Address address) async {
    switch (await _saveAddress(address)) {
      case Err(:final failure):
        return failure;
      case Success(data: final saved):
        await selectAddress(saved);
        await _reloadAddresses();
        return null;
    }
  }

  Future<Failure?> removeAddress(String id) async {
    final result = await _deleteAddress(id);
    if (result case Err(:final failure)) return failure;
    await _reloadAddresses();
    if (!isClosed && state.selection?.addressId == id) {
      // As on launch: the order goes to the default address that is left
      // (the server moves the mark when the default one goes).
      final primary = state.addresses.where((a) => a.isDefault).firstOrNull;
      if (primary != null) {
        await _select(DeliveryLocation.saved(primary), markDefault: false);
      } else {
        emit(state.copyWith(selection: () => null, hintDismissed: false));
      }
    }
    return null;
  }

  /// Reads the device position and delivers there, unsaved. On failure
  /// [DeliveryLocationState.locationFailure] explains why.
  Future<void> useCurrentLocation(String languageCode) async {
    if (state.locating) return;
    emit(state.copyWith(locating: true, locationFailure: () => null));
    final located = await _getCurrentLocation();
    if (isClosed) return;
    final point = located.when(success: (p) => p, failure: (_) => null);
    if (point == null) {
      emit(
        state.copyWith(
          locating: false,
          locationFailure: () =>
              located.when(success: (_) => null, failure: (failure) => failure),
        ),
      );
      return;
    }
    // The text is a nicety: without it the point is still a valid place.
    final place = (await _describePlace(
      point,
      languageCode,
    )).when(success: (info) => info, failure: (_) => null);
    if (isClosed) return;
    emit(state.copyWith(locating: false));
    await selectLocation(
      DeliveryLocation(
        point: point,
        label: place?.headline ?? '',
        details: place?.details ?? '',
      ),
    );
  }

  void clearLocationFailure() {
    if (state.locationFailure != null) {
      emit(state.copyWith(locationFailure: () => null));
    }
  }

  void dismissHint() {
    if (!state.hintDismissed) emit(state.copyWith(hintDismissed: true));
  }
}
