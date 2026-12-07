import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/datasources/auth_local_data_source.dart';
import '../../../auth/data/models/auth_session_model.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_data_source.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._remote, this._session);

  final ProfileRemoteDataSource _remote;

  /// Where the signed-in user is saved, so every page shows a change at once.
  final AuthLocalDataSource _session;

  /// The server's answer is the truth, also where it has no value: a birth
  /// date removed elsewhere is removed here too.
  Future<Result<UserProfile>> _run(
    Future<AuthUserModel> Function() call,
  ) async {
    try {
      final user = await call();
      // Nothing to refresh when the session ended while the call was away.
      if (_session.readSession() != null) await _session.saveUser(user);
      return Success(
        UserProfile(
          id: user.id,
          name: user.name,
          email: user.email,
          phone: user.phone,
          imageUrl: user.imageUrl,
          createdAt: user.createdAt,
          birthDate: user.birthDate,
        ),
      );
    } on ServerException catch (e) {
      if (e.statusCode != 422) return Err(Failure.fromException(e));
      final email = e.fieldErrors['email']?.firstOrNull;
      if (email != null &&
          (email.contains('taken') || email.contains('مستخدم'))) {
        return const Err(EmailAlreadyRegisteredFailure());
      }
      final first = e.fieldErrors.values.expand((m) => m).firstOrNull;
      return Err(ServerFailure(first ?? e.message, statusCode: 422));
    } on AppException catch (e) {
      return Err(Failure.fromException(e));
    } on Object {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<UserProfile>> getProfile() => _run(_remote.fetchProfile);

  @override
  Future<Result<UserProfile>> updateName(String name) =>
      _run(() => _remote.updateProfile(name: name));

  @override
  Future<Result<UserProfile>> updateEmail(String email) =>
      _run(() => _remote.updateProfile(email: email));

  @override
  Future<Result<UserProfile>> updatePhone(String e164) =>
      _run(() => _remote.updateProfile(phone: e164));

  @override
  Future<Result<UserProfile>> updateBirthDate(DateTime day) =>
      _run(() => _remote.updateProfile(birthDate: day));
}
