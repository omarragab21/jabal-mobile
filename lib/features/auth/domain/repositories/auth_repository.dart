import '../../../../core/utils/result.dart';
import '../entities/auth_session.dart';
import '../entities/registration_data.dart';
import '../entities/social_provider.dart';

/// What the auth feature needs from the outside world.
abstract interface class AuthRepository {
  /// Signs in; on success the session is saved on the device.
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  });

  /// Creates the account and signs it in.
  Future<Result<AuthSession>> register(RegistrationData data);

  /// Signs in (or up) with [provider]; on success the session is saved on the
  /// device. `null` when the customer backs out of the provider's sheet.
  Future<Result<AuthSession?>> socialLogin(SocialProvider provider);

  /// The saved session, or `null` when the user isn't signed in.
  Future<Result<AuthSession?>> currentSession();

  /// Checks the saved token with the server and refreshes the user. `null`
  /// when there is no session or the server no longer accepts it; the saved
  /// session when the server cannot be reached.
  Future<Result<AuthSession?>> restoreSession();

  Future<Result<void>> logout();
}
