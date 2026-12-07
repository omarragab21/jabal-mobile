import 'package:dr_jabel/features/address/data/datasources/address_remote_data_source.dart';
import 'package:dr_jabel/features/address/data/models/address_model.dart';
import 'package:dr_jabel/features/address/domain/entities/address.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_api_client.dart';

/// Shaped after "Mobile Profile & Addresses" in jabal_backend.postman_collection.
const _record = {
  'id': 7,
  'name': 'Home',
  'phone_number': '+966501234567',
  'city': 'Riyadh',
  'area': 'Olaya',
  'address': 'King Fahd Road',
  'notes': 'Call on arrival',
  'is_default': true,
};

void main() {
  late FakeApiClient client;
  late ApiAddressRemoteDataSource remote;

  setUp(() {
    client = FakeApiClient((call) => {'data': _record});
    remote = ApiAddressRemoteDataSource(client);
  });

  test('list: GET /v1/mobile/addresses and parses the records', () async {
    client.respond = (_) => {
      'data': [_record],
    };
    final records = await remote.fetchAll();
    expect(client.calls.single.method, 'GET');
    expect(client.calls.single.path, '/v1/mobile/addresses');
    final address = AddressModel.tryFromJson(records.single)!;
    expect(address.id, '7');
    expect(address.name, 'Home');
    expect(address.details, 'King Fahd Road');
    expect(address.phone, '+966501234567');
    expect(address.city, 'Riyadh');
    expect(address.area, 'Olaya');
    expect(address.notes, 'Call on arrival');
    expect(address.isDefault, isTrue);
  });

  test(
    'create / update / delete / set-default use the documented routes',
    () async {
      await remote.create({'name': 'Home'});
      await remote.update('7', {'name': 'Home'});
      await remote.delete('7');
      await remote.setDefault('7');
      expect(
        [for (final c in client.calls) '${c.method} ${c.path}'],
        [
          'POST /v1/mobile/addresses',
          'PUT /v1/mobile/addresses/7',
          'DELETE /v1/mobile/addresses/7',
          'PATCH /v1/mobile/addresses/7/set-default',
        ],
      );
    },
  );

  test('request body carries exactly the documented fields', () {
    const address = Address(
      id: '',
      name: 'Home',
      details: 'King Fahd Road',
      phone: '+966501234567',
      city: 'Riyadh',
      area: 'Olaya',
      notes: 'Call on arrival',
      isDefault: true,
    );
    // `city` joins the area the way the website stores it.
    expect(AddressModel.toJson(address), {
      'name': 'Home',
      'phone_number': '+966501234567',
      'city': 'Riyadh، Olaya',
      'area': 'Olaya',
      'address': 'King Fahd Road',
      'notes': 'Call on arrival',
      'is_default': true,
    });
  });
}
