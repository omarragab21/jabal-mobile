import 'dart:async';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/registration_data.dart';
import '../../domain/entities/social_provider.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';
import '../datasources/social_token_data_source.dart';
import '../models/auth_session_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(
    this._remote,
    this._local, {
    this.social = const FirebaseSocialTokenDataSource(),
    this.restoreTimeout = const Duration(seconds: 8),
  });

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;
  final SocialTokenDataSource social;

  /// How long a launch waits for the server before trusting the saved session.
  /// A token rejected after that still ends the session on the next request.
  final Duration restoreTimeout;
  final StreamController<bool> _changes = StreamController<bool>.broadcast(
    sync: true,
  );

  /// `true` after signing in, `false` after the session ends.
  Stream<bool> get sessionChanges => _changes.stream;

  /// True while [restoreSession] runs: it handles a rejected token itself.
  bool get isRestoring => _restoring;
  bool _restoring = false;

  Future<AuthSession> _signIn(AuthSessionModel session) async {
    await _local.saveSession(session);
    _changes.add(true);
    return session;
  }

  Future<void> _signOut() async {
    await _local.clearSession();
    _changes.add(false);
  }

  /// Ends a session the server stopped accepting. False when there is none.
  Future<bool> expireSession() async {
    if (_local.readSession() == null) return false;
    await _signOut();
    return true;
  }

  @override
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  }) async {
    try {
      final session = await _remote.login(email: email, password: password);
      return Success(await _signIn(session));
    } on ServerException catch (e) {
      return Err(switch (e.statusCode) {
        403 => AccountBlockedFailure(e.message),
        // The input was validated here, so 422 means wrong credentials.
        422 => const InvalidCredentialsFailure(),
        _ => Failure.fromException(e),
      });
    } on UnauthorizedException {
      return const Err(InvalidCredentialsFailure());
    } on AppException catch (e) {
      return Err(Failure.fromException(e));
    } on Object {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<AuthSession?>> socialLogin(SocialProvider provider) async {
    try {
      final idToken = await social.idToken(provider);
      if (idToken == null) return const Success(null);
      final session = await _remote.socialLogin(
        provider: provider,
        idToken: idToken,
      );
      return Success(await _signIn(session));
    } on ServerException catch (e) {
      return Err(
        e.statusCode == 403
            ? AccountBlockedFailure(e.message)
            : Failure.fromException(e),
      );
    } on AppException catch (e) {
      return Err(Failure.fromException(e));
    } on Object {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<AuthSession>> register(RegistrationData data) async {
    try {
      final session = await _remote.register(
        name: data.name.trim(),
        email: data.email.trim(),
        phone: data.phone.e164,
        password: data.password,
      );
      return Success(await _signIn(session));
    } on ServerException catch (e) {
      if (e.statusCode == 403) return Err(AccountBlockedFailure(e.message));
      if (e.statusCode != 422) return Err(Failure.fromException(e));
      if (_isTaken(e, 'email')) {
        return const Err(EmailAlreadyRegisteredFailure());
      }
      if (_isTaken(e, 'phone_number')) {
        return const Err(PhoneAlreadyRegisteredFailure());
      }
      final first = e.fieldErrors.values.expand((m) => m).firstOrNull;
      return Err(ServerFailure(first ?? e.message, statusCode: 422));
    } on AppException catch (e) {
      return Err(Failure.fromException(e));
    } on Object {
      return const Err(UnknownFailure());
    }
  }

  static bool _isTaken(ServerException e, String field) =>
      e.fieldErrors[field]?.any(
        (m) => m.contains('taken') || m.contains('مستخدم'),
      ) ??
      false;

  @override
  Future<Result<AuthSession?>> currentSession() =>
      guard<AuthSession?>(() async => _local.readSession());

  @override
  Future<Result<AuthSession?>> restoreSession() =>
      guard<AuthSession?>(() async {
        final saved = _local.readSession();
        if (saved == null) return null;
        _restoring = true;
        try {
          final user = await _remote.fetchCurrentUser().timeout(restoreTimeout);
          await _local.saveUser(user);
          _changes.add(true);
          return AuthSessionModel(token: saved.token, user: user);
        } on UnauthorizedException {
          await _signOut();
          // A failure, not "nobody signed in": the customer is told why.
          rethrow;
        } on AppException {
          // Offline or the server is down: keep the customer signed in.
          _changes.add(true);
          return saved;
        } on TimeoutException {
          _changes.add(true);
          return saved;
        } finally {
          _restoring = false;
        }
      });

  @override
  Future<Result<void>> logout() => guard(() async {
    try {
      await _remote.logout();
    } on AppException {
      // The device is signed out even when the server cannot be told.
    }
    await _signOut();
  });
}
