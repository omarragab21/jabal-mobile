import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/social_provider.dart';
import '../../domain/usecases/login.dart';
import '../../domain/usecases/social_login.dart';
import '../../domain/validators/auth_validation.dart';
import '../../domain/validators/email_validator.dart';
import 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._login, this._socialLogin, this._validation)
    : super(const LoginState());

  final Login _login;
  final SocialLogin _socialLogin;
  final AuthValidation _validation;

  String _email = '';
  String _password = '';

  /// Once the user has tried to submit, fields re-validate while typing.
  bool _submitted = false;

  void emailChanged(String value) {
    _email = value;
    emit(
      state.copyWith(
        status: LoginStatus.idle,
        failure: () => null,
        emailError: _submitted
            ? () => _validation.email.validate(_email)
            : () => null,
      ),
    );
  }

  void passwordChanged(String value) {
    _password = value;
    emit(
      state.copyWith(
        status: LoginStatus.idle,
        failure: () => null,
        passwordError: _submitted
            ? () => _validation.loginPassword.validate(_password)
            : () => null,
      ),
    );
  }

  Future<void> socialSubmit(SocialProvider provider) async {
    if (state.isLoading) return;
    emit(state.copyWith(status: LoginStatus.loading, failure: () => null));
    final result = await _socialLogin(provider);
    if (isClosed) return;
    result.when(
      success: (session) => emit(
        state.copyWith(
          status: session == null ? LoginStatus.idle : LoginStatus.success,
        ),
      ),
      // A provider error would otherwise read as the generic "something
      // went wrong"; the customer should know to try the email form.
      failure: (f) => emit(
        state.copyWith(
          status: LoginStatus.failure,
          failure: () =>
              f is UnknownFailure ? SocialSignInFailure(f.message) : f,
        ),
      ),
    );
  }

  Future<void> submit() async {
    if (state.isLoading) return;
    _submitted = true;
    final emailError = _validation.email.validate(_email);
    final passwordError = _validation.loginPassword.validate(_password);
    if (emailError != null || passwordError != null) {
      emit(
        state.copyWith(
          status: LoginStatus.idle,
          emailError: () => emailError,
          passwordError: () => passwordError,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: LoginStatus.loading,
        emailError: () => null,
        passwordError: () => null,
        failure: () => null,
      ),
    );
    final result = await _login(
      email: EmailValidator.normalize(_email),
      password: _password,
    );
    if (isClosed) return;
    result.when(
      success: (_) => emit(state.copyWith(status: LoginStatus.success)),
      failure: (f) =>
          emit(state.copyWith(status: LoginStatus.failure, failure: () => f)),
    );
  }
}
