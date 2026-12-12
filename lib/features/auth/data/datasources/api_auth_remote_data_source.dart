import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/social_provider.dart';
import '../models/auth_session_model.dart';
import 'auth_remote_data_source.dart';

/// `/v1/auth/*` of the backend.
class ApiAuthRemoteDataSource implements AuthRemoteDataSource {
  const ApiAuthRemoteDataSource(this._client);

  final ApiClient _client;

  /// Names the issued token, so it can be recognised in the dashboard.
  static const String deviceName = 'dr_jabel_mobile';

  Future<AuthSessionModel> _session(
    String path,
    Map<String, dynamic> body,
  ) async => AuthSessionModel.fromJson(
    JsonReader.map(await _client.post(path, data: body)),
  );

  @override
  Future<AuthSessionModel> login({
    required String email,
    required String password,
  }) => _session('/v1/auth/login', {
    'email': email,
    'password': password,
    'device_name': deviceName,
  });

  @override
  Future<AuthSessionModel> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) => _session('/v1/auth/register', {
    'name': name,
    'email': email,
    'phone_number': phone,
    'password': password,
    'password_confirmation': password,
  });

  @override
  Future<AuthSessionModel> socialLogin({
    required SocialProvider provider,
    required String idToken,
  }) => _session('/v1/auth/social-login', {
    'id_token': idToken,
    'provider': provider.name,
    'device_name': deviceName,
  });

  @override
  Future<AuthUserModel> fetchCurrentUser() async {
    final json = JsonReader.map(await _client.get('/v1/mobile/profile'));
    return AuthUserModel.fromJson(JsonReader.map(json['data']));
  }

  @override
  Future<void> logout() => _client.post('/v1/auth/logout');
}
