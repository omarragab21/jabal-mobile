import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/network/token_provider.dart';
import '../../core/session/sign_in_guard.dart';
import '../../core/storage/local_storage.dart';
import 'data/datasources/auth_local_data_source.dart';
import 'data/datasources/auth_remote_data_source.dart';
import 'data/datasources/social_token_data_source.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'data/validators/lib_phone_number_validator.dart';
import 'domain/usecases/get_current_session.dart';
import 'domain/usecases/login.dart';
import 'domain/usecases/logout.dart';
import 'domain/usecases/register.dart';
import 'domain/usecases/restore_session.dart';
import 'domain/usecases/social_login.dart';
import 'domain/validators/auth_validation.dart';
import 'domain/validators/phone_number_validator.dart';
import 'presentation/gate/auth_gate_cubit.dart';
import 'presentation/gate/auth_gate_page.dart';
import 'presentation/login/login_cubit.dart';
import 'presentation/login/login_page.dart';
import 'presentation/register/register_cubit.dart';
import 'presentation/register/register_page.dart';

/// Wires the auth feature on top of [remote], the backend.
class AuthModule {
  AuthModule(
    LocalStorage storage, {
    required AuthRemoteDataSource remote,
    SocialTokenDataSource social = const FirebaseSocialTokenDataSource(),
    PhoneNumberValidator phoneValidator = const LibPhoneNumberValidator(),
    this.onContactSupport,
    SignInGuard? guard,
  }) : _guard = guard ?? SignInGuard(storage),
       _repository = AuthRepositoryImpl(
         remote,
         AuthLocalDataSourceImpl(storage),
         social: social,
       ),
       _validation = AuthValidation(phone: phoneValidator);

  final AuthRepositoryImpl _repository;
  final AuthValidation _validation;

  /// Guest browsing: who is signed in, and the "log in first" dialog.
  SignInGuard get guard => _guard;
  final SignInGuard _guard;
  final Future<void> Function(BuildContext context)? onContactSupport;

  /// Reads the saved token, for the HTTP client.
  static TokenProvider tokenProvider(LocalStorage storage) =>
      AuthLocalDataSourceImpl(storage);

  /// The input rules, shared with the features that edit the same data
  /// (the profile, the address form).
  AuthValidation get validation => _validation;

  /// `true` after signing in (or restoring a session), `false` after it ends.
  Stream<bool> get sessionChanges => _repository.sessionChanges;

  /// The server rejected the token. True when a session was ended and the app
  /// should go back to login.
  Future<bool> expireSession() async =>
      !_repository.isRestoring && await _repository.expireSession();

  /// Exposed so other features (e.g. account) can read the session / log out.
  GetCurrentSession get getCurrentSession => GetCurrentSession(_repository);
  Logout get logout => Logout(_repository);

  Widget gatePage() => BlocProvider(
    create: (_) => AuthGateCubit(
      RestoreSession(_repository),
      guestChosen: () => _guard.guestChosen,
    )..check(),
    child: const AuthGatePage(),
  );

  Widget loginPage() => BlocProvider(
    create: (_) =>
        LoginCubit(Login(_repository), SocialLogin(_repository), _validation),
    child: LoginPage(
      onContactSupport: onContactSupport,
      onContinueAsGuest: _guard.chooseGuest,
    ),
  );

  Widget registerPage() => BlocProvider(
    create: (_) => RegisterCubit(Register(_repository), _validation),
    child: const RegisterPage(),
  );
}
