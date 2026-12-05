import '../../../../core/utils/result.dart';
import '../entities/user_profile.dart';

abstract interface class ProfileRepository {
  /// The signed-in customer, read from the server.
  Future<Result<UserProfile>> getProfile();

  Future<Result<UserProfile>> updateName(String name);

  /// An `EmailAlreadyRegisteredFailure` when another account has [email].
  Future<Result<UserProfile>> updateEmail(String email);

  Future<Result<UserProfile>> updatePhone(String e164);
}
