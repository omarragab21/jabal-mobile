import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../auth/data/models/auth_session_model.dart';

/// The backend side of the profile. Every call answers with the account as it
/// is afterwards and throws an `AppException` on failure.
abstract interface class ProfileRemoteDataSource {
  Future<AuthUserModel> fetchProfile();

  /// Changes only the fields that are given.
  Future<AuthUserModel> updateProfile({
    String? name,
    String? email,
    String? phone,
    DateTime? birthDate,
  });
}

/// `/v1/mobile/profile`.
class ApiProfileRemoteDataSource implements ProfileRemoteDataSource {
  const ApiProfileRemoteDataSource(this._client);

  final ApiClient _client;

  static const String _path = '/v1/mobile/profile';

  AuthUserModel _user(Object? response) =>
      AuthUserModel.fromJson(JsonReader.map(JsonReader.map(response)['data']));

  @override
  Future<AuthUserModel> fetchProfile() async => _user(await _client.get(_path));

  @override
  Future<AuthUserModel> updateProfile({
    String? name,
    String? email,
    String? phone,
    DateTime? birthDate,
  }) async => _user(
    await _client.post(
      _path,
      data: {
        'name': ?name,
        'email': ?email,
        'phone_number': ?phone,
        if (birthDate != null) 'birth_date': AuthUserModel.formatDay(birthDate),
      },
    ),
  );
}
