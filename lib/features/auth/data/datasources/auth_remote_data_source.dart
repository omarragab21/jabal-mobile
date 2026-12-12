import '../../domain/entities/social_provider.dart';
import '../models/auth_session_model.dart';

/// Remote side of auth. Every call throws an `AppException` on failure.
abstract interface class AuthRemoteDataSource {
  Future<AuthSessionModel> login({
    required String email,
    required String password,
  });

  Future<AuthSessionModel> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  });

  /// Signs in or registers the owner of a Firebase [idToken].
  Future<AuthSessionModel> socialLogin({
    required SocialProvider provider,
    required String idToken,
  });

  /// The user of the current token.
  Future<AuthUserModel> fetchCurrentUser();

  /// Revokes the current token.
  Future<void> logout();
}
